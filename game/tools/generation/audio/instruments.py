"""Synthesised instruments (tonal note renderers + drum kit pieces).

Tonal instruments: fn(freq_hz, dur_s, vel, rng) -> mono float array (includes release tail).
Drum pieces:       fn(vel, rng, **params)     -> mono float array.
All outputs are roughly level-matched (peak ~0.5 * vel for a mid-register note) so the
mixer gains in the compositions stay meaningful.
"""
from __future__ import annotations

import numpy as np

from .synth import (SR, adsr, as_array, bandpass, filt, glide, highpass, lowpass, ns, noise, osc_additive,
                    osc_pulse, osc_saw, osc_sine, osc_square, osc_triangle, perc, svf, tvec, vibrato)


def _norm(x, level):
    p = np.max(np.abs(x)) if len(x) else 0
    return x * (level / p) if p > 1e-9 else x


def _brightness(dry, f_low, f_high, env, q=0.707):
    """Pseudo filter-envelope: crossfade two statically filtered copies."""
    a = lowpass(dry, f_low, q)[: len(dry)]
    b = lowpass(dry, f_high, q)[: len(dry)]
    env = as_array(env, len(dry))
    return a + (b - a) * env


# ----------------------------------------------------------------------------
# leads
# ----------------------------------------------------------------------------
def pulse_lead(f, dur, vel, rng):
    """Heroic chip-style pulse lead with PWM and delayed vibrato."""
    env = adsr(dur, 0.008, 0.2, 0.72, 0.12)
    n = len(env)
    fr = vibrato(f, n, 5.6, 0.0045, 0.22, 0.25)
    pw = 0.30 + 0.08 * np.sin(2 * np.pi * 0.9 * tvec(n))
    x = 0.75 * osc_pulse(fr, n, pw) + 0.25 * osc_saw(fr * 0.5, n)
    x = filt(x, ("lp", min(f * 9, 9500), 0.8), ("peak", 2200, 1.0, 2.0))[:n]
    return x * env * 0.45 * vel


def saw_lead(f, dur, vel, rng):
    """Synthwave lead: two detuned saws, soft low-pass, vibrato."""
    env = adsr(dur, 0.01, 0.3, 0.8, 0.2)
    n = len(env)
    fr = vibrato(f, n, 5.2, 0.005, 0.3, 0.3)
    x = osc_saw(fr * 1.003, n) + osc_saw(fr * 0.997, n, 0.37) + 0.4 * osc_square(fr * 0.5, n)
    bright = np.exp(-tvec(n) / 0.25) * 0.6 + 0.4
    x = _brightness(x, min(f * 3, 3000), min(f * 10, 9000), bright)
    return x * env * 0.22 * vel


def brass(f, dur, vel, rng):
    """Brass section: detuned saws, pitch scoop, brightness swell."""
    env = adsr(dur, 0.035, 0.25, 0.82, 0.14)
    n = len(env)
    t = tvec(n)
    scoop = 1.0 - 0.018 * np.exp(-t / 0.035)
    fr = vibrato(f * scoop, n, 5.0, 0.003, 0.35, 0.3)
    x = osc_saw(fr, n) + 0.8 * osc_saw(fr * 1.004, n, 0.3) + 0.8 * osc_saw(fr * 0.9965, n, 0.6)
    bright = np.clip(t / 0.07, 0, 1) * (0.55 + 0.45 * vel) * (0.75 + 0.25 * np.exp(-t / 0.4))
    x = _brightness(x, min(f * 1.8, 1500), min(f * 7.0, 7000), bright)
    x = filt(x, ("peak", 1100, 0.9, 3.0))[:n]
    return x * env * 0.2 * vel


def accordion(f, dur, vel, rng):
    """Musette accordion: three reeds detuned (wet tuning) with bellows swell."""
    env = adsr(dur, 0.025, 0.1, 0.88, 0.07)
    n = len(env)
    t = tvec(n)
    x = 0.0
    for det, ph in ((1.0, 0.0), (1.0035, 0.21), (0.9967, 0.63)):
        x = x + osc_pulse(f * det, n, 0.42, ph) + 0.5 * osc_saw(f * det, n, ph)
    x = x + 0.35 * osc_pulse(f * 0.5, n, 0.35)  # bassoon reed
    x = filt(x, ("lp", 4800, 0.7), ("peak", 1250, 1.2, 4.0), ("hp", 160, 0.7))[:n]
    trem = 1.0 + 0.04 * np.sin(2 * np.pi * 5.2 * t)
    return x * env * trem * 0.12 * vel


