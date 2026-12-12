#!/usr/bin/env python3
"""Verify generated audio assets and write assets/audio/audio_manifest.json.

Checks per file: exists, decodes, sample rate, channel count, duration window, peak
level window, no NaN/Inf, no clipped samples, and for loops: boundary continuity
(jump between last and first sample compared with the file's own sample-to-sample
statistics) and RMS match between the first and last 250 ms.
Exit code 1 if any check fails.
"""
from __future__ import annotations

import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from audio import catalog as C  # noqa: E402
from audio.synth import SR, read_audio  # noqa: E402

GAME = os.path.abspath(os.path.join(HERE, "..", ".."))
AUDIO = os.path.join(GAME, "assets", "audio")

# (min_s, max_s, min_peak_db, max_peak_db, channels)
RULES = {
    "music": (45.0, 90.0, -6.0, -0.1, 2),
    "music_jingle": (5.0, 7.0, -6.0, -0.1, 2),
    "music_long": (60.0, 90.0, -8.0, -0.1, 2),
    "ambience": (20.0, 40.0, -20.0, -6.0, 2),
    "sfx": (0.02, 3.5, -3.5, -2.5, 1),
    "voice": (0.15, 1.6, -3.5, -2.5, 1),
}


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def check_loop(x, rms_tol=6.0):
    """Return (ok, message) for loop-boundary continuity.

    The sample jump across the seam must look like an ordinary sample step, and the
    loudness either side of the seam must be comparable (music gets a wider tolerance
    because a bar ending on a rest legitimately differs from a downbeat)."""
    m = x.astype(np.float64)
    jump = np.max(np.abs(m[:, 0] - m[:, -1]))
    d = np.abs(np.diff(m, axis=1))
    typical = float(np.percentile(d, 99.9))
    ok_jump = jump <= max(typical * 1.5, 0.01)
    w = int(0.25 * SR)
    a, b = rms_db(m[:, :w]), rms_db(m[:, -w:])
    quiet = max(a, b) < -50
    ok_rms = quiet or abs(a - b) <= rms_tol
    msg = f"jump {jump:.4f} (p99.9 step {typical:.4f}), rms head/tail {a:.1f}/{b:.1f} dB"
    return ok_jump and ok_rms, msg


def main():
    manifest = []
    failures = []
    for name, typ, rel, loop, desc in C.entries():
        path = os.path.join(AUDIO, rel)
        if not os.path.exists(path):
            failures.append(f"{rel}: MISSING")
            continue
        try:
            x, sr = read_audio(path)
        except Exception as e:  # pragma: no cover
            failures.append(f"{rel}: decode error {e}")
            continue
        x = np.asarray(x, dtype=np.float64)
        dur = x.shape[1] / sr
        peak = float(np.max(np.abs(x))) if x.size else 0.0
        peak_db = 20 * np.log10(peak + 1e-12)
        rule = typ
        if name == "victory_jingle":
            rule = "music_jingle"
        elif name in ("ending_theme", "credits_theme"):
            rule = "music_long"
        mn, mx, pmin, pmax, ch = RULES[rule]
        probs = []
        if sr != SR:
            probs.append(f"sample rate {sr}")
        if rel.endswith(".wav") and x.shape[0] != ch:
            probs.append(f"{x.shape[0]} channels (want {ch})")
        if not np.all(np.isfinite(x)):
            probs.append("NaN/Inf samples")
        if not (mn <= dur <= mx):
            probs.append(f"duration {dur:.2f}s outside [{mn},{mx}]")
        if not (pmin <= peak_db <= pmax):
            probs.append(f"peak {peak_db:.2f} dBFS outside [{pmin},{pmax}]")
        clipped = int(np.sum(np.abs(x) >= 0.9999))
        if clipped:
            probs.append(f"{clipped} clipped samples")
        loop_msg = ""
        if loop:
            ok, loop_msg = check_loop(x, 12.0 if typ == "music" else 6.0)
            if not ok:
                probs.append("loop seam: " + loop_msg)
        else:
            # one-shots must start and end near silence (no clicks)
            edge = max(abs(x[:, 0]).max(), abs(x[:, -1]).max())
            if edge > 0.01:
                probs.append(f"edge sample {edge:.3f} (click risk)")
        if probs:
            failures.append(f"{rel}: " + "; ".join(probs))
        manifest.append({
            "name": name,
            "file": "res://assets/audio/" + rel,
            "type": typ,
            "duration_s": round(dur, 3),
            "peak_db": round(peak_db, 2),
            "loop": bool(loop),
            "description": desc,
            "license": C.LICENSE,
        })
        status = "OK  " if not probs else "FAIL"
        extra = f"  [{loop_msg}]" if loop and typ != "sfx" else ""
        print(f"{status} {rel:42s} {dur:7.2f}s  peak {peak_db:6.2f} dB  rms {rms_db(x):6.1f} dB{extra}")

    out = os.path.join(AUDIO, "audio_manifest.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)
    print(f"\nmanifest: {out} ({len(manifest)} entries)")
    if failures:
        print(f"\n{len(failures)} problem(s):")
        for p in failures:
            print("  - " + p)
        sys.exit(1)
    print("all checks passed")


if __name__ == "__main__":
    main()
