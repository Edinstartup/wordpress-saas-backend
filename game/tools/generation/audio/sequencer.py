"""Music theory helpers + pattern sequencer / mixer.

Notation used by the compositions
---------------------------------
Melody:  whitespace separated tokens ``deg:beats``; ``deg`` is a 0-based scale step
         relative to the song (or section) tonic: 0 = tonic, 4 = fifth, 7 = octave,
         -3 = fifth below.  Suffix ``#``/``b`` alters by a semitone, ``!`` accents.
         ``r:beats`` is a rest, ``|`` is a bar line (bar lengths are validated).
Chords:  ``ROMAN:beats``; roman numerals are relative to the MAJOR scale of the
         tonic (so in minor write ``i iv bVI bVII V7``).  Upper case = major,
         lower case = minor; suffixes 7, M7, o, o7, h7 (half-dim), +, sus2, sus4, 6, 9, add9.
Bass /
 arp:    ``INTERVAL:beats`` tiled over every chord: R (root) 3 (chord third) 5 (fifth)
         8 (octave) b7 / 7 (sevenths) 2 / 4 / 6 (scale-ish colour), A (chromatic approach
         to the next chord root), r (rest); arps use chord-tone indices 0..n.
Drums:   one string per kit piece per bar, one character per step: X accent, x normal,
         o soft, - ghost, . rest.
"""
from __future__ import annotations

import itertools
import re
import zlib

import numpy as np

from . import instruments as I
from .synth import (SR, chorus, conv_reverb, db, echo, filt, make_ir, midi_hz, ns, pan_gains, place, rms,
                    soft_clip, to_db)

SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "harmonic_minor": [0, 2, 3, 5, 7, 8, 11],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "mixolydian": [0, 2, 4, 5, 7, 9, 10],
    "lydian": [0, 2, 4, 6, 7, 9, 11],
    "phrygian_dominant": [0, 1, 4, 5, 7, 8, 10],
}
MAJOR = SCALES["major"]
NOTE_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def note_midi(name: str) -> int:
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    pc = NOTE_PC[m.group(1)] + {"#": 1, "b": -1, "": 0}[m.group(2)]
    return 12 * (int(m.group(3)) + 1) + pc


def degree_midi(tonic: int, scale, deg: int, acc: int = 0) -> int:
    o, i = divmod(deg, 7)
    return tonic + 12 * o + scale[i] + acc


ROMAN = {"i": 1, "ii": 2, "iii": 3, "iv": 4, "v": 5, "vi": 6, "vii": 7}


def parse_chord(sym: str):
    """Roman numeral -> (root semitone offset from tonic, interval list)."""
    m = re.fullmatch(r"([b#]?)(iv|IV|vi{0,2}|VI{0,2}|i{1,3}|I{1,3})(.*)", sym)
    if not m:
        raise ValueError("bad chord " + sym)
    acc = {"b": -1, "#": 1, "": 0}[m.group(1)]
    num = m.group(2)
    suf = m.group(3)
    deg = ROMAN[num.lower()]
    root = MAJOR[deg - 1] + acc
    upper = num.isupper()
    if suf.startswith("o"):
        iv = [0, 3, 6] + ([9] if suf == "o7" else [])
    elif suf == "h7":
        iv = [0, 3, 6, 10]
    elif suf == "+":
        iv = [0, 4, 8]
    elif suf.startswith("sus4"):
        iv = [0, 5, 7] + ([10] if suf.endswith("7") else [])
    elif suf.startswith("sus2"):
        iv = [0, 2, 7]
    else:
        iv = [0, 4, 7] if upper else [0, 3, 7]
        if suf == "7":
            iv = iv + [10]
        elif suf == "M7":
            iv = iv + [11]
        elif suf == "6":
            iv = iv + [9]
        elif suf == "9":
            iv = iv + [10, 14]
        elif suf == "add9":
            iv = iv + [14]
        elif suf not in ("",):
            raise ValueError("bad chord suffix " + sym)
    return root, iv