def organ(f, dur, vel, rng):
    """Drawbar organ with key click and gentle rotary tremolo."""
    env = adsr(dur, 0.004, 0.05, 0.95, 0.06)
    n = len(env)
    t = tvec(n)
    fr = f * (1 + 0.0015 * np.sin(2 * np.pi * 6.3 * t))
    x = osc_additive(fr, n, [(0.5, 0.5), (1, 1.0), (2, 0.7), (3, 0.45), (4, 0.35), (6, 0.2), (8, 0.15)])
    click = highpass(noise(ns(0.006), rng), 2000)[: ns(0.006)] * 0.3
    x[: len(click)] += click
    trem = 1.0 + 0.08 * np.sin(2 * np.pi * 6.3 * t)
    return x * env * trem * 0.16 * vel


def calliope(f, dur, vel, rng):
    """Steam calliope pipe: breathy, wide wobbly vibrato."""
    env = adsr(dur, 0.03, 0.1, 0.85, 0.1)
    n = len(env)
    fr = vibrato(f, n, 6.6, 0.011, 0.05, 0.12)
    x = osc_additive(fr, n, [(1, 1.0), (2, 0.42), (3, 0.2), (4, 0.06)])
    br = bandpass(noise(n, rng), min(f * 2, 8000), 2.0)[:n]
    chiff = np.exp(-tvec(n) / 0.03)
    x = x + br * (0.08 + 0.5 * chiff)
    return x * env * 0.28 * vel


def flute(f, dur, vel, rng):
    env = adsr(dur, 0.06, 0.2, 0.85, 0.15)
    n = len(env)
    fr = vibrato(f, n, 5.0, 0.004, 0.3, 0.4)
    x = osc_additive(fr, n, [(1, 1.0), (2, 0.18), (3, 0.07)])
    br = bandpass(noise(n, rng), f * 1.2, 1.5)[:n] * 0.12
    return (x + br) * env * 0.33 * vel


def clarinet(f, dur, vel, rng):
    env = adsr(dur, 0.02, 0.15, 0.85, 0.08)
    n = len(env)
    fr = vibrato(f, n, 5.2, 0.003, 0.25, 0.3)
    x = osc_square(fr, n) + 0.15 * osc_saw(fr, n)
    x = filt(x, ("lp", min(f * 5, 5000), 0.9), ("peak", 1500, 1.5, 3))[:n]
    return x * env * 0.24 * vel


def bassoon(f, dur, vel, rng):
    """Reedy, nasal, slightly comic low woodwind."""
    env = adsr(dur, 0.015, 0.1, 0.8, 0.06)
    n = len(env)
    x = osc_pulse(f, n, 0.18) + 0.3 * osc_saw(f, n)
    x = filt(x, ("lp", min(f * 4.5, 3500), 1.1), ("peak", 520, 2.0, 6.0), ("hp", 80))[:n]
    return x * env * 0.2 * vel


def chip(f, dur, vel, rng):
    env = adsr(dur, 0.002, 0.08, 0.5, 0.04)
    n = len(env)
    x = osc_pulse(f, n, 0.25)
    x = lowpass(x, 8000)[:n]
    return x * env * 0.2 * vel


# ----------------------------------------------------------------------------
# mallets / plucks / keys (percussive tonal)
# ----------------------------------------------------------------------------
def _modal(f, n, partials, rng, click=0.0, click_f=3000.0):
    t = tvec(n)
    x = np.zeros(n)
    for ratio, amp, tau in partials:
        if f * ratio < SR * 0.45:
            x += amp * np.sin(2 * np.pi * f * ratio * t + rng.random() * 0.3) * np.exp(-t / tau)
    if click > 0:
        m = ns(0.012)
        c = bandpass(noise(m, rng), click_f, 1.2)[:m] * np.exp(-tvec(m) / 0.003)
        x[:m] += click * c
    return x


def _note_len(dur, ring):
    return ns(min(dur + ring, dur * 1.0 + ring))


