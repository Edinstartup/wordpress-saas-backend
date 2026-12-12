"""Original compositions for "Ćaki & Defko: The Broken Dimensions".

Every track is written with explicit melodies (scale-degree notation, see sequencer.py),
roman-numeral chord progressions, bass/arp patterns and drum grids.  The recurring
MAIN theme (heroic-whimsical, 8 bars) is reused across menu / boss / final / ending /
credits so the soundtrack has a family identity.
"""
from __future__ import annotations

from .sequencer import Song

# ---------------------------------------------------------------------------
# shared material
# ---------------------------------------------------------------------------
# MAIN theme: "sol-do-re-mi SOL" rising call, answered by a falling cadence.
MAIN_A = ("-3:.5 0:.5 1:.5 2:.5 4:1.5 2:.5 | 3:.75 2:.25 1:.5 -1:.5 0:1.5 -3:.5 | "
          "0:.5 1:.5 2:.5 4:.5 5:1.5 4:.5 | 4:1 3:.5 2:.5 1:2 | "
          "-3:.5 0:.5 1:.5 2:.5 4:1.5 2:.5 | 3:.75 2:.25 1:.5 -1:.5 0:.5 1:.5 2:1 | "
          "5:.5 4:.5 3:.5 2:.5 3:1 1:1 | -3:.5 1:.5 -1:.5 1:.5 0:2")
MAIN_CH = "I:4 V7:2 I:2 vi:2 IV:2 I:2 V:2 I:4 V7:2 I:2 IV:2 ii:2 V7:2 I:2"
# same theme harmonised in the parallel minor (used by boss/final themes)
MAIN_CH_MINOR = "i:4 V7:2 i:2 bVI:2 iv:2 i:2 V:2 i:4 V7:2 i:2 iv:2 iio:2 V7:2 i:2"

MAIN_B = ("2:1.5 1:.5 0:1 2:1 | 3:1.5 2:.5 0:2 | 4:1.5 2:.5 4:.5 5:.5 4:1 | 1:3 r:1 | "
          "2:1.5 1:.5 0:1 2:1 | 5:1.5 4:.5 3:1 5:1 | 7:1.5 5:.5 3:1 5:1 | 4:1 3:1 1:1 -1:1")
MAIN_B_CH = "vi:4 IV:4 I:4 V:4 vi:4 IV:4 ii7:4 V7:4"

# Candy-cloud tune (also quoted in the credits)
CANDY_A = ("4:.5 6:.5 7:1 6:.5 4:.5 2:1 | 5:.5 4:.5 2:.5 0:.5 2:2 | 1:.5 3:.5 5:1 7:.5 5:.5 3:1 | "
           "4:1.5 3:.5 1:1 -1:1 | 4:.5 6:.5 7:1 6:.5 4:.5 2:1 | 6:.5 4#:.5 2:.5 4#:.5 6:1 r:1 | "
           "7:1 5:1 7:.5 5b:.5 3:1 | 1:.5 3:.5 5:.5 3:.5 4:1 r:1")
CANDY_A_CH = "IM7:4 vi7:4 ii7:4 V7:4 IM7:4 III7:4 IV:2 iv:2 ii7:2 V7:2"


