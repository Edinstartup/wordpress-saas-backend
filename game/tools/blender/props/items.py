"""Small/medium props: furniture, tools, lamps, signage, market stall."""

import math

from mathutils import Matrix, Vector

from .core import (arc_pts, box, catenary, circle_pts, cyl, ico, lathe, mrot, prism, ring_prism,
                   rng, sheet, sphere, spline, torus, tube)
from .registry import asset


# ---------------------------------------------------------------- shared helpers

def crate(size=1.0, loc=(0, 0, 0), panel="M_WoodWarm", frame="M_WoodDark", rotz=0.0, brace=True,
          banded=False):
    """Chunky cartoon crate: inset core, framed edges, diagonal braces."""
    R = mrot(0, 0, rotz)
    L = Vector(loc)
    s = size
    t = s * 0.12

    def P(x, y, z):
        return L + R @ Vector((x, y, z))
    rr = (0, 0, rotz)
    box(s * 0.94, s * 0.94, s * 0.94, P(0, 0, s * 0.03), panel, bevel=s * 0.03, segs=1, rot=rr)
    h = s / 2 - t / 2
    for a in (-1, 1):
        for b in (-1, 1):
            box(t, t, s, P(a * h, b * h, 0), frame, bevel=t * 0.3, segs=1, rot=rr)
            box(s, t, t, P(0, a * h, (b + 1) / 2 * (s - t)), frame, bevel=t * 0.3, segs=1, rot=rr)
            box(t, s - 2 * t, t, P(a * h, 0, (b + 1) / 2 * (s - t)), frame, bevel=t * 0.3, segs=1, rot=rr)
    if brace:
        diag = math.hypot(s - 2 * t, s - 2 * t)
        ang = 45
        for side in (-1, 1):
            box(diag * 0.95, t * 0.7, t * 0.8, P(0, side * (s / 2 - t * 0.2), s / 2), frame, bevel=t * 0.2,
                segs=1, rot=(0, ang * side, rotz), base=False)
            box(t * 0.7, diag * 0.95, t * 0.8, P(side * (s / 2 - t * 0.2), 0, s / 2), frame, bevel=t * 0.2,
                segs=1, rot=(ang * side, 0, rotz), base=False)
    if banded:
        for z in (0.25, 0.75):
            box(s * 1.02, s * 1.02, s * 0.06, P(0, 0, s * z - s * 0.03), "M_Steel_metal", bevel=s * 0.01,
                segs=1, rot=rr)


def wood_plank(size, loc, mat="M_WoodWarm", rot=None, segs=1):
    return box(*size, loc=loc, mat=mat, bevel=0.025, segs=segs, rot=rot)


# ---------------------------------------------------------------- props

@asset("barrel", category="props")
def barrel():
    lathe([(0, 0.0), (0.36, 0.0), (0.4, 0.04), (0.44, 0.25), (0.465, 0.5), (0.44, 0.75), (0.4, 0.96),
           (0.36, 1.0), (0.32, 1.0), (0.31, 0.96), (0, 0.96)], mat="M_WoodWarm", segs=24,
          rfunc=lambda a, z, r: r * (1 + 0.012 * math.cos(12 * a)), smooth=50)
    for z, rr in ((0.12, 0.425), (0.5, 0.47), (0.88, 0.425)):
        torus(rr, 0.03, (0, 0, z), "M_Iron_metal", seg=24, mseg=5, scale_minor=(0.6, 1.4))
    for x in (-0.12, 0.12):
        box(0.05, 0.6, 0.02, (x, 0, 0.955), "M_WoodDark", bevel=0.008, segs=1)
    cyl(0.04, 0.05, (0.0, -0.47, 0.5), "M_WoodDark", verts=8, rot=(90, 0, 0), bevel=0.01)


@asset("crate", category="props", notes="1 m crate.")
def crate_asset():
    crate(1.0)


@asset("bench", category="props", notes="1.8 m park bench facing -Y.")
def bench():
    for k in range(3):
        wood_plank((1.8, 0.14, 0.06), (0, -0.2 + k * 0.16, 0.45), "M_WoodWarm", segs=2)
    for k in range(2):
        wood_plank((1.8, 0.05, 0.13), (0, 0.24 + k * 0.03, 0.62 + k * 0.18), "M_WoodWarm", rot=(-12, 0, 0), segs=2)
    for x in (-0.75, 0.75):
        pts = spline([(x, -0.25, 0.0), (x, -0.22, 0.3), (x, -0.05, 0.43), (x, 0.2, 0.43), (x, 0.25, 0.6),
                      (x, 0.32, 0.95)], 3)
        tube(pts, 0.035, "M_Iron_metal", segs=6)
        tube(spline([(x, 0.25, 0.0), (x, 0.2, 0.25), (x, 0.1, 0.43)], 3), 0.035, "M_Iron_metal", segs=6)
        tube(spline([(x, -0.25, 0.43), (x, -0.32, 0.55), (x, -0.25, 0.62)], 3), 0.03, "M_Iron_metal", segs=6)
        sphere(0.05, (x, -0.25, 0.63), "M_Iron_metal", seg=8, rings=5)