def _damp(x, dur, release=0.08):
    """Damp a ringing note after its gate (fast fade at dur+release)."""
    n = len(x)
    g0 = ns(dur)
    if g0 >= n:
        return x
    r = max(1, ns(release))
    env = np.ones(n)
    seg = np.exp(-np.arange(n - g0) / (r / 4.0))
    env[g0:] = seg
    return x * env


def marimba(f, dur, vel, rng):
    tau = 0.55 * (330.0 / f) ** 0.5
    n = ns(min(tau * 5, 2.5))
    x = _modal(f, n, [(1.0, 1.0, tau), (3.93, 0.32 * vel, tau * 0.25), (9.2, 0.08 * vel, tau * 0.08)], rng, 0.25, 2500)
    x = x * np.clip(tvec(n) / 0.0015, 0, 1)
    return _norm(x, 0.5 * vel)


def kalimba(f, dur, vel, rng):
    tau = 0.9 * (440.0 / f) ** 0.4
    n = ns(min(tau * 4, 2.5))
    x = _modal(f, n, [(1.0, 1.0, tau), (5.4, 0.22, tau * 0.12), (12.8, 0.08, 0.02)], rng, 0.2, 4000)
    x = x * np.clip(tvec(n) / 0.001, 0, 1)
    return _norm(x, 0.45 * vel)


def glock(f, dur, vel, rng):
    n = ns(1.6)
    x = _modal(f, n, [(1.0, 1.0, 0.7), (2.76, 0.45, 0.25), (5.4, 0.22, 0.1), (8.93, 0.1, 0.05)], rng, 0.15, 6000)
    return _norm(x * np.clip(tvec(n) / 0.0008, 0, 1), 0.42 * vel)


def celesta(f, dur, vel, rng):
    n = ns(1.4)
    x = _modal(f, n, [(1.0, 1.0, 0.6), (4.0, 0.2, 0.12), (10.0, 0.05, 0.03)], rng, 0.08, 5000)
    return _norm(x * np.clip(tvec(n) / 0.002, 0, 1), 0.42 * vel)


def music_box(f, dur, vel, rng):
    n = ns(1.5)
    det = 1.0 + (rng.random() - 0.5) * 0.002
    x = _modal(f * det, n, [(1.0, 1.0, 0.9), (3.01, 0.18, 0.2), (6.2, 0.1, 0.06), (1.003, 0.3, 0.8)], rng, 0.25, 7000)
    return _norm(x * np.clip(tvec(n) / 0.0006, 0, 1), 0.42 * vel)


def bell(f, dur, vel, rng):
    n = ns(2.8)
    x = _modal(f, n, [(0.5, 0.3, 1.6), (1.0, 1.0, 1.4), (1.19, 0.4, 0.9), (1.56, 0.25, 0.6),
                      (2.0, 0.35, 0.5), (2.74, 0.2, 0.3), (3.76, 0.1, 0.15)], rng, 0.1, 5000)
    return _norm(x * np.clip(tvec(n) / 0.001, 0, 1), 0.4 * vel)


def pluck(f, dur, vel, rng):
    """Bright plucked string (saw through a decaying low-pass)."""
    ring = 0.6 * (220 / f) ** 0.3
    n = ns(dur + ring)
    t = tvec(n)
    x = osc_saw(f, n) + 0.5 * osc_pulse(f * 1.002, n, 0.3)
    bright = np.exp(-t / 0.07)
    x = _brightness(x, min(f * 2.0, 2500), min(f * 12, 11000), bright)
    x = x * np.exp(-t / ring) * np.clip(t / 0.002, 0, 1)
    return _damp(x, dur + 0.05, 0.06) * 0.3 * vel


