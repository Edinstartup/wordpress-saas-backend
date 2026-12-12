"""Core DSP toolkit for the procedural audio pipeline.

Everything here is plain numpy (no scipy).  Design notes:

* Oscillators use PolyBLEP band-limiting for saw / square / pulse so that bright
  waveforms do not alias audibly.  Frequencies may be scalars or per-sample arrays
  (for glides, vibrato, FM).
* Static IIR filters (RBJ biquads, one-pole) are applied in the frequency domain:
  H(e^jw) = B/A is evaluated exactly on the FFT grid and the signal is zero padded
  so the IIR tail does not wrap.  `circular=True` intentionally wraps (used for
  seamless loops).
* Time-varying filters use a TPT state-variable filter run sample-by-sample (only
  used on short sounds / cached notes).
* Feedback structures with long delays (comb / allpass / echo) are processed in
  blocks of the delay length, which keeps them vectorised.
"""
from __future__ import annotations

import io
import os
import subprocess
import wave

import numpy as np

SR = 44100
TWO_PI = 2.0 * np.pi


# ----------------------------------------------------------------------------
# basic helpers
# ----------------------------------------------------------------------------
def ns(sec: float) -> int:
    """seconds -> samples"""
    return max(0, int(round(sec * SR)))


def tvec(n: int) -> np.ndarray:
    return np.arange(n) / SR


def midi_hz(m):
    return 440.0 * 2.0 ** ((np.asarray(m, dtype=float) - 69.0) / 12.0)


def db(x):
    return 10.0 ** (x / 20.0)


def to_db(x):
    return 20.0 * np.log10(max(float(x), 1e-12))


def as_array(v, n):
    if np.isscalar(v):
        return np.full(n, float(v))
    v = np.asarray(v, dtype=float)
    if len(v) >= n:
        return v[:n]
    return np.concatenate([v, np.full(n - len(v), v[-1] if len(v) else 0.0)])


def pad_to(x, n):
    if x.shape[-1] >= n:
        return x[..., :n]
    pad = [(0, 0)] * (x.ndim - 1) + [(0, n - x.shape[-1])]
    return np.pad(x, pad)


def mix(*parts):
    """Sum mono arrays of different lengths (aligned at 0)."""
    parts = [p for p in parts if p is not None and len(p)]
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def place(buf, x, start, gain=1.0, circular=False):
    """Add mono/stereo x into buf at sample index start (optionally wrapping)."""
    n = x.shape[-1]
    L = buf.shape[-1]
    if circular:
        idx = (start + np.arange(n)) % L
        if buf.ndim == 1:
            np.add.at(buf, idx, x * gain)
        else:
            for c in range(buf.shape[0]):
                xc = x[c] if x.ndim == 2 else x
                np.add.at(buf[c], idx, xc * gain)
        return buf
    if start >= L or start + n <= 0:
        return buf
    s0 = max(0, start)
    e0 = min(L, start + n)
    xs = x[..., s0 - start: e0 - start]
    if buf.ndim == 2 and x.ndim == 1:
        buf[:, s0:e0] += xs[None, :] * gain
    else:
        buf[..., s0:e0] += xs * gain
    return buf


def seq(events, total=None):
    """events: list of (time_sec, mono array, gain). Returns mono mixdown."""
    end = max(ns(t) + len(x) for t, x, *_ in events)
    n = max(end, ns(total) if total else 0)
    out = np.zeros(n)
    for ev in events:
        t, x = ev[0], ev[1]
        g = ev[2] if len(ev) > 2 else 1.0
        place(out, x, ns(t), g)
    return out


# ----------------------------------------------------------------------------
# oscillators
# ----------------------------------------------------------------------------
def phase(freq, n, phase0=0.0):
    """Return (fractional phase in [0,1), per-sample increment)."""
    dt = as_array(freq, n) / SR
    ph = phase0 + np.concatenate([[0.0], np.cumsum(dt[:-1])]) if n else np.zeros(0)
    return np.mod(ph, 1.0), np.abs(dt)


def _blep(t, dt):
    out = np.zeros_like(t)
    dt = np.maximum(dt, 1e-9)
    m = t < dt
    x = t[m] / dt[m]
    out[m] = x + x - x * x - 1.0
    m2 = t > 1.0 - dt
    x = (t[m2] - 1.0) / dt[m2]
    out[m2] = x * x + x + x + 1.0
    return out


