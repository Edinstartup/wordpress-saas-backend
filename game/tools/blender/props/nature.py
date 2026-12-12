"""Nature assets (Overgrown Workshop palette)."""

import math

from mathutils import Matrix, Vector

from .core import (align_z, box, circle_pts, cyl, ico, lathe, leaf, mrot, prism, rng,
                   sheet, sphere, spline, tube)
from .registry import asset


# ---------------------------------------------------------------- helpers

def trunk(base, top, r0, r1, mat="M_Bark", wobble=0.12, segs=10, n=4):
    r = rng()
    base, top = Vector(base), Vector(top)
    ctrl = []
    for i in range(n + 1):
        t = i / n
        p = base.lerp(top, t)
        if 0 < i < n:
            p.x += r.uniform(-wobble, wobble)
            p.y += r.uniform(-wobble, wobble)
        ctrl.append(p)
    pts = spline(ctrl, 3)
    return tube(pts, r0, mat, segs=segs, radii=lambda t: r0 + (r1 - r0) * (t ** 0.8), smooth=70)


def root_flares(base_z, count, reach, r0, mat="M_Bark", trunk_r=0.3, z_top=None):
    r = rng()
    z_top = base_z + reach * 0.5 if z_top is None else z_top
    for i in range(count):
        a = 2 * math.pi * i / count + r.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        rr = reach * r.uniform(0.8, 1.15)
        pts = [d * trunk_r * 0.4 + Vector((0, 0, z_top)),
               d * (trunk_r + rr * 0.35) + Vector((0, 0, base_z + (z_top - base_z) * 0.35)),
               d * (trunk_r + rr) + Vector((0, 0, base_z + 0.02))]
        tube(spline(pts, 3), r0, mat, segs=8, radii=lambda t: r0 * (1 - 0.75 * t), smooth=75)


def blob(r, loc, mat, sub=2, jitter=0.16, scale=(1, 1, 0.88), **kw):
    return ico(r, loc, mat, sub=sub, jitter=jitter, jscale=1.3, scale=scale, smooth=60, **kw)


def mushroom(x, y, s, cap="M_MushroomRed", lean=(0, 0), spots=5):
    r = rng()
    base = Vector((x, y, 0))
    tilt = mrot(lean[0], lean[1], 0)
    M = Matrix.Translation(base) @ tilt
    lathe([(0.17 * s, 0), (0.2 * s, 0.04 * s), (0.15 * s, 0.25 * s), (0.12 * s, 0.55 * s),
           (0.14 * s, 0.72 * s), (0, 0.72 * s)], loc=base, rot=tilt.to_3x3(), mat="M_MushroomStem",
          segs=12, smooth=60)
    # cap (underside pole first so it is closed)
    lathe([(0, 0.66 * s), (0.45 * s, 0.62 * s), (0.6 * s, 0.7 * s), (0.58 * s, 0.82 * s),
           (0.45 * s, 0.98 * s), (0.25 * s, 1.08 * s), (0, 1.11 * s)], loc=base, rot=tilt.to_3x3(),
          mat=cap, segs=18, smooth=60)
    lathe([(0, 0.665 * s), (0.44 * s, 0.632 * s), (0, 0.64 * s)], loc=base, rot=tilt.to_3x3(),
          mat="M_MushroomStem", segs=18, cap=False, smooth=60)
    # spots on the cap ellipsoid
    c = Vector((0, 0, 0.72 * s))
    for i in range(spots):
        a = 2 * math.pi * i / spots + r.uniform(-0.4, 0.4)
        el = math.radians(r.uniform(28, 62)) if i else math.radians(88)
        n = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        p = c + Vector((n.x * 0.56 * s, n.y * 0.56 * s, n.z * 0.38 * s))
        nn = Vector((n.x / 0.56, n.y / 0.56, n.z / 0.38)).normalized()
        sphere(0.075 * s * r.uniform(0.8, 1.2), M @ p, "M_SpotWhite", seg=8, rings=4,
               scale=(1, 1, 0.35), rot=(tilt @ align_z(nn)).to_3x3(), smooth=60)