def piano(f, dur, vel, rng):
    """Soft additive piano: inharmonic partials with per-partial decay + damper."""
    base = 2.6 * (110.0 / f) ** 0.45
    base = float(np.clip(base, 0.5, 4.0))
    n = ns(min(dur + 0.25, base * 2.5) + 0.05)
    t = tvec(n)
    B = 0.0003
    x = np.zeros(n)
    nh = int(min(14, (SR * 0.45) // f))
    bright = 0.6 + 0.4 * vel
    for k in range(1, nh + 1):
        fk = f * k * np.sqrt(1 + B * k * k)
        amp = (1.0 / k ** 1.15) * (bright ** (k - 1))
        tau = base / (1 + 0.35 * (k - 1))
        x += amp * np.sin(2 * np.pi * fk * t + rng.random()) * (np.exp(-t / tau) * 0.8 + 0.2 * np.exp(-t / (tau * 0.15)))
    ham = bandpass(noise(ns(0.01), rng), 2500, 1.0)[: ns(0.01)] * 0.15
    x[: len(ham)] += ham
    x *= np.clip(t / 0.002, 0, 1)
    x = _damp(x, dur, 0.18)
    return _norm(x, 0.45 * vel)


def epiano(f, dur, vel, rng):
    n = ns(min(dur, 3.0) + 0.3)
    t = tvec(n)
    mod = osc_sine(f * 14.0, n) * np.exp(-t / 0.02) * 0.6 * vel
    x = np.sin(2 * np.pi * f * t + mod) * np.exp(-t / 1.4) + 0.25 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t / 0.4)
    x = _damp(x * np.clip(t / 0.002, 0, 1), dur, 0.2)
    return x * 0.4 * vel


def clav(f, dur, vel, rng):
    n = ns(min(dur, 0.5) + 0.05)
    t = tvec(n)
    x = osc_pulse(f, n, 0.22) + 0.4 * osc_saw(f * 2, n)
    x = filt(x, ("hp", 300), ("peak", 1800, 2, 5), ("lp", 7000))[:n]
    x = x * np.exp(-t / 0.18) * np.clip(t / 0.001, 0, 1)
    return _damp(x, dur, 0.03) * 0.25 * vel


# ----------------------------------------------------------------------------
# pads
# ----------------------------------------------------------------------------
def strings(f, dur, vel, rng):
    env = adsr(dur, 0.22, 0.4, 0.9, 0.45, curve=1.0)
    n = len(env)
    x = 0.0
    for d, ph in ((1.0, 0.0), (1.0045, 0.3), (0.996, 0.7), (1.008, 0.5), (0.992, 0.15)):
        fr = vibrato(f * d, n, 5.0 + d, 0.003, 0.2, 0.5, ph * 6)
        x = x + osc_saw(fr, n, ph)
    x = filt(x, ("lp", min(f * 4.5, 5500), 0.6), ("hp", 120))[:n]
    return x * env * 0.075 * vel


def synth_pad(f, dur, vel, rng):
    env = adsr(dur, 0.3, 0.5, 0.85, 0.7, curve=1.0)
    n = len(env)
    t = tvec(n)
    x = osc_saw(f * 1.006, n) + osc_saw(f * 0.994, n, 0.5) + 0.6 * osc_pulse(f * 0.5, n, 0.4)
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * 0.25 * t)
    x = _brightness(x, min(f * 2, 1200), min(f * 6, 4500), lfo * 0.7 + 0.3)
    return x * env * 0.1 * vel


def choir(f, dur, vel, rng):
    """'Aah' choir pad: saw source through vowel formants, ensemble detune."""
    env = adsr(dur, 0.25, 0.4, 0.9, 0.5, curve=1.0)
    n = len(env)
    x = 0.0
    for d, ph in ((1.0, 0.0), (1.005, 0.4), (0.995, 0.8)):
        fr = vibrato(f * d, n, 5.3 + d, 0.005, 0.15, 0.4, ph * 5)
        x = x + osc_saw(fr, n, ph)
    vow = [(750, 90, 1.0), (1150, 110, 0.55), (2600, 160, 0.25), (3300, 200, 0.12)]
    y = 0.0
    for fc, bw, g in vow:
        y = y + g * bandpass(x, fc, fc / bw)[:n]
    y = y + 0.15 * lowpass(x, 600)[:n]
    return y * env * 0.35 * vel


def warm_pad(f, dur, vel, rng):
    env = adsr(dur, 0.6, 0.5, 0.9, 1.2, curve=1.0)
    n = len(env)
    x = osc_triangle(f * 1.003, n) + osc_triangle(f * 0.997, n, 0.3) + 0.3 * osc_sine(f * 2.001, n)
    return x * env * 0.15 * vel


