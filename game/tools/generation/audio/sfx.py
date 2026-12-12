"""Cartoon sound effects, all synthesised.  Each generator: fn(rng) -> mono float array.

Final processing (DC removal, edge fades, -3 dBFS peak normalisation) happens in
`finalize`.  Loopable effects (push_loop) are built circularly and are not faded.
"""
from __future__ import annotations

import numpy as np

from . import instruments as I
from . import voice as V
from .ambience import bird_call, bubble, shaped_noise
from .synth import (SR, bitcrush, dc_block, fade, filt, glide, midi_hz, mix, normalize, ns, osc_pulse,
                    osc_saw, osc_sine, osc_square, osc_triangle, perc, schroeder_reverb, seq, svf, tvec)


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------
def tone(f0, f1, dur, wave="sine", curve="exp", pw=0.5, vib=None, a=0.003, d=None):
    n = ns(dur)
    f = glide(f0, f1, n, curve)
    t = tvec(n)
    if vib:
        f = f * (1 + vib[1] * np.sin(2 * np.pi * vib[0] * t))
    if wave == "pulse":
        x = osc_pulse(f, n, pw)
    else:
        x = {"sine": osc_sine, "saw": osc_saw, "square": osc_square, "triangle": osc_triangle}[wave](f, n)
    env = perc(n, a, d if d else dur * 0.4)
    return x * env


def nz(dur, rng):
    return rng.standard_normal(ns(dur))


def sweep(dur, f0, f1, rng, q=1.5, mode="bp", src=None, curve="exp"):
    n = ns(dur)
    x = src if src is not None else rng.standard_normal(n)
    return svf(x[:n], glide(f0, f1, n, curve), q, mode)


def env_swell(n, peak=0.5, a_curve=2.0):
    t = np.linspace(0, 1, n)
    up = (t / peak) ** a_curve
    down = np.clip((1 - t) / (1 - peak), 0, 1) ** 1.5
    return np.where(t < peak, up, down)


def modal(freqs, amps, decays, dur, rng, click=0.0, click_f=3000):
    n = ns(dur)
    t = tvec(n)
    x = np.zeros(n)
    for f, a, d in zip(freqs, amps, decays):
        x += a * np.sin(2 * np.pi * f * t + rng.random()) * np.exp(-t / d)
    if click:
        m = ns(0.01)
        c = filt(rng.standard_normal(m), ("bp", click_f, 1.0))[:m] * np.exp(-tvec(m) / 0.002)
        x[:m] += click * c
    return x * np.clip(t / 0.0007, 0, 1)


def thump(f0=120, f1=50, dur=0.15, decay=0.06):
    n = ns(dur)
    t = tvec(n)
    return osc_sine(glide(f0, f1, n, "fast"), n) * np.exp(-t / decay) * np.clip(t / 0.001, 0, 1)


def boing(f0=200, f1=520, dur=0.6, wob=13.0, depth=0.18):
    n = ns(dur)
    t = tvec(n)
    base = glide(f0, f1, n, "fast")
    f = base * (1 + depth * np.exp(-t / (dur * 0.35)) * np.sin(2 * np.pi * wob * t))
    x = osc_sine(f, n) + 0.3 * osc_triangle(f * 2, n)
    return x * np.exp(-t / (dur * 0.35)) * np.clip(t / 0.002, 0, 1)


def notes(midis, step, inst="glock", vel=0.8, dur=0.3, rng=None, ring=0.35):
    """Short melodic figure; each note's ring is capped so SFX tails stay short."""
    rng = rng or np.random.default_rng(0)
    ev = []
    for i, m in enumerate(midis):
        if m is None:
            continue
        x = I.INSTRUMENTS[inst](float(midi_hz(m)), dur, vel, rng)
        cap = ns(dur + ring)
        if len(x) > cap:
            x = x[:cap] * np.linspace(1, 0, cap) ** 1.5
        ev.append((i * step, x))
    return seq(ev)


def clicks(dur, count, rng, f=3000, q=1.5, decay=0.004, density_curve=None, amp=1.0):
    n = ns(dur)
    out = np.zeros(n)
    m = ns(0.02)
    for k in range(count):
        u = rng.random()
        if density_curve == "decay":
            u = u ** 2
        s = int(u * (n - m))
        c = filt(rng.standard_normal(m), ("bp", f * rng.uniform(0.7, 1.4), q))[:m] * np.exp(-tvec(m) / decay)
        out[s:s + m] += c * rng.uniform(0.3, 1.0) * amp
    return out


def verb(x, room=0.5, wet=0.2, tail=0.6, damp=5000):
    return schroeder_reverb(x, room=room, wet=wet, tail=tail, damp=damp).mean(axis=0)


# ---------------------------------------------------------------------------
# movement
# ---------------------------------------------------------------------------
def jump_caki(rng):
    x = tone(420, 980, 0.16, "pulse", "fast", pw=0.25, d=0.07)
    x = filt(x, ("lp", 6000))[: len(x)]
    w = sweep(0.12, 1500, 5000, rng, 2.0) * perc(ns(0.12), 0.01, 0.04) * 0.3
    return mix(x, w)


def jump_defko(rng):
    x = tone(200, 430, 0.2, "triangle", "fast", d=0.1) + 0.4 * tone(200, 430, 0.2, "pulse", "fast", pw=0.4, d=0.07)
    x = filt(x, ("lp", 3000))[: len(x)]
    return mix(x, thump(110, 70, 0.1, 0.03) * 0.7, sweep(0.15, 800, 2500, rng, 2.0) * perc(ns(0.15), 0.01, 0.05) * 0.25)


