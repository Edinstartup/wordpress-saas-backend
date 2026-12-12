"""Seamless ambience loops.

Seamlessness strategy: every layer is constructed *circularly* over the loop length —
noise beds are synthesised directly in the frequency domain (inherently periodic),
modulators use an integer number of cycles per loop, one-shot events are placed with
wrap-around, and filtering / reverb are circular FFT convolutions.
"""
from __future__ import annotations

import numpy as np

from .synth import (SR, conv_reverb, db, filt, make_ir, mix, ns, osc_pulse, osc_saw, osc_sine, osc_triangle,
                    place, rms, tvec)
from . import voice as V
from . import instruments as I


def shaped_noise(n, rng, lo=20.0, hi=20000.0, tilt=-3.0, stereo=True):
    """Periodic noise with band limits and spectral tilt (dB/oct, relative to 1 kHz)."""
    chans = []
    f = np.fft.rfftfreq(n, 1 / SR)
    ff = np.maximum(f, 1.0)
    mag = (ff / 1000.0) ** (tilt / 6.02)
    mag *= 1 / (1 + (lo / ff) ** 4) / (1 + (ff / hi) ** 4)
    mag[0] = 0
    for _ in range(2 if stereo else 1):
        ph = np.exp(2j * np.pi * rng.random(len(f)))
        y = np.fft.irfft(mag * ph, n)
        chans.append(y / (np.std(y) + 1e-12))
    return np.vstack(chans) if stereo else chans[0]


def lfo(n, cycles, phase=0.0):
    return np.sin(2 * np.pi * cycles * np.arange(n) / n + phase)


def smooth_env(n, rng, harmonics=6, depth=1.0):
    """Periodic smooth random envelope in [0,1]."""
    t = np.arange(n) / n
    e = np.zeros(n)
    for k in range(1, harmonics + 1):
        e += rng.normal(0, 1.0 / k) * np.sin(2 * np.pi * k * t + rng.random() * 6.28)
    e = (e - e.min()) / (e.max() - e.min() + 1e-12)
    return 1 - depth + depth * e


def put(buf, x, t_s, gain=1.0, p=0.0):
    """Place mono event x into stereo loop buffer with wrap-around and pan."""
    ang = (np.clip(p, -1, 1) + 1) * np.pi / 4
    start = ns(t_s) % buf.shape[1]
    place(buf, np.vstack([x * np.cos(ang), x * np.sin(ang)]), start, gain, circular=True)


def circ_filter(x, *specs):
    return filt(x, *specs, circular=True)


def circ_reverb(x, decay=2.0, damp=5000, wet=0.4, seed=3):
    ir = make_ir(duration=min(decay * 1.5, x.shape[1] / SR * 0.5), decay=decay, damp_hz=damp, seed=seed)
    return x + wet * conv_reverb(x, ir, circular=True)


# ---------------------------------------------------------------------------
# event synths
# ---------------------------------------------------------------------------
def bird_call(rng, kind=None):
    kind = kind if kind is not None else int(rng.integers(0, 4))
    parts = []
    if kind == 0:  # quick trill
        f = rng.uniform(3200, 4800)
        for k in range(int(rng.integers(4, 9))):
            n = ns(0.035)
            t = tvec(n)
            fr = f * (1 + 0.25 * np.sin(np.pi * t / 0.035))
            parts.append(osc_sine(fr, n) * np.sin(np.pi * t / 0.035) ** 2)
            parts.append(np.zeros(ns(0.012)))
    elif kind == 1:  # two-note whistle (down)
        f = rng.uniform(2400, 3600)
        for fr0, fr1, d in ((f * 1.25, f * 1.2, 0.14), (f, f * 0.92, 0.18)):
            n = ns(d)
            t = tvec(n)
            parts.append(osc_sine(np.linspace(fr0, fr1, n), n) * np.sin(np.pi * t / d) ** 1.5)
            parts.append(np.zeros(ns(0.06)))
    elif kind == 2:  # upward chirps
        for k in range(int(rng.integers(2, 4))):
            n = ns(0.07)
            t = tvec(n)
            f0 = rng.uniform(2000, 3000)
            parts.append(osc_sine(np.geomspace(f0, f0 * 1.8, n), n) * np.sin(np.pi * t / 0.07) ** 2)
            parts.append(np.zeros(ns(0.05)))
    else:  # warble
        n = ns(0.4)
        t = tvec(n)
        f0 = rng.uniform(2600, 3800)
        fr = f0 * (1 + 0.08 * np.sin(2 * np.pi * 22 * t)) * (1 + 0.15 * t)
        parts.append(osc_sine(fr, n) * np.sin(np.pi * t / 0.4) ** 2)
    x = np.concatenate(parts)
    return x * 0.5


