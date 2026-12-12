"""Cartoon gibberish voice synthesis (formant filtering of a glottal-ish pulse source).

Each utterance is a list of syllables: (onset consonant, vowel, duration, pitch contour).
The source is a band-limited saw/pulse mix with jitter, shimmer and breath noise; vowels
are produced by a parallel formant filter bank (scaled per character); onset consonants
are synthesised bursts / aspiration / nasal murmurs / glides.  The result is an original
"Animal-Crossing-like" babble — no recorded speech is used.
"""
from __future__ import annotations

import numpy as np

from .synth import (SR, bandpass, fade, filt, highpass, lowpass, noise, ns, osc_pulse, osc_saw, tvec)

# vowel formants: (freq, bandwidth, gain)
VOWELS = {
    "a": [(800, 90, 1.0), (1200, 100, 0.55), (2600, 140, 0.28), (3400, 200, 0.1)],
    "e": [(500, 70, 1.0), (1850, 110, 0.5), (2600, 140, 0.3), (3500, 200, 0.1)],
    "i": [(310, 60, 1.0), (2250, 110, 0.45), (3000, 150, 0.32), (3700, 200, 0.1)],
    "o": [(500, 70, 1.0), (850, 80, 0.62), (2500, 140, 0.16), (3300, 200, 0.06)],
    "u": [(330, 60, 1.0), (780, 80, 0.36), (2300, 140, 0.1), (3200, 200, 0.05)],
    "m": [(260, 50, 1.0), (1000, 200, 0.05), (2200, 250, 0.04)],
    "y": [(350, 60, 1.0), (2100, 110, 0.4), (2900, 150, 0.25)],
}


def _formant_filter(x, vowel, scale):
    out = 0.0
    for f, bw, g in VOWELS[vowel]:
        fc = min(f * scale, SR * 0.42)
        out = out + g * bandpass(x, fc, max(fc / (bw * scale), 0.7))[: len(x)]
    return out


def _source(f0, n, rng, bright=1.0, jitter=0.006, breath=0.08):
    f0 = np.asarray(f0, float)
    jit = 1.0 + jitter * lowpass(rng.standard_normal(n), 30.0)[:n] * 3.0
    f = f0 * jit
    x = 0.65 * osc_saw(f, n) + 0.35 * osc_pulse(f, n, 0.3)
    x = filt(x, ("lp", 1800 + 3500 * bright, 0.7))[:n]
    shim = 1.0 + 0.05 * lowpass(rng.standard_normal(n), 40.0)[:n] * 3.0
    br = highpass(noise(n, rng), 800)[:n] * breath
    return x * shim + br