@asset("table", category="props", notes="Round table, 1.2 m diameter.")
def table():
    cyl(0.62, 0.08, (0, 0, 0.72), "M_WoodWarm", verts=28, bevel=0.03, segs=2)
    cyl(0.56, 0.05, (0, 0, 0.68), "M_WoodDark", verts=20, bevel=0.015)
    lathe([(0.08, 0.06), (0.06, 0.2), (0.1, 0.35), (0.06, 0.5), (0.08, 0.68)], mat="M_WoodDark", segs=10)
    for a in (45, 135):
        box(0.75, 0.1, 0.08, (0, 0, 0), "M_WoodDark", bevel=0.03, segs=1, rot=(0, 0, a))
    for a in range(4):
        ang = math.radians(45 + 90 * a)
        sphere(0.06, (math.cos(ang) * 0.34, math.sin(ang) * 0.34, 0.05), "M_WoodDark", seg=8, rings=5)


@asset("chair", category="props", notes="Wooden chair facing -Y.")
def chair():
    box(0.5, 0.48, 0.07, (0, 0, 0.45), "M_WoodWarm", bevel=0.025, segs=2)
    for x in (-0.2, 0.2):
        for y in (-0.19, 0.19):
            cyl(0.03, 0.45, (x, y, 0), "M_WoodDark", verts=8, r2=0.025, bevel=0.0)
    for x in (-0.21, 0.21):
        cyl(0.03, 0.5, (x, 0.2, 0.5), "M_WoodDark", verts=8, bevel=0.0, rot=(-6, 0, 0))
    box(0.52, 0.06, 0.14, (0, 0.25, 0.92), "M_WoodWarm", bevel=0.03, segs=2, rot=(-6, 0, 0))
    for x in (-0.1, 0.0, 0.1):
        cyl(0.018, 0.4, (x, 0.22, 0.52), "M_WoodWarm", verts=6, bevel=0.0, rot=(-6, 0, 0))
    box(0.44, 0.04, 0.03, (0, -0.19, 0.18), "M_WoodDark", bevel=0.01, segs=1)


@asset("street_lamp", category="props", notes="3.2 m town lamp; bulb uses M_BulbWarm_emit.")
def street_lamp():
    lathe([(0.28, 0), (0.28, 0.1), (0.2, 0.18), (0.14, 0.4), (0, 0.4)], mat="M_Teal", segs=16)
    cyl(0.07, 2.4, (0, 0, 0.35), "M_TealDark", verts=10, r2=0.055, bevel=0.0)
    for z in (0.6, 1.6, 2.55):
        torus(0.08, 0.03, (0, 0, z), "M_Brass_metal", seg=12, mseg=5)
    tube(spline([(0, 0, 2.3), (0.25, 0, 2.55), (0.12, 0, 2.75), (0, 0, 2.7)], 3), 0.025, "M_TealDark", segs=6)
    cyl(0.16, 0.08, (0, 0, 2.72), "M_TealDark", verts=8, bevel=0.02)
    sphere(0.17, (0, 0, 3.0), "M_BulbWarm_emit", seg=12, rings=8, scale=(1, 1, 1.15))
    for a in range(4):
        ang = math.radians(45 + 90 * a)
        cyl(0.018, 0.48, (math.cos(ang) * 0.17, math.sin(ang) * 0.17, 2.78), "M_TealDark", verts=5, bevel=0.0)
    lathe([(0.3, 3.24), (0.28, 3.3), (0.08, 3.45), (0.03, 3.5), (0, 3.5)], mat="M_Teal", segs=8, smooth=20)
    lathe([(0, 3.23), (0.3, 3.23), (0, 3.24)], mat="M_TealDark", segs=8, cap=False)
    sphere(0.05, (0, 0, 3.53), "M_Brass_metal", seg=8, rings=5)