def bubble(rng, f0=None, dur=None):
    f0 = f0 or rng.uniform(350, 1400)
    dur = dur or rng.uniform(0.03, 0.09)
    n = ns(dur * 3)
    t = tvec(n)
    fr = f0 * (1 + 2.5 * t / dur * 0.3)
    return osc_sine(fr, n) * np.exp(-t / dur) * np.clip(t / 0.002, 0, 1) * 0.5


def creak(rng, dur=None):
    dur = dur or rng.uniform(0.4, 0.9)
    n = ns(dur)
    t = tvec(n)
    rate = np.interp(t, [0, dur * 0.5, dur], [rng.uniform(25, 45), rng.uniform(60, 110), rng.uniform(30, 50)])
    ph = np.cumsum(rate / SR)
    imp = (np.diff(np.floor(ph), prepend=0) > 0).astype(float)
    x = 0.0
    for fc, q, g in ((rng.uniform(350, 500), 8, 1.0), (rng.uniform(850, 1100), 10, 0.6), (1800, 6, 0.3)):
        x = x + g * filt(imp, ("bp", fc, q))[:n]
    env = np.sin(np.pi * t / dur) ** 0.7
    return x * env * 2.0


def chime(rng, midi):
    return I.bell(440 * 2 ** ((midi - 69) / 12), 1.0, 0.6, rng) * 0.7


def clank(rng):
    return mix(I.anvil(0.8, rng, pitch=rng.uniform(0.5, 1.3)), I.tom(0.4, rng, pitch=rng.uniform(80, 140)) * 0.5)


def steam_burst(rng, dur=None):
    dur = dur or rng.uniform(0.6, 1.4)
    n = ns(dur)
    t = tvec(n)
    env = np.clip(t / 0.05, 0, 1) * np.exp(-t / (dur * 0.45))
    x = filt(rng.standard_normal(n), ("hp", 2500), ("peak", 5500, 1, 5))[:n]
    return x * env * 0.4


def whoosh(rng, dur=None):
    dur = dur or rng.uniform(1.2, 2.5)
    n = ns(dur)
    t = tvec(n)
    env = np.sin(np.pi * t / dur) ** 2
    x = rng.standard_normal(n)
    lo = filt(x, ("bp", 400, 1.0))[:n]
    hi = filt(x, ("bp", 1600, 1.2))[:n]
    k = env  # brighter in the middle (approaching then leaving)
    return (lo * (1 - k) + hi * k) * env * 0.8


# ---------------------------------------------------------------------------
# the ambiences
# ---------------------------------------------------------------------------
def amb_town(rng, dur=32.0):
    n = ns(dur)
    out = np.zeros((2, n))
    bed = shaped_noise(n, rng, 200, 2500, -4.5)
    bed *= np.vstack([smooth_env(n, rng, 8, 0.4), smooth_env(n, rng, 8, 0.4)])
    out += bed * 0.05
    # murmuring crowd: babble streams, wrapped circularly
    for k in range(12):
        base = float(rng.choice([140, 170, 200, 230, 260, 300]))
        st = V.babble_stream(dur, base, float(rng.uniform(0.92, 1.18)), rng)
        put(out, st, float(rng.uniform(0, dur)), 0.12 * float(rng.uniform(0.5, 1.0)), float(rng.uniform(-0.9, 0.9)))
    out = circ_filter(out, ("lp", 2200, 0.7), ("hp", 120))
    for k in range(10):
        b = circ_filter(np.vstack([bird_call(rng)] * 1)[0], ("lp", 6000))
        put(out, b, float(rng.uniform(0, dur)), 0.05, float(rng.uniform(-1, 1)))
    # distant church/clock bell: two soft strikes
    for t0, m in ((3.0, 67), (17.5, 72)):
        put(out, chime(rng, m), t0, 0.04, -0.6)
    return circ_reverb(out, 1.6, 4000, 0.35)


def amb_workshop(rng, dur=30.0):
    n = ns(dur)
    out = np.zeros((2, n))
    # leafy air / distant breeze
    out += shaped_noise(n, rng, 150, 6000, -6) * np.vstack([smooth_env(n, rng, 5, 0.5)] * 2) * 0.03
    # water trickle: dense tiny bubbles + gurgle band
    trickle = np.zeros((2, n))
    for k in range(int(dur * 28)):
        put(trickle, bubble(rng, rng.uniform(700, 2200), rng.uniform(0.01, 0.03)), float(rng.uniform(0, dur)),
            float(rng.uniform(0.2, 1.0)), 0.55 + float(rng.uniform(-0.2, 0.2)))
    gurgle = shaped_noise(n, rng, 600, 3000, -2) * (0.5 + 0.5 * np.vstack([smooth_env(n, rng, 40), smooth_env(n, rng, 40)]))
    out += trickle * 0.12 + circ_filter(gurgle, ("bp", 1400, 1.0)) * 0.02 * np.array([[0.6], [1.0]])
    for k in range(14):
        put(out, bird_call(rng), float(rng.uniform(0, dur)), 0.07 * float(rng.uniform(0.5, 1.0)),
            float(rng.uniform(-1, 1)))
    for k in range(5):
        put(out, creak(rng), float(rng.uniform(0, dur)), 0.05, float(rng.uniform(-0.7, 0.2)))
    return circ_reverb(out, 1.4, 5000, 0.3)