def fill_toms(s, bus, bar, beats=(2, 4), pitches=(220, 175, 140, 110), vel=0.8):
    """16th-note tom fill over beats [a, b) of a bar."""
    a, b = beats
    k = int((b - a) / 0.25)
    for j in range(k):
        p = pitches[min(len(pitches) - 1, j * len(pitches) // k)]
        s.hit(bus, "tom", s.bar(bar) + a + j * 0.25, vel * (0.8 + 0.2 * (j % 2 == 0)), pan=0.4 - 0.8 * j / k,
              variant=j % 3, pitch=p)


def snare_roll(s, bus, start, beats, vel0=0.3, vel1=0.9, step=0.125):
    k = int(beats / step)
    for j in range(k):
        s.hit(bus, "snare", start + j * step, vel0 + (vel1 - vel0) * j / k, variant=j % 3)


# ---------------------------------------------------------------------------
# 1. menu_theme — F major, 132 bpm, heroic-whimsical
# ---------------------------------------------------------------------------
def menu_theme():
    bpm = 132
    s = Song("menu_theme", bpm, 4, 32, tonic="F4", scale="major", seed=101, reverb_decay=1.8)
    s.bus("lead", gain_db=0, reverb=0.16, delay=dict(time_s=60 / bpm * 0.75, feedback=0.3, repeats=4, mix_amt=0.15))
    s.bus("brass", gain_db=-2, pan=-0.2, reverb=0.25)
    s.bus("bells", gain_db=-9, pan=0.35, reverb=0.3)
    s.bus("pad", gain_db=-5, reverb=0.35)
    s.bus("arp", gain_db=-9, pan=0.3, reverb=0.2)
    s.bus("bass", gain_db=-2, reverb=0.02, eq=[("hp", 35)])
    s.bus("drums", gain_db=-3, reverb=0.08)

    light = {"kick": "x.......x.......", "snare": "....o.......o...", "hat": "o-o-o-o-o-o-o-o-"}
    full = {"kick": "x.....x.x.......", "snare": "....x.......x...", "hat": "x-o-x-o-x-o-x-o-",
            "ohat": "..............o."}
    half = {"kick": "x.........x.....", "snare": "........x.......", "hat": "o.o.o.o.o.o.o.o.", "tamb": "....x.......x..."}

    for sec, bar0 in enumerate((0, 8, 16, 24)):
        st = s.bar(bar0)
        is_b = sec == 2
        ch = s.chords(MAIN_B_CH if is_b else MAIN_CH, st)
        s.pad("pad", "strings", ch, lo=53, hi=72, nv=4, vel=0.55 if sec == 0 else 0.7)
        s.arp("arp", "pluck", ch, [0, 2, 1, 3, 2, 1, 3, 2], step=0.5, lo=60, hi=79, vel=0.5, accent_every=4)
        if is_b:
            s.bassline("bass", "pick_bass", ch, "R:1.5 R:.5 5:1 8:1", octave_root=33, vel=0.8)
        else:
            s.bassline("bass", "pick_bass", ch, "R:1 5:.5 R:.5 8:.5 R:.5 5:.5 A:.5", octave_root=33, vel=0.8)
        if sec == 0:
            s.melody("lead", "pulse_lead", MAIN_A, st, vel=0.8)
            for b in range(8):
                s.drums("drums", light, bar0 + b)
        elif sec == 1:
            s.melody("lead", "pulse_lead", MAIN_A, st, vel=0.82, octave=1)
            s.melody("bells", "glock", MAIN_A, st, vel=0.6, octave=1)
            s.harmony("brass", "brass", MAIN_A, st, steps=-2, vel=0.55)
            s.hit("drums", "crash", st, 0.8)
            for b in range(8):
                s.drums("drums", full, bar0 + b)
        elif is_b:
            s.melody("brass", "brass", MAIN_B, st, vel=0.78)
            s.melody("lead", "pulse_lead", MAIN_B, st, vel=0.45, octave=1)
            s.pad("pad", "choir", ch, lo=60, hi=76, nv=3, vel=0.4)
            for b in range(8):
                s.drums("drums", half, bar0 + b)
        else:
            s.melody("lead", "pulse_lead", MAIN_A, st, vel=0.85, octave=1)
            s.melody("brass", "brass", MAIN_A, st, vel=0.7)
            s.melody("bells", "glock", MAIN_A, st, vel=0.5, octave=2)
            s.hit("drums", "crash", st, 0.9)
            for b in range(8):
                s.drums("drums", full, bar0 + b)
        # section-end fills
        if sec in (0, 2):
            fill_toms(s, "drums", bar0 + 7, (3, 4))
        if sec == 3:
            fill_toms(s, "drums", bar0 + 7, (2, 4))
    return s


# ---------------------------------------------------------------------------
# 2. hub_festival — G major polka (2/4) with Balkan phrygian-dominant B section
# ---------------------------------------------------------------------------
FEST_A = ("4:.5 4:.25 5:.25 4:.5 2:.5 | 0:.5 2:.5 4:1 | 5:.5 5:.25 6:.25 5:.5 3:.5 | 1:.5 -1:.5 -3:1 | "
          "-3:.25 -1:.25 1:.25 3:.25 5:.5 4:.5 | 4:.5 3:.5 1:1 | 2:.25 3:.25 2:.25 1:.25 0:.5 2:.5 | 0:1 r:1 | "
          "7:.5 7:.25 6:.25 5:.5 3:.5 | 5:.5 3:.5 0:1 | 6:.5 6:.25 5:.25 4:.5 2:.5 | 5:.5 4:.5 2:1 | "
          "1:.5 1:.25 2:.25 3:.5 5:.5 | 4:.5 3:.5 1:1 | -1:.25 0:.25 1:.25 2:.25 3:.5 1:.5 | 0:1 r:1")
FEST_A_CH = ("I:2 I:2 V7:2 V7:2 V7:2 V7:2 I:2 I:2 "
             "IV:2 IV:2 iii:2 vi:2 ii:2 V7:2 V7:2 I:2")
# B section melody in E phrygian dominant (E F G# A B C D)
FEST_B = ("0:.25 1:.25 2:.25 3:.25 4:.5 4:.5 | 5:.25 4:.25 3:.25 2:.25 4:1 | 5:.5 3:.25 5:.25 1:.5 3:.5 | "
          "2:.5 1:.25 2:.25 0:1 | 7:.5 7:.25 6:.25 5:.5 3:.5 | 5:.25 6:.25 5:.25 4:.25 3:1 | "
          "2:.25 3:.25 4:.25 5:.25 4:.5 2:.5 | 0:1.5 r:.5 | "
          "7:.25 8:.25 9:.25 10:.25 11:.5 11:.5 | 12:.25 11:.25 10:.25 9:.25 11:1 | 12:.5 10:.25 12:.25 8:.5 10:.5 | "
          "9:.5 8:.25 9:.25 7:1 | 3:.5 5:.5 7:1 | 8:.5 7:.25 6:.25 5:1 | 4:.25 5:.25 4:.25 3:.25 2:.5 1:.5 | "
          "6:.5 3:.5 6:1")
FEST_B_CH = ("VI:2 VI:2 bVII:2 VI:2 ii:2 ii:2 VI:2 VI:2 "
             "VI:2 VI:2 bVII:2 VI:2 ii:2 bVII:2 VI:2 V7:2")


def hub_festival():
    bpm = 132
    s = Song("hub_festival", bpm, 2, 64, tonic="G4", scale="major", seed=202, reverb_decay=1.3, humanize=0.008)
    s.bus("acc", gain_db=0, pan=0.1, reverb=0.15)
    s.bus("acc2", gain_db=-5, pan=-0.3, reverb=0.15)
    s.bus("clar", gain_db=-2, pan=-0.25, reverb=0.2)
    s.bus("brass", gain_db=-4, pan=0.25, reverb=0.2)
    s.bus("pah", gain_db=-7, pan=-0.1, reverb=0.12)
    s.bus("tuba", gain_db=-2, reverb=0.04, eq=[("hp", 35)])
    s.bus("perc", gain_db=-5, reverb=0.1)
    oompah = {"kick": "x...x...", "snare": "..o...o.", "tamb": "-.x.-.x."}
    busy = {"kick": "x...x...", "snare": "..x-..x.", "tamb": "x-x-x-x-"}
    sections = [("A", 0), ("B", 16), ("A2", 32), ("B2", 48)]
    for name, bar0 in sections:
        st = s.bar(bar0)
        if name.startswith("A"):
            ch = s.chords(FEST_A_CH, st)
        else:
            ch = s.chords(FEST_B_CH, st)
        s.bassline("tuba", "tuba", ch, "R:.5 r:.5 5:.5 r:.5", octave_root=31, vel=0.85, legato=0.7)
        s.pad("pah", "accordion" if name.startswith("A") else "organ", ch, lo=59, hi=74, nv=3, vel=0.5,
              rhythm=(1.0, [(0.5, 0.3)]))
        if name == "A":
            s.melody("acc", "accordion", FEST_A, st, vel=0.85, check_bar=2)
            for b in range(16):
                s.drums("perc", oompah, bar0 + b)
        elif name == "A2":
            s.melody("acc", "accordion", FEST_A, st, vel=0.85, check_bar=2, octave=1)
            s.harmony("acc2", "accordion", FEST_A, st, steps=-2, vel=0.6, check_bar=2, octave=1)
            s.melody("brass", "brass", FEST_A, st, vel=0.55, check_bar=2)
            s.hit("perc", "crash", st, 0.7)
            for b in range(16):
                s.drums("perc", busy, bar0 + b)
        else:
            lead = "clar" if name == "B" else "acc"
            s.melody(lead, "clarinet" if name == "B" else "accordion", FEST_B, st, vel=0.85, check_bar=2,
                     tonic="E4", scale="phrygian_dominant")
            if name == "B2":
                s.harmony("clar", "clarinet", FEST_B, st, steps=-2, vel=0.55, check_bar=2, tonic="E4",
                          scale="phrygian_dominant")
            for b in range(16):
                s.drums("perc", busy if name == "B2" else oompah, bar0 + b)
            s.hit("perc", "crash", st, 0.6)
        snare_roll(s, "perc", s.bar(bar0 + 15) + 1.0, 1.0, 0.3, 0.8)
    return s


# ---------------------------------------------------------------------------
# 3. world1_workshop — D mixolydian, 108 bpm, marimba & kalimba
# ---------------------------------------------------------------------------
WS_A = ("4:.75 4:.25 2:.5 0:.5 2:.75 4:.25 r:1 | 6:.75 6:.25 3:.5 1:.5 3:1.5 r:.5 | "
        "5:.5 7:.5 5:.5 3:.5 4:.75 5:.25 3:1 | 2:.75 1:.25 0:2 r:1 | "
        "4:.75 4:.25 7:.5 4:.5 2:.75 4:.25 7:.5 9:.5 | 8:.75 6:.25 3:.5 6:.5 8:1 r:1 | "
        "7:.5 5:.5 3:.5 5:.5 7:.5 5:.5 4:1 | 4:1 6#:.5 8:.5 4:1 r:1")
WS_A_CH = "I:4 bVII:4 IV:4 I:4 I:4 bVII:4 IV:4 V:4"
WS_B = ("7:1.5 5:.5 2:2 | 3:1 5:1 7:2 | 9:1.5 8:.5 7:1 4:1 | 8:1.5 6#:.5 4:2 | "
        "7:1.5 9:.5 7:1 5:1 | 10:1 9:.5 8:.5 7:2 | 6:1 8:1 10:1 8:1 | 8:1 6#:1 4:2")
WS_B_CH = "vi:4 IV:4 I:4 V:4 vi:4 IV:4 bVII:4 V:4"


def world1_workshop():
    bpm = 108
    s = Song("world1_workshop", bpm, 4, 32, tonic="D4", scale="mixolydian", seed=303, reverb_decay=1.4)
    s.bus("mar", gain_db=0, pan=-0.1, reverb=0.18)
    s.bus("kal", gain_db=-6, pan=0.35, reverb=0.22, delay=dict(time_s=60 / bpm * 0.75, feedback=0.25, repeats=3,
                                                              mix_amt=0.2))
    s.bus("flute", gain_db=-5, pan=0.2, reverb=0.3)
    s.bus("pad", gain_db=-11, reverb=0.3)
    s.bus("bass", gain_db=-1, reverb=0.03, eq=[("hp", 35)])
    s.bus("perc", gain_db=-5, reverb=0.12)
    groove = {"kick": "x.....x...x.....", "wood": "x..x..x...x..x..", "shaker": "-o-x-o-x-o-x-o-x",
              "clave": "....x.......x..."}
    groove_b = {"kick": "x.......x.......", "rim": "....x.......x...", "shaker": "-o-o-o-o-o-o-o-o",
                "wood#2": "......x.......x."}
    for sec, bar0 in enumerate((0, 8, 16, 24)):
        st = s.bar(bar0)
        is_b = sec == 2
        ch = s.chords(WS_B_CH if is_b else WS_A_CH, st)
        s.arp("kal", "kalimba", ch, [0, 2, 1, 2, 3, 2, 1, 2], step=0.5, lo=62, hi=86, vel=0.5, accent_every=2)
        s.pad("pad", "warm_pad", ch, lo=55, hi=72, nv=3, vel=0.5)
        if is_b:
            s.bassline("bass", "upright", ch, "R:1.5 5:.5 8:1 5:1", octave_root=38, vel=0.85)
            s.melody("mar", "marimba", WS_B, st, vel=0.8, roll=True)
            s.melody("flute", "flute", WS_B, st, vel=0.55, octave=1)
            for b in range(8):
                s.drums("perc", groove_b, bar0 + b, params={"wood#2": {"pitch": 0.75}})
        else:
            s.bassline("bass", "upright", ch, "R:.75 R:.25 5:1 8:.75 5:.25 A:1", octave_root=38, vel=0.85)
            s.melody("mar", "marimba", WS_A, st, vel=0.85, octave=1 if sec == 3 else 0)
            if sec >= 1:
                s.melody("kal", "kalimba", WS_A, st, vel=0.5, octave=1)
                s.harmony("mar", "marimba", WS_A, st, steps=-2, vel=0.45)
            for b in range(8):
                s.drums("perc", groove, bar0 + b)
        s.hit("perc", "anvil", s.bar(bar0 + 7) + 3.5, 0.35, pitch=1.4)
    return s


# ---------------------------------------------------------------------------
# 4. world2_candy — Bb major, 100 bpm, light swing, music box & bells
# ---------------------------------------------------------------------------
CANDY_B = ("7:1 9:1 7:.5 5:.5 3:1 | 8:1.5 6:.5 4:2 | 5:.5 7:.5 9:.5 7:.5 11:2 | 8:1.5 10#:.5 8:1 7:1 | "
           "8:1 7:.5 5:.5 3:2 | 4:.5 6:.5 8:.5 10:.5 9:2 | 7:1.5 6:.5 5:1 4:1 | 3:1 1:1 4:2")
CANDY_B_CH = "IVM7:4 iii7:4 vi7:4 II7:4 ii7:4 V7:4 IM7:2 vi7:2 ii7:2 V7:2"


def world2_candy():
    bpm = 100
    s = Song("world2_candy", bpm, 4, 24, tonic="Bb4", scale="major", swing=0.55, seed=404, reverb_decay=2.2)
    s.bus("box", gain_db=0, pan=0.1, reverb=0.3)
    s.bus("bells", gain_db=-5, pan=-0.3, reverb=0.35)
    s.bus("cel", gain_db=-7, pan=0.35, reverb=0.3)
    s.bus("pad", gain_db=-8, reverb=0.4)
    s.bus("bass", gain_db=-3, reverb=0.04, eq=[("hp", 35)])
    s.bus("perc", gain_db=-7, reverb=0.15)
    brushy = {"kick": "x.......o.......", "snap": "....x.......x...", "shaker": "o.x.o.x.o.x.o.x.",
              "brush": "-.-.-.-.-.-.-.-."}
    for sec, bar0 in enumerate((0, 8, 16)):
        st = s.bar(bar0)
        is_b = sec == 1
        ch = s.chords(CANDY_B_CH if is_b else CANDY_A_CH, st)
        s.pad("pad", "warm_pad", ch, lo=58, hi=74, nv=4, vel=0.55)
        s.pad("cel", "celesta", ch, lo=67, hi=84, nv=3, vel=0.35, rhythm=(1.0, [(0.5, 0.4)]))
        s.bassline("bass", "sub_bass", ch, "R:1 r:.5 5:.5 8:1 5:1", octave_root=34, vel=0.8, legato=0.8)
        if is_b:
            s.melody("bells", "glock", CANDY_B, st, vel=0.75)
            s.melody("box", "music_box", CANDY_B, st, vel=0.5, octave=0)
        else:
            s.melody("box", "music_box", CANDY_A, st, vel=0.85, octave=0)
            if sec == 2:
                s.harmony("bells", "glock", CANDY_A, st, steps=-2, vel=0.5, octave=1)
                s.hit("perc", "triangle", st, 0.6)
        for b in range(8):
            s.drums("perc", brushy, bar0 + b)
            if b % 4 == 3:
                s.hit("perc", "triangle", s.bar(bar0 + b) + 3.5, 0.4)
    return s


# ---------------------------------------------------------------------------
# 5. world3_gravity — E dorian, 112 bpm, synthwave / funk, 3+3+3+3+2+2 accents
# ---------------------------------------------------------------------------
GR_A = ("4:.75 6:.75 7:.5 6:.75 4:.75 2:.5 | 4:2 r:2 | 5:.75 7:.75 8:.5 7:.75 5:.75 3:.5 | 7:2 r:2 | "
        "9:.75 7:.75 5b:.5 7:1 r:1 | 8:.75 6:.75 3:.5 6:1 r:1 | 7:.5 6:.5 4:.5 6:.5 7:.75 9:.75 7:.5 | 6:1.5 8:.5 6:2")
GR_A_CH = "i7:8 IV:8 bVI:4 bVII:4 i7:4 bVII:4"
GR_B = ("9:2 7:1 9:1 | 10:2 8:1 6:1 | 11:3 9:1 | 7:2 r:2 | 9:1 7:.5 9:.5 12b:2 | 13:1.5 12b:.5 10:2 | "
        "12:1 10:1 7:1 10:1 | 11:1.5 8:.5 6#:2")
GR_B_CH = "bVI:4 bVII:4 i:8 bVI:4 bVII:4 IV:4 V:4"


def world3_gravity():
    bpm = 112
    s = Song("world3_gravity", bpm, 4, 32, tonic="E4", scale="dorian", seed=505, reverb_decay=2.4, humanize=0.0)
    s.bus("lead", gain_db=-1, reverb=0.2, delay=dict(time_s=60 / bpm * 0.75, feedback=0.4, repeats=5, mix_amt=0.25))
    s.bus("arp", gain_db=-9, pan=-0.3, reverb=0.25, delay=dict(time_s=60 / bpm * 0.5, feedback=0.3, repeats=3,
                                                              mix_amt=0.2))
    s.bus("pad", gain_db=-6, reverb=0.35, chorus=dict(rate=0.4, depth_ms=4, mix_amt=0.5))
    s.bus("clav", gain_db=-10, pan=0.35, reverb=0.1)
    s.bus("bass", gain_db=-2, reverb=0.02, eq=[("hp", 30)])
    s.bus("drums", gain_db=-3, reverb=0.12)
    off = [0, None, None, 2, None, None, 1, None, None, 3, None, None, 2, None, 4, None]  # 3+3+3+3+2+2
    beat = {"kick": "x..x..x...x..x..", "clap": "....x.......x...", "hat": "x-o-x-o-x-o-x-ox",
            "ohat": "..o.......o....."}
    beat2 = {"kick": "x..x..x...x..x..", "clap": "....x.......x..o", "hat": "xxoxxxoxxxoxxxox",
             "ohat": "..o.......o....."}
    funk = ("R:.5 R:.25 8:.25 r:.25 R:.25 5:.25 8:.25 R:.5 r:.25 b7:.25 8:.25 R:.25 5:.5")
    for sec, bar0 in enumerate((0, 8, 16, 24)):
        st = s.bar(bar0)
        is_b = sec in (1, 3)
        ch = s.chords(GR_B_CH if is_b else GR_A_CH, st)
        s.pad("pad", "synth_pad", ch, lo=52, hi=71, nv=4, vel=0.6)
        s.arp("arp", "chip", ch, off, step=0.25, lo=64, hi=83, vel=0.55)
        s.bassline("bass", "funk_bass", ch, funk, octave_root=28, vel=0.85, legato=0.85)
        if is_b:
            s.melody("lead", "saw_lead", GR_B, st, vel=0.85)
            s.pad("clav", "clav", ch, lo=60, hi=76, nv=3, vel=0.6, rhythm=(1.0, [(0.5, 0.2), (0.75, 0.15)]))
            s.hit("drums", "crash", st, 0.8)
            for b in range(8):
                s.drums("drums", beat2, bar0 + b)
        else:
            s.melody("lead", "saw_lead", GR_A, st, vel=0.85, octave=0 if sec == 0 else 1)
            if sec == 2:
                s.harmony("arp", "chip", GR_A, st, steps=-2, vel=0.45, octave=1)
            for b in range(8):
                s.drums("drums", beat, bar0 + b)
        fill_toms(s, "drums", bar0 + 7, (3, 4), pitches=(180, 150, 120, 95))
    return s


# ---------------------------------------------------------------------------
# 6. world4_carnival — D minor waltz (3/4), 156 bpm, calliope + watery chorus
# ---------------------------------------------------------------------------
CAR_A = ("-3:1 0:1 2:1 | 4:2 2:1 | 1:1 3:1 4:1 | 6:2 4:1 | 3:1 4:1 6:1 | 7:2 6:1 | 7:1 4:1 2:1 | 0:3 | "
         "3:1 5:1 7:1 | 7:2 5:1 | 4:1 7:1 9:1 | 8:2 7:1 | 6:1 4:1 6:1 | 8:2 10:1 | 9:1 8:1 7:1 | ")
CAR_A_END1 = "6b:2 5:1"
CAR_A_END2 = "6:1 4:1 1:1"
CAR_A_CH = "i:3 i:3 V7:3 V7:3 V7:3 V7:3 i:3 i:3 iv:3 iv:3 i:3 i:3 V7:3 V7:3 i:3"
CAR_B = ("4:2 5:1 | 4:1 2:1 0:1 | -1:1 1:1 4:1 | 3:3 | 3:1 2:1 1:1 | 6:2 4:1 | 5:1 4:1 2:1 | 0:3 | "
         "3:1 5:1 7:1 | 7:2 5:1 | 4:1 7:1 9:1 | 8:2 7:1 | 6:1 4:1 6:1 | 8:2 10:1 | 9:1 7:1 4:1 | 8:1 6:1 4#:1")
CAR_B_CH = "I:6 V7:12 I:6 IV:6 I:6 V7:6 I:3 III7:3"


def world4_carnival():
    bpm = 156
    s = Song("world4_carnival", bpm, 3, 48, tonic="D4", scale="harmonic_minor", seed=606, reverb_decay=2.6,
             reverb_damp=4500, master_eq=[("lp", 9000, 0.6)])
    s.bus("call", gain_db=0, reverb=0.25, chorus=dict(rate=0.5, depth_ms=5, base_ms=10, mix_amt=0.45))
    s.bus("glock", gain_db=-8, pan=0.35, reverb=0.35, chorus=dict(rate=0.7, depth_ms=3, mix_amt=0.4))
    s.bus("pah", gain_db=-6, pan=-0.15, reverb=0.2, chorus=dict(rate=0.35, depth_ms=6, mix_amt=0.5))
    s.bus("tuba", gain_db=-2, reverb=0.05, eq=[("hp", 35)])
    s.bus("perc", gain_db=-7, reverb=0.25)
    s.bus("bub", gain_db=-10, reverb=0.4)
    waltz = {"kick": "x...........", "snare": "....o...o...", "shaker": "..-...-...-."}
    for sec, bar0 in enumerate((0, 16, 32)):
        st = s.bar(bar0)
        if sec == 1:
            ch = s.chords(CAR_B_CH, st, tonic="F4")
            s.melody("call", "calliope", CAR_B, st, vel=0.85, tonic="F4", scale="major", check_bar=3)
            s.melody("glock", "glock", CAR_B, st, vel=0.5, tonic="F4", scale="major", octave=1, check_bar=3)
        else:
            end = CAR_A_END1 if sec == 0 else CAR_A_END2
            ch = s.chords(CAR_A_CH + (" bVII7:3" if sec == 0 else " V7:3"), st)
            s.melody("call", "calliope", CAR_A + end, st, vel=0.85, check_bar=3)
            if sec == 2:
                s.harmony("glock", "glock", CAR_A + end, st, steps=-2, vel=0.45, check_bar=3, octave=1)
        s.bassline("tuba", "tuba", ch, "R:1 r:2 5:1 r:2", octave_root=38, vel=0.85, legato=0.6)
        s.pad("pah", "organ", ch, lo=60, hi=74, nv=3, vel=0.45, rhythm=(3.0, [(1.0, 0.5), (2.0, 0.5)]))
        for b in range(16):
            s.drums("perc", waltz, bar0 + b)
        s.hit("perc", "triangle", st, 0.5)
    # bubbles sprinkled through (deterministic pseudo-random)
    rng = s.rng
    for k in range(70):
        beat = float(rng.uniform(0, s.length_beats))
        s.hit("bub", "bubble", beat, float(rng.uniform(0.3, 0.8)), pan=float(rng.uniform(-0.8, 0.8)),
              pitch=float(rng.choice([1.0, 1.25, 1.5, 2.0])))
    return s


# ---------------------------------------------------------------------------
# 7. world5_factory — C minor, 96 bpm, ticking clockwork, sneaky bassoon
# ---------------------------------------------------------------------------
FAC_A = ("0:.5 r:.5 2:.5 r:.5 4:.5 3#:.5 4:1 | 7:.5 6:.5 4:.5 2:.5 1:.5 2:.5 0:1 | "
         "3:.5 r:.5 5:.5 r:.5 7:.5 6#:.5 7:1 | 9:.5 7:.5 4:.5 2:.5 0:2 | "
         "5:.5 r:.5 7:.5 r:.5 9:.5 8:.5 9:1 | 8b:.5 r:.5 7:.5 5:.5 3:1 1b:1 | "
         "4:.5 6#:.5 8:.5 10:.5 8:.5 6#:.5 4:1 | 3:.5 r:.5 1:.5 r:.5 -1#:1 r:1")
FAC_A_CH = "i:4 i:4 iv:4 i:4 bVI:4 bII:4 V7:4 V7:4"
FAC_B = ("2:.75 4:.25 6:.5 4:.5 9:1 r:1 | 8:.75 6:.25 3:.5 6:.5 8:1 r:1 | 7:.75 5:.25 3:.5 5:.5 7:.5 8:.5 9:1 | "
         "8:1 6#:1 4:2 | 2:.75 4:.25 6:.5 4:.5 9:1 r:1 | 8:.75 6:.25 3:.5 6:.5 8:1 r:1 | "
         "9:.5 7:.5 5:.5 7:.5 9:.5 10:.5 12:1 | 11:.5 10:.5 8:.5 6#:.5 4:1 r:1")
FAC_B_CH = "bIII:4 bVII:4 iv:4 V7:4 bIII:4 bVII:4 bVI:4 V7:4"


def world5_factory():
    bpm = 96
    s = Song("world5_factory", bpm, 4, 24, tonic="C4", scale="minor", seed=707, reverb_decay=1.6, humanize=0.002)
    s.bus("lead", gain_db=0, pan=-0.05, reverb=0.15)
    s.bus("clar", gain_db=-3, pan=0.3, reverb=0.2)
    s.bus("brass", gain_db=-6, pan=-0.25, reverb=0.2)
    s.bus("ost", gain_db=-3, reverb=0.05, eq=[("hp", 40)])
    s.bus("pad", gain_db=-10, reverb=0.3)
    s.bus("perc", gain_db=-5, reverb=0.12)
    clock = {"tick": "x.o.x.o.x.o.x.o.", "kick": "x...x...x...x...", "steam": "....x.......x...",
             "tick#hi": "..x...x...x...x."}
    clock_b = {"tick": "xoxoxoxoxoxoxoxo", "kick": "x...x..xx...x...", "steam": "....x.......x...",
               "ratchet": "..........x.x.x.", "wood": "x.....x.....x..."}
    params = {"tick#hi": {"pitch": 1.5}}
    for sec, bar0 in enumerate((0, 8, 16)):
        st = s.bar(bar0)
        is_b = sec == 1
        ch = s.chords(FAC_B_CH if is_b else FAC_A_CH, st)
        s.bassline("ost", "bassoon", ch, "R:.5 8:.5 5:.5 8:.5 R:.5 8:.5 5:.5 b7:.5", octave_root=36, vel=0.75,
                   legato=0.45)
        s.pad("pad", "strings", ch, lo=55, hi=70, nv=3, vel=0.5)
        if is_b:
            s.melody("clar", "clarinet", FAC_B, st, vel=0.85, octave=0)
            s.pad("brass", "brass", ch, lo=55, hi=70, nv=3, vel=0.5, rhythm=(4.0, [(0, 0.4), (2.5, 0.4)]))
            for b in range(8):
                s.drums("perc", clock_b, bar0 + b, params=params)
        else:
            s.melody("lead", "bassoon", FAC_A, st, vel=0.9, octave=0)
            if sec == 2:
                s.melody("clar", "clarinet", FAC_A, st, vel=0.6, octave=1)
                s.pad("brass", "brass", ch, lo=48, hi=64, nv=3, vel=0.55, rhythm=(4.0, [(0, 0.3), (3.5, 0.3)]))
            for b in range(8):
                s.drums("perc", clock if sec == 0 else clock_b, bar0 + b, params=params)
        for b in (1, 3, 5, 7):
            s.hit("perc", "anvil", s.bar(bar0 + b) + 3.0, 0.45, pan=0.4, pitch=0.9)
    return s


# ---------------------------------------------------------------------------
# 8. boss_theme — D minor, 168 bpm, urgent
# ---------------------------------------------------------------------------
BOSS_A = ("7:1 7:.5 7:.5 9:1 7:1 | 11:1.5 9:.5 7:2 | 9:1 9:.5 9:.5 12:1 9:1 | 8:1.5 10:.5 13b:2 | "
          "7:.5 9:.5 11:.5 9:.5 14:1 11:1 | 12:1 11:.5 9:.5 11:2 | 12:1 11:1 9:1 7:1 | 8:1 6:1 4:2")
BOSS_A_CH = "i:8 bVI:4 bVII:4 i:8 bVI:4 V:4"
BOSS_B = ("10:2 12:1 10:1 | 11:3 9:1 | 9:2 12:2 | 13b:2 11:1 9:1 | 10:1 12:1 14:2 | 14:1.5 11:.5 9:2 | "
          "10:1 8b:1 12:2 | 13:2 11:2")
BOSS_B_CH = "iv:4 i:4 bVI:4 bIII:4 iv:4 i:4 bII:4 V:4"
_M = [b.strip() for b in MAIN_A.split("|")]
BOSS_C = " | ".join([_M[0], _M[1].replace("-3:.5", "r:.5"), _M[0],
                     "3:.75 2:.25 1:.5 -1:.5 0:2", "5:4", "6b:4", "6:2 4:2", "1:2 -1:2"])
BOSS_C_CH = "i:4 V7:2 i:2 i:4 V7:2 i:2 bVI:4 bVII:4 V:8"


def boss_theme():
    bpm = 168
    s = Song("boss_theme", bpm, 4, 40, tonic="D4", scale="harmonic_minor", seed=808, reverb_decay=1.6, humanize=0.003)
    s.bus("lead", gain_db=-1, reverb=0.15)
    s.bus("brass", gain_db=-2, pan=-0.2, reverb=0.2)
    s.bus("str", gain_db=-6, pan=0.25, reverb=0.15)
    s.bus("pad", gain_db=-8, reverb=0.3)
    s.bus("bass", gain_db=-2, reverb=0.02, eq=[("hp", 35)])
    s.bus("drums", gain_db=-2, reverb=0.1)
    drive = {"kick": "x.x...x.x.x...x.", "snare": "....x.......x...", "hat": "x-x-x-x-x-x-x-x-"}
    drive2 = {"kick": "x.xxx.x.x.xxx.x.", "snare": "....x..-....x.x.", "hat": "x-x-x-x-x-x-x-x-",
              "ohat": "..............x."}
    gallop = [0, 1, 2, 1, 0, 1, 2, 3]
    plan = [("A", 0), ("A2", 8), ("B", 16), ("C", 24), ("A3", 32)]
    for name, bar0 in plan:
        st = s.bar(bar0)
        chs = {"A": BOSS_A_CH, "A2": BOSS_A_CH, "A3": BOSS_A_CH, "B": BOSS_B_CH, "C": BOSS_C_CH}[name]
        ch = s.chords(chs, st)
        s.arp("str", "strings", ch, gallop, step=0.25, lo=62, hi=81, vel=0.7, legato=0.6)
        s.bassline("bass", "pick_bass", ch, "R:.5 8:.5 R:.5 8:.5 R:.5 8:.5 R:.5 5:.5", octave_root=38, vel=0.85,
                   legato=0.7)
        s.pad("pad", "choir" if name in ("B", "C") else "strings", ch, lo=55, hi=74, nv=4, vel=0.55)
        if name.startswith("A"):
            oct_ = {"A": -1, "A2": 0, "A3": 0}[name]
            s.melody("lead", "saw_lead", BOSS_A, st, vel=0.85, octave=oct_)
            if name != "A":
                s.melody("brass", "brass", BOSS_A, st, vel=0.65, octave=-1)
            s.pad("brass", "brass", ch, lo=50, hi=65, nv=3, vel=0.6, rhythm=(4.0, [(0, 0.4), (1.5, 0.4), (3, 0.3)]))
            for b in range(8):
                s.drums("drums", drive if name == "A" else drive2, bar0 + b)
        elif name == "B":
            s.melody("brass", "brass", BOSS_B, st, vel=0.8, octave=-1)
            s.melody("lead", "saw_lead", BOSS_B, st, vel=0.5, octave=-1)
            for b in range(8):
                s.drums("drums", drive, bar0 + b)
        else:
            s.melody("brass", "brass", BOSS_C, st, vel=0.85)
            for b in range(8):
                s.hit("drums", "timpani", s.bar(bar0 + b), 0.8, pitch=73.4)
                s.drums("drums", {"kick": "x...x...x...x...", "hat": "x.x.x.x.x.x.x.x."}, bar0 + b)
            snare_roll(s, "drums", s.bar(bar0 + 7), 4.0, 0.25, 1.0)
        s.hit("drums", "crash", st, 0.9)
        if name in ("A", "A2", "B"):
            fill_toms(s, "drums", bar0 + 7, (2, 4), pitches=(200, 160, 130, 100))
    return s


# ---------------------------------------------------------------------------
# 9. final_theme — Director Zero: C minor, 132 bpm, Zero motif + MAIN theme
# ---------------------------------------------------------------------------
ZERO = ("4:.5 4:.5 5:1 4:1 1b:.5 0:.5 | 3:1 5:1 8b:2 | 4:.5 4:.5 5:1 4:1 1b:.5 0:.5 | 6:1 4:1 1:2 | "
        "11:.5 11:.5 12:1 11:1 8b:.5 7:.5 | 10:1 12:1 15b:2 | 12:1 9:1 7:2 | 13:1 11:1 8:2")
ZERO_CH = "i:4 bII:4 i:4 V:4 i:4 bII:4 bVI:4 V:4"


def final_theme():
    bpm = 132
    s = Song("final_theme", bpm, 4, 32, tonic="C4", scale="harmonic_minor", seed=909, reverb_decay=2.6,
             humanize=0.003)
    s.bus("lead", gain_db=-1, reverb=0.25)
    s.bus("brass", gain_db=-1, pan=-0.15, reverb=0.25)
    s.bus("organ", gain_db=-7, pan=0.2, reverb=0.35)
    s.bus("choir", gain_db=-4, reverb=0.45)
    s.bus("str", gain_db=-7, pan=0.25, reverb=0.25)
    s.bus("bass", gain_db=-2, reverb=0.03, eq=[("hp", 32)])
    s.bus("drums", gain_db=-3, reverb=0.15)
    march = {"kick": "x.......x.x.....", "snare": "....x.......x...", "hat": "x.x.x.x.x.x.x.x."}
    epic = {"kick": "x.x.....x.x.x...", "snare": "....x.......x..x", "hat": "x-x-x-x-x-x-x-x-",
            "ohat": "......o.......o."}
    ost = [0, 2, 1, 2, 0, 2, 1, 3]
    plan = [("Z", 0), ("Mmin", 8), ("Mmaj", 16), ("Z2", 24)]
    for name, bar0 in plan:
        st = s.bar(bar0)
        if name.startswith("Z"):
            ch = s.chords(ZERO_CH, st)
            s.melody("brass", "brass", ZERO, st, vel=0.85, octave=-1)
            s.pad("organ", "organ", ch, lo=48, hi=67, nv=4, vel=0.6)
            if name == "Z2":
                s.melody("lead", "saw_lead", ZERO, st, vel=0.6)
                s.pad("choir", "choir", ch, lo=60, hi=76, nv=3, vel=0.6)
        elif name == "Mmin":
            ch = s.chords(MAIN_CH_MINOR, st)
            s.melody("lead", "saw_lead", MAIN_A, st, vel=0.85, octave=1)
            s.melody("brass", "brass", MAIN_A, st, vel=0.6)
            s.pad("choir", "choir", ch, lo=55, hi=72, nv=3, vel=0.55)
        else:  # triumphant parallel major
            ch = s.chords(MAIN_CH, st)
            s.melody("brass", "brass", MAIN_A, st, vel=0.9, scale="major")
            s.melody("lead", "saw_lead", MAIN_A, st, vel=0.7, octave=1, scale="major")
            s.pad("choir", "choir", ch, lo=60, hi=79, nv=4, vel=0.7)
            s.pad("organ", "organ", ch, lo=48, hi=67, nv=4, vel=0.45)
        s.arp("str", "strings", ch, ost, step=0.5, lo=60, hi=79, vel=0.7, legato=0.7)
        s.bassline("bass", "pick_bass", ch, "R:1 R:.5 R:.5 8:1 R:1", octave_root=36, vel=0.85, legato=0.8)
        for b in range(8):
            s.drums("drums", march if name == "Z" else epic, bar0 + b)
            if b % 2 == 0:
                s.hit("drums", "timpani", s.bar(bar0 + b), 0.75, pitch=65.4)
        s.hit("drums", "crash", st, 0.9)
        fill_toms(s, "drums", bar0 + 7, (3, 4), pitches=(170, 140, 110, 90))
    return s


# ---------------------------------------------------------------------------
# 10. victory_jingle — F major fanfare (not looped)
# ---------------------------------------------------------------------------
def victory_jingle():
    bpm = 140
    s = Song("victory_jingle", bpm, 4, 3, tonic="F4", scale="major", seed=1010, loop=False, tail=3.5, max_len=6.4,
             reverb_decay=1.8, humanize=0.0, target_rms_db=-15)
    s.bus("lead", gain_db=0, reverb=0.2)
    s.bus("brass", gain_db=-1, pan=-0.15, reverb=0.25)
    s.bus("bells", gain_db=-7, pan=0.3, reverb=0.35)
    s.bus("pad", gain_db=-6, reverb=0.35)
    s.bus("bass", gain_db=-3, reverb=0.03)
    s.bus("drums", gain_db=-4, reverb=0.15)
    fan = "0:.333 0:.333 0:.334 2:.5 4:.5 7:1.5 4:.5 | 5:.667 4:.333 5:.667 6:.333 7:4 r:2"
    s.melody("lead", "pulse_lead", fan, 0, vel=0.85, octave=0, check_bar=0)
    s.melody("brass", "brass", fan, 0, vel=0.75, octave=-1, check_bar=0)
    s.harmony("brass", "brass", fan, 0, steps=-2, vel=0.55, check_bar=0)
    ch = s.chords("I:4 IV:1 V:1 I:6", 0)
    s.pad("pad", "strings", ch, lo=53, hi=72, nv=4, vel=0.7)
    s.bassline("bass", "pick_bass", ch[:3], "R:1 5:1 8:1 5:1", octave_root=41, vel=0.85)
    s.note("bass", "pick_bass", 29 + 12, 6, 0.95, 0.9)
    s.note("bass", "sub_bass", 29, 6, 4.0, 0.7)
    for j, d in enumerate((0, 2, 4, 7, 9, 11, 14)):
        s.note("bells", "glock", s.tonic + 12 + [0, 4, 7, 12, 16, 19, 24][j], 6 + j * 0.125, 0.5, 0.6)
    snare_roll(s, "drums", 0, 4, 0.25, 0.8)
    s.hit("drums", "kick", 4, 0.9)
    s.hit("drums", "kick", 5, 0.9)
    s.hit("drums", "snare", 5, 0.9)
    s.hit("drums", "kick", 6, 1.0)
    s.hit("drums", "crash", 6, 1.0)
    s.hit("drums", "timpani", 6, 0.9, pitch=87.3)
    return s


# ---------------------------------------------------------------------------
# 11. ending_theme — slow warm reprise, F major, 72 bpm
# ---------------------------------------------------------------------------
def ending_theme():
    bpm = 72
    s = Song("ending_theme", bpm, 4, 20, tonic="F4", scale="major", seed=1111, reverb_decay=2.8, humanize=0.01,
             target_rms_db=-17)
    s.bus("flute", gain_db=0, pan=0.1, reverb=0.35)
    s.bus("piano", gain_db=-3, pan=-0.15, reverb=0.3)
    s.bus("str", gain_db=-4, reverb=0.4)
    s.bus("cello", gain_db=-3, pan=-0.2, reverb=0.35)
    s.bus("bass", gain_db=-5, reverb=0.1, eq=[("hp", 35)])
    s.bus("bells", gain_db=-12, pan=0.35, reverb=0.5)
    piano_arp = [0, 2, 3, 2, 1, 2, 3, 2]
    # A: MAIN on flute
    ch = s.chords(MAIN_CH, 0)
    s.melody("flute", "flute", MAIN_A, 0, vel=0.8, octave=1)
    s.arp("piano", "piano", ch, piano_arp, step=0.5, lo=53, hi=77, vel=0.5, legato=1.6)
    s.pad("str", "strings", ch, lo=55, hi=72, nv=3, vel=0.45)
    s.bassline("bass", "upright", ch, "R:2 5:2", octave_root=36, vel=0.6, legato=1.0)
    # B: MAIN_B on cello-ish strings with flute descant
    chb = s.chords(MAIN_B_CH, s.bar(8))
    s.melody("cello", "strings", MAIN_B, s.bar(8), vel=0.95, octave=-1)
    s.melody("flute", "flute", MAIN_B, s.bar(8), vel=0.45, octave=1, legato=0.9)
    s.arp("piano", "piano", chb, piano_arp, step=0.5, lo=53, hi=77, vel=0.5, legato=1.6)
    s.pad("str", "strings", chb, lo=57, hi=76, nv=4, vel=0.55)
    s.bassline("bass", "upright", chb, "R:2 5:2", octave_root=36, vel=0.6, legato=1.0)
    # A': second half of MAIN on piano + strings, gentle bells
    last = " | ".join(MAIN_A.split("|")[4:])
    cha = s.chords("I:4 V7:2 I:2 IV:2 ii:2 V7:2 Vsus4:2", s.bar(16))
    s.melody("piano", "piano", last, s.bar(16), vel=0.75, octave=1)
    s.melody("str", "strings", last, s.bar(16), vel=0.5, octave=0)
    s.arp("piano", "piano", cha, [0, 2, 1, 2], step=1.0, lo=48, hi=70, vel=0.4, legato=1.5)
    s.pad("str", "strings", cha, lo=53, hi=69, nv=3, vel=0.4)
    s.bassline("bass", "upright", cha, "R:2 5:2", octave_root=36, vel=0.6, legato=1.0)
    for b in (0, 4, 8, 12, 16):
        s.note("bells", "bell", s.tonic + 24, s.bar(b), 2.0, 0.4)
    return s


# ---------------------------------------------------------------------------
# 12. credits_theme — upbeat reprise, G major, 126 bpm
# ---------------------------------------------------------------------------
CREDIT_C = ("7:1 5:1 4:1 2:1 | 3:1.5 2:.5 0:2 | 1:1 3:1 5:1 7:1 | 6:2 4:2 | "
            "7:1 9:1 8:1 7:1 | 5:1.5 4:.5 3:1 5:1 | 4:.5 5:.5 4:.5 2:.5 1:1 4:1 | 4:3 r:1")
CREDIT_C_CH = "I:4 IV:4 ii:4 V:4 vi:4 IV:4 I:2 V:2 V7:4"


def credits_theme():
    bpm = 126
    s = Song("credits_theme", bpm, 4, 32, tonic="G4", scale="major", seed=1212, reverb_decay=1.8)
    s.bus("lead", gain_db=0, reverb=0.18)
    s.bus("brass", gain_db=-3, pan=-0.2, reverb=0.22)
    s.bus("box", gain_db=-4, pan=0.3, reverb=0.3)
    s.bus("ep", gain_db=-8, pan=-0.3, reverb=0.2)
    s.bus("pad", gain_db=-9, reverb=0.3)
    s.bus("bass", gain_db=-2, reverb=0.02, eq=[("hp", 35)])
    s.bus("drums", gain_db=-3, reverb=0.08)
    groove = {"kick": "x.....x...x.....", "snare": "....x.......x...", "hat": "x-x-x-x-x-x-x-x-",
              "tamb": "....x.......x..."}
    groove2 = {"kick": "x.....x.x.x.....", "snare": "....x.......x..-", "hat": "x-o-x-o-x-o-x-o-",
               "ohat": "..o...o...o...o.", "tamb": "..x...x...x...x."}
    plan = [("A", 0), ("B", 8), ("C", 16), ("A2", 24)]
    for name, bar0 in plan:
        st = s.bar(bar0)
        if name in ("A", "A2"):
            ch = s.chords(MAIN_CH, st)
            s.melody("lead", "pulse_lead", MAIN_A, st, vel=0.85, octave=0 if name == "A" else 1)
            if name == "A2":
                s.melody("brass", "brass", MAIN_A, st, vel=0.7)
                s.melody("box", "glock", MAIN_A, st, vel=0.45, octave=1)
            bpat = "R:.75 R:.25 5:.5 8:.5 R:.5 8:.5 5:.5 A:.5"
        elif name == "B":
            ch = s.chords(CANDY_A_CH, st)
            s.melody("box", "music_box", CANDY_A, st, vel=0.85, octave=0)
            s.harmony("lead", "flute", CANDY_A, st, steps=-2, vel=0.5)
            bpat = "R:1 5:1 8:1 5:.5 A:.5"
        else:
            ch = s.chords(CREDIT_C_CH, st)
            s.melody("brass", "brass", CREDIT_C, st, vel=0.85)
            s.harmony("lead", "pulse_lead", CREDIT_C, st, steps=2, vel=0.5)
            bpat = "R:.5 R:.5 8:.5 R:.5 5:.5 R:.5 8:.5 5:.5"
        s.pad("ep", "epiano", ch, lo=57, hi=76, nv=4, vel=0.55, rhythm=(2.0, [(0, 0.4), (0.75, 0.4), (1.5, 0.3)]))
        s.pad("pad", "strings", ch, lo=55, hi=74, nv=4, vel=0.5)
        s.bassline("bass", "pick_bass", ch, bpat, octave_root=31, vel=0.85)
        for b in range(8):
            s.drums("drums", groove if name in ("A", "B") else groove2, bar0 + b)
        s.hit("drums", "crash", st, 0.8)
        fill_toms(s, "drums", bar0 + 7, (3, 4))
    return s


TRACKS = {
    "menu_theme": menu_theme,
    "hub_festival": hub_festival,
    "world1_workshop": world1_workshop,
    "world2_candy": world2_candy,
    "world3_gravity": world3_gravity,
    "world4_carnival": world4_carnival,
    "world5_factory": world5_factory,
    "boss_theme": boss_theme,
    "final_theme": final_theme,
    "victory_jingle": victory_jingle,
    "ending_theme": ending_theme,
    "credits_theme": credits_theme,
}