def osc_sine(freq, n, phase0=0.0):
    t, _ = phase(freq, n, phase0)
    return np.sin(TWO_PI * t)


def osc_saw(freq, n, phase0=0.0):
    t, dt = phase(freq, n, phase0)
    return 2.0 * t - 1.0 - _blep(t, dt)


def osc_pulse(freq, n, pw=0.5, phase0=0.0):
    t, dt = phase(freq, n, phase0)
    pw = np.clip(as_array(pw, n), 0.02, 0.98)
    naive = np.where(t < pw, 1.0, -1.0)
    y = naive + _blep(t, dt) - _blep(np.mod(t - pw, 1.0), dt)
    return y - (2.0 * pw - 1.0)


def osc_square(freq, n, phase0=0.0):
    return osc_pulse(freq, n, 0.5, phase0)


def osc_triangle(freq, n, phase0=0.0):
    # triangle harmonics fall at 1/k^2 so a naive triangle aliases very little
    t, _ = phase(freq, n, phase0 + 0.25)
    return 1.0 - 4.0 * np.abs(t - 0.5)


def osc_additive(freq, n, harmonics, phase0=0.0):
    """harmonics: list of (ratio, amp). Partials above Nyquist are dropped."""
    f = as_array(freq, n)
    t, _ = phase(f, n, phase0)
    fmax = float(np.max(f)) if n else 0.0
    out = np.zeros(n)
    for r, a in harmonics:
        if fmax * r < SR * 0.45:
            out += a * np.sin(TWO_PI * np.mod(t * r, 1.0))
    return out


OSC = {
    "sine": osc_sine,
    "saw": osc_saw,
    "square": osc_square,
    "triangle": osc_triangle,
}


def osc(kind, freq, n, **kw):
    if kind == "pulse":
        return osc_pulse(freq, n, **kw)
    return OSC[kind](freq, n, **{k: v for k, v in kw.items() if k == "phase0"})


def noise(n, rng, color="white"):
    w = rng.standard_normal(n)
    if color == "white" or n < 4:
        return w
    spec = np.fft.rfft(w)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    f[0] = f[1] if len(f) > 1 else 1.0
    if color == "pink":
        spec /= np.sqrt(f / 100.0)
    elif color == "brown":
        spec /= f / 50.0
    elif color == "blue":
        spec *= np.sqrt(f / 1000.0)
    y = np.fft.irfft(spec, n)
    return y / (np.std(y) + 1e-12)


def vibrato(freq, n, rate=5.5, depth=0.004, delay=0.2, attack=0.3, phase0=0.0):
    """Return per-sample frequency with delayed sinusoidal vibrato (depth = ratio)."""
    t = tvec(n)
    ramp = np.clip((t - delay) / max(attack, 1e-3), 0.0, 1.0)
    return as_array(freq, n) * (1.0 + depth * ramp * np.sin(TWO_PI * rate * t + phase0))


def glide(f0, f1, n, curve="exp"):
    if n <= 1:
        return np.full(max(n, 1), f0)[:n]
    x = np.linspace(0.0, 1.0, n)
    if curve == "exp":
        return f0 * (f1 / f0) ** x
    if curve == "fast":
        x = 1.0 - (1.0 - x) ** 3
        return f0 * (f1 / f0) ** x
    return f0 + (f1 - f0) * x


# ----------------------------------------------------------------------------
# envelopes
# ----------------------------------------------------------------------------
def adsr(dur, a=0.01, d=0.1, s=0.7, r=0.1, curve=2.0):
    """Gate length `dur` seconds, returns envelope of length dur + r."""
    n_on = max(1, ns(dur))
    n_r = max(1, ns(r))
    t = tvec(n_on)
    a = max(a, 1e-4)
    att = np.clip(t / a, 0.0, 1.0) ** (1.0 / curve if curve > 0 else 1.0)
    dec = s + (1.0 - s) * np.exp(-np.maximum(t - a, 0.0) / max(d / 3.0, 1e-4))
    on = np.where(t < a, att, dec)
    lvl = on[-1]
    tr = tvec(n_r) / max(r, 1e-4)
    rel = lvl * np.exp(-4.0 * tr) * (1.0 - tr)
    return np.concatenate([on, rel])