def double_jump(rng):
    a = tone(600, 1100, 0.09, "pulse", "fast", pw=0.3, d=0.05)
    b = tone(900, 1800, 0.12, "pulse", "fast", pw=0.3, d=0.06)
    sp = notes([96, 100], 0.04, "glock", 0.6, rng=rng) * 0.4
    sw = sweep(0.25, 2000, 7000, rng, 2.0) * perc(ns(0.25), 0.02, 0.07) * 0.25
    return seq([(0, filt(a, ("lp", 7000))[: len(a)]), (0.07, filt(b, ("lp", 8000))[: len(b)]), (0.06, sp), (0, sw)])


def wall_jump(rng):
    sc = filt(nz(0.07, rng), ("bp", 1600, 1.2))[: ns(0.07)] * perc(ns(0.07), 0.001, 0.02) * 0.6
    up = tone(350, 820, 0.16, "pulse", "fast", pw=0.3, d=0.07)
    return seq([(0, thump(150, 70, 0.1, 0.03)), (0, sc), (0.04, filt(up, ("lp", 5000))[: len(up)] * 0.8)])


def air_dash(rng):
    n = ns(0.36)
    w = sweep(0.36, 3500, 500, rng, 1.6) * env_swell(n, 0.15)
    t = tone(900, 260, 0.3, "sine", d=0.12) * 0.3
    return mix(w, t)


def grapple_fire(rng):
    zip_ = tone(2600, 600, 0.13, "saw", d=0.05)
    zip_ = filt(zip_, ("lp", 6000))[: len(zip_)] * 0.5
    burst = filt(nz(0.05, rng), ("hp", 2000))[: ns(0.05)] * perc(ns(0.05), 0.001, 0.012) * 0.6
    ev = [(0, burst), (0, zip_)]
    t = 0.05
    for k in range(10):
        ev.append((t, I.tick(0.7, rng, pitch=1.2 + 0.05 * k) * (1 - k / 12)))
        t += 0.022 + 0.004 * k
    return seq(ev)


def grapple_attach(rng):
    cl = modal([930, 2140, 3310, 4500], [1, 0.6, 0.4, 0.2], [0.18, 0.12, 0.08, 0.05], 0.4, rng, 0.6, 4000)
    return mix(cl * 0.8, thump(140, 70, 0.12, 0.04))


def grapple_release(rng):
    sp = boing(380, 300, 0.35, 18, 0.25) * 0.7
    w = sweep(0.3, 800, 3000, rng, 2.0) * env_swell(ns(0.3), 0.3) * 0.35
    return mix(sp, w)


def land_soft(rng):
    d = filt(nz(0.14, rng), ("lp", 1800))[: ns(0.14)] * perc(ns(0.14), 0.003, 0.04) * 0.35
    return mix(thump(110, 60, 0.14, 0.04), d)


def land_hard(rng):
    cr = filt(nz(0.25, rng), ("bp", 1200, 0.8))[: ns(0.25)] * perc(ns(0.25), 0.001, 0.06) * 0.6
    return mix(thump(95, 38, 0.35, 0.09), cr, clicks(0.3, 8, rng, 2500, amp=0.3, density_curve="decay"))


def ground_slam(rng):
    boom = thump(130, 32, 0.9, 0.22)
    n = ns(0.7)
    rumble = sweep(0.7, 3000, 150, rng, 0.8, "lp") * perc(n, 0.002, 0.2) * 0.7
    deb = clicks(0.9, 16, rng, 1800, amp=0.35, density_curve="decay")
    x = mix(boom, rumble, deb)
    return verb(np.tanh(1.6 * x), 0.6, 0.18, 0.5)


def charge_start(rng):
    n = ns(0.7)
    t = tvec(n)
    f = glide(180, 720, n)
    x = osc_saw(f, n) * (0.7 + 0.3 * np.sin(2 * np.pi * glide(10, 26, n) * t))
    x = svf(x, glide(700, 5000, n), 1.5)
    r = sweep(0.7, 1000, 8000, rng, 2.0) * 0.2
    env = np.clip(t / 0.05, 0, 1) * np.clip((0.7 - t) / 0.06, 0, 1)
    return (x * 0.6 + r) * env


def charge_impact(rng):
    crack = filt(nz(0.12, rng), ("hp", 1000))[: ns(0.12)] * perc(ns(0.12), 0.0005, 0.02)
    return mix(thump(160, 45, 0.5, 0.12), crack * 0.6, thump(70, 50, 0.4, 0.15) * 0.5)


def throw(rng):
    n = ns(0.24)
    return sweep(0.24, 700, 2600, rng, 1.8) * env_swell(n, 0.35)


def pickup(rng):
    a = tone(700, 1000, 0.06, "square", d=0.04) * 0.5
    b = tone(1400, 1420, 0.12, "sine", d=0.05)
    return seq([(0, filt(a, ("lp", 6000))[: len(a)]), (0.05, b)])


def push_loop(rng):
    """1.0 s seamless scrape loop (circular construction, no fades)."""
    n = ns(1.0)
    base = shaped_noise(n, rng, 60, 3000, -6, stereo=False)
    t = np.arange(n) / n
    am = 0.6 + 0.25 * np.sin(2 * np.pi * 8 * t) + 0.15 * np.sin(2 * np.pi * 13 * t + 1.0)
    scrape = filt(base, ("bp", 1100, 1.2), circular=True) * am
    low = filt(base, ("lp", 300), circular=True) * 1.5
    grit = np.zeros(n)
    for k in range(14):
        s = int(rng.integers(0, n))
        m = ns(0.01)
        c = rng.standard_normal(m) * np.exp(-tvec(m) / 0.002)
        idx = (s + np.arange(m)) % n
        grit[idx] += c * 0.3
    grit = filt(grit, ("bp", 2500, 1.0), circular=True)
    return scrape + low + grit


