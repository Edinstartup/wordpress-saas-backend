#!/usr/bin/env python3
"""Procedural environment prop library for "Caki & Defko: The Broken Dimensions".

Builds every prop listed in props/ (nature, architecture, props, mechanical,
gameplay, themed sets), exports one .glb per asset, saves the editable
source .blend, then re-imports every .glb to verify triangle counts, bounds,
origins and materials, writes props_manifest.json and renders contact sheets.

Run (from anywhere; only the `bpy` module is required):

    python3 game/tools/blender/props_library.py              # everything
    python3 game/tools/blender/props_library.py --only barrel crate
    python3 game/tools/blender/props_library.py --skip-verify
    python3 game/tools/blender/props_library.py --list

Outputs (paths relative to game/):
    assets/environments/props/<asset>.glb
    assets/environments/props/props_manifest.json
    assets/source/blend/props_library.blend
    documentation/screenshots/props_contact_sheet.png (+ _2, _3 ...)

Deterministic: every asset uses a random seed derived from its name (crc32),
and the scene is reset on each run.  Note: --only rebuilds the .blend with just
the selected assets and rewrites the manifest for those only; do a full run
before committing.
"""

import argparse
import json
import os
import shutil
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)

from props import pipeline  # noqa: E402
from props.registry import ASSETS  # noqa: E402
from props import nature, architecture, items, mechanical, gameplay, themed  # noqa: E402,F401

OUT_DIR = os.path.join(GAME, "assets", "environments", "props")
BLEND = os.path.join(GAME, "assets", "source", "blend", "props_library.blend")
SHOTS = os.path.join(GAME, "documentation", "screenshots")
FONT = os.path.join(GAME, "assets", "fonts", "Nunito.ttf")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", nargs="*", help="asset names to build")
    ap.add_argument("--skip-verify", action="store_true")
    ap.add_argument("--no-render", action="store_true", help="verify without contact sheets")
    ap.add_argument("--list", action="store_true")
    args = ap.parse_args(argv)
    if args.list:
        for n, i in ASSETS.items():
            print("%-28s %-8s %-8s %s" % (n, i["category"], i["budget"], i["origin"]))
        return 0
    names = args.only or None
    if names:
        unknown = [n for n in names if n not in ASSETS]
        if unknown:
            print("Unknown assets:", unknown)
            return 2
    t0 = time.time()
    print("Building %d assets..." % (len(names) if names else len(ASSETS)))
    pipeline.build_all(OUT_DIR, BLEND, names)
    if args.skip_verify:
        print("Done (no verification) in %.1fs" % (time.time() - t0))
        return 0
    print("Verifying exported .glb files...")
    thumbs = tempfile.mkdtemp(prefix="props_thumbs_")
    manifest, problems = pipeline.verify(OUT_DIR, thumbs, names)
    with open(os.path.join(OUT_DIR, "props_manifest.json"), "w") as f:
        json.dump(manifest, f, indent=2)
    if not args.no_render:
        os.makedirs(SHOTS, exist_ok=True)
        sheets = pipeline.contact_sheets(manifest, thumbs, os.path.join(thumbs, "sheet"),
                                         per_sheet=40, cols=8, font_path=FONT)
        for i, s in enumerate(sheets):
            dst = os.path.join(SHOTS, "props_contact_sheet.png" if i == 0 else "props_contact_sheet_%d.png" % (i + 1))
            shutil.copy(s, dst)
            print("  sheet:", dst)
    shutil.rmtree(thumbs, ignore_errors=True)
    total = sum(e["triangles"] for e in manifest)
    print("%d assets, %d triangles total, %.1fs" % (len(manifest), total, time.time() - t0))
    if problems:
        print("PROBLEMS:")
        for p in problems:
            print("  -", p)
        return 1
    print("All assets passed origin and budget checks.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
