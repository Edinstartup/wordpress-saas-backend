#!/usr/bin/env python3
"""Render every audio asset for "Ćaki & Defko: The Broken Dimensions".

All audio is original and procedurally synthesised (numpy only, see audio/), rendered
deterministically with fixed seeds.  Outputs (44.1 kHz):
  assets/audio/music/*.ogg     stereo OGG Vorbis q5, seamless loops (except victory_jingle)
  assets/audio/ambience/*.ogg  stereo OGG Vorbis q5, seamless loops
  assets/audio/sfx/*.wav       16-bit mono WAV, -3 dBFS peak
  assets/audio/voice/*.wav     16-bit mono WAV, -3 dBFS peak

Usage:
  python3 tools/generation/generate_audio.py              # everything
  python3 tools/generation/generate_audio.py --only music # or ambience / sfx / voice / a name
  python3 tools/generation/generate_audio.py --jobs 4 --overview
"""
from __future__ import annotations

import argparse
import multiprocessing as mp
import os
import sys
import time
import zlib

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from audio import ambience as A  # noqa: E402
from audio import catalog as C  # noqa: E402
from audio import music_tracks as M  # noqa: E402
from audio import sfx as S  # noqa: E402
from audio import voice as V  # noqa: E402
from audio.synth import SR, fade, normalize, write_ogg, write_wav16  # noqa: E402

GAME = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(GAME, "assets", "audio")


def seed_of(name: str) -> int:
    return zlib.crc32(name.encode("utf-8"))


def job_music(name):
    t = time.time()
    song = M.TRACKS[name]()
    x = song.render(report=True)
    write_ogg(os.path.join(OUT, "music", name + ".ogg"), x, quality=5)
    bar_s = 60.0 / song.bpm * song.bar_beats
    np.save(os.path.join(_tmpdir(), name + ".npy"), x.astype(np.float32)) if _want_overview() else None
    return name, x.shape[1] / SR, time.time() - t, bar_s


def job_ambience(name):
    t = time.time()
    x = A.render_ambience(name, seed_of(name))
    write_ogg(os.path.join(OUT, "ambience", name + ".ogg"), x, quality=5)
    return name, x.shape[1] / SR, time.time() - t, None


def job_sfx(name):
    t = time.time()
    fn, _ = S.SFX[name]
    x = S.finalize(fn(np.random.default_rng(seed_of(name))), loop=name in S.LOOPING_SFX)
    write_wav16(os.path.join(OUT, "sfx", name + ".wav"), x, seed=seed_of(name))
    return name, len(x) / SR, time.time() - t, None


def job_voice(name):
    t = time.time()
    char, emo = name.split("_", 1)
    x = V.reaction(char, emo, np.random.default_rng(seed_of(name)))
    x = fade(x, 0.002, 0.02)
    x = normalize(x, -3.0)
    write_wav16(os.path.join(OUT, "voice", name + ".wav"), x, seed=seed_of(name))
    return name, len(x) / SR, time.time() - t, None


def _tmpdir():
    d = os.environ.get("AUDIO_OVERVIEW_TMP", "")
    return d


def _want_overview():
    return bool(os.environ.get("AUDIO_OVERVIEW_TMP"))


def _run(job, args):
    return job(*args)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", nargs="*", default=None, help="categories (music ambience sfx voice) or asset names")
    ap.add_argument("--jobs", type=int, default=max(1, min(4, os.cpu_count() or 1)))
    ap.add_argument("--overview", action="store_true", help="write a waveform/spectrogram PNG of some music")
    args = ap.parse_args()

    for sub in ("music", "ambience", "sfx", "voice"):
        os.makedirs(os.path.join(OUT, sub), exist_ok=True)

    work = []
    for name, typ, _, _, _ in C.entries():
        if args.only and typ not in args.only and name not in args.only:
            continue
        job = {"music": job_music, "ambience": job_ambience, "sfx": job_sfx, "voice": job_voice}[typ]
        work.append((typ, name, job))

    overview_tmp = None
    if args.overview:
        overview_tmp = os.path.join(HERE, ".overview_tmp")
        os.makedirs(overview_tmp, exist_ok=True)
        os.environ["AUDIO_OVERVIEW_TMP"] = overview_tmp

    t0 = time.time()
    # heavy jobs (music) first so the pool stays busy
    order = {"music": 0, "ambience": 1, "voice": 2, "sfx": 3}
    work.sort(key=lambda w: order[w[0]])
    results = []
    if args.jobs > 1 and len(work) > 1:
        ctx = mp.get_context("fork") if hasattr(os, "fork") else mp.get_context()
        with ctx.Pool(args.jobs) as pool:
            futs = [(typ, pool.apply_async(_run, (job, (name,)))) for typ, name, job in work]
            for typ, f in futs:
                results.append((typ,) + f.get())
    else:
        for typ, name, job in work:
            results.append((typ,) + job(name))

    total = time.time() - t0
    by_type = {}
    for typ, name, dur, el, _ in results:
        by_type.setdefault(typ, []).append((name, dur, el))
    for typ in ("music", "ambience", "sfx", "voice"):
        if typ in by_type:
            items = by_type[typ]
            print(f"{typ:9s}: {len(items):3d} files, {sum(d for _, d, _ in items):7.1f} s audio, "
                  f"{sum(e for _, _, e in items):6.1f} s cpu")
    print(f"generated {len(results)} files in {total:.1f} s wall time (jobs={args.jobs})")

    if args.overview and overview_tmp:
        from audio.overview import render_overview
        rows = []
        for typ, name, dur, el, bar_s in results:
            p = os.path.join(overview_tmp, name + ".npy")
            if typ == "music" and name in ("menu_theme", "world4_carnival", "boss_theme", "final_theme") and \
                    os.path.exists(p):
                rows.append((name, np.load(p), bar_s))
        if rows:
            path = os.path.join(HERE, "audio_overview.png")
            render_overview(rows, path)
            print("overview:", path)
        for f in os.listdir(overview_tmp):
            os.remove(os.path.join(overview_tmp, f))
        os.rmdir(overview_tmp)


if __name__ == "__main__":
    main()