def grass_blades(cx, cy, count, h, mats=("M_Grass", "M_GrassDark"), spread=0.18, w=0.05):
    r = rng()
    for i in range(count):
        a = 2 * math.pi * i / count + r.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        hh = h * r.uniform(0.6, 1.1)
        base = Vector((cx, cy, 0)) + d * r.uniform(0, spread)
        lean = r.uniform(0.2, 0.55) * hh
        pts = [base, base + d * lean * 0.15 + Vector((0, 0, hh * 0.45)),
               base + d * lean * 0.55 + Vector((0, 0, hh * 0.85)), base + d * lean + Vector((0, 0, hh))]
        tube(pts, w, mats[i % 2], segs=4, radii=lambda t: w * (1 - t) + 0.002, flat=0.35, smooth=70)


# ---------------------------------------------------------------- trees

@asset("tree_round", "medium", category="nature")
def tree_round():
    trunk((0, 0, -0.05), (0.1, 0.05, 2.7), 0.38, 0.2, wobble=0.05)
    root_flares(0.0, 4, 0.45, 0.2, trunk_r=0.3, z_top=0.55)
    tube(spline([(0.05, 0, 1.6), (0.5, -0.1, 2.1), (0.8, -0.15, 2.6)], 3), 0.09, "M_Bark",
         segs=7, radii=lambda t: 0.09 * (1 - 0.6 * t))
    blob(1.35, (0.1, 0, 3.3), "M_LeafLight", sub=3, jitter=0.14)
    blob(0.85, (0.95, -0.25, 2.85), "M_LeafDark", jitter=0.18)
    blob(0.8, (-0.85, 0.2, 2.9), "M_LeafDark", jitter=0.18)
    blob(0.7, (-0.2, -0.75, 3.85), "M_LeafLight", jitter=0.18)
    blob(0.6, (0.3, 0.7, 2.75), "M_LeafDark", sub=2)
    # a few fruit
    for p in [(0.6, -1.15, 3.2), (-0.7, -0.6, 3.0), (0.0, -1.1, 3.9)]:
        sphere(0.11, p, "M_MushroomOrange", seg=10, rings=6, smooth=60)


@asset("tree_pine", "medium", category="nature")
def tree_pine():
    cyl(0.24, 1.2, (0, 0, 0), "M_Bark", verts=10, r2=0.14, bevel=0.03)
    root_flares(0.0, 3, 0.3, 0.1, trunk_r=0.2, z_top=0.35)
    tiers = [(0.8, 1.55, 1.5), (1.65, 1.3, 1.35), (2.45, 1.05, 1.2), (3.2, 0.78, 1.05), (3.85, 0.5, 0.9)]
    for i, (zb, R, h) in enumerate(tiers):
        k = 7 + i % 2

        def rf(a, z, rr, zb=zb, k=k, i=i):
            if abs(z - zb) < 1e-4:
                return rr * (1 + 0.1 * math.cos(a * k + i))
            return rr
        lathe([(0, zb + 0.18), (R * 0.55, zb + 0.08), (R, zb), (R * 0.82, zb + h * 0.18),
               (R * 0.25, zb + h * 0.82), (0, zb + h)], mat="M_LeafDark" if i % 2 == 0 else "M_LeafLight",
              segs=16, rfunc=rf, smooth=55)
    sphere(0.12, (0, 0, 4.78), "M_FlowerYellow", seg=10, rings=6)


@asset("tree_canopy_large", "large", category="nature",
       notes="Hero workshop tree ~8 m; trunk wide enough to build a door into.")