def launch_companion(rng):
    sp = boing(160, 420, 0.45, 15, 0.22)
    w = sweep(0.45, 500, 3000, rng, 1.5) * env_swell(ns(0.45), 0.6) * 0.5
    pop = tone(900, 1500, 0.06, "sine", d=0.03) * 0.5
    return seq([(0, sp), (0.05, w), (0, pop)])


def switch_character(rng):
    a = notes([84, 88, 91], 0.06, "celesta", 0.8, rng=rng)
    sw = sweep(0.3, 1200, 5000, rng, 2) * env_swell(ns(0.3), 0.5) * 0.3
    return mix(a, sw)


def companion_follow(rng):
    return notes([79, 84, 88], 0.09, "flute", 0.9, dur=0.11, rng=rng)


def companion_stay(rng):
    return notes([88, 81], 0.12, "flute", 0.9, dur=0.2, rng=rng)


# ---------------------------------------------------------------------------
# footsteps (variant index v -> slightly different pitch / grain)
# ---------------------------------------------------------------------------
def fs_grass(rng, v):
    p = [0.95, 1.0, 1.07][v]
    n = ns(0.16)
    g = clicks(0.16, 30, rng, 4000 * p, 1.2, 0.002, amp=0.6)
    rust = filt(nz(0.16, rng), ("hp", 2500), ("lp", 9000))[:n] * perc(n, 0.006, 0.04) * 0.4
    return mix(g * perc(n, 0.005, 0.05), rust, thump(90 * p, 60, 0.08, 0.02) * 0.5)


def fs_stone(rng, v):
    p = [0.93, 1.0, 1.08][v]
    n = ns(0.1)
    c = filt(nz(0.1, rng), ("bp", 2600 * p, 1.2))[:n] * perc(n, 0.0005, 0.006)
    grit = filt(nz(0.1, rng), ("bp", 4500 * p, 1.0))[:n] * perc(n, 0.001, 0.018) * 0.35
    return mix(c, grit, thump(160 * p, 110, 0.06, 0.015) * 0.6)


def fs_wood(rng, v):
    p = [0.94, 1.0, 1.06][v]
    k = modal([195 * p, 470 * p, 830 * p, 1500 * p], [1, 0.6, 0.35, 0.15], [0.06, 0.035, 0.02, 0.012], 0.14, rng,
              0.5, 2500)
    return k


def fs_metal(rng, v):
    p = [0.95, 1.0, 1.05][v]
    k = modal([520 * p, 1345 * p, 2290 * p, 3480 * p], [1, 0.7, 0.45, 0.3], [0.16, 0.11, 0.07, 0.05], 0.32, rng,
              0.6, 5000)
    return mix(k * 0.7, thump(130, 90, 0.05, 0.015) * 0.5)


def fs_candy(rng, v):
    p = [0.92, 1.0, 1.1][v]
    sq = tone(720 * p, 1300 * p, 0.07, "sine", d=0.03) * 0.25
    cr = clicks(0.09, 14, rng, 5500, 1.5, 0.0015, amp=0.5)
    squish = filt(nz(0.12, rng), ("bp", 900 * p, 2.0))[: ns(0.12)] * perc(ns(0.12), 0.01, 0.03) * 0.5
    return mix(squish, sq, cr, thump(100 * p, 70, 0.07, 0.02) * 0.4)


def fs_water(rng, v):
    p = [0.94, 1.0, 1.07][v]
    n = ns(0.22)
    sp = filt(nz(0.22, rng), ("bp", 1500 * p, 0.9))[:n] * perc(n, 0.004, 0.05)
    plop = tone(300 * p, 520 * p, 0.06, "sine", d=0.03) * 0.4
    bl = seq([(0.02 + 0.03 * k, bubble(rng, rng.uniform(600, 1300), 0.02)) for k in range(3)])
    return mix(sp, plop, bl * 0.6)


# ---------------------------------------------------------------------------
# water
# ---------------------------------------------------------------------------
def splash_enter(rng):
    n = ns(0.6)
    sp = sweep(0.6, 6000, 700, rng, 0.7, "lp") * perc(n, 0.003, 0.15)
    plop = tone(160, 80, 0.25, "sine", d=0.08)
    bl = seq([(0.05 + rng.random() * 0.75, bubble(rng)) for _ in range(15)])
    return mix(sp, plop * 0.8, bl * 0.5)


def swim_stroke(rng):
    n = ns(0.38)
    w = filt(nz(0.38, rng), ("lp", 1200), ("hp", 150))[:n] * env_swell(n, 0.4)
    bl = seq([(0.12 + 0.07 * k, bubble(rng, rng.uniform(400, 900))) for k in range(3)])
    return mix(w, bl * 0.5)


def bubble_sfx(rng):
    return seq([(0, bubble(rng, 520, 0.05)), (0.06, bubble(rng, 760, 0.035) * 0.6)])


# ---------------------------------------------------------------------------
# collectibles & progress
# ---------------------------------------------------------------------------
def spark_collect(rng):
    # pitched at E6 (1318.5 Hz) so the game can pitch-shift for combos
    main = I.glock(1318.51, 0.3, 0.9, rng)[: ns(0.5)]
    top = I.celesta(1975.53, 0.2, 0.6, rng)[: ns(0.4)]
    return seq([(0, main), (0.035, top * 0.5)])


def ticket_collect(rng):
    n = ns(0.12)
    flutter = filt(nz(0.12, rng), ("bp", 3200, 1.0))[:n] * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 45 * tvec(n)))) * 0.3
    ding = notes([79, 86], 0.08, "bell", 0.8, rng=rng)[: ns(0.6)]
    return seq([(0, flutter), (0.03, ding)])