class Chord:
    def __init__(self, start, dur, root_midi, intervals, sym):
        self.start, self.dur, self.root, self.iv, self.sym = start, dur, root_midi, intervals, sym

    @property
    def pcs(self):
        return [(self.root + i) % 12 for i in self.iv]

    def __repr__(self):
        return f"{self.sym}@{self.start}"


def voice_lead(pcs, prev, lo, hi, nv):
    """Pick a voicing (sorted midi list, nv voices) of pitch classes within [lo,hi]
    minimising movement from prev."""
    tones = list(pcs)
    if len(tones) > nv:  # drop the fifth first, then extras
        if len(tones) >= 4 and nv < len(tones):
            tones = [t for i, t in enumerate(tones) if i != 2][:nv]
        tones = tones[:nv]
    while len(tones) < nv:
        tones.append(tones[len(tones) % len(pcs)])
    opts = []
    for pc in tones:
        opts.append([m for m in range(lo, hi + 1) if m % 12 == pc])
    best, best_cost = None, 1e9
    target = (lo + hi) / 2
    for combo in itertools.product(*opts):
        v = sorted(combo)
        if len(set(v)) < len(v):
            continue
        span = v[-1] - v[0]
        if span > 16:
            continue
        if prev:
            cost = sum(abs(a - b) for a, b in zip(v, prev))
        else:
            cost = abs(np.mean(v) - target) * 2
        cost += max(0, span - 12) * 0.5
        if any(b - a < 2 for a, b in zip(v, v[1:])) and v[0] < 55:
            cost += 3  # avoid muddy low clusters
        if cost < best_cost:
            best, best_cost = v, cost
    if best is None:
        best = sorted(opts[i][0] for i in range(len(opts)))
    return best


# ----------------------------------------------------------------------------
# the song / sequencer
# ----------------------------------------------------------------------------
def active_rms(x, frame=4096, floor_db=-30.0):
    m = x.mean(axis=0) if x.ndim == 2 else x
    k = len(m) // frame
    if k == 0:
        return rms(m)
    fr = np.sqrt(np.mean(m[: k * frame].reshape(k, frame) ** 2, axis=1))
    act = fr[fr > fr.max() * db(floor_db)]
    return float(np.sqrt(np.mean(act ** 2))) if len(act) else 0.0


class Bus:
    def __init__(self, name, gain_db=0.0, pan=0.0, reverb=0.15, delay=None, chorus=None, eq=(), width=1.0):
        self.name, self.gain, self.pan = name, db(gain_db), pan
        self.reverb, self.delay, self.chorus, self.eq, self.width = reverb, delay, chorus, eq, width
        self.buf = None