def tree_canopy_large():
    r = rng()
    trunk((0, 0, -0.1), (0.2, 0.1, 4.8), 1.05, 0.55, segs=16, wobble=0.15, n=5)
    lathe([(1.5, -0.05), (1.45, 0.1), (1.15, 0.45), (0.98, 0.9), (0, 0.9)], mat="M_Bark", segs=16,
          rfunc=lambda a, z, rr: rr * (1 + 0.18 * math.cos(6 * a)) if z < 0.5 else rr, smooth=55)
    root_flares(0.0, 6, 1.1, 0.62, trunk_r=0.95, z_top=1.5)
    branch_ends = []
    for i in range(5):
        a = 2 * math.pi * i / 5 + 0.4
        d = Vector((math.cos(a), math.sin(a), 0))
        z0 = 3.4 + (0.3 * i) % 1.0
        start = Vector((0.1, 0.05, z0)) + d * 0.3
        mid = start + d * 1.2 + Vector((0, 0, 0.9))
        end = start + d * 2.4 + Vector((0, 0, 1.6 + r.uniform(-0.2, 0.3)))
        tube(spline([start, mid, end], 3), 0.36, "M_Bark", segs=9, radii=lambda t: 0.36 * (1 - 0.55 * t))
        branch_ends.append(end)
    tones = ["M_LeafLight", "M_LeafDark"]
    for i, e in enumerate(branch_ends):
        blob(r.uniform(1.5, 1.8), e + Vector((0, 0, 0.5)), tones[i % 2], sub=3 if i < 3 else 2, jitter=0.16)
    blob(2.3, (0.2, 0.1, 6.3), "M_LeafLight", sub=3, jitter=0.13)
    blob(1.4, (-0.6, -0.9, 7.1), "M_LeafDark", sub=2)
    # hanging vines
    for i, e in enumerate(branch_ends[:4]):
        p0 = e + Vector((0, 0, -0.6))
        pts = [p0 + Vector((0.05 * math.sin(k), 0.05 * math.cos(k), -0.45 * k)) for k in range(5)]
        tube(pts, 0.05, "M_LeafDark", segs=5, radii=lambda t: 0.05 * (1 - 0.5 * t))
        sphere(0.09, pts[-1], "M_PetalPink", seg=8, rings=5)
    # moss and a little round door at the base
    for i in range(3):
        a = 2 * math.pi * i / 3 + 1.0
        ico(0.35, (math.cos(a) * 1.3, math.sin(a) * 1.3, 0.35), "M_Moss", sub=1, jitter=0.2,
            scale=(1.4, 1.4, 0.45), smooth=60)
    prism(circle_pts(0.45, 20, sz=1.0) , 0.12, (0.0, -0.86, 0.55), "M_WoodDark", bevel=0.04,
          rot=(0, 0, 8))
    sphere(0.05, (0.25, -0.95, 0.55), "M_Brass_metal", seg=8, rings=6)


# ---------------------------------------------------------------- bushes, grass, flowers

@asset("bush_a", category="nature")
def bush_a():
    blob(0.62, (0, 0, 0.48), "M_LeafLight", flatten_bottom=-0.35)
    blob(0.48, (0.55, 0.1, 0.36), "M_LeafDark", flatten_bottom=-0.3)
    blob(0.45, (-0.52, -0.05, 0.34), "M_LeafDark", flatten_bottom=-0.3)
    blob(0.32, (0.15, -0.5, 0.28), "M_LeafLight", sub=1, flatten_bottom=-0.22)


@asset("bush_b", category="nature")
def bush_b():
    r = rng()
    blob(0.7, (0, 0, 0.6), "M_LeafDark", scale=(1, 1, 0.95), flatten_bottom=-0.55)
    blob(0.38, (0.5, -0.3, 0.3), "M_LeafLight", sub=1, flatten_bottom=-0.25)
    blob(0.34, (-0.5, -0.25, 0.28), "M_LeafLight", sub=1, flatten_bottom=-0.22)
    for i in range(9):
        a = 2 * math.pi * i / 9 + r.uniform(-0.2, 0.2)
        el = r.uniform(0.15, 1.0)
        n = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        p = Vector((0, 0, 0.6)) + Vector((n.x * 0.74, n.y * 0.74, n.z * 0.7))
        sphere(0.085, p, "M_PetalPink" if i % 3 else "M_FlowerYellow", seg=8, rings=4,
               scale=(1, 1, 0.55), rot=align_z(n).to_3x3())


@asset("grass_clump", category="nature")
def grass_clump():
    grass_blades(0, 0, 16, 0.65)
    grass_blades(0.18, 0.1, 6, 0.4)