def core_collect(rng):
    sw = filt(nz(0.5, rng), ("bp", 2000, 0.8))[: ns(0.5)] * env_swell(ns(0.5), 0.95, 3) * 0.3
    arp = notes([72, 76, 79, 83, 86, 91], 0.06, "glock", 0.9, rng=rng)
    chord = mix(*[I.bell(float(midi_hz(m)), 1.5, 0.6, rng) for m in (72, 79, 84, 88)])
    pad = mix(*[I.synth_pad(float(midi_hz(m)), 1.0, 0.7, rng) for m in (60, 67, 72, 76)])
    bass = tone(65.4, 65.4, 1.2, "sine", a=0.05, d=0.5) * 0.6
    x = seq([(0, sw), (0.45, arp), (0.8, chord * 0.7), (0.75, pad * 0.8), (0.75, bass)])
    return verb(x, 0.7, 0.25, 0.6)[: ns(2.3)]


def heart_collect(rng):
    mel = notes([72, 76, 79], 0.08, "celesta", 0.9, rng=rng)
    warm = mix(*[I.warm_pad(float(midi_hz(m)), 0.4, 0.8, rng) for m in (60, 64, 67)])[: ns(0.9)]
    wh = tone(200, 420, 0.25, "sine", d=0.12) * 0.5
    return seq([(0, wh), (0.02, mel), (0.1, warm * 0.6)])


def checkpoint(rng):
    d = notes([79, 86], 0.14, "bell", 0.9, rng=rng)
    sw = sweep(0.6, 400, 4000, rng, 1.5) * env_swell(ns(0.6), 0.8) * 0.25
    sp = notes([91, 95, 98], 0.05, "glock", 0.5, rng=rng)
    return seq([(0, sw), (0.45, d), (0.7, sp * 0.5)])


def portal_enter(rng):
    n = ns(1.4)
    t = tvec(n)
    cut = glide(300, 3500, n) * (1 + 0.35 * np.sin(2 * np.pi * glide(3, 12, n) * t))
    sw = svf(rng.standard_normal(n), cut, 3.0, "bp") * env_swell(n, 0.75)
    f = glide(180, 1600, n) * (1 + 0.03 * np.sin(2 * np.pi * 9 * t))
    tn = (osc_sine(f, n) + 0.3 * osc_sine(f * 1.5, n)) * env_swell(n, 0.8) * 0.35
    return verb(sw * 0.8 + tn, 0.7, 0.3, 0.6)


def level_complete_sting(rng):
    ev = []
    for i, (m, d) in enumerate(((67, 0.12), (72, 0.12), (76, 0.12), (79, 0.8))):
        x = mix(I.brass(float(midi_hz(m)), d, 0.85, rng), I.pulse_lead(float(midi_hz(m + 12)), d, 0.6, rng) * 0.6)
        ev.append((i * 0.13, x))
    ev.append((0.39, mix(*[I.strings(float(midi_hz(m)), 0.8, 0.8, rng) for m in (60, 64, 67, 72)]) * 0.8))
    ev.append((0.39, I.crash(0.6, np.random.default_rng(3))))
    return verb(seq(ev), 0.6, 0.2, 0.6)[: ns(2.0)]


# ---------------------------------------------------------------------------
# puzzles & environment
# ---------------------------------------------------------------------------
def button_press(rng):
    c = filt(nz(0.01, rng), ("bp", 3000, 1))[: ns(0.01)] * perc(ns(0.01), 0.0003, 0.002)
    b = tone(1200, 1200, 0.05, "square", d=0.025) * 0.35
    return seq([(0, c), (0.012, filt(b, ("lp", 5000))[: len(b)])])


def lever_pull(rng):
    ev = [(0.035 * k, I.ratchet(0.9, rng) * (0.6 + 0.08 * k)) for k in range(5)]
    cl = modal([180, 430, 760], [1, 0.5, 0.25], [0.1, 0.06, 0.04], 0.3, rng, 0.4, 2000)
    ev.append((0.19, cl))
    return seq(ev)


def pressure_plate_down(rng):
    gr = filt(nz(0.12, rng), ("lp", 900))[: ns(0.12)] * perc(ns(0.12), 0.01, 0.04) * 0.4
    return mix(thump(110, 55, 0.25, 0.06), gr, filt(nz(0.01, rng), ("bp", 2000, 1))[: ns(0.01)] * 0.3)


def pressure_plate_up(rng):
    c = filt(nz(0.01, rng), ("bp", 2500, 1))[: ns(0.01)] * perc(ns(0.01), 0.0003, 0.003) * 0.6
    up = tone(300, 520, 0.12, "triangle", d=0.06) * 0.6
    return seq([(0, c), (0.01, up)])


def door_open(rng):
    n = ns(1.2)
    t = tvec(n)
    base = filt(rng.standard_normal(n), ("lp", 900), ("hp", 60))[:n]
    rough = 0.6 + 0.4 * np.abs(np.sin(2 * np.pi * (25 + 8 * np.sin(2 * np.pi * 1.3 * t)) * t))
    grind = base * rough * np.clip(t / 0.1, 0, 1) * np.clip((1.2 - t) / 0.1, 0, 1)
    rum = osc_sine(48, n) * 0.3 * np.clip(t / 0.2, 0, 1) * np.clip((1.2 - t) / 0.2, 0, 1)
    return seq([(0, grind + rum), (1.15, thump(100, 50, 0.3, 0.08))])