class Song:
    def __init__(self, name, bpm, bar_beats=4, bars=32, tonic="C4", scale="major", swing=0.0,
                 swing_unit=0.5, tail=4.0, loop=True, seed=1, humanize=0.006, reverb_decay=1.8,
                 reverb_damp=6000.0, master_eq=(), target_rms_db=-15.5, max_len=None):
        self.name, self.bpm, self.bar_beats, self.bars = name, bpm, bar_beats, bars
        self.tonic = note_midi(tonic) if isinstance(tonic, str) else tonic
        self.scale = SCALES[scale]
        self.swing, self.swing_unit = swing, swing_unit
        self.loop = loop
        self.length_beats = bars * bar_beats
        self.L = ns(self.sec(self.length_beats))
        self.tail = ns(tail)
        self.N = self.L + self.tail
        self.rng = np.random.default_rng(seed)
        self.seed = seed
        self.humanize = humanize
        self.buses = {}
        self.cache = {}
        self.reverb_decay, self.reverb_damp = reverb_decay, reverb_damp
        self.master_eq = master_eq
        self.target_rms_db = target_rms_db
        self.max_len = max_len

    # --- timing -------------------------------------------------------------
    def sec(self, beat):
        spb = 60.0 / self.bpm
        if self.swing <= 0:
            return beat * spb
        u = self.swing_unit
        pair, rem = divmod(beat, 2 * u)
        split = u * (1 + self.swing / 3.0)  # swing=1 -> triplet feel
        if rem < u:
            pos = rem / u * split
        else:
            pos = split + (rem - u) / u * (2 * u - split)
        return (pair * 2 * u + pos) * spb

    def bar(self, b):
        return b * self.bar_beats

    # --- buses ----------------------------------------------------------------
    def bus(self, name, **kw):
        if name not in self.buses:
            self.buses[name] = Bus(name, **kw)
            self.buses[name].buf = np.zeros((2, self.N))
        return name

    def _place(self, bus, x, beat, pan, jitter=True):
        b = self.buses[bus]
        t = self.sec(beat)
        if jitter and self.humanize > 0:
            t += self.rng.normal(0, self.humanize * 0.5)
        start = ns(max(0.0, t)) if beat >= 0 else ns(t)
        g = pan_gains(np.clip(b.pan + pan, -1, 1))
        n = x.shape[-1]
        if self.loop:
            # wrap anything that would run past the render buffer
            start %= self.L
            end = start + n
            if end <= self.N:
                b.buf[:, start:end] += g[:, None] * x[None, :]
            else:
                k = self.N - start
                b.buf[:, start:] += g[:, None] * x[None, :k]
                rest = x[k:]
                place(b.buf, np.vstack([g[0] * rest, g[1] * rest]), self.tail, 1.0)
        else:
            place(b.buf, np.vstack([g[0] * x, g[1] * x]), start)

    # --- notes ----------------------------------------------------------------
    def note(self, bus, inst, midi, beat, dur, vel=0.8, pan=0.0):
        dur_s = max(0.03, self.sec(beat + dur) - self.sec(beat) - 0.01)
        if self.humanize > 0:
            vel = float(np.clip(vel * (1 + self.rng.normal(0, 0.04)), 0.05, 1.0))
        vq = round(vel * 24) / 24
        key = (inst, round(float(midi) * 4), round(dur_s * 200), vq)
        x = self.cache.get(key)
        if x is None:
            rng = np.random.default_rng(zlib.crc32(repr(key).encode()) + self.seed)
            x = I.INSTRUMENTS[inst](float(midi_hz(midi)), dur_s, vq, rng)
            self.cache[key] = x
        self._place(bus, x, beat, pan)

    def hit(self, bus, piece, beat, vel=0.8, pan=0.0, variant=None, **params):
        if variant is None:
            variant = int(self.rng.integers(0, 3))
        vq = round(vel * 16) / 16
        key = ("drum", piece, variant, vq, tuple(sorted(params.items())))
        x = self.cache.get(key)
        if x is None:
            rng = np.random.default_rng(1000 + variant * 7919 + zlib.crc32(piece.encode()) % 1000)
            x = I.DRUMS[piece](vq, rng, **params)
            self.cache[key] = x
        self._place(bus, x, beat, pan, jitter=False)

    # --- melody ---------------------------------------------------------------
    def parse(self, text, tonic=None, scale=None, octave=0, transpose=0, check_bar=None):
        tonic = self.tonic if tonic is None else (note_midi(tonic) if isinstance(tonic, str) else tonic)
        scale = self.scale if scale is None else SCALES[scale]
        bar_len = self.bar_beats if check_bar is None else check_bar
        out = []
        pos = 0.0
        bar_start = 0.0
        for tok in text.split():
            if tok == "|":
                if bar_len and abs((pos - bar_start) - bar_len) > 1e-3:
                    raise ValueError(f"{self.name}: bar sums to {pos - bar_start} not {bar_len}: ...{text[:60]}")
                bar_start = pos
                continue
            d, dur = tok.split(":")
            dur = float(dur)
            if d != "r":
                acc = 0
                accent = d.endswith("!")
                d = d.rstrip("!")
                if d.endswith("#"):
                    acc, d = 1, d[:-1]
                elif d.endswith("b"):
                    acc, d = -1, d[:-1]
                m = degree_midi(tonic, scale, int(d) + 7 * octave, acc) + transpose
                out.append((pos, dur, m, 1.15 if accent else 1.0))
            pos += dur
        if bar_len and abs((pos - bar_start) - bar_len) > 1e-3 and pos - bar_start > 0:
            raise ValueError(f"{self.name}: last bar sums to {pos - bar_start}: ...{text[-60:]}")
        return out, pos

    def melody(self, bus, inst, text, start, vel=0.8, legato=0.95, pan=0.0, roll=False, **kw):
        notes, length = self.parse(text, **kw)
        for pos, dur, m, acc in notes:
            if roll and dur >= 1.0:  # mallet roll on long notes
                k = int(round(dur / 0.25))
                for j in range(k):
                    self.note(bus, inst, m, start + pos + j * 0.25, 0.25, vel * acc * (0.85 if j else 1.0), pan)
            else:
                self.note(bus, inst, m, start + pos, dur * legato, vel * acc, pan)
        return notes

    def harmony(self, bus, inst, text, start, steps=-2, vel=0.6, legato=0.95, pan=0.0, **kw):
        """Diatonic parallel harmony (e.g. thirds below = steps -2)."""
        tonic = kw.get("tonic", None)
        tonic = self.tonic if tonic is None else (note_midi(tonic) if isinstance(tonic, str) else tonic)
        scale = SCALES[kw["scale"]] if kw.get("scale") else self.scale
        octv = kw.get("octave", 0)
        toks = []
        for tok in text.split():
            if tok == "|" or tok.startswith("r:"):
                toks.append(tok)
                continue
            d, dur = tok.split(":")
            d = d.rstrip("!#b")
            toks.append(f"{int(d) + steps}:{dur}")
        notes, _ = self.parse(" ".join(toks), tonic=tonic, scale=kw.get("scale"), octave=octv,
                              check_bar=kw.get("check_bar"))
        for pos, dur, m, acc in notes:
            self.note(bus, inst, m, start + pos, dur * legato, vel, pan)

    # --- chords ---------------------------------------------------------------
    def chords(self, text, start, tonic=None):
        tonic = self.tonic if tonic is None else (note_midi(tonic) if isinstance(tonic, str) else tonic)
        out = []
        pos = start
        for tok in text.split():
            if tok == "|":
                continue
            sym, dur = tok.split(":")
            dur = float(dur)
            root, iv = parse_chord(sym)
            out.append(Chord(pos, dur, tonic % 12 + root, iv, sym))
            pos += dur
        return out

    def pad(self, bus, inst, chords, lo=55, hi=76, nv=4, vel=0.6, rhythm=None, legato=1.0, pan=0.0):
        """Sustained (or rhythmic) voice-led chords.

        rhythm: list of (offset, dur) within each chord span, tiled by its length."""
        prev = None
        for c in chords:
            v = voice_lead(c.pcs, prev, lo, hi, nv)
            prev = v
            spans = [(0.0, c.dur)] if rhythm is None else self._tile(rhythm, c.dur)
            for off, d in spans:
                for i, m in enumerate(v):
                    p = pan + (i - (len(v) - 1) / 2) * 0.12
                    self.note(bus, inst, m, c.start + off, d * legato, vel, p)
        return prev

    @staticmethod
    def _tile(rhythm, span):
        """rhythm = (period_beats, [(offset, dur), ...]) repeated across span."""
        period, hits = rhythm
        out = []
        base = 0.0
        while base < span - 1e-6:
            for o, d in hits:
                if base + o < span - 1e-6:
                    out.append((base + o, min(d, span - base - o)))
            base += period
        return out

    def arp(self, bus, inst, chords, pattern, step=0.5, lo=60, hi=84, vel=0.55, legato=0.9, pan=0.0,
            nv=4, accent_every=None):
        prev = None
        for c in chords:
            v = voice_lead(c.pcs, prev, lo, hi, nv)
            prev = v
            k = int(round(c.dur / step))
            ext = v + [m + 12 for m in v]
            for j in range(k):
                idx = pattern[j % len(pattern)]
                if idx is None:
                    continue
                m = ext[idx % len(ext)]
                acc = 1.12 if (accent_every and j % accent_every == 0) else 1.0
                self.note(bus, inst, m, c.start + j * step, step * legato, vel * acc, pan)

    def bassline(self, bus, inst, chords, pattern, octave_root=36, vel=0.8, legato=0.9, pan=0.0):
        toks = []
        for tok in pattern.split():
            iv, d = tok.split(":")
            toks.append((iv, float(d)))
        plen = sum(d for _, d in toks)
        for ci, c in enumerate(chords):
            nxt = chords[(ci + 1) % len(chords)]
            root = octave_root + (c.root - octave_root) % 12
            third = c.iv[1] if len(c.iv) > 1 else 4
            sev = next((i for i in c.iv if i in (10, 11)), 10)
            base = 0.0
            while base < c.dur - 1e-6:
                pos = 0.0
                for iv, d in toks:
                    t = base + pos
                    pos += d
                    if t >= c.dur - 1e-6 or iv == "r":
                        continue
                    dd = min(d, c.dur - t)
                    if iv == "A":
                        nr = octave_root + (nxt.root - octave_root) % 12
                        m = nr - 1 if nr > root else nr + 1
                    else:
                        m = root + {"R": 0, "3": third, "5": c.iv[2] if len(c.iv) > 2 else 7, "8": 12,
                                    "b7": 10, "7": sev, "2": 2, "4": 5, "6": 9, "-5": -5, "-8": -12,
                                    "b3": 3, "b6": 8, "10": 12 + third}[iv]
                    self.note(bus, inst, m, c.start + t, dd * legato, vel, pan)
                base += plen

    # --- drums ----------------------------------------------------------------
    def drums(self, bus, patterns, start_bar, bars=1, pans=None, params=None):
        pans = pans or {}
        params = params or {}
        vmap = {"X": 1.0, "x": 0.82, "o": 0.58, "-": 0.35}
        for b in range(bars):
            for piece, pat in patterns.items():
                pat = pat.replace(" ", "")
                step = self.bar_beats / len(pat)
                for i, ch in enumerate(pat):
                    if ch in vmap:
                        base = piece.split("#")[0]
                        self.hit(bus, base, self.bar(start_bar + b) + i * step, vmap[ch], pans.get(piece, 0.0),
                                 **params.get(piece, {}))

    # --- render ---------------------------------------------------------------
    def render(self, report=True):
        N = self.N
        master = np.zeros((2, N))
        send = np.zeros((2, N))
        levels = {}
        for name, b in self.buses.items():
            x = b.buf
            if b.eq:
                x = filt(x, *b.eq)[:, :N]
            if b.chorus:
                x = chorus(x, circular=False, **b.chorus)[:, :N]
            if b.delay:
                x = echo(x, **b.delay)[:, :N]
            if b.width != 1.0:
                m = x.mean(axis=0)
                x = m + b.width * (x - m)
            # auto-balance: gain_db is the bus' target *active* RMS relative to -20 dBFS,
            # measured only over frames where the bus actually plays.
            ar = active_rms(x)
            if ar > 1e-7:
                x = x * (b.gain * db(-20.0) / ar)
            levels[name] = to_db(active_rms(x))
            master += x
            send += x * b.reverb
        ir = make_ir(duration=self.reverb_decay * 1.4, decay=self.reverb_decay, damp_hz=self.reverb_damp,
                     seed=self.seed + 11)
        wet = conv_reverb(send, ir)[:, :N]
        master += wet
        if self.master_eq:
            master = filt(master, *self.master_eq)[:, :N]
        if self.loop:
            out = master[:, : self.L].copy()
            out[:, : self.tail] += master[:, self.L: self.L + self.tail]
        else:
            out = master
            if self.max_len:
                n = min(out.shape[1], ns(self.max_len))
                out = out[:, :n].copy()
                fo = ns(0.9)
                out[:, -fo:] *= np.cos(np.linspace(0, np.pi / 2, fo)) ** 2
        # remove DC, then loudness-normalise and soft-limit
        out = out - out.mean(axis=1, keepdims=True)
        g = db(self.target_rms_db) / max(rms(out), 1e-9)
        p999 = np.percentile(np.abs(out), 99.97) * g
        if p999 > 0.80:
            g *= 0.80 / p999
        out = soft_clip(out * g, knee=0.76, ceiling=0.89)
        if report:
            lv = ", ".join(f"{k} {v + to_db(g):.1f}" for k, v in levels.items())
            print(f"  [{self.name}] {self.L / SR:.1f}s  bus dBFS(rms): {lv}")
        return out