def syllable(onset, vowel, dur, contour, base, scale, rng, bright=1.0, grit=0.0, breath=0.08):
    """contour: list of (t_frac, semitones) relative to base."""
    n = max(ns(dur), 64)
    ts = [c[0] for c in contour]
    st = [c[1] for c in contour]
    semis = np.interp(np.linspace(0, 1, n), ts, st)
    f0 = base * 2 ** (semis / 12.0)
    src = _source(f0, n, rng, bright, 0.006 + grit * 0.03, breath)
    if grit > 0:
        src = src * (1 + grit * lowpass(rng.standard_normal(n), 70)[:n] * 4)
    voiced = _formant_filter(src, vowel, scale)
    t = tvec(n)
    env = np.clip(t / 0.012, 0, 1) * np.clip((dur - t) / 0.03, 0, 1) ** 0.7
    # glides (y / w) crossfade from a closed vowel into the target vowel
    if onset in ("y", "w"):
        g = _formant_filter(src, "i" if onset == "y" else "u", scale)
        k = np.clip(t / min(0.07, dur * 0.5), 0, 1)
        voiced = g * (1 - k) + voiced * k
    elif onset in ("m", "n"):
        g = _formant_filter(src, "m", scale)
        k = np.clip((t - 0.025) / 0.03, 0, 1)
        voiced = g * (1 - k) * 0.8 + voiced * k
    voiced = voiced * (0.25 / (np.sqrt(np.mean(voiced ** 2)) + 1e-9))
    out = voiced * env
    if onset == "h":
        a = ns(0.05)
        asp = _formant_filter(noise(a, rng), vowel, scale)
        asp = asp / (np.sqrt(np.mean(asp ** 2)) + 1e-9) * 0.09 * np.exp(-tvec(a) / 0.03)
        out = np.concatenate([asp * np.linspace(1, 0.7, a), np.zeros(0)])[: a]
        out = np.concatenate([out, np.zeros(n)])
        out[a // 2: a // 2 + n] += voiced * env
    elif onset in ("b", "d", "g", "p", "t", "k"):
        fc = {"b": 600, "p": 700, "d": 2800, "t": 3500, "g": 1500, "k": 2000}[onset] * scale
        b = ns(0.012)
        burst = bandpass(noise(b, rng), fc, 1.2)[:b]
        burst = burst / (np.max(np.abs(burst)) + 1e-9) * np.exp(-tvec(b) / 0.004)
        out = np.concatenate([burst * (0.3 if onset in "ptk" else 0.18), np.zeros(ns(0.01) if onset in "ptk" else 0),
                              out])
    elif onset in ("s", "sh", "f"):
        fc = {"s": 6500, "sh": 3200, "f": 4500}[onset]
        a = ns(0.06)
        fr = filt(noise(a, rng), ("bp", fc, 1.5))[:a]
        fr = fr / (np.sqrt(np.mean(fr ** 2)) + 1e-9) * 0.06 * np.sin(np.linspace(0, np.pi, a))
        out = np.concatenate([fr, out])
    return out


def utterance(sylls, base, scale, rng, gap=0.012, bright=1.0, grit=0.0, breath=0.08):
    parts = []
    for s in sylls:
        onset, vowel, dur, contour = s[:4]
        opts = s[4] if len(s) > 4 else {}
        x = syllable(onset, vowel, dur, contour, base, scale, rng, opts.get("bright", bright),
                     opts.get("grit", grit), opts.get("breath", breath))
        parts.append(x)
        parts.append(np.zeros(ns(opts.get("gap", gap))))
    y = np.concatenate(parts)
    return fade(y, 0.002, 0.02)


CHAR = {
    # base pitch Hz, formant scale, speed factor, brightness
    "caki": dict(base=370.0, scale=1.24, speed=0.85, bright=1.0),
    "defko": dict(base=150.0, scale=0.94, speed=1.2, bright=0.55),
    "professor": dict(base=210.0, scale=1.02, speed=1.0, bright=0.7),
    "npc": dict(base=260.0, scale=1.1, speed=1.0, bright=0.8),
}


def reaction(char, emotion, rng):
    c = CHAR[char]
    sp = c["speed"]
    b, sc, br = c["base"], c["scale"], c["bright"]
    if emotion == "happy":
        if char == "caki":
            s = [("y", "a", 0.11, [(0, 0), (1, 4)]), ("p", "i", 0.09, [(0, 5), (1, 7)]),
                 ("", "a", 0.2, [(0, 9), (0.4, 12), (1, 7)])]
        else:
            s = [("m", "a", 0.16, [(0, 0), (1, 3)]), ("h", "o", 0.14, [(0, 4), (1, 5)]),
                 ("", "a", 0.28, [(0, 7), (0.5, 9), (1, 4)])]
        return utterance(s, b, sc, rng, bright=br)
    if emotion == "laugh":
        if char == "caki":
            s = [("h", "i", 0.075, [(0, 12 - k), (1, 10 - k)], {"breath": 0.25, "gap": 0.035}) for k in range(0, 10, 2)]
            s.append(("h", "i", 0.16, [(0, 3), (1, -2)], {"breath": 0.3}))
        else:
            s = [("h", "o", 0.11, [(0, 7 - 2 * k), (1, 5 - 2 * k)], {"breath": 0.22, "gap": 0.05}) for k in range(4)]
            s.append(("h", "o", 0.22, [(0, -1), (1, -5)], {"breath": 0.25}))
        return utterance(s, b, sc, rng, bright=br)
    if emotion == "surprise":
        if char == "caki":
            s = [("w", "o", 0.12 * sp, [(0, 0), (1, 5)]), ("h", "a", 0.26, [(0, 7), (0.5, 14), (1, 13)])]
        else:
            s = [("", "o", 0.16, [(0, -2), (1, 4)]), ("h", "o", 0.32, [(0, 5), (0.4, 11), (1, 9)])]
        return utterance(s, b, sc, rng, bright=br)
    if emotion == "hurt":
        if char == "caki":
            s = [("", "a", 0.07, [(0, 10), (1, 12)], {"grit": 0.4}), ("w", "u", 0.2, [(0, 12), (1, 2)], {"grit": 0.3})]
        else:
            s = [("", "o", 0.1, [(0, 6), (1, 8)], {"grit": 0.5}), ("w", "u", 0.3, [(0, 8), (1, -4)], {"grit": 0.4})]
        return utterance(s, b, sc, rng, bright=br)
    if emotion == "effort":
        if char == "caki":
            s = [("h", "u", 0.06, [(0, 5), (1, 6)], {"breath": 0.3}), ("p", "a", 0.12, [(0, 8), (1, 10)],
                                                                       {"grit": 0.35})]
        else:
            s = [("h", "u", 0.08, [(0, 2), (1, 3)], {"breath": 0.3}), ("", "a", 0.2, [(0, 5), (1, 6)],
                                                                       {"grit": 0.6, "breath": 0.2})]
        return utterance(s, b, sc, rng, bright=br)
    if emotion == "confused":
        if char == "caki":
            s = [("m", "u", 0.16, [(0, 2), (0.5, 0), (1, 1)]), ("m", "e", 0.24, [(0, 0), (0.6, 3), (1, 9)])]
        else:
            s = [("h", "u", 0.12, [(0, 0), (1, -1)]), ("m", "m", 0.2, [(0, -1), (0.5, 1), (1, -1)]),
                 ("", "e", 0.26, [(0, 0), (1, 7)])]
        return utterance(s, b, sc, rng, bright=br)
    if emotion == "cheer":
        t = np.linspace(0, 1, 9)
        vib = [(float(x), 12 + 0.6 * np.sin(x * 14)) for x in t[2:]]
        if char == "caki":
            s = [("y", "a", 0.13, [(0, 4), (1, 7)]), ("h", "u", 0.38, [(0, 9), (0.15, 12)] + vib)]
        else:
            s = [("y", "e", 0.16, [(0, 0), (1, 4)]), ("h", "a", 0.45, [(0, 5), (0.15, 9)] +
                                                    [(a, v - 3) for a, v in vib])]
        return utterance(s, b, sc, rng, bright=br)
    raise ValueError(emotion)


def blip(char, rng, idx=0):
    """Single dialogue syllable blip."""
    c = CHAR[char]
    vowels = ["a", "i", "o", "e", "u"]
    v = vowels[idx % len(vowels)]
    dur = {"caki": 0.06, "defko": 0.085, "professor": 0.08, "npc": 0.07}[char]
    con = {"caki": "p", "defko": "b", "professor": "m", "npc": "d"}[char]
    ct = {"caki": [(0, 0), (1, 2)], "defko": [(0, 0), (1, -1)], "professor": [(0, 1), (0.5, 2), (1, 0)],
          "npc": [(0, 0), (1, 1)]}[char]
    return utterance([(con, v, dur, ct)], c["base"], c["scale"], rng, bright=c["bright"], gap=0.0)


def babble_stream(dur, base, scale, rng):
    """Continuous gibberish speech for crowd beds."""
    out = []
    total = 0.0
    while total < dur:
        nsyl = int(rng.integers(2, 7))
        sy = []
        for _ in range(nsyl):
            d = float(rng.uniform(0.08, 0.2))
            p0 = float(rng.uniform(-3, 4))
            sy.append((str(rng.choice(["", "b", "d", "m", "h", "y", "s", "k"])), str(rng.choice(list("aeiou"))), d,
                       [(0, p0), (1, p0 + float(rng.uniform(-3, 3)))]))
        u = utterance(sy, base, scale, rng, gap=0.02)
        out.append(u)
        pause = np.zeros(ns(float(rng.uniform(0.15, 0.9))))
        out.append(pause)
        total += (len(u) + len(pause)) / SR
    return np.concatenate(out)[: ns(dur)]