def puzzle_solved(rng):
    arp = notes([72, 76, 79, 84, 88], 0.07, "glock", 0.85, rng=rng)
    ch = mix(*[I.bell(float(midi_hz(m)), 1.2, 0.55, rng) for m in (72, 79, 81, 86)])
    pad = mix(*[I.strings(float(midi_hz(m)), 1.0, 0.7, rng) for m in (60, 64, 69, 74)])
    return verb(seq([(0, arp), (0.35, ch * 0.7), (0.3, pad * 0.6)]), 0.6, 0.22, 0.6)[: ns(2.0)]


def puzzle_fail(rng):
    ev = []
    for i, m in enumerate((64, 63, 62)):
        dur = 0.22 if i < 2 else 0.5
        n = ns(dur)
        t = tvec(n)
        f = float(midi_hz(m - 12)) * (1 + (0.02 * np.sin(2 * np.pi * 6 * t) if i == 2 else 0))
        x = osc_saw(f, n) + 0.5 * osc_square(f, n)
        wah = 400 + 1200 * (0.5 + 0.5 * np.sin(2 * np.pi * (4 if i == 2 else 2) * t - np.pi / 2))
        x = svf(x, wah, 2.5) * np.clip(t / 0.02, 0, 1) * np.clip((dur - t) / 0.05, 0, 1)
        ev.append((i * 0.25, x * 0.6))
    return seq(ev)


def timer_tick(rng):
    return I.woodblock(0.9, rng, pitch=1.2)[: ns(0.07)]


def mechanism_whir(rng):
    n = ns(1.5)
    t = tvec(n)
    f = np.interp(t, [0, 0.35, 1.1, 1.5], [55, 170, 170, 60])
    motor = osc_saw(f, n) + 0.5 * osc_square(f * 2, n)
    motor = filt(motor, ("lp", 1800), ("peak", 600, 1.5, 4))[:n]
    ph = np.cumsum(f / 6 / SR)
    imp = (np.diff(np.floor(ph), prepend=0) > 0).astype(float)
    gears = filt(imp, ("bp", 3500, 3))[:n] * 4
    env = np.clip(t / 0.08, 0, 1) * np.clip((1.5 - t) / 0.15, 0, 1)
    return (motor * 0.4 + gears * 0.5) * env


def break_wood(rng):
    crack = filt(nz(0.03, rng), ("hp", 900))[: ns(0.03)] * perc(ns(0.03), 0.0003, 0.006)
    ev = [(0, crack), (0, thump(140, 70, 0.15, 0.05) * 0.6)]
    for k in range(6):
        p = rng.uniform(0.7, 1.5)
        ev.append((0.02 + rng.random() * 0.35, modal([210 * p, 520 * p, 900 * p], [1, 0.5, 0.3],
                                                     [0.05, 0.03, 0.02], 0.12, rng, 0.4) * rng.uniform(0.3, 0.7)))
    return seq(ev)


def break_stone(rng):
    n = ns(0.6)
    cr = filt(rng.standard_normal(n), ("bp", 650, 0.7))[:n] * perc(n, 0.001, 0.12)
    rub = clicks(0.7, 22, rng, 1500, 1.0, 0.006, density_curve="decay", amp=0.5)
    return mix(cr, thump(90, 40, 0.35, 0.1) * 0.8, rub)


def bounce_pad(rng):
    return mix(boing(180, 520, 0.6, 14, 0.2), boing(360, 1040, 0.4, 14, 0.15) * 0.25)


def crumble(rng):
    n = ns(1.3)
    rub = np.zeros(n)
    for k in range(70):
        s = int((rng.random() ** 1.4) * (n - ns(0.05)))
        m = ns(0.04)
        c = filt(rng.standard_normal(m), ("bp", rng.uniform(500, 2500), 1.2))[:m] * np.exp(-tvec(m) / 0.008)
        rub[s:s + m] += c * rng.uniform(0.2, 1.0)
    rum = filt(rng.standard_normal(n), ("lp", 200))[:n] * np.exp(-tvec(n) / 0.5) * 1.5
    return rub + rum


def wind_gust(rng):
    n = ns(1.6)
    t = tvec(n)
    cut = np.interp(t, [0, 0.7, 1.6], [400, 1300, 550])
    return svf(rng.standard_normal(n), cut, 2.0, "bp") * env_swell(n, 0.45) + \
        filt(rng.standard_normal(n), ("lp", 400))[:n] * env_swell(n, 0.45) * 0.4


def gravity_flip(rng):
    n = ns(0.8)
    t = tvec(n)
    f = np.interp(t, [0, 0.3, 0.8], [80, 420, 120])
    x = osc_sine(f, n) + 0.4 * osc_triangle(f * 2.01, n)
    ph = svf(rng.standard_normal(n), 600 + 2500 * (0.5 + 0.5 * np.sin(2 * np.pi * 5 * t)), 4.0, "bp") * 0.3
    env = np.clip(t / 0.28, 0, 1) ** 2 * np.clip((0.8 - t) / 0.4, 0, 1)
    return (x * 0.7 + ph) * env


def water_level_change(rng):
    n = ns(2.0)
    t = tvec(n)
    gur = filt(rng.standard_normal(n), ("lp", 700))[:n] * (0.5 + 0.5 * np.sin(2 * np.pi * 3.3 * t) ** 2)
    low = osc_sine(glide(80, 140, n), n) * 0.4
    bl = seq([(rng.random() ** 0.7 * 1.9, bubble(rng, rng.uniform(250, 900))) for _ in range(28)], total=2.0)
    env = np.clip(t / 0.3, 0, 1) * np.clip((2.0 - t) / 0.4, 0, 1)
    return (gur * 0.5 + low + bl[:n] * 0.6) * env