@asset("flower_daisy", category="nature", notes="Giant daisy ~1.5 m, head faces front (-Y), tilted up.")
def flower_daisy():
    r = rng()
    stem = spline([(0, 0, 0), (0.05, 0.02, 0.5), (-0.03, 0.0, 1.0), (0.02, -0.08, 1.3)], 4)
    tube(stem, 0.045, "M_LeafDark", segs=8, radii=lambda t: 0.05 - 0.015 * t)
    leaf((0.02, 0, 0.35), (1, -0.2, 0.6), 0.45, 0.11, "M_LeafLight")
    leaf((0.0, 0, 0.6), (-1, 0.1, 0.5), 0.4, 0.1, "M_LeafLight")
    H = Matrix.Translation((0.02, -0.1, 1.33)) @ mrot(-25, 0, 0)
    sphere(0.15, H @ Vector((0, -0.03, 0)), "M_FlowerYellow", seg=14, rings=8, scale=(1, 0.5, 1),
           rot=H.to_3x3(), smooth=60)
    sphere(0.17, H @ Vector((0, 0.04, 0)), "M_LeafDark", seg=12, rings=6, scale=(1, 0.4, 1),
           rot=H.to_3x3())
    n = 14
    for i in range(n):
        a = 2 * math.pi * i / n
        L = 0.24 * r.uniform(0.92, 1.05)
        loc = H @ Vector((math.cos(a) * (0.12 + L * 0.5), 0.0, math.sin(a) * (0.12 + L * 0.5)))
        rot = H.to_3x3() @ mrot(0, -math.degrees(a), 0).to_3x3() @ mrot(r.uniform(-8, 8), 0, 0).to_3x3()
        sphere(1.0, loc, "M_PetalWhite", seg=8, rings=4, scale=(L * 0.55, 0.035, 0.075), rot=rot, smooth=70)


@asset("flower_tulip", category="nature", notes="Giant tulip ~1.2 m.")
def flower_tulip():
    stem = spline([(0, 0, 0), (0.04, 0, 0.45), (0.0, 0.02, 0.95)], 4)
    tube(stem, 0.04, "M_LeafDark", segs=8)
    leaf((0, 0, 0.05), (0.5, -0.15, 1.0), 0.6, 0.11, "M_LeafLight", curl=0.25)
    leaf((0, 0, 0.05), (-0.5, 0.2, 1.0), 0.5, 0.1, "M_LeafLight", curl=0.25)
    top = Vector((0.0, 0.02, 0.95))
    sphere(0.1, top + Vector((0, 0, 0.1)), "M_FlowerYellow", seg=10, rings=6)
    for i in range(6):
        a = 2 * math.pi * i / 6 + (0.5 if i % 2 else 0)
        rr = 0.1 if i % 2 == 0 else 0.07
        d = Vector((math.cos(a), math.sin(a), 0))
        loc = top + d * rr + Vector((0, 0, 0.2))
        rot = (mrot(0, 0, math.degrees(a)) @ mrot(0, -12 if i % 2 == 0 else -6, 0)).to_3x3()
        sphere(1.0, loc, "M_PetalPink" if i % 2 == 0 else "M_HeartRed", seg=10, rings=7,
               scale=(0.09, 0.13, 0.22), rot=rot, smooth=70)


# ---------------------------------------------------------------- mushrooms

@asset("mushroom_a", category="nature")
def mushroom_a():
    mushroom(0, 0, 1.0, "M_MushroomRed", spots=6)


@asset("mushroom_cluster", "medium", category="nature")
def mushroom_cluster():
    mushroom(0, 0, 1.0, "M_MushroomRed", lean=(-4, 3), spots=5)
    mushroom(0.65, 0.2, 0.6, "M_MushroomOrange", lean=(5, 12), spots=4)
    mushroom(-0.55, 0.15, 0.5, "M_Teal", lean=(3, -14), spots=3)
    mushroom(0.25, -0.55, 0.35, "M_MushroomRed", lean=(-10, 5), spots=3)
    ico(0.3, (0, 0.1, 0.0), "M_Moss", sub=1, scale=(2.6, 1.8, 0.35), jitter=0.2, smooth=60)


# ---------------------------------------------------------------- rocks

def rock(r, loc, mat, scale, jitter=0.22, sub=2, smooth=32, fb=None):
    return ico(r, loc, mat, sub=sub, scale=scale, jitter=jitter, jscale=1.1, smooth=smooth,
               flatten_bottom=fb)


@asset("rock_a", category="nature")
def rock_a():
    rock(0.6, (0, 0, 0.32), "M_StoneGrey", (1.25, 1.0, 0.72), fb=-0.3)
    ico(0.5, (0.05, 0.05, 0.62), "M_Moss", sub=2, scale=(1.15, 0.95, 0.26), jitter=0.2, smooth=50)
    rock(0.22, (0.75, -0.35, 0.1), "M_StoneDark", (1, 0.9, 0.7), sub=1, fb=-0.1)