# ----------------------------------------------------------------------------
# basses
# ----------------------------------------------------------------------------
def pick_bass(f, dur, vel, rng):
    n = ns(dur + 0.08)
    t = tvec(n)
    x = osc_saw(f, n) + 0.6 * osc_square(f * 0.5, n) * 0.5
    bright = np.exp(-t / 0.08)
    x = _brightness(x, min(f * 3, 600), min(f * 12, 3500), bright)
    env = adsr(dur, 0.003, 0.3, 0.6, 0.06)[:n]
    return x * pad_env(env, n) * 0.35 * vel


def pad_env(env, n):
    if len(env) >= n:
        return env[:n]
    return np.concatenate([env, np.zeros(n - len(env))])


def upright(f, dur, vel, rng):
    """Pizzicato upright bass: rounded, woody thump."""
    n = ns(min(dur, 1.2) + 0.12)
    t = tvec(n)
    x = osc_additive(f, n, [(1, 1.0), (2, 0.5), (3, 0.22), (4, 0.1)])
    x = x * (np.exp(-t / 0.45) * 0.85 + 0.15 * np.exp(-t / 0.08))
    th = lowpass(noise(ns(0.02), rng), 400)[: ns(0.02)] * 0.4
    x[: len(th)] += th * np.exp(-tvec(len(th)) / 0.006)
    x *= np.clip(t / 0.003, 0, 1)
    return _damp(x, dur, 0.06) * 0.5 * vel


def sub_bass(f, dur, vel, rng):
    env = adsr(dur, 0.006, 0.2, 0.85, 0.08)
    n = len(env)
    x = osc_sine(f, n) + 0.25 * osc_triangle(f * 2, n)
    return x * env * 0.5 * vel


def funk_bass(f, dur, vel, rng):
    """Resonant synth bass with snappy filter envelope (time-varying SVF)."""
    env = adsr(dur, 0.002, 0.15, 0.7, 0.05)
    n = len(env)
    t = tvec(n)
    x = osc_saw(f, n) + 0.7 * osc_pulse(f, n, 0.35)
    cut = min(f * 2.0, 400) + (1800 + 1800 * vel) * np.exp(-t / 0.09)
    y = svf(x, cut, q=2.2, mode="lp")
    return y * env * 0.32 * vel


def tuba(f, dur, vel, rng):
    env = adsr(dur, 0.02, 0.12, 0.75, 0.06)
    n = len(env)
    t = tvec(n)
    x = osc_saw(f, n) + 0.5 * osc_square(f, n)
    bright = np.exp(-t / 0.12) * 0.7 + 0.3
    x = _brightness(x, min(f * 2.0, 400), min(f * 6.0, 1600), bright)
    return x * env * 0.42 * vel


INSTRUMENTS = {
    "pulse_lead": pulse_lead, "saw_lead": saw_lead, "brass": brass, "accordion": accordion,
    "organ": organ, "calliope": calliope, "flute": flute, "clarinet": clarinet, "bassoon": bassoon,
    "chip": chip, "marimba": marimba, "kalimba": kalimba, "glock": glock, "celesta": celesta,
    "music_box": music_box, "bell": bell, "pluck": pluck, "piano": piano, "epiano": epiano,
    "clav": clav, "strings": strings, "synth_pad": synth_pad, "choir": choir, "warm_pad": warm_pad,
    "pick_bass": pick_bass, "upright": upright, "sub_bass": sub_bass, "funk_bass": funk_bass,
    "tuba": tuba,
}


# ----------------------------------------------------------------------------
# drums
# ----------------------------------------------------------------------------
def _metal(n, base=1.0):
    """808-style metallic cluster of six square waves."""
    fs = np.array([205.3, 304.4, 369.6, 522.7, 540.0, 800.0]) * base * 2.0
    x = np.zeros(n)
    for f in fs:
        x += osc_square(f, n)
    return x / 6.0


def kick(vel, rng, tune=1.0, decay=0.32, click=0.5):
    n = ns(decay * 2.2)
    t = tvec(n)
    f = 48 * tune + 110 * tune * np.exp(-t / 0.035)
    x = osc_sine(f, n) * np.exp(-t / decay)
    c = highpass(noise(ns(0.006), rng), 1500)[: ns(0.006)] * click * 0.5
    x[: len(c)] += c
    x = np.tanh(1.5 * x) / np.tanh(1.5)
    return x * 0.9 * vel