# ---------------------------------------------------------------------------
# enemies / combat
# ---------------------------------------------------------------------------
def enemy_alert(rng):
    a = tone(880, 900, 0.07, "square", d=0.04)
    b = tone(1320, 1340, 0.12, "square", d=0.06)
    return filt(seq([(0, a * 0.5), (0.08, b * 0.5)]), ("lp", 6000))


def enemy_telegraph(rng):
    n = ns(0.65)
    t = tvec(n)
    f = glide(200, 620, n)
    x = osc_saw(f, n) * (0.6 + 0.4 * np.sin(2 * np.pi * glide(6, 24, n) * t))
    x = filt(x, ("lp", 2500))[:n]
    return x * np.clip(t / 0.05, 0, 1) * np.clip((0.65 - t) / 0.03, 0, 1) * 0.6


def enemy_attack(rng):
    n = ns(0.25)
    w = sweep(0.25, 2500, 600, rng, 1.5) * env_swell(n, 0.3)
    snap = modal([1500, 3100], [1, 0.5], [0.05, 0.03], 0.12, rng, 0.5)
    return seq([(0, w), (0.1, snap * 0.5)])


def enemy_hit(rng):
    b = tone(620, 300, 0.12, "sine", d=0.05)
    k = modal([350, 870], [1, 0.4], [0.05, 0.03], 0.12, rng, 0.6)
    return mix(b, k * 0.7, thump(120, 60, 0.1, 0.03) * 0.6)


def enemy_defeat(rng):
    n = ns(0.3)
    puff = filt(rng.standard_normal(n), ("bp", 1000, 0.7))[:n] * perc(n, 0.002, 0.07)
    bl = seq([(0.05 + 0.06 * i, tone(f, f * 0.9, 0.06, "square", d=0.03) * 0.3) for i, f in enumerate((800, 600, 450, 300))])
    sp = notes([96, 103], 0.05, "glock", 0.5, rng=rng)
    return seq([(0, puff), (0, filt(bl, ("lp", 5000))), (0.3, sp * 0.5)])


def boss_roar(rng):
    n = ns(1.8)
    t = tvec(n)
    f = np.interp(t, [0, 0.4, 1.2, 1.8], [70, 115, 100, 60]) * (1 + 0.06 * np.sin(2 * np.pi * 31 * t))
    src = osc_saw(f, n) + 0.6 * osc_square(f * 1.01, n)
    vow = mix(filt(src, ("bp", 700, 4))[:n], 0.6 * filt(src, ("bp", 1150, 5))[:n], 0.3 * filt(src, ("bp", 2500, 6))[:n])
    gr = filt(rng.standard_normal(n), ("bp", 1800, 2))[:n] * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 37 * t))) * 0.3
    env = np.clip(t / 0.15, 0, 1) * np.clip((1.8 - t) / 0.4, 0, 1)
    x = np.tanh(2.0 * (vow * 1.5 + gr + 0.3 * lowpass_(src, 200))) * env
    return verb(x, 0.6, 0.2, 0.6)


def lowpass_(x, f):
    return filt(x, ("lp", f))[: len(x)]


def boss_hit(rng):
    cl = modal([310, 770, 1360, 2200], [1, 0.7, 0.5, 0.3], [0.4, 0.25, 0.15, 0.08], 0.9, rng, 0.8, 3000)
    crack = filt(nz(0.05, rng), ("hp", 1500))[: ns(0.05)] * perc(ns(0.05), 0.0003, 0.01)
    return mix(cl * 0.7, thump(90, 40, 0.6, 0.15), crack * 0.5)


def boss_defeat_explosion(rng):
    def boom(f0):
        n = ns(1.4)
        nzl = sweep(1.4, 4000, 120, rng, 0.7, "lp") * perc(n, 0.002, 0.35)
        return np.tanh(1.5 * mix(thump(f0, 30, 1.2, 0.3), nzl))
    crackle = clicks(2.2, 60, rng, 3000, 1.0, 0.003, density_curve="decay", amp=0.3)
    sp = notes([84, 88, 91, 96, 100, 103], 0.07, "glock", 0.7, rng=rng)
    x = seq([(0, boom(110)), (0.35, boom(90) * 0.8), (0.8, boom(70)), (0.2, crackle), (1.8, sp * 0.5)])
    return verb(x, 0.8, 0.25, 0.8)[: ns(3.2)]


def damage_caki(rng):
    sq = tone(1250, 600, 0.18, "pulse", pw=0.3, d=0.08)
    return mix(thump(160, 80, 0.1, 0.03), filt(sq, ("lp", 5000))[: len(sq)] * 0.6)


def damage_defko(rng):
    sq = tone(520, 250, 0.24, "pulse", pw=0.35, d=0.1)
    return mix(thump(120, 55, 0.15, 0.05), filt(sq, ("lp", 3000))[: len(sq)] * 0.6)


def knockout(rng):
    n = ns(0.6)
    t = tvec(n)
    sl = osc_sine(glide(1200, 300, n, "lin") * (1 + 0.02 * np.sin(2 * np.pi * 7 * t)), n) * np.clip((0.6 - t) / 0.05, 0, 1)
    tw = [(0.65 + 0.3 * k, bird_call(np.random.default_rng(40 + k), 2) * 0.8) for k in range(3)]
    return seq([(0, sl * 0.35)] + [(t, b * 2.5) for t, b in tw])


def respawn(rng):
    arp = notes([72, 74, 76, 79, 81, 84, 86, 88], 0.05, "celesta", 0.8, rng=rng)
    n = ns(1.0)
    sw = osc_sine(glide(300, 2000, n), n) * env_swell(n, 0.7) * 0.25
    sh = filt(rng.standard_normal(n), ("hp", 6000))[:n] * env_swell(n, 0.6) * 0.15
    return verb(mix(arp, sw, sh), 0.6, 0.25, 0.5)