@asset("rock_b", category="nature")
def rock_b():
    rock(0.55, (0, 0, 0.7), "M_StoneDark", (0.95, 0.85, 1.45), fb=-0.72)
    rock(0.38, (0.55, -0.2, 0.25), "M_StoneGrey", (1.1, 1.0, 0.85), fb=-0.25)
    rock(0.2, (-0.45, -0.35, 0.1), "M_StoneLight", (1, 1, 0.7), sub=1, fb=-0.1)


@asset("rock_flat", category="nature")
def rock_flat():
    rock(0.7, (0, 0, 0.1), "M_StoneGrey", (1.3, 1.05, 0.24), jitter=0.12, fb=-0.1)
    ico(0.3, (-0.55, 0.35, 0.16), "M_Moss", sub=1, scale=(1.3, 1.0, 0.25), jitter=0.2, smooth=50)


@asset("cliff_chunk", "medium", category="nature", notes="~4 m layered cliff block with grass top.")
def cliff_chunk():
    r = rng()
    z = 0.0
    layers = [(2.0, 1.6, 0.8), (1.9, 1.5, 0.75), (1.85, 1.45, 0.7), (1.75, 1.35, 0.7)]
    mats = ["M_StoneDark", "M_StoneGrey", "M_StoneDark", "M_StoneGrey"]
    for i, (rx, ry, h) in enumerate(layers):
        ico(1.0, (r.uniform(-0.1, 0.1), r.uniform(-0.1, 0.1), z + h * 0.5), mats[i], sub=2,
            scale=(rx * 1.05, ry * 1.05, h * 0.62), jitter=0.12, jscale=1.6, smooth=30,
            flatten_bottom=-h * 0.45)
        z += h * 0.88
    ico(1.0, (0, 0, z + 0.12), "M_Grass", sub=3, scale=(1.85, 1.45, 0.3), jitter=0.12,
        jscale=2.0, smooth=55, flatten_bottom=-0.2)
    for i in range(5):
        a = 2 * math.pi * i / 5 + 0.3
        ico(0.22, (math.cos(a) * 1.7, math.sin(a) * 1.3, z - 0.05), "M_GrassDark", sub=1,
            scale=(1, 1, 1.4), jitter=0.2, smooth=55)