def perc(n, attack=0.002, decay=0.2, curve="exp"):
    t = tvec(n)
    att = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    if curve == "exp":
        dec = np.exp(-np.maximum(t - attack, 0.0) / max(decay, 1e-5))
    else:
        dec = np.clip(1.0 - (t - attack) / max(decay, 1e-5), 0.0, 1.0) ** 2
    return att * dec


def linenv(points, n):
    """points: list of (time_sec, level). Piecewise linear envelope."""
    ts = [p[0] for p in points]
    vs = [p[1] for p in points]
    return np.interp(tvec(n), ts, vs)


def fade(x, fin=0.002, fout=0.01):
    x = x.copy()
    a = min(ns(fin), x.shape[-1] // 2)
    b = min(ns(fout), x.shape[-1] // 2)
    if a > 0:
        x[..., :a] *= np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    if b > 0:
        x[..., -b:] *= np.cos(np.linspace(0, np.pi / 2, b)) ** 2
    return x


# ----------------------------------------------------------------------------
# filters
# ----------------------------------------------------------------------------
def biquad(kind, f, q=0.707, gain_db=0.0):
    """RBJ cookbook coefficients -> (b, a) normalised so a[0] == 1."""
    f = float(np.clip(f, 5.0, SR * 0.49))
    w0 = TWO_PI * f / SR
    cw, sw = np.cos(w0), np.sin(w0)
    alpha = sw / (2.0 * q)
    A = 10 ** (gain_db / 40.0)
    if kind == "lp":
        b = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2]
        a = [1 + alpha, -2 * cw, 1 - alpha]
    elif kind == "hp":
        b = [(1 + cw) / 2, -(1 + cw), (1 + cw) / 2]
        a = [1 + alpha, -2 * cw, 1 - alpha]
    elif kind == "bp":  # constant 0 dB peak gain
        b = [alpha, 0.0, -alpha]
        a = [1 + alpha, -2 * cw, 1 - alpha]
    elif kind == "notch":
        b = [1.0, -2 * cw, 1.0]
        a = [1 + alpha, -2 * cw, 1 - alpha]
    elif kind == "peak":
        b = [1 + alpha * A, -2 * cw, 1 - alpha * A]
        a = [1 + alpha / A, -2 * cw, 1 - alpha / A]
    elif kind == "lowshelf":
        sa = 2 * np.sqrt(A) * alpha
        b = [A * ((A + 1) - (A - 1) * cw + sa), 2 * A * ((A - 1) - (A + 1) * cw), A * ((A + 1) - (A - 1) * cw - sa)]
        a = [(A + 1) + (A - 1) * cw + sa, -2 * ((A - 1) + (A + 1) * cw), (A + 1) + (A - 1) * cw - sa]
    elif kind == "highshelf":
        sa = 2 * np.sqrt(A) * alpha
        b = [A * ((A + 1) + (A - 1) * cw + sa), -2 * A * ((A - 1) + (A + 1) * cw), A * ((A + 1) + (A - 1) * cw - sa)]
        a = [(A + 1) - (A - 1) * cw + sa, 2 * ((A - 1) - (A + 1) * cw), (A + 1) - (A - 1) * cw - sa]
    elif kind == "lp1":  # one-pole low-pass
        p = np.exp(-w0)
        return np.array([1 - p]), np.array([1.0, -p])
    elif kind == "hp1":  # one-pole high-pass
        p = np.exp(-w0)
        return np.array([(1 + p) / 2, -(1 + p) / 2]), np.array([1.0, -p])
    else:
        raise ValueError(kind)
    b = np.array(b) / a[0]
    a = np.array(a) / a[0]
    return b, a


def _nfft(n):
    return 1 << int(np.ceil(np.log2(max(n, 2))))


def response(specs, nfft):
    """Combined complex response of a list of biquad specs on the rfft grid."""
    H = np.ones(nfft // 2 + 1, dtype=complex)
    for sp in specs:
        b, a = biquad(*sp)
        H *= np.fft.rfft(b, nfft) / np.fft.rfft(a, nfft)
    return H


def filt(x, *specs, tail=0.0, circular=False):
    """Apply cascaded biquads (each spec = (kind, f, q, gain_db)).

    Output has the same length as x plus `tail` seconds (non-circular)."""
    if not specs:
        return x
    n = x.shape[-1]
    if circular:
        X = np.fft.rfft(x, n)
        H = np.ones(n // 2 + 1, dtype=complex)
        for sp in specs:
            b, a = biquad(*sp)
            H *= np.fft.rfft(b, n) / np.fft.rfft(a, n)
        return np.fft.irfft(X * H, n)
    extra = ns(tail)
    pad = max(ns(0.05), extra) + 2048
    nfft = _nfft(n + pad)
    X = np.fft.rfft(x, nfft)
    y = np.fft.irfft(X * response(specs, nfft), nfft)
    return y[..., : n + extra]


def lowpass(x, f, q=0.707, **kw):
    return filt(x, ("lp", f, q), **kw)


def highpass(x, f, q=0.707, **kw):
    return filt(x, ("hp", f, q), **kw)


def bandpass(x, f, q=1.0, **kw):
    return filt(x, ("bp", f, q), **kw)


def svf(x, cutoff, q=0.707, mode="lp"):
    """Time-varying TPT state-variable filter (python loop; for short sounds).

    cutoff: scalar or per-sample array in Hz. mode: lp / bp / hp / notch."""
    n = len(x)
    fc = np.clip(as_array(cutoff, n), 10.0, SR * 0.45)
    g = np.tan(np.pi * fc / SR)
    k = 1.0 / q
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    xs = x.tolist()
    a1l, a2l, a3l = a1.tolist(), a2.tolist(), a3.tolist()
    lp = [0.0] * n
    bp = [0.0] * n
    ic1 = ic2 = 0.0
    for i in range(n):
        v3 = xs[i] - ic2
        v1 = a1l[i] * ic1 + a2l[i] * v3
        v2 = ic2 + a2l[i] * ic1 + a3l[i] * v3
        ic1 = 2.0 * v1 - ic1
        ic2 = 2.0 * v2 - ic2
        lp[i] = v2
        bp[i] = v1
    lp = np.array(lp)
    bp = np.array(bp)
    if mode == "lp":
        return lp
    if mode == "bp":
        return bp * k  # normalised to unity peak
    hp = x - k * bp - lp
    if mode == "hp":
        return hp
    return x - k * bp  # notch


def formant(x, formants, circular=False):
    """Parallel band-pass formant bank: formants = [(freq, bw, gain)]."""
    out = 0.0
    for f, bw, g in formants:
        out = out + g * filt(x, ("bp", f, max(f / bw, 0.5)), circular=circular)
    return out


def dc_block(x):
    return filt(x, ("hp1", 15.0))[..., : x.shape[-1]]


# ----------------------------------------------------------------------------
# effects
# ----------------------------------------------------------------------------
def pan(x, p=0.0):
    """mono -> stereo, constant power, p in [-1, 1]."""
    ang = (np.clip(p, -1, 1) + 1.0) * np.pi / 4.0
    return np.vstack([x * np.cos(ang), x * np.sin(ang)])


def pan_gains(p):
    ang = (np.clip(p, -1, 1) + 1.0) * np.pi / 4.0
    return np.array([np.cos(ang), np.sin(ang)])


def _frac_delay(x, d):
    """Variable fractional delay (d in samples, per-sample array) via lin. interp."""
    n = len(x)
    idx = np.arange(n) - d
    return np.interp(idx, np.arange(n), x, left=0.0, right=0.0)


def chorus(x, rate=0.8, depth_ms=3.0, base_ms=12.0, mix_amt=0.5, voices=2, spread=1.0, circular=False):
    """Stereo chorus.  x mono or stereo; returns stereo."""
    if x.ndim == 1:
        x = np.vstack([x, x])
    n = x.shape[-1]
    t = tvec(n)
    out = np.zeros_like(x)
    for c in range(2):
        wet = np.zeros(n)
        for v in range(voices):
            ph = (c * 0.25 * spread + v / voices) * TWO_PI
            r = rate * (1.0 + 0.13 * v)
            if circular:  # integer cycles per loop so modulation wraps cleanly
                L = n / SR
                r = max(1, round(r * L)) / L
            d = (base_ms + depth_ms * (0.5 + 0.5 * np.sin(TWO_PI * r * t + ph))) * SR / 1000.0
            if circular:
                xx = np.concatenate([x[c], x[c]])
                idx = np.arange(n) + n - d
                wet += np.interp(idx, np.arange(2 * n), xx)
            else:
                wet += _frac_delay(x[c], d)
        out[c] = (1 - mix_amt) * x[c] + mix_amt * wet / voices
    return out


def _block_feedback(x, D, g):
    """y[n] = x[n] + g*y[n-D] processed in blocks (vectorised)."""
    n = len(x)
    k = -(-n // D)
    X = np.pad(x, (0, k * D - n)).reshape(k, D)
    Y = np.empty_like(X)
    prev = np.zeros(D)
    for i in range(k):
        prev = X[i] + g * prev
        Y[i] = prev
    return Y.reshape(-1)[:n]


def comb(x, delay_s, g):
    return _block_feedback(x, max(1, ns(delay_s)), g)


def allpass(x, D, g):
    """Schroeder allpass: y[n] = -g x[n] + x[n-D] + g y[n-D]."""
    n = len(x)
    k = -(-n // D)
    X = np.pad(x, (0, k * D - n)).reshape(k, D)
    Y = np.empty_like(X)
    py = np.zeros(D)
    px = np.zeros(D)
    for i in range(k):
        py = -g * X[i] + px + g * py
        px = X[i]
        Y[i] = py
    return Y.reshape(-1)[:n]


def schroeder_reverb(x, room=0.8, damp=4500.0, wet=0.25, predelay=0.01, tail=1.5, width=1.0):
    """Light Schroeder/Freeverb-style reverb. x mono or stereo -> stereo (len + tail)."""
    if x.ndim == 1:
        x = np.vstack([x, x])
    n = x.shape[-1] + ns(tail)
    x = pad_to(x, n)
    combs = [1557, 1617, 1491, 1422, 1277, 1356]
    aps = [225, 556, 441]
    fb = 0.70 + 0.27 * np.clip(room, 0, 1)
    out = np.zeros_like(x)
    for c in range(2):
        src = lowpass(x[c], damp)[:n]
        src = np.concatenate([np.zeros(ns(predelay)), src])[:n]
        acc = np.zeros(n)
        for D in combs:
            acc += _block_feedback(src, D + 23 * c, fb)
        acc /= len(combs)
        for D in aps:
            acc = allpass(acc, D + 11 * c, 0.5)
        out[c] = lowpass(acc, damp * 1.3)[:n]
    if width < 1.0:
        m = out.mean(axis=0)
        out = m + width * (out - m)
    return x + wet * out


def make_ir(duration=2.2, decay=1.6, damp_hz=5000.0, predelay=0.012, seed=7, early=True):
    """Synthetic stereo reverb impulse response (frequency dependent decay)."""
    rng = np.random.default_rng(seed)
    n = ns(duration)
    t = tvec(n)
    bands = [(0, 400, 1.15), (400, 2000, 1.0), (2000, 6000, 0.7), (6000, 20000, 0.45)]
    ir = np.zeros((2, n))
    for c in range(2):
        w = rng.standard_normal(n)
        W = np.fft.rfft(w)
        f = np.fft.rfftfreq(n, 1 / SR)
        acc = np.zeros(n)
        for lo, hi, k in bands:
            m = (f >= lo) & (f < hi)
            band = np.fft.irfft(W * m, n)
            acc += band * np.exp(-6.9 * t / (decay * k))
        acc = lowpass(acc, damp_hz)[:n]
        ir[c] = acc
    # soft onset to avoid a click
    ir *= np.clip(t / 0.008, 0, 1)
    if early:
        for i in range(8):
            tt = predelay + 0.004 + rng.random() * 0.05
            ir[i % 2, min(n - 1, ns(tt))] += (0.5 - 0.04 * i) * rng.choice([-1, 1])
    ir = np.concatenate([np.zeros((2, ns(predelay))), ir], axis=1)
    ir /= np.sqrt(np.sum(ir ** 2) / 2.0)
    return ir * 0.35


def conv_reverb(x, ir, circular=False):
    """x stereo (2, n) -> wet only, stereo. Non-circular output has len n + len(ir)."""
    if x.ndim == 1:
        x = np.vstack([x, x])
    n = x.shape[-1]
    if circular:
        m = n
        out = np.zeros((2, n))
        irr = ir[:, :n] if ir.shape[1] > n else ir
        for c in range(2):
            X = np.fft.rfft(x[c], m)
            # L->L and R->R  (ir channels already decorrelated)
            out[c] = np.fft.irfft(X * np.fft.rfft(irr[c], m), m)
        return out
    m = _nfft(n + ir.shape[1])
    out = np.zeros((2, n + ir.shape[1]))
    for c in range(2):
        y = np.fft.irfft(np.fft.rfft(x[c], m) * np.fft.rfft(ir[c], m), m)
        out[c] = y[: n + ir.shape[1]]
    return out


def echo(x, time_s, feedback=0.35, repeats=6, damp_hz=3500.0, pingpong=True, mix_amt=0.3):
    """Feedback delay built from successive filtered taps.  x mono/stereo -> stereo."""
    if x.ndim == 1:
        x = np.vstack([x, x])
    D = ns(time_s)
    n = x.shape[-1] + D * repeats
    x = pad_to(x, n)
    wet = np.zeros_like(x)
    tap = x.mean(axis=0) if pingpong else x.copy()
    g = 1.0
    for r in range(1, repeats + 1):
        tap = np.concatenate([np.zeros(tap.shape[:-1] + (D,)), tap[..., :-D]], axis=-1)
        tap = lowpass(tap, damp_hz)[..., :n]
        g *= feedback
        if pingpong:
            wet[(r + 1) % 2] += g * tap
        else:
            wet += g * tap
    return x + mix_amt * wet / max(feedback, 1e-3)


def soft_clip(x, knee=0.8, ceiling=0.93):
    """Memoryless soft saturation above `knee`, never exceeds `ceiling`."""
    ax = np.abs(x)
    over = ax > knee
    y = x.copy()
    rng_ = ceiling - knee
    y[over] = np.sign(x[over]) * (knee + rng_ * np.tanh((ax[over] - knee) / rng_))
    return y


def bitcrush(x, bits=6, downsample=4):
    q = 2 ** (bits - 1)
    y = np.round(x * q) / q
    if downsample > 1:
        y = np.repeat(y[::downsample], downsample)[: len(x)]
    return y


def ringmod(x, f):
    return x * osc_sine(f, len(x))


def normalize(x, peak_db=-3.0):
    p = np.max(np.abs(x))
    if p < 1e-9:
        return x
    return x * (db(peak_db) / p)


def rms(x):
    return float(np.sqrt(np.mean(np.square(x)) + 1e-20))


# ----------------------------------------------------------------------------
# file output
# ----------------------------------------------------------------------------
def write_wav16(path, x, seed=0):
    """Write mono/stereo float [-1,1] as 16-bit PCM WAV with TPDF dither."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if x.ndim == 1:
        x = x[None, :]
    rng = np.random.default_rng(seed)
    d = (rng.random(x.shape) - rng.random(x.shape)) / 32768.0
    y = np.clip(np.round((x + d) * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(x.shape[0])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(y.T.reshape(-1).tobytes())


def write_ogg(path, x, quality=5):
    """Stereo float -> OGG Vorbis via ffmpeg/libvorbis."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if x.ndim == 1:
        x = np.vstack([x, x])
    data = np.ascontiguousarray(x.T.astype("<f4")).tobytes()
    cmd = [
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
        "-f", "f32le", "-ar", str(SR), "-ac", str(x.shape[0]), "-i", "pipe:0",
        "-c:a", "libvorbis", "-q:a", str(quality),
        "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact",
        path,
    ]
    subprocess.run(cmd, input=data, check=True)


def read_audio(path):
    """Decode any file to float32 (channels, n) using ffmpeg (wav read natively)."""
    if path.endswith(".wav"):
        with wave.open(path, "rb") as w:
            ch, sw, sr, n = w.getnchannels(), w.getsampwidth(), w.getframerate(), w.getnframes()
            raw = w.readframes(n)
        assert sw == 2
        y = np.frombuffer(raw, dtype="<i2").astype(np.float32) / 32768.0
        return y.reshape(-1, ch).T, sr
    out = subprocess.run(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "pipe:1"],
        check=True, capture_output=True,
    ).stdout
    y = np.frombuffer(out, dtype="<f4")
    return y.reshape(-1, 2).T, SR