# ---------------------------------------------------------------------------
# UI & dialogue
# ---------------------------------------------------------------------------
def ui_move(rng):
    return tone(1500, 1500, 0.03, "sine", d=0.01)


def ui_select(rng):
    return filt(seq([(0, tone(1046.5, 1046.5, 0.07, "square", d=0.03) * 0.5),
                     (0.06, tone(1568, 1568, 0.12, "square", d=0.05) * 0.5)]), ("lp", 5000))


def ui_back(rng):
    return filt(seq([(0, tone(784, 784, 0.07, "square", d=0.03) * 0.5),
                     (0.06, tone(523.3, 523.3, 0.12, "square", d=0.05) * 0.5)]), ("lp", 4000))


def ui_open(rng):
    sw = sweep(0.2, 800, 4000, rng, 2) * env_swell(ns(0.2), 0.7) * 0.4
    return seq([(0, sw), (0.12, I.celesta(1318.5, 0.2, 0.7, rng)[: ns(0.4)])])


def ui_close(rng):
    sw = sweep(0.2, 4000, 800, rng, 2) * env_swell(ns(0.2), 0.3) * 0.4
    return seq([(0, sw), (0.1, I.celesta(659.3, 0.2, 0.6, rng)[: ns(0.35)])])


def ui_error(rng):
    a = tone(180, 175, 0.1, "square", d=0.08) * 0.5
    return filt(seq([(0, a), (0.13, a)]), ("lp", 2500))


def blip_caki(rng):
    return V.blip("caki", rng, 0)


def blip_defko(rng):
    return V.blip("defko", rng, 2)


def blip_professor(rng):
    return V.blip("professor", rng, 3)


def blip_npc(rng):
    return V.blip("npc", rng, 1)


def blip_zero(rng):
    n = ns(0.08)
    t = tvec(n)
    x = osc_square(160, n) * osc_sine(620, n)
    x = bitcrush(x, 5, 3)
    x = filt(x, ("bp", 1400, 1.0))[:n]
    return x * np.clip(t / 0.004, 0, 1) * np.clip((0.08 - t) / 0.01, 0, 1)


def cinematic_whoosh(rng):
    n = ns(2.0)
    t = tvec(n)
    cut = np.interp(t, [0, 1.1, 2.0], [200, 3000, 400])
    w = svf(rng.standard_normal(n), cut, 1.5, "bp") * env_swell(n, 0.55)
    sub = osc_sine(glide(90, 35, n), n) * np.clip((t - 1.0) / 0.1, 0, 1) * np.exp(-np.maximum(t - 1.0, 0) / 0.4)
    return verb(w + sub * 0.6, 0.6, 0.2, 0.6)[: ns(2.4)]


def explosion_magic(rng):
    n = ns(1.0)
    boom = mix(thump(120, 40, 0.8, 0.2), sweep(1.0, 5000, 300, rng, 0.8, "lp") * perc(n, 0.002, 0.25) * 0.8)
    sp = seq([(rng.random() * 0.8, I.glock(float(midi_hz(int(rng.choice([84, 88, 91, 93, 96, 100])))), 0.2, 0.5, rng))
              for _ in range(16)])
    return verb(mix(np.tanh(1.4 * boom), sp * 0.4), 0.7, 0.25, 0.6)[: ns(1.8)]


def reality_crack(rng):
    n = ns(0.7)
    rev = filt(rng.standard_normal(n), ("bp", 2500, 0.6))[:n] * (np.linspace(0, 1, n) ** 3) * 0.5
    crack = mix(clicks(0.15, 12, rng, 6000, 2.0, 0.002, amp=1.0),
                modal([3150, 4620, 6310, 7900], [1, 0.8, 0.6, 0.4], [0.3, 0.22, 0.15, 0.1], 0.6, rng, 1.0, 7000) * 0.5)
    low = np.tanh(3 * osc_saw(glide(90, 28, ns(0.9)), ns(0.9)) * np.exp(-tvec(ns(0.9)) / 0.35)) * 0.4
    low = filt(low, ("lp", 800))[: len(low)]
    return verb(seq([(0, rev), (0.7, crack), (0.7, low)]), 0.7, 0.25, 0.6)[: ns(1.9)]