@asset("vine_hanging", category="nature", origin="top", notes="Origin at the top attachment point.")
def vine_hanging():
    r = rng()
    ctrl = [(0, 0, 0)] + [(0.12 * math.sin(i * 1.3), 0.06 * math.cos(i * 1.7), -0.55 * i) for i in range(1, 6)]
    pts = spline(ctrl, 3)
    tube(pts, 0.045, "M_LeafDark", segs=6, radii=lambda t: 0.05 * (1 - 0.6 * t))
    ico(0.12, (0, 0, -0.02), "M_Bark", sub=1, scale=(1.3, 1.3, 0.7), jitter=0.15)
    for i in range(3, len(pts) - 1, 2):
        p = pts[i]
        side = 1 if (i // 2) % 2 else -1
        leaf(p, (side * 1.0, -0.4, 0.35), r.uniform(0.22, 0.3), 0.075,
             "M_LeafLight" if i % 4 == 1 else "M_LeafDark", curl=0.3)
    sphere(0.08, pts[-1], "M_PetalPink", seg=8, rings=5)


@asset("root_arch", "medium", category="nature", notes="~3.4 m wide root arch to walk under.")
def root_arch():
    main = [(-1.7, 0.1, -0.1), (-1.5, 0, 1.1), (-0.8, -0.05, 2.1), (0, 0, 2.4), (0.8, 0.05, 2.1),
            (1.5, 0, 1.1), (1.7, -0.1, -0.1)]
    tube(spline(main, 4), 0.35, "M_Bark", segs=12,
         radii=lambda t: 0.42 - 0.16 * math.sin(math.pi * t), smooth=50)
    sec = [(-1.4, 0.45, -0.05), (-1.25, 0.35, 1.0), (-0.5, 0.3, 1.9), (0.4, 0.35, 1.95),
           (1.1, 0.4, 1.2), (1.3, 0.5, -0.05)]
    tube(spline(sec, 4), 0.18, "M_BarkDark", segs=9, radii=lambda t: 0.2 - 0.07 * math.sin(math.pi * t))
    for sx in (-1, 1):
        for k in range(3):
            a = math.radians(-60 + 60 * k)
            d = Vector((sx * math.cos(a) * 0.5 + sx * 0.3, math.sin(a), 0)).normalized()
            p0 = Vector((sx * 1.7, 0, 0.45))
            tube(spline([p0, p0 + d * 0.45 + Vector((0, 0, -0.25)), p0 + d * 0.85 + Vector((0, 0, -0.43))], 3),
                 0.12, "M_Bark", segs=7, radii=lambda t: 0.14 * (1 - 0.7 * t))
    for x in (-0.6, 0.35):
        ico(0.4, (x, 0, 2.62), "M_Moss", sub=2, scale=(1.3, 1.0, 0.4), jitter=0.2, smooth=55)
    leaf((0.9, 0, 2.2), (0.3, -1, -0.6), 0.3, 0.08, "M_LeafLight")
    leaf((-1.1, 0, 2.0), (-0.2, -1, -0.7), 0.28, 0.08, "M_LeafDark")


@asset("waterfall_rock_lip", "medium", category="nature",
       notes="Rock ledge with water sheet flowing off the front (-Y).")
def waterfall_rock_lip():
    rock(1.0, (0, 0.25, 0.75), "M_StoneDark", (1.7, 1.2, 0.85), jitter=0.12, fb=-0.85)
    ico(1.0, (0, 0.1, 1.55), "M_StoneGrey", sub=2, scale=(1.8, 1.25, 0.32), jitter=0.12, smooth=32)
    ico(0.5, (0.9, 0.3, 1.85), "M_Moss", sub=1, scale=(1.3, 1.0, 0.35), jitter=0.2, smooth=50)
    # water sheet: flows over the top and drops in front
    rows = []
    path = [(0.5, 1.83), (-0.2, 1.84), (-0.85, 1.8), (-1.15, 1.68), (-1.32, 1.4), (-1.42, 1.0),
            (-1.48, 0.55), (-1.5, 0.12)]
    for v in spline([Vector((0, p[0], p[1])) for p in path], 2):
        y, z = v.y, v.z
        row = []
        for k in range(7):
            x = -0.7 + 1.4 * k / 6
            wob = 0.03 * math.sin(k * 2.1 + z * 4)
            row.append((x, y + wob, z))
        rows.append(row)
    rows = [[(p[0], p[1], p[2]) for p in row] for row in rows]
    sheet(rows, "M_Water_glass", smooth=80, solid=0.05)
    for k in range(5):
        x = -0.6 + 0.3 * k
        ico(0.2, (x, -1.5, 0.1), "M_WaterFoam", sub=1, scale=(1.2, 1, 0.6), jitter=0.2, smooth=60)


@asset("lily_pad", category="nature", notes="~1.2 m pad, floats at water level (origin bottom).")
def lily_pad():
    pts = [(0, 0)] + [(math.cos(a) * 0.6, math.sin(a) * 0.6)
                      for a in [math.radians(-70 + 320 * i / 28) for i in range(29)]]
    prism(pts, 0.05, (0, 0, 0.025), "M_LeafLight", rot=(90, 0, 180), bevel=0.02, segs=2, smooth=60)
    for k in range(6):
        a = math.radians(30 + 300 * k / 5)
        p1 = Vector((math.cos(a) * 0.48, math.sin(a) * 0.48, 0.055))
        tube([(0, 0, 0.055), p1 * 0.5 + Vector((0, 0, 0.055 * 0.5)), p1], 0.012, "M_LeafDark", segs=4,
             radii=lambda t: 0.014 * (1 - 0.6 * t), flat=0.5)
    for i in range(6):
        a = 2 * math.pi * i / 6
        rot = (mrot(0, 0, math.degrees(a)) @ mrot(0, -35, 0)).to_3x3()
        sphere(1.0, Vector((math.cos(a) * 0.07 - 0.2, math.sin(a) * 0.07 + 0.15, 0.13)), "M_PetalPink",
               seg=8, rings=5, scale=(0.05, 0.06, 0.12), rot=rot)
    sphere(0.05, (-0.2, 0.15, 0.12), "M_FlowerYellow", seg=8, rings=5)