def amb_candy(rng, dur=28.0):
    n = ns(dur)
    out = np.zeros((2, n))
    base = shaped_noise(n, rng, 80, 9000, -4)
    wind = np.zeros((2, n))
    # moving resonance: a chain of bands with sequential (periodic) envelopes
    centres = [300, 450, 650, 900, 1250, 1700]
    for i, fc in enumerate(centres):
        band = circ_filter(base, ("bp", fc, 3.0))
        e = 0.5 + 0.5 * lfo(n, 2, i * 2 * np.pi / len(centres))
        e2 = 0.5 + 0.5 * lfo(n, 3, i * 1.3)
        wind += band * (e * e2) ** 2
    wind = wind * np.vstack([smooth_env(n, rng, 4, 0.6), smooth_env(n, rng, 4, 0.6)])
    out += wind * 0.12 + circ_filter(base, ("lp", 500)) * 0.03
    scale = [72, 74, 76, 79, 81, 84, 86, 88, 91]  # C major pentatonic, high
    for k in range(22):
        put(out, chime(rng, int(rng.choice(scale))), float(rng.uniform(0, dur)), 0.05 * float(rng.uniform(0.4, 1.0)),
            float(rng.uniform(-0.9, 0.9)))
    return circ_reverb(out, 3.0, 6000, 0.5)


def amb_city(rng, dur=30.0):
    n = ns(dur)
    out = np.zeros((2, n))
    t = np.arange(n) / SR
    # low electrical hum with slow periodic beating (integer cycles per loop)
    beat = 6 / dur
    hum = (osc_sine(55.0, n) + 0.5 * osc_sine(110.0 + beat, n) + 0.25 * osc_sine(165.0, n) +
           0.12 * osc_sine(220.0 + 2 * beat, n))
    out += np.vstack([hum, np.roll(hum, 300)]) * 0.05
    # transformer buzz: gated pulse train
    buzz = circ_filter(osc_pulse(110.0, n, 0.1), ("bp", 2400, 1.5), ("hp", 900))
    gate = np.clip(smooth_env(n, rng, 12) * 2 - 1.0, 0, 1) ** 2
    out += np.vstack([buzz * gate * 0.5, buzz * gate]) * 0.035
    out += shaped_noise(n, rng, 40, 1200, -8) * 0.025
    for k in range(7):
        w = whoosh(rng)
        t0 = float(rng.uniform(0, dur))
        side = float(rng.choice([-1, 1]))
        # pan sweep across the field
        m = len(w)
        pp = np.linspace(-side, side, m)
        ang = (pp + 1) * np.pi / 4
        st = np.vstack([w * np.cos(ang), w * np.sin(ang)])
        place(out, st, ns(t0) % n, 0.06, circular=True)
    for k in range(8):  # neon flicker crackles
        m = ns(0.12)
        cr = rng.standard_normal(m) * (rng.random(m) > 0.92) * np.exp(-tvec(m) / 0.05)
        put(out, circ_filter(cr, ("hp", 2000)), float(rng.uniform(0, dur)), 0.03, float(rng.uniform(-1, 1)))
    return circ_reverb(out, 2.4, 5000, 0.35)


def amb_underwater(rng, dur=32.0):
    n = ns(dur)
    out = np.zeros((2, n))
    bed = circ_filter(shaped_noise(n, rng, 20, 600, -9), ("lp", 380))
    out += bed * np.vstack([0.6 + 0.4 * lfo(n, 3), 0.6 + 0.4 * lfo(n, 3, 1.0)]) * 0.12
    drone = (osc_sine(49.0, n) + 0.6 * osc_sine(49.0 + 4 / dur, n) + 0.4 * osc_sine(73.5, n) +
             0.25 * osc_triangle(98.0 + 2 / dur, n))
    out += np.vstack([drone * (0.7 + 0.3 * lfo(n, 2)), drone * (0.7 + 0.3 * lfo(n, 2, 2.0))]) * 0.05
    # whale-ish distant swell (soft)
    for t0, f0 in ((5.0, 180), (21.0, 150)):
        m = ns(3.0)
        tt = tvec(m)
        s = osc_sine(f0 * (1 + 0.15 * np.sin(np.pi * tt / 3.0)), m) * np.sin(np.pi * tt / 3.0) ** 2
        put(out, s, t0, 0.025, -0.4)
    # bubble clusters
    for k in range(18):
        t0 = float(rng.uniform(0, dur))
        p = float(rng.uniform(-0.8, 0.8))
        for j in range(int(rng.integers(3, 12))):
            put(out, bubble(rng), t0 + j * float(rng.uniform(0.03, 0.15)), 0.08 * float(rng.uniform(0.3, 1.0)), p)
    out = circ_filter(out, ("lp", 2200, 0.6))
    return circ_reverb(out, 3.0, 2500, 0.45)