# ---------------------------------------------------------------------------
# registry
# ---------------------------------------------------------------------------
SFX = {
    "jump_caki": (jump_caki, "Ćaki's quick bright rising 'boing' jump"),
    "jump_defko": (jump_defko, "Defko's rounder, heavier jump with a soft thump"),
    "double_jump": (double_jump, "Two-stage rising pulse jump with sparkle"),
    "wall_jump": (wall_jump, "Wall kick-off thud and rising whoosh"),
    "air_dash": (air_dash, "Fast descending air whoosh"),
    "grapple_fire": (grapple_fire, "Grapple 'thwip' with rattling chain"),
    "grapple_attach": (grapple_attach, "Metallic clank as the grapple catches"),
    "grapple_release": (grapple_release, "Springy release boing with whoosh"),
    "land_soft": (land_soft, "Soft landing thump with dust"),
    "land_hard": (land_hard, "Heavy landing thump with crunch"),
    "ground_slam": (ground_slam, "Big ground-slam boom with debris"),
    "charge_start": (charge_start, "Rising wind-up whine before a charge"),
    "charge_impact": (charge_impact, "Charge impact thud and crack"),
    "throw": (throw, "Throwing whoosh"),
    "pickup": (pickup, "Cute 'bwip' when picking an object up"),
    "push_loop": (push_loop, "Loopable heavy block scrape (1 s, seamless)"),
    "launch_companion": (launch_companion, "Springy launch of the companion with whoosh"),
    "switch_character": (switch_character, "Character swap chime + swish"),
    "companion_follow": (companion_follow, "Three-note 'come on' whistle"),
    "companion_stay": (companion_stay, "Two-note 'stay' whistle"),
    "splash_enter": (splash_enter, "Big splash entering water"),
    "swim_stroke": (swim_stroke, "Soft underwater swim stroke"),
    "bubble": (bubble_sfx, "Single bubble blip"),
    "spark_collect": (spark_collect, "Bright pitched spark pickup (tuned to E6, pitch-shiftable for combos)"),
    "ticket_collect": (ticket_collect, "Paper flutter + two-note ticket ding"),
    "core_collect": (core_collect, "Big dimension-core fanfare shimmer"),
    "heart_collect": (heart_collect, "Warm three-note heart pickup"),
    "checkpoint": (checkpoint, "Checkpoint bell chime with rising whoosh"),
    "portal_enter": (portal_enter, "Swirling portal entry"),
    "level_complete_sting": (level_complete_sting, "Short level-complete brass sting"),
    "button_press": (button_press, "Button click + beep"),
    "lever_pull": (lever_pull, "Ratcheting lever pull ending in a clunk"),
    "pressure_plate_down": (pressure_plate_down, "Stone pressure plate pressed"),
    "pressure_plate_up": (pressure_plate_up, "Pressure plate springs back up"),
    "door_open": (door_open, "Stone door grinding open"),
    "puzzle_solved": (puzzle_solved, "Rewarding puzzle-solved chime"),
    "puzzle_fail": (puzzle_fail, "Cartoon 'wah-wah-waah' fail"),
    "timer_tick": (timer_tick, "Wooden timer tick"),
    "mechanism_whir": (mechanism_whir, "Motorised mechanism whirring with gear ticks"),
    "break_wood": (break_wood, "Wooden crate breaking"),
    "break_stone": (break_stone, "Stone block breaking"),
    "bounce_pad": (bounce_pad, "Springy bounce-pad boing"),
    "crumble": (crumble, "Crumbling platform rubble"),
    "wind_gust": (wind_gust, "Wind gust swell"),
    "gravity_flip": (gravity_flip, "Gravity-flip whoomp"),
    "water_level_change": (water_level_change, "Gurgling water level change"),
    "enemy_alert": (enemy_alert, "Enemy noticed you '!' beeps"),
    "enemy_telegraph": (enemy_telegraph, "Enemy wind-up telegraph"),
    "enemy_attack": (enemy_attack, "Enemy swipe attack"),
    "enemy_hit": (enemy_hit, "Cartoon bonk when an enemy is hit"),
    "enemy_defeat": (enemy_defeat, "Enemy poof with descending blips"),
    "boss_roar": (boss_roar, "Cartoon mechanical boss roar"),
    "boss_hit": (boss_hit, "Heavy metallic boss hit"),
    "boss_defeat_explosion": (boss_defeat_explosion, "Multi-stage boss explosion with sparkles"),
    "damage_caki": (damage_caki, "Ćaki takes damage (thud + squeak)"),
    "damage_defko": (damage_defko, "Defko takes damage (thud + low squeak)"),
    "knockout": (knockout, "Dizzy slide-whistle knockout with tweeting birds"),
    "respawn": (respawn, "Magical rising respawn shimmer"),
    "ui_move": (ui_move, "Menu cursor move tick"),
    "ui_select": (ui_select, "Menu confirm (two notes up)"),
    "ui_back": (ui_back, "Menu back (two notes down)"),
    "ui_open": (ui_open, "Menu open swish + chime"),
    "ui_close": (ui_close, "Menu close swish + chime"),
    "ui_error": (ui_error, "Menu error double buzz"),
    "dialogue_blip_caki": (blip_caki, "Ćaki dialogue blip (high, short)"),
    "dialogue_blip_defko": (blip_defko, "Defko dialogue blip (low, short)"),
    "dialogue_blip_professor": (blip_professor, "Professor dialogue blip"),
    "dialogue_blip_zero": (blip_zero, "Director Zero robotic dialogue blip"),
    "dialogue_blip_npc": (blip_npc, "Generic NPC dialogue blip"),
    "cinematic_whoosh": (cinematic_whoosh, "Long cinematic whoosh with sub drop"),
    "explosion_magic": (explosion_magic, "Sparkly magical explosion"),
    "reality_crack": (reality_crack, "Reality cracking like glass with a deep drop"),
}

FOOTSTEPS = {"grass": fs_grass, "stone": fs_stone, "wood": fs_wood, "metal": fs_metal, "candy": fs_candy,
             "water": fs_water}
for _surf, _fn in FOOTSTEPS.items():
    for _v in range(3):
        SFX[f"footstep_{_surf}_{_v + 1}"] = ((lambda f, v: (lambda rng: f(rng, v)))(_fn, _v),
                                             f"Footstep on {_surf} (variant {_v + 1})")

LOOPING_SFX = {"push_loop"}


def finalize(x, loop=False, peak_db=-3.0):
    x = np.nan_to_num(np.asarray(x, dtype=float))
    if loop:
        x = x - x.mean()
        return normalize(x, peak_db)
    x = dc_block(x)
    # trim trailing near-silence (keep tails short)
    thr = np.max(np.abs(x)) * 10 ** (-50 / 20)
    idx = np.nonzero(np.abs(x) > thr)[0]
    if len(idx):
        x = x[: min(len(x), idx[-1] + ns(0.02))]
    x = fade(x, 0.0015, min(0.03, len(x) / SR * 0.2))
    return normalize(x, peak_db)