def snare(vel, rng, tune=1.0, decay=0.16, tone=0.5, snappy=1.0):
    n = ns(decay * 3)
    t = tvec(n)
    body = (osc_sine(185 * tune * (1 + 0.3 * np.exp(-t / 0.01)), n) + 0.5 * osc_sine(330 * tune, n)) * np.exp(-t / 0.06)
    nz = filt(noise(n, rng), ("hp", 1200), ("peak", 4500, 1, 4))[:n] * np.exp(-t / decay)
    x = tone * body + snappy * 0.7 * nz
    return x * np.clip(t / 0.0007, 0, 1) * 0.6 * vel


def clap(vel, rng, decay=0.18):
    n = ns(decay * 3 + 0.04)
    t = tvec(n)
    env = np.zeros(n)
    for k, off in enumerate((0.0, 0.011, 0.022, 0.034)):
        s = ns(off)
        e = np.exp(-tvec(n - s) / (0.006 if k < 3 else decay))
        env[s:] = np.maximum(env[s:], e)
    x = filt(noise(n, rng), ("bp", 1150, 1.4), ("hp", 600))[:n] * env
    return x * 1.3 * vel


def hat(vel, rng, open_=False, tone=1.0):
    dec = 0.28 if open_ else 0.035
    n = ns(dec * 3 + 0.01)
    t = tvec(n)
    x = 0.6 * _metal(n, tone) + 0.5 * noise(n, rng)
    x = filt(x, ("hp", 7000, 0.8), ("peak", 10000, 1, 3))[:n]
    return x * np.exp(-t / dec) * np.clip(t / 0.0005, 0, 1) * 0.35 * vel


def ride(vel, rng):
    n = ns(1.2)
    t = tvec(n)
    x = 0.7 * _metal(n, 1.6) + 0.3 * noise(n, rng)
    x = filt(x, ("hp", 4000), ("peak", 7000, 2, 4))[:n]
    ping = osc_sine(3400, n) * 0.15
    return (x + ping) * np.exp(-t / 0.4) * 0.22 * vel


def crash(vel, rng, decay=1.3):
    n = ns(decay * 2.5)
    t = tvec(n)
    x = 0.5 * _metal(n, 1.3) + 0.7 * noise(n, rng)
    x = filt(x, ("hp", 3500), ("peak", 6000, 0.7, 3))[:n]
    return x * np.exp(-t / decay) * np.clip(t / 0.002, 0, 1) * 0.35 * vel


def tom(vel, rng, pitch=110.0, decay=0.3):
    n = ns(decay * 2.5)
    t = tvec(n)
    f = pitch * (1 + 0.5 * np.exp(-t / 0.04))
    x = osc_sine(f, n) * np.exp(-t / decay) + 0.15 * lowpass(noise(n, rng), 2500)[:n] * np.exp(-t / 0.03)
    return x * 0.7 * vel


def timpani(vel, rng, pitch=73.0, decay=1.2):
    n = ns(decay * 2.5)
    t = tvec(n)
    x = 0.0
    for r, a, d in ((1.0, 1.0, 1.0), (1.5, 0.5, 0.6), (1.98, 0.3, 0.45), (2.44, 0.15, 0.3)):
        x = x + a * np.sin(2 * np.pi * pitch * r * t * (1 + 0.01 * np.exp(-t / 0.05))) * np.exp(-t / (decay * d))
    x = x + 0.3 * lowpass(noise(n, rng), 800)[:n] * np.exp(-t / 0.05)
    return x * np.clip(t / 0.002, 0, 1) * 0.5 * vel


def shaker(vel, rng, length=0.07):
    n = ns(length + 0.03)
    t = tvec(n)
    env = np.clip(t / (length * 0.5), 0, 1) * np.exp(-np.maximum(t - length * 0.5, 0) / (length * 0.3))
    x = filt(noise(n, rng), ("hp", 5000), ("peak", 8000, 1, 3))[:n]
    return x * env * 0.3 * vel


def tambourine(vel, rng):
    n = ns(0.25)
    t = tvec(n)
    jingle = 0.0
    for f in (5400, 7100, 8800, 10400):
        jingle = jingle + osc_sine(f * (1 + 0.01 * rng.standard_normal()), n)
    x = 0.4 * jingle * np.exp(-t / 0.07) + highpass(noise(n, rng), 6000)[:n] * np.exp(-t / 0.05)
    return x * 0.2 * vel