@asset("sign_post", category="props", notes="Wooden signpost with two arrow boards.")
def sign_post():
    cyl(0.08, 2.3, (0, 0, 0), "M_WoodDark", verts=8, bevel=0.02)
    cyl(0.12, 0.08, (0, 0, 2.3), "M_WoodDark", verts=8, r2=0.02, bevel=0.01)
    arrow = [(-0.55, -0.15), (0.4, -0.15), (0.6, 0.0), (0.4, 0.15), (-0.55, 0.15)]
    prism(arrow, 0.06, (0.35, -0.1, 1.9), "M_SunnyYellow", bevel=0.02, rot=(0, 3, 0))
    prism(arrow, 0.06, (-0.3, -0.1, 1.45), "M_Teal", bevel=0.02, rot=(0, -4, 180))
    prism([(-0.4, -0.13), (0.4, -0.13), (0.4, 0.13), (-0.4, 0.13)], 0.06, (0.0, 0.1, 1.05),
          "M_RoofTerracotta", bevel=0.02, rot=(0, 0, 90))
    for (x, z) in ((0.0, 1.9), (0.0, 1.45)):
        sphere(0.03, (x, -0.15, z), "M_Iron_metal", seg=6, rings=4)
    ico(0.18, (0.05, 0.1, 0.05), "M_Grass", sub=1, scale=(1.4, 1.2, 0.5), jitter=0.2, smooth=55)


@asset("flag_pole", category="props", notes="4.2 m pole with waving pennant flag.")
def flag_pole():
    lathe([(0.3, 0), (0.3, 0.15), (0.18, 0.25), (0, 0.25)], mat="M_StoneGrey", segs=12)
    cyl(0.05, 4.0, (0, 0, 0.2), "M_Iron_metal", verts=8, r2=0.04, bevel=0.0)
    sphere(0.1, (0, 0, 4.25), "M_Gold_metal", seg=10, rings=6)
    rows = []
    for i in range(10):
        x = 0.05 + 1.5 * i / 9
        row = []
        for k in range(5):
            z = 3.25 + 0.8 * k / 4
            zz = 3.65 + (z - 3.65) * (1 - 0.35 * x / 1.55)
            y = 0.12 * math.sin(x * 3.2) * (x / 1.5)
            row.append((x, y, zz))
        rows.append(row)
    sheet([list(reversed(r)) for r in rows], "M_FabricRed", solid=0.03, smooth=70)
    sphere(0.16, (0.65, 0.12 * math.sin(0.65 * 3.2) * (0.65 / 1.5), 3.65), "M_SunnyYellow", seg=12, rings=6,
           scale=(1, 0.28, 1))


@asset("banner_string", category="props", origin="custom",
       notes="6 m bunting along +X from the origin (left attachment point); hangs ~0.9 m below.")
def banner_string():
    pts = catenary((0, 0, 0), (6, 0, 0), 0.55, 24)
    tube(pts, 0.02, "M_Rope", segs=5)
    for p in (pts[0], pts[-1]):
        torus(0.06, 0.015, p + Vector((0, 0, 0.0)), "M_Iron_metal", seg=8, mseg=4, rot=(90, 0, 0))
    mats = ["M_FabricRed", "M_SunnyYellow", "M_Teal", "M_PetalPink", "M_FabricCream"]
    n = 13
    for i in range(n):
        t = (i + 0.5) / n
        x = 6 * t
        z = -0.55 * 4 * t * (1 - t)
        tri = [(-0.17, 0), (0.17, 0), (0, -0.38)]
        tri = list(reversed(tri))
        prism(tri, 0.02, (x, 0, z - 0.01), mats[i % len(mats)], bevel=0.006, segs=1,
              rot=(0, -math.degrees(math.atan((0.55 * 4 * (1 - 2 * t)) / 6)), 0))


@asset("book_stack", category="props", notes="Stack of 5 chunky books ~0.5 m.")
def book_stack():
    r = rng()
    z = 0.0
    covers = ["M_BookBlue", "M_FabricRed", "M_BookGreen", "M_SunnyYellow", "M_BookPurple"]
    for i in range(5):
        w = r.uniform(0.38, 0.48)
        d = r.uniform(0.28, 0.34)
        h = r.uniform(0.07, 0.11)
        rz = r.uniform(-14, 14)
        R = mrot(0, 0, rz)
        box(w, d, h, (0, 0, z), covers[i], bevel=0.015, segs=2, rot=(0, 0, rz))
        box(w * 0.94, d * 0.95, h * 0.76, (R @ Vector((0.015, -0.01, 0))) + Vector((0, 0, z + h * 0.12)),
            "M_Paper", bevel=0.005, segs=1, rot=(0, 0, rz))
        box(w * 0.08, d + 0.004, h * 0.4, (R @ Vector((-w * 0.38, 0, 0))) + Vector((0, 0, z + h * 0.3)),
            "M_Gold_metal", bevel=0.004, segs=1, rot=(0, 0, rz))
        z += h
    cyl(0.04, 0.12, (0.05, 0.02, z), "M_Paper", verts=10, bevel=0.01)
    sphere(0.025, (0.05, 0.02, z + 0.15), "M_BulbWarm_emit", seg=8, rings=5, scale=(1, 1, 1.6))