def amb_factory(rng, dur=24.0):
    n = ns(dur)
    out = np.zeros((2, n))
    hum = circ_filter(osc_saw(50.0, n) + 0.5 * osc_saw(100.5 - 0.5 + 1 / dur, n), ("lp", 320), ("hp", 35))
    out += np.vstack([hum, np.roll(hum, 500)]) * 0.07
    out += shaped_noise(n, rng, 60, 3000, -5) * 0.02
    # machine cycle every 1.5 s (16 cycles per loop): thump + small metallic tick
    cyc = 1.5
    for k in range(int(dur / cyc)):
        put(out, I.kick(0.5, rng, tune=0.7, decay=0.25, click=0.1), k * cyc, 0.25, 0.0)
        put(out, I.tick(0.6, rng, pitch=0.8), k * cyc + 0.75, 0.25, 0.3)
        put(out, I.tick(0.5, rng, pitch=1.1), k * cyc + 0.375, 0.15, -0.3)
    for t0 in (2.3, 8.6, 14.1, 20.4):
        put(out, steam_burst(rng), t0 + float(rng.uniform(-0.3, 0.3)), 0.12, float(rng.uniform(-0.8, 0.8)))
    for k in range(7):
        put(out, clank(rng), float(rng.uniform(0, dur)), 0.08, float(rng.uniform(-0.9, 0.9)))
    return circ_reverb(out, 2.0, 4500, 0.4)


def amb_heart(rng, dur=36.0):
    n = ns(dur)
    out = np.zeros((2, n))
    # four lydian/ethereal chords, 9 s each, crossfading circularly
    chords = [[53, 60, 64, 67, 71], [50, 57, 60, 64, 69], [46, 53, 57, 62, 65], [48, 55, 62, 64, 67]]
    seg = dur / len(chords)
    for ci, ch in enumerate(chords):
        m = ns(seg + 4.0)
        tt = tvec(m)
        env = np.clip(tt / 3.0, 0, 1) * np.clip((seg + 4.0 - tt) / 3.0, 0, 1)
        env = np.sin(env * np.pi / 2) ** 2
        for j, note in enumerate(ch):
            f = 440 * 2 ** ((note - 69) / 12)
            vibr = 1 + 0.002 * np.sin(2 * np.pi * (0.2 + 0.05 * j) * tt)
            tone = osc_triangle(f * vibr * 1.002, m) + osc_sine(f * vibr * 0.998, m) + 0.2 * osc_sine(f * 2, m)
            put(out, tone * env * 0.05, ci * seg - 2.0, 1.0, (j - 2) * 0.3)
    # shimmering sparkles
    sparkle_notes = [77, 79, 81, 84, 86, 88, 91, 93]
    for k in range(26):
        x = I.celesta(440 * 2 ** ((int(rng.choice(sparkle_notes)) - 69) / 12), 0.5, 0.5, rng)
        put(out, x, float(rng.uniform(0, dur)), 0.05 * float(rng.uniform(0.3, 1.0)), float(rng.uniform(-1, 1)))
    air = shaped_noise(n, rng, 2000, 12000, -3) * np.vstack([smooth_env(n, rng, 3, 0.7)] * 2) * 0.006
    out += air
    return circ_reverb(out, 5.0, 6000, 0.7, seed=9)


AMBIENCES = {
    "amb_town": amb_town, "amb_workshop": amb_workshop, "amb_candy": amb_candy, "amb_city": amb_city,
    "amb_underwater": amb_underwater, "amb_factory": amb_factory, "amb_heart": amb_heart,
}


def render_ambience(name, seed):
    rng = np.random.default_rng(seed)
    x = AMBIENCES[name](rng)
    x = x - x.mean(axis=1, keepdims=True)
    # quiet bed: target RMS -27 dBFS, peaks capped at -8 dBFS
    g = db(-27.0) / max(rms(x), 1e-9)
    pk = np.max(np.abs(x)) * g
    if pk > db(-8.0):
        g *= db(-8.0) / pk
    return x * g