def woodblock(vel, rng, pitch=1.0):
    n = ns(0.12)
    t = tvec(n)
    x = osc_sine(1650 * pitch, n) * np.exp(-t / 0.025) + 0.5 * osc_sine(2470 * pitch, n) * np.exp(-t / 0.012)
    return x * np.clip(t / 0.0004, 0, 1) * 0.45 * vel


def clave(vel, rng):
    n = ns(0.1)
    t = tvec(n)
    return osc_sine(2500, n) * np.exp(-t / 0.03) * np.clip(t / 0.0003, 0, 1) * 0.4 * vel


def rim(vel, rng):
    n = ns(0.06)
    t = tvec(n)
    x = osc_sine(1700, n) * 0.6 + bandpass(noise(n, rng), 3500, 2)[:n]
    return x * np.exp(-t / 0.012) * 0.45 * vel


def cowbell(vel, rng):
    n = ns(0.3)
    t = tvec(n)
    x = osc_square(560, n) + osc_square(845, n)
    x = bandpass(x, 800, 1.5)[:n]
    return x * np.exp(-t / 0.09) * 0.3 * vel


def triangle_perc(vel, rng):
    n = ns(1.0)
    x = _modal(1700, n, [(1, 1, 0.5), (2.4, 0.5, 0.35), (3.95, 0.4, 0.25), (5.6, 0.2, 0.15)], rng)
    return x * 0.1 * vel


def tick(vel, rng, pitch=1.0):
    """Clockwork tick (tiny metallic click)."""
    n = ns(0.04)
    t = tvec(n)
    x = bandpass(noise(n, rng), 4200 * pitch, 6)[:n] * 3 + 0.4 * osc_sine(3100 * pitch, n)
    return x * np.exp(-t / 0.006) * 0.4 * vel


def anvil(vel, rng, pitch=1.0):
    n = ns(0.9)
    x = _modal(820 * pitch, n, [(1, 1, 0.35), (2.31, 0.6, 0.25), (3.67, 0.5, 0.18), (5.12, 0.3, 0.1), (6.9, 0.2, 0.06)],
               rng, 0.8, 5000)
    return x * 0.3 * vel


def steam(vel, rng, length=0.25):
    n = ns(length + 0.1)
    t = tvec(n)
    env = np.clip(t / 0.01, 0, 1) * np.exp(-t / (length * 0.5))
    x = filt(noise(n, rng), ("hp", 3000), ("peak", 6500, 1, 4))[:n]
    return x * env * 0.3 * vel


def ratchet(vel, rng):
    n = ns(0.08)
    t = tvec(n)
    x = bandpass(noise(n, rng), 2800, 3)[:n] * 2.0 * np.exp(-t / 0.01)
    return x * 0.4 * vel


def bubble_perc(vel, rng, pitch=1.0):
    n = ns(0.12)
    t = tvec(n)
    f = 500 * pitch * (1 + 6 * t)
    return osc_sine(f, n) * np.exp(-t / 0.03) * np.clip(t / 0.002, 0, 1) * 0.35 * vel


def snap(vel, rng):
    n = ns(0.08)
    t = tvec(n)
    x = filt(noise(n, rng), ("bp", 2200, 2), ("hp", 1200))[:n]
    return x * np.exp(-t / 0.012) * 1.2 * vel


def brush(vel, rng):
    n = ns(0.18)
    t = tvec(n)
    env = np.clip(t / 0.02, 0, 1) * np.exp(-t / 0.06)
    return filt(noise(n, rng), ("bp", 4000, 0.7))[:n] * env * 0.45 * vel


DRUMS = {
    "kick": kick, "snare": snare, "clap": clap, "hat": hat,
    "ohat": lambda v, r, **k: hat(v, r, open_=True, **k), "ride": ride, "crash": crash, "tom": tom,
    "timpani": timpani, "shaker": shaker, "tamb": tambourine, "wood": woodblock, "clave": clave,
    "rim": rim, "cowbell": cowbell, "triangle": triangle_perc, "tick": tick, "anvil": anvil,
    "steam": steam, "ratchet": ratchet, "bubble": bubble_perc, "snap": snap, "brush": brush,
}