@asset("wrench", category="props", notes="Giant cartoon wrench (~1 m) lying flat.")
def wrench():
    rr = (90, 0, 0)
    box(0.7, 0.12, 0.06, (0, 0, 0.0), "M_Steel_metal", bevel=0.02, segs=2, rot=rr, base=False)
    # open jaw head (C-shape) at +X
    outer = arc_pts(0.2, math.radians(40), math.radians(320), 14)
    inner = arc_pts(0.09, math.radians(40), math.radians(320), 14)
    ring_prism(outer, inner, 0.08, (0.43, 0, 0), "M_Steel_metal", bevel=0.015, rot=(90, 0, 0), closed=False)
    torus(0.13, 0.05, (-0.45, 0, 0), "M_Steel_metal", seg=16, mseg=6)
    cyl(0.075, 0.42, (-0.28, 0, 0), "M_FabricRed", verts=10, bevel=0.02, rot=(0, 90, 0))


@asset("hammer", category="props", notes="Mallet-style hammer (~0.9 m) lying on its side.")
def hammer():
    lathe([(0.035, 0), (0.045, 0.1), (0.04, 0.6), (0.05, 0.72), (0.04, 0.75), (0, 0.76)], (-0.35, 0, 0.11),
          "M_WoodWarm", segs=10, rot=(0, 90, 0))
    cyl(0.05, 0.16, (-0.37, 0, 0.11), "M_FabricRed", verts=10, bevel=0.015, rot=(0, 90, 0))
    box(0.2, 0.36, 0.2, (0.45, 0, 0.11), "M_Iron_metal", bevel=0.04, segs=2, base=False)
    for s in (-1, 1):
        cyl(0.1, 0.05, (0.45, s * 0.18, 0.11), "M_Steel_metal", verts=12, bevel=0.015,
            rot=(-90 * s, 0, 0))
    box(0.08, 0.06, 0.22, (0.45, 0, 0.0), "M_Brass_metal", bevel=0.01, segs=1)


@asset("market_stall", "medium", category="props", notes="2.6 m market stall with striped awning.")
def market_stall():
    r = rng()
    W, D = 2.6, 1.4
    box(W, D * 0.6, 0.9, (0, -0.25, 0), "M_WoodWarm", bevel=0.04, segs=1)
    for k in range(6):
        box(0.08, 0.04, 0.8, (-W / 2 + 0.25 + k * (W - 0.5) / 5, -0.25 - D * 0.3 - 0.02, 0.05), "M_WoodDark",
            bevel=0.01, segs=1)
    box(W + 0.1, D * 0.65, 0.08, (0, -0.25, 0.9), "M_WoodDark", bevel=0.03, segs=1)
    for x in (-W / 2 + 0.06, W / 2 - 0.06):
        box(0.12, 0.12, 2.08, (x, -0.75, 0), "M_WoodDark", bevel=0.03, segs=1)
        box(0.12, 0.12, 2.62, (x, 0.6, 0), "M_WoodDark", bevel=0.03, segs=1)
    # striped awning sloping toward the front
    n = 8
    ang = 20
    for k in range(n):
        x = -W / 2 - 0.1 + (k + 0.5) * (W + 0.2) / n
        box((W + 0.2) / n + 0.005, 1.75, 0.06, (x, -0.1, 2.38), "M_FabricRed" if k % 2 == 0 else "M_FabricCream",
            bevel=0.02, segs=1, rot=(ang, 0, 0), base=False)
    yf = -0.1 - 0.875 * math.cos(math.radians(ang))
    zf = 2.38 - 0.875 * math.sin(math.radians(ang))
    for k in range(n * 2):
        x = -W / 2 - 0.1 + (k + 0.5) * (W + 0.2) / (n * 2)
        prism(arc_pts(0.09, math.pi, 2 * math.pi, 8), 0.03, (x, yf - 0.01, zf - 0.03),
              "M_FabricRed" if (k // 2) % 2 == 0 else "M_FabricCream", bevel=0.0)
    box(1.2, 0.06, 0.32, (0, 0.75, 2.62), "M_SunnyYellow", bevel=0.03, segs=2)
    # produce crates and fruit
    for (x, mat) in ((-0.75, "M_HeartRed"), (0.0, "M_FlowerYellow"), (0.75, "M_LeafLight")):
        box(0.6, 0.45, 0.16, (x, -0.3, 0.98), "M_WoodWarm", bevel=0.02, segs=1)
        for i in range(6):
            sphere(0.075, (x - 0.18 + (i % 3) * 0.18 + r.uniform(-0.02, 0.02), -0.38 + (i // 3) * 0.16, 1.17),
                   mat, seg=8, rings=5)
