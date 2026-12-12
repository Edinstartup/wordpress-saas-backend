"""Themed world sets: candy, city, carnival (underwater), factory, hub."""

import math

import bmesh
from mathutils import Matrix, Vector

from .architecture import door, round_window, window
from .core import (align_z, arc_pts, box, catenary, child_group, circle_pts, cyl, heart_pts, ico, lathe,
                   leaf, make_part, mrot, prism, ring_prism, rng, sheet, sphere, spline, star_pts, torus, tube)
from .gameplay import gem
from .items import crate
from .mechanical import gear, hazard_strip
from .registry import asset


# ---------------------------------------------------------------- helpers

def profile_r(profile, z):
    """Radius of a lathe profile at height z (linear interpolation, outer surface)."""
    for (r0, z0), (r1, z1) in zip(profile[:-1], profile[1:]):
        if z0 <= z <= z1 and z1 > z0:
            t = (z - z0) / (z1 - z0)
            return r0 + (r1 - r0) * t
    return profile[-1][0]


def gores(n, R, z_rim, z_top, mats, rows=6, cols=3, solid=0.05, center=(0, 0), concave=1.5, phase=0.0):
    """Striped conical roof made of n separate gores (alternating materials)."""
    cx, cy = center
    for i in range(n):
        a0 = 2 * math.pi * i / n + phase
        a1 = 2 * math.pi * (i + 1) / n + phase
        rws = []
        for k in range(rows + 1):
            t = k / rows
            rr = R * t
            z = z_rim + (z_top - z_rim) * (1 - t) ** concave
            row = []
            for c in range(cols + 1):
                a = a0 + (a1 - a0) * c / cols
                row.append((cx + math.cos(a) * max(rr, 0.001), cy + math.sin(a) * max(rr, 0.001), z))
            rws.append(row)
        sheet(rws, mats[i % len(mats)], solid=solid, smooth=50)


def striped_lathe(profile, bands, mats, loc=(0, 0, 0), segs=20, **kw):
    """Lathe split into horizontal bands (list of z cut values) with alternating materials."""
    zs = [profile[0][1]] + list(bands) + [profile[-1][1]]
    for i, (za, zb) in enumerate(zip(zs[:-1], zs[1:])):
        pr = [(profile_r(profile, za), za)]
        for (r, z) in profile:
            if za < z < zb:
                pr.append((r, z))
        pr.append((profile_r(profile, zb), zb))
        pr = [(max(r, 0.0), z) for (r, z) in pr]
        lathe(pr, loc, mats[i % len(mats)], segs=segs, **kw)


def sprinkles(profile, count, zmin, zmax, loc=(0, 0, 0), size=0.08, mats=None):
    r = rng()
    mats = mats or ["M_CandyMint", "M_CandyLavender", "M_SunnyYellow", "M_CandyRed", "M_Cloud"]
    L = Vector(loc)
    for i in range(count):
        z = r.uniform(zmin, zmax)
        a = r.uniform(0, 2 * math.pi)
        rr = profile_r(profile, z)
        p = L + Vector((math.cos(a) * rr, math.sin(a) * rr, z))
        rot = (mrot(0, 0, math.degrees(a)) @ mrot(r.uniform(0, 180), 90, 0)).to_3x3()
        cyl(size * 0.18, size, p, mats[i % len(mats)], verts=6, bevel=size * 0.08, segs=1, rot=rot)


# ================================================================ CANDY

@asset("lollipop_tree", "medium", category="candy", notes="~3.6 m lollipop tree, swirl disc faces front.")
def lollipop_tree():
    ico(0.6, (0, 0, 0.1), "M_Cream", sub=2, scale=(1.4, 1.4, 0.5), jitter=0.12, smooth=60, flatten_bottom=-0.2)
    cyl(0.11, 2.6, (0, 0, 0), "M_Cream", verts=12, bevel=0.0)
    hel = [(math.cos(t * 0.6) * 0.115, math.sin(t * 0.6) * 0.115, 0.15 + t * 0.06) for t in range(40)]
    tube(hel, 0.03, "M_CandyPink", segs=5)
    c = Vector((0, 0, 3.0))
    cyl(0.9, 0.32, c + Vector((0, 0.16, 0)), "M_CandyMint", verts=36, bevel=0.12, segs=3, rot=(90, 0, 0), smooth=50)
    for side in (-1, 1):
        pts = []
        for i in range(70):
            t = i / 69
            a = t * 2 * math.pi * 2.6
            rr = 0.08 + 0.72 * t
            pts.append(c + Vector((math.cos(a) * rr * side, side * 0.165, math.sin(a) * rr)))
        tube(pts, 0.07, "M_CandyPink", segs=6, flat=0.45)
    # bow
    for s in (-1, 1):
        sphere(0.2, (s * 0.22, -0.08, 2.15), "M_CandyRed", seg=10, rings=6, scale=(1.2, 0.5, 0.75),
               rot=(0, s * 20, 0))
        tube([(s * 0.05, -0.08, 2.1), (s * 0.15, -0.1, 1.9), (s * 0.2, -0.1, 1.7)], 0.06, "M_CandyRed", segs=5,
             flat=0.3)
    sphere(0.09, (0, -0.12, 2.15), "M_CandyRed", seg=10, rings=6)


@asset("cupcake_house", "large", category="candy", notes="~5 m cupcake house with door, windows, cherry.")
def cupcake_house():
    lathe([(0, 0), (2.0, 0), (2.25, 2.2), (0, 2.2)], mat="M_CandyPink", segs=40,
          rfunc=lambda a, z, r: r * (1 + 0.035 * math.cos(20 * a)), smooth=40)
    torus(2.25, 0.08, (0, 0, 2.2), "M_CandyLavender", seg=40, mseg=6)
    frost = [(2.35, 2.15), (2.55, 2.45), (2.35, 2.85), (2.0, 2.95), (2.1, 3.25), (1.75, 3.6), (1.35, 3.65),
             (1.4, 3.95), (1.0, 4.3), (0.55, 4.4), (0.5, 4.65), (0.2, 4.9), (0, 4.95)]
    lathe([(0, 2.15)] + frost, mat="M_Cream", segs=32, rfunc=lambda a, z, r: r * (1 + 0.04 * math.sin(5 * a + z * 3)),
          smooth=60)
    sprinkles(frost, 40, 2.5, 4.3, size=0.16)
    sphere(0.38, (0, 0, 5.25), "M_CandyRed", seg=16, rings=10)
    tube(spline([(0, 0, 5.55), (0.1, 0, 5.85), (0.35, 0.05, 6.0)], 3), 0.04, "M_LeafDark", segs=6)
    # entrance porch with door, round windows around the wrapper
    box(1.6, 0.9, 2.3, (0, -1.85, 0), "M_CandyLavender", bevel=0.08, segs=2)
    door(0, -2.3, w=1.1, h=1.95, mat="M_Chocolate", frame="M_CandyPink")
    for ang in (-48, 48, 130, -130):
        z = 1.3
        rr = 2.0 + 0.25 * z / 2.2 + 0.03
        round_window(0, z, 0.32, -rr, frame="M_CandyMint", rotz=ang)
    # wafer chimney
    cyl(0.22, 1.2, (1.0, 0.8, 3.4), "M_Biscuit", verts=10, bevel=0.03)
    cyl(0.28, 0.12, (1.0, 0.8, 4.55), "M_Chocolate", verts=10, bevel=0.03)
    box(1.5, 0.6, 0.12, (0, -2.55, 0), "M_Biscuit", bevel=0.04)


@asset("cookie_platform_deco", "medium", category="candy", notes="2.4 m giant cookie disc (decor / platform top).")
def cookie_platform_deco():
    r = rng()
    lathe([(0, 0), (1.15, 0), (1.2, 0.08), (1.18, 0.22), (1.1, 0.28), (0, 0.28)], mat="M_Biscuit", segs=32,
          rfunc=lambda a, z, rr: rr * (1 + 0.03 * math.sin(9 * a) + 0.02 * math.sin(4 * a + 1)), smooth=50)
    for i in range(11):
        a = r.uniform(0, 2 * math.pi)
        d = math.sqrt(r.uniform(0.02, 0.8)) * 1.0
        ico(0.1, (math.cos(a) * d, math.sin(a) * d, 0.29), "M_Chocolate", sub=1, scale=(1.2, 1.1, 0.6),
            jitter=0.2, smooth=40)
    for i in range(8):
        a = 2 * math.pi * i / 8 + 0.2
        sphere(0.06, (math.cos(a) * 0.95, math.sin(a) * 0.95, 0.29), "M_CandyPink" if i % 2 else "M_CandyMint",
               seg=8, rings=5, scale=(1, 1, 0.6))


@asset("candy_cane", "medium", category="candy", notes="~2.2 m striped candy cane, hook toward +X.")
def candy_cane():
    path = [Vector((0, 0, z)) for z in (0.0, 0.5, 1.0, 1.5, 1.75)]
    for i in range(1, 10):
        a = math.pi * i / 9
        path.append(Vector((0.35 - math.cos(a) * 0.35, 0, 1.75 + math.sin(a) * 0.35)))
    path.append(Vector((0.7, 0, 1.6)))
    pts = spline(path, 3)
    # resample to even spacing
    seg_len = 0.11
    dense = [pts[0]]
    acc = 0.0
    for p0, p1 in zip(pts[:-1], pts[1:]):
        d = (p1 - p0).length
        steps = max(1, int(d / 0.02))
        for s in range(1, steps + 1):
            dense.append(p0.lerp(p1, s / steps))
    bands = []
    cur = [dense[0]]
    for p in dense[1:]:
        cur.append(p)
        if sum((b - a).length for a, b in zip(cur[:-1], cur[1:])) >= seg_len:
            bands.append(cur)
            cur = [p]
    if len(cur) > 1:
        bands.append(cur)
    for i, b in enumerate(bands):
        sel = b[::max(1, len(b) // 3)]
        if sel[-1] is not b[-1]:
            sel.append(b[-1])
        tube(sel, 0.1, "M_CandyRed" if i % 2 else "M_Cloud", segs=10, caps=True, smooth=60)
    sphere(0.1, dense[-1], "M_CandyRed" if len(bands) % 2 == 0 else "M_Cloud", seg=12, rings=6)


@asset("cloud_puff", "medium", category="candy", notes="~2.6 m wide fluffy cloud (flat-ish bottom).")
def cloud_puff():
    for (p, r) in (((0, 0, 0.75), 0.75), ((0.8, 0.1, 0.55), 0.55), ((-0.75, -0.05, 0.55), 0.58),
                   ((0.3, -0.35, 0.45), 0.45), ((-0.25, 0.35, 0.5), 0.5), ((0.35, 0.15, 1.05), 0.45)):
        ico(r, p, "M_Cloud", sub=2, jitter=0.06, smooth=60, flatten_bottom=-r * 0.55)
    ico(0.3, (-0.4, -0.45, 0.32), "M_CandyLavender", sub=1, jitter=0.05, smooth=60, flatten_bottom=-0.15)


@asset("balloon", category="candy", notes="2.2 m balloon on a string; origin at the string bottom.")
def balloon():
    lathe([(0, 1.25), (0.08, 1.28), (0.3, 1.4), (0.45, 1.65), (0.47, 1.85), (0.4, 2.05), (0.22, 2.18),
           (0, 2.21)], mat="M_CandyPink", segs=20, smooth=60)
    cyl(0.06, 0.08, (0, 0, 1.19), "M_CandyPink", verts=8, r2=0.03, bevel=0.01)
    sphere(0.08, (-0.18, -0.38, 1.95), "M_Cloud", seg=8, rings=5, scale=(0.6, 0.4, 1.2), rot=(0, 25, 0))
    pts = [(0.06 * math.sin(i * 1.4), 0.03 * math.cos(i), 1.2 - i * 0.1) for i in range(13)]
    tube(pts, 0.012, "M_Cloud", segs=4)
    cyl(0.12, 0.08, (0.06 * math.sin(12 * 1.4), 0, -0.0), "M_Chocolate", verts=10, bevel=0.02)


@asset("chocolate_bar", "medium", category="candy", notes="1.6 m giant chocolate bar lying flat, half unwrapped.")
def chocolate_bar():
    box(1.6, 0.8, 0.1, (0, 0, 0), "M_Chocolate", bevel=0.03, segs=1)
    for i in range(6):
        for j in range(3):
            box(0.23, 0.22, 0.08, (-0.65 + i * 0.26, -0.26 + j * 0.26, 0.09), "M_ChocolateLight" if (i + j) % 5 == 0
                else "M_Chocolate", bevel=0.035, segs=2)
    box(0.7, 0.86, 0.26, (0.48, 0, -0.01), "M_CandyRed", bevel=0.04, segs=2)
    box(0.12, 0.88, 0.27, (0.17, 0, -0.015), "M_Gold_metal", bevel=0.03, segs=1)
    prism([(0, 0), (0.3, 0.0), (0.25, 0.2)], 0.86, (0.1, 0, 0.22), "M_Gold_metal", bevel=0.02, segs=1)


# ================================================================ CITY

@asset("city_block_building", "large", category="city",
       notes="~6.5 m floating city chunk; origin at the bottom tip of the rock.")
def city_block_building():
    r = rng()
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    from mathutils import noise
    for v in bm.verts:
        v.co.x *= 2.0
        v.co.y *= 2.0
        if v.co.z > 0:
            v.co.z *= 0.25
        else:
            f = 1 + v.co.z * 0.75
            v.co.x *= f
            v.co.y *= f
            v.co.z *= 2.0
        v.co += noise.noise_vector(v.co * 1.3 + Vector((3, 7, 1))) * 0.18
    make_part(bm, "M_CityRock", (0, 0, 2.0), smooth=30)
    ico(1.0, (0, 0, 2.15), "M_LilacConcrete", sub=2, scale=(1.95, 1.95, 0.2), jitter=0.05, smooth=40)
    for k in range(4):
        a = 2 * math.pi * k / 4 + 0.5
        gem(0.14, 0.5, (math.cos(a) * 0.8, math.sin(a) * 0.8, 0.9 + k * 0.1), "M_NeonCyan_emit", sides=5,
            rot=(180 + r.uniform(-25, 25), r.uniform(-25, 25), 0))
    base = 2.3
    box(2.8, 2.6, 3.4, (0, 0.1, base), "M_CityIndigo", bevel=0.08, segs=2)
    box(3.0, 2.8, 0.2, (0, 0.1, base + 3.4), "M_LilacConcrete", bevel=0.05, segs=1)
    box(3.0, 2.8, 0.25, (0, 0.1, base), "M_LilacConcrete", bevel=0.05, segs=1)
    cols = ["M_NeonCyan_emit", "M_WindowGlow_emit", "M_NeonMagenta_emit", "M_CityIndigoLight"]
    for fl in range(3):
        for c in range(3):
            m = cols[(fl * 3 + c * 2) % 4]
            z = base + 0.55 + fl * 0.95
            box(0.5, 0.06, 0.6, (-0.85 + c * 0.85, -1.2, z), m, bevel=0.0)
            box(0.62, 0.1, 0.08, (-0.85 + c * 0.85, -1.22, z - 0.06), "M_LilacConcrete", bevel=0.02, segs=1)
            box(0.06, 0.5, 0.6, (1.4, -0.6 + c * 0.75, z), cols[(fl + c) % 4], bevel=0.0)
    box(0.8, 0.12, 1.0, (-0.9, -1.24, base + 0.25), "M_NeonMagenta_emit", bevel=0.02, segs=1)
    box(0.7, 0.6, 0.45, (0.6, 0.4, base + 3.6), "M_LilacConcrete", bevel=0.05, segs=1)
    cyl(0.04, 1.4, (-0.8, 0.6, base + 3.6), "M_CityGold_metal", verts=6, bevel=0.0)
    sphere(0.08, (-0.8, 0.6, base + 5.0), "M_NeonMagenta_emit", seg=8, rings=5)
    box(0.12, 2.65, 0.12, (1.42, 0.1, base + 3.2), "M_NeonCyan_emit", bevel=0.02, segs=1)


@asset("neon_sign_frame", category="city", notes="2.6 m neon sign on legs (star + arrow tubes).")
def neon_sign_frame():
    for x in (-1.1, 1.1):
        box(0.14, 0.14, 1.2, (x, 0.05, 0), "M_LilacConcrete", bevel=0.03, segs=1)
    box(2.6, 0.18, 1.5, (0, 0.05, 1.1), "M_CityIndigo", bevel=0.06, segs=2)
    box(2.4, 0.06, 1.3, (0, -0.06, 1.2), "M_CityIndigoLight", bevel=0.02, segs=1)
    st = star_pts(0.45, 0.2)
    c = Vector((-0.6, -0.12, 1.85))
    tube([c + Vector((x, 0, z)) for (x, z) in st], 0.035, "M_NeonMagenta_emit", segs=6, closed=True)
    arrow = [(-0.4, -0.12), (0.2, -0.12), (0.2, -0.3), (0.55, 0.0), (0.2, 0.3), (0.2, 0.12), (-0.4, 0.12)]
    c2 = Vector((0.55, -0.12, 1.85))
    tube([c2 + Vector((x, 0, z)) for (x, z) in arrow], 0.035, "M_NeonCyan_emit", segs=6, closed=True)
    for k in range(8):
        sphere(0.04, (-1.2 + k * 2.4 / 7, -0.13, 1.18), "M_NeonLime_emit", seg=6, rings=4)
        sphere(0.04, (-1.2 + k * 2.4 / 7, -0.13, 2.52), "M_NeonLime_emit", seg=6, rings=4)


@asset("gravity_crystal", category="city", notes="~1.8 m glowing crystal cluster on a rock base.")
def gravity_crystal():
    r = rng()
    ico(0.55, (0, 0, 0.2), "M_CityRock", sub=1, scale=(1.3, 1.2, 0.5), jitter=0.2, smooth=25, flatten_bottom=-0.15)
    specs = [(0, 0, 0, 0.32, 1.5), (0.38, 0.1, 25, 0.22, 0.9), (-0.34, -0.05, -22, 0.23, 1.0),
             (0.05, 0.38, 15, 0.18, 0.7), (-0.1, -0.38, -15, 0.17, 0.65)]
    for (x, y, tilt, rad, h) in specs:
        R = mrot(r.uniform(-8, 8), tilt, r.uniform(0, 60))
        base = Vector((x, y, 0.2))
        # gem() points its tip at local z=0; flip it so the tip points up and sits on the rock
        gem(rad, h, base + R @ Vector((0, 0, h)), "M_NeonCyan_emit" if h > 0.8 else "M_NeonMagenta_emit",
            sides=6, crown=0.25, rot=(R @ mrot(180, 0, 0)).to_3x3())
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.4
        ico(0.12, (math.cos(a) * 0.55, math.sin(a) * 0.5, 0.12), "M_CityRock", sub=0, jitter=0.2, smooth=20)


@asset("train_car", "large", category="city", notes="~8 m sky-train car along X.")
def train_car():
    box(8.0, 2.6, 2.3, (0, 0, 0.7), "M_LilacConcrete", bevel=0.35, segs=3)
    box(8.05, 2.66, 0.25, (0, 0, 1.25), "M_CityIndigo", bevel=0.06, segs=1)
    box(7.6, 2.3, 0.4, (0, 0, 3.0), "M_CityIndigo", bevel=0.18, segs=2)
    for s in (-1, 1):
        for k in range(6):
            x = -3.0 + k * 1.2
            if k == 2 or k == 3:
                box(0.9, 0.08, 1.5, (x, s * 1.3, 1.1), "M_CityIndigoLight", bevel=0.03, segs=1)
                box(0.06, 0.1, 1.4, (x, s * 1.32, 1.15), "M_CityGold_metal", bevel=0.0)
                continue
            box(0.85, 0.08, 0.7, (x, s * 1.3, 1.75), "M_NeonCyan_emit", bevel=0.02, segs=1)
        box(7.8, 0.06, 0.08, (0, s * 1.32, 2.55), "M_NeonMagenta_emit", bevel=0.0)
    for x in (-4.0, 4.0):
        box(0.08, 1.6, 0.7, (x * 1.0, 0, 1.75), "M_NeonCyan_emit", bevel=0.02, segs=1)
        for y in (-0.8, 0.8):
            sphere(0.12, (x * 1.005, y, 1.15), "M_WindowGlow_emit", seg=8, rings=5)
    for x in (-2.8, 2.8):
        box(1.8, 2.0, 0.4, (x, 0, 0.3), "M_Iron_metal", bevel=0.06, segs=1)
        for dx in (-0.55, 0.55):
            for s in (-1, 1):
                cyl(0.32, 0.18, (x + dx, s * 1.0, 0.32), "M_Steel_metal", verts=14, bevel=0.03, rot=(90 * s, 0, 0))
                cyl(0.12, 0.2, (x + dx, s * 1.05, 0.32), "M_CityGold_metal", verts=8, bevel=0.02, rot=(90 * s, 0, 0))
    box(5.0, 1.2, 0.3, (0, 0, 0.45), "M_Iron_metal", bevel=0.05, segs=1)
    box(1.4, 1.0, 0.35, (0, 0, 3.35), "M_LilacConcrete", bevel=0.1, segs=1)


@asset("street_light_modern", category="city", notes="~4.2 m sleek street light with LED bar.")
def street_light_modern():
    lathe([(0.3, 0), (0.3, 0.08), (0.12, 0.25), (0, 0.25)], mat="M_CityIndigo", segs=16)
    pts = spline([(0, 0, 0.2), (0, 0, 2.5), (0.05, 0, 3.6), (0.4, 0, 4.1), (1.0, 0, 4.15)], 4)
    tube(pts, 0.07, "M_LilacConcrete", segs=10, radii=lambda t: 0.08 - 0.03 * t)
    box(0.9, 0.22, 0.1, (1.05, 0, 4.05), "M_CityIndigo", bevel=0.04, segs=2)
    box(0.8, 0.14, 0.03, (1.05, 0, 4.03), "M_NeonCyan_emit", bevel=0.0)
    torus(0.09, 0.025, (0, 0, 1.0), "M_NeonMagenta_emit", seg=12, mseg=4)
    torus(0.085, 0.025, (0, 0, 1.3), "M_NeonMagenta_emit", seg=12, mseg=4)


# ================================================================ CARNIVAL (underwater)

@asset("carousel_horse", "medium", category="carnival", notes="~2.7 m carousel horse on a gold pole.")
def carousel_horse():
    lathe([(0.45, 0), (0.45, 0.1), (0.3, 0.16), (0, 0.16)], mat="M_Turquoise", segs=16)
    cyl(0.05, 2.6, (0, 0, 0.1), "M_Gold_metal", verts=10, bevel=0.0)
    hel = [(math.cos(t * 0.7) * 0.055, math.sin(t * 0.7) * 0.055, 0.2 + t * 0.06) for t in range(40)]
    tube(hel, 0.018, "M_CarnivalRed", segs=4)
    sphere(0.12, (0, 0, 2.72), "M_Gold_metal", seg=10, rings=6)
    zb = 1.25
    sphere(1.0, (0, 0, zb), "M_White", seg=16, rings=10, scale=(0.62, 0.3, 0.32))
    # neck and head (horse faces -X)
    tube(spline([(-0.45, 0, zb + 0.1), (-0.6, 0, zb + 0.45), (-0.65, 0, zb + 0.7)], 3), 0.17, "M_White", segs=10,
         radii=lambda t: 0.19 - 0.05 * t)
    sphere(1.0, (-0.78, 0, zb + 0.72), "M_White", seg=12, rings=8, scale=(0.3, 0.14, 0.15), rot=(0, 25, 0))
    sphere(0.06, (-0.98, 0, zb + 0.62), "M_Coral", seg=8, rings=5)
    for s in (-1, 1):
        sphere(0.035, (-0.78, s * 0.13, zb + 0.8), "M_Black", seg=6, rings=4)
        cyl(0.05, 0.16, (-0.68, s * 0.07, zb + 0.84), "M_White", verts=6, r2=0.0, bevel=0.0, rot=(0, -15, 0))
    # mane & tail
    for k in range(5):
        t = k / 4
        p = Vector((-0.42 - 0.25 * t, 0, zb + 0.35 + 0.5 * t))
        sphere(0.11, p + Vector((0.08, 0, 0.02)), "M_Coral", seg=8, rings=5, scale=(0.8, 0.6, 1.2))
    tube(spline([(0.6, 0, zb + 0.05), (0.85, 0, zb - 0.1), (0.9, 0, zb - 0.45)], 3), 0.09, "M_Coral", segs=8,
         radii=lambda t: 0.1 * (1 - 0.6 * t))
    # legs (front pair raised: prancing)
    legs = [((-0.35, 0.12), [(0, 0, 0), (-0.2, 0, -0.2), (-0.1, 0, -0.45)]),
            ((-0.35, -0.12), [(0, 0, 0), (-0.25, 0, -0.15), (-0.2, 0, -0.4)]),
            ((0.38, 0.12), [(0, 0, 0), (0.08, 0, -0.35), (0.05, 0, -0.65)]),
            ((0.38, -0.12), [(0, 0, 0), (0.12, 0, -0.3), (0.15, 0, -0.62)])]
    for (x, y), rel in legs:
        pts = [Vector((x, y, zb - 0.1)) + Vector(p) for p in rel]
        tube(spline(pts, 3), 0.075, "M_White", segs=8, radii=lambda t: 0.08 - 0.02 * t)
        sphere(0.07, pts[-1], "M_Gold_metal", seg=8, rings=5, scale=(1, 1, 0.7))
    # saddle
    sphere(1.0, (0.05, 0, zb + 0.27), "M_CarnivalRed", seg=12, rings=6, scale=(0.3, 0.33, 0.08))
    torus(0.31, 0.025, (0.05, 0, zb + 0.24), "M_Gold_metal", seg=16, mseg=4, scale_minor=(1, 1))
    for s in (-1, 1):
        sphere(0.1, (0.05, s * 0.3, zb + 0.08), "M_BulbYellow_emit", seg=8, rings=5, scale=(0.5, 0.3, 1.0))


@asset("carnival_tent", "large", category="carnival", notes="~5.5 m striped big-top tent with entrance.")
def carnival_tent():
    n = 16
    R = 2.4
    for i in range(n):
        a = 2 * math.pi * (i + 0.5) / n
        w = 2 * R * math.sin(math.pi / n) + 0.02
        if i in (11, 12):  # front entrance gap (around -Y)
            continue
        box(w, 0.12, 2.2, (math.cos(a) * R, math.sin(a) * R, 0), "M_CarnivalRed" if i % 2 else "M_White",
            bevel=0.03, segs=1, rot=(0, 0, math.degrees(a) + 90))
    cyl(R - 0.05, 0.1, (0, 0, 0), "M_Sand", verts=16, bevel=0.03, segs=1)
    cyl(R - 0.3, 2.2, (0, 0, 0.05), "M_DeepBlue", verts=16, bevel=0.0)
    # roof gores
    gores(n, R + 0.45, 2.2, 5.0, ["M_CarnivalRed", "M_White"], rows=5, cols=2, solid=0.06, concave=1.6)
    for i in range(n * 2):
        a = 2 * math.pi * (i + 0.5) / (n * 2)
        p = Vector((math.cos(a) * (R + 0.45), math.sin(a) * (R + 0.45), 2.17))
        prism(arc_pts(0.22, math.pi, 2 * math.pi, 7), 0.04, p, "M_Turquoise" if i % 2 else "M_BulbYellow_emit",
              bevel=0.0, rot=(0, 0, math.degrees(a) + 90))
    cyl(0.05, 0.9, (0, 0, 4.9), "M_Gold_metal", verts=6, bevel=0.0)
    prism([(0, 0), (0.7, 0.18), (0, 0.38)], 0.03, (0.03, 0, 5.4), "M_Turquoise", bevel=0.0)
    sphere(0.1, (0, 0, 5.85), "M_Gold_metal", seg=8, rings=5)
    # entrance curtains tied back
    for s in (-1, 1):
        a = 2 * math.pi * (11.5 + (0.5 if s > 0 else -0.5) * 1.0 + 0.5) / n
        x = s * 0.75
        prism([(-0.25, 0), (0.25, 0), (0.1, 1.1), (0.3, 2.2), (-0.3, 2.2), (-0.1, 1.1)], 0.08,
              (x, -R + 0.15, 0), "M_CarnivalRed", bevel=0.02, segs=1)
        torus(0.13, 0.03, (x, -R + 0.1, 1.1), "M_Gold_metal", seg=10, mseg=4)
    box(1.8, 0.2, 0.3, (0, -R, 2.2), "M_Gold_metal", bevel=0.05, segs=1)


@asset("coral_a", "medium", category="carnival", notes="~1.6 m branching coral.")
def coral_a():
    r = rng()

    def branch(p, d, length, rad, depth):
        end = p + d * length
        mid = p + d * length * 0.5 + Vector((r.uniform(-0.08, 0.08), r.uniform(-0.08, 0.08), 0))
        tube(spline([p, mid, end], 2), rad, "M_Coral", segs=8, radii=lambda t: rad * (1 - 0.3 * t))
        if depth == 0:
            sphere(rad * 0.85, end, "M_Coral", seg=8, rings=5)
            return
        for k in range(2):
            ang = r.uniform(25, 45) * (1 if k == 0 else -1)
            nd = (mrot(r.uniform(-20, 20), ang, r.uniform(0, 360)) @ d.to_4d()).to_3d()
            nd = (d * 0.6 + nd * 0.6).normalized()
            branch(end, nd, length * 0.75, rad * 0.75, depth - 1)
    ico(0.3, (0, 0, 0.05), "M_Sand", sub=1, scale=(1.4, 1.4, 0.4), jitter=0.2, smooth=40)
    for k in range(3):
        a = 2 * math.pi * k / 3
        d = Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, 1)).normalized()
        branch(Vector((0, 0, 0.05)), d, 0.55, 0.1, 2)


@asset("coral_b", category="carnival", notes="~1.2 m tube coral cluster.")
def coral_b():
    r = rng()
    ico(0.35, (0, 0, 0.05), "M_Sand", sub=1, scale=(1.5, 1.3, 0.4), jitter=0.2, smooth=40)
    specs = [(0, 0, 1.1, 0.2), (0.32, 0.1, 0.8, 0.16), (-0.3, 0.05, 0.7, 0.17), (0.1, -0.3, 0.55, 0.14),
             (-0.1, 0.32, 0.6, 0.13)]
    for i, (x, y, h, rad) in enumerate(specs):
        mat = "M_CoralPurple" if i % 2 == 0 else "M_Turquoise"
        lathe([(rad * 0.8, 0), (rad, h * 0.5), (rad * 1.25, h), (rad * 1.05, h + 0.04), (rad * 0.8, h - 0.02),
               (0, h - 0.25)], (x, y, 0.0), mat, segs=12, rot=(r.uniform(-8, 8), r.uniform(-8, 8), 0), smooth=60)


@asset("buoy", category="carnival", notes="~2 m striped buoy with lamp.")
def buoy():
    prof = [(0, 0), (0.4, 0.0), (0.62, 0.25), (0.65, 0.6), (0.55, 0.95), (0.32, 1.15), (0, 1.18)]
    striped_lathe(prof, [0.35, 0.6, 0.85], ["M_CarnivalRed", "M_White"], segs=20, smooth=50)
    torus(0.66, 0.06, (0, 0, 0.6), "M_DeepBlue", seg=20, mseg=6)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        tube([(math.cos(a) * 0.28, math.sin(a) * 0.28, 1.1), (math.cos(a) * 0.15, math.sin(a) * 0.15, 1.7)], 0.03,
             "M_Iron_metal", segs=5)
    cyl(0.18, 0.06, (0, 0, 1.68), "M_Iron_metal", verts=10, bevel=0.02)
    sphere(0.14, (0, 0, 1.86), "M_BulbYellow_emit", seg=10, rings=6)
    cyl(0.17, 0.06, (0, 0, 1.98), "M_Iron_metal", verts=10, r2=0.05, bevel=0.01)
    torus(0.12, 0.025, (0, 0, -0.0), "M_Iron_metal", seg=10, mseg=4, rot=(90, 0, 0))


@asset("ticket_booth", "medium", category="carnival", notes="~3 m carnival ticket booth facing -Y.")
def ticket_booth():
    box(1.8, 1.5, 0.15, (0, 0, 0), "M_Sand", bevel=0.04, segs=1)
    box(1.6, 1.3, 1.0, (0, 0, 0.15), "M_Turquoise", bevel=0.06, segs=2)
    box(1.7, 1.4, 0.08, (0, 0, 1.15), "M_Gold_metal", bevel=0.03, segs=1)
    for x in (-0.75, 0.75):
        for y in (-0.6, 0.6):
            cyl(0.06, 1.1, (x, y, 1.2), "M_White", verts=8, bevel=0.0)
    box(1.6, 0.08, 0.35, (0, 0.6, 1.2), "M_Turquoise", bevel=0.02, segs=1)
    box(1.6, 0.06, 0.9, (0, 0.62, 1.4), "M_DeepBlue", bevel=0.02, segs=1)
    box(1.7, 0.4, 0.06, (0, -0.68, 1.15), "M_WoodWarm", bevel=0.02, segs=1)
    # striped pyramid roof via gores (4 sided)
    gores(8, 1.3, 2.3, 3.0, ["M_CarnivalRed", "M_White"], rows=3, cols=1, solid=0.06, concave=1.0,
          phase=math.pi / 8)
    lathe([(0, 2.27), (1.25, 2.27), (0, 2.28)], mat="M_CarnivalRed", segs=8, cap=False)
    sphere(0.1, (0, 0, 3.05), "M_Gold_metal", seg=8, rings=5)
    # sign with bulbs
    box(1.2, 0.08, 0.45, (0, -0.72, 2.35), "M_CarnivalRed", bevel=0.04, segs=2)
    box(0.9, 0.04, 0.2, (0, -0.77, 2.47), "M_White", bevel=0.01, segs=1)
    for k in range(7):
        sphere(0.035, (-0.5 + k * 1.0 / 6, -0.78, 2.4), "M_BulbYellow_emit", seg=6, rings=4)
    for k in range(4):
        sphere(0.06, (-0.6 + k * 0.4, -0.66, 0.6), "M_BulbYellow_emit", seg=6, rings=4)


@asset("ferris_cabin", "medium", category="carnival",
       notes="Ferris-wheel gondola; hanger pivot ring at top (z ~2.35 above the ground origin).")
def ferris_cabin():
    lathe([(0, 0.0), (0.55, 0.0), (0.8, 0.25), (0.85, 0.8), (0, 0.8)], mat="M_Turquoise", segs=20, smooth=45)
    torus(0.85, 0.05, (0, 0, 0.8), "M_Gold_metal", seg=20, mseg=5)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        cyl(0.04, 0.75, (math.cos(a) * 0.78, math.sin(a) * 0.78, 0.8), "M_Gold_metal", verts=6, bevel=0.0)
    lathe([(0.9, 1.55), (0.85, 1.65), (0.5, 1.85), (0.1, 1.95), (0, 1.96)], mat="M_CarnivalRed", segs=20)
    lathe([(0, 1.54), (0.9, 1.54), (0, 1.55)], mat="M_CarnivalRed", segs=20, cap=False)
    for k in range(10):
        a = 2 * math.pi * k / 10
        sphere(0.04, (math.cos(a) * 0.9, math.sin(a) * 0.9, 1.52), "M_BulbYellow_emit", seg=6, rings=4)
    box(0.9, 0.5, 0.08, (0, 0, 0.35), "M_WoodWarm", bevel=0.02, segs=1)
    cyl(0.04, 0.45, (0, 0, 1.95), "M_Iron_metal", verts=6, bevel=0.0)
    torus(0.12, 0.035, (0, 0, 2.48), "M_Gold_metal", seg=12, mseg=5, rot=(90, 0, 0))


@asset("seashell", category="carnival", notes="~1 m scallop shell standing upright, facing front.")
def seashell():
    rows = []
    nr, nc = 7, 25
    for i in range(nr + 1):
        t = i / nr
        row = []
        for j in range(nc + 1):
            a = math.radians(20 + 140 * j / nc)
            rib = 0.04 * abs(math.sin(j * math.pi * 9 / nc)) * t
            rr = 0.05 + 0.55 * t + rib
            x = math.cos(a) * rr
            z = math.sin(a) * rr
            y = -0.18 * math.sin(math.pi * t * 0.9) * (1 - abs(j / nc - 0.5)) - rib * 0.8
            row.append((x, y, z + 0.1))
        rows.append(row)
    sheet(rows, "M_Coral", solid=0.04, smooth=60)
    prism([(-0.15, 0.0), (0.15, 0.0), (0.1, 0.18), (-0.1, 0.18)], 0.06, (0, 0, 0.02), "M_PetalPink", bevel=0.02,
          segs=1)
    sphere(0.07, (0.0, -0.1, 0.3), "M_Pearl", seg=10, rings=6)
    ico(0.25, (0, 0.05, 0.02), "M_Sand", sub=1, scale=(1.5, 1.0, 0.25), jitter=0.2, smooth=40)


# ================================================================ FACTORY

@asset("smokestack", "medium", category="factory", notes="~8.5 m brick smokestack with ladder.")
def smokestack():
    box(1.9, 1.9, 0.7, (0, 0, 0), "M_FactoryPurple", bevel=0.08, segs=2)
    lathe([(0.8, 0.7), (0.75, 1.0), (0.55, 7.6), (0.7, 7.85), (0.72, 8.2), (0.6, 8.25), (0.48, 8.0),
           (0, 7.6)], mat="M_Brick", segs=20, smooth=40)
    for z in (2.2, 4.4, 6.6):
        rr = 0.75 - (z - 1.0) * (0.2 / 6.6)
        torus(rr + 0.02, 0.06, (0, 0, z), "M_Soot", seg=20, mseg=5)
    torus(0.7, 0.05, (0, 0, 8.2), "M_EnergyOrange_emit", seg=20, mseg=4)
    for s in (-1, 1):
        tube([(s * 0.2, -0.85, 0.7), (s * 0.2, -0.62, 7.4)], 0.03, "M_Steel_metal", segs=5)
    for k in range(18):
        z = 1.0 + k * 0.36
        y = -0.85 + (z - 0.7) * (0.23 / 6.7)
        cyl(0.02, 0.4, (-0.2, y, z), "M_Steel_metal", verts=5, bevel=0.0, rot=(0, 90, 0))
    hazard_strip(1.9, (0, -0.96, 0.55), axis="X", w=0.04, h=0.12, n=8)


@asset("assembly_arm", "medium", category="factory", notes="~2.6 m robotic assembly arm with claw.")
def assembly_arm():
    lathe([(0.6, 0), (0.6, 0.2), (0.5, 0.3), (0, 0.3)], mat="M_FactoryPurple", segs=20)
    hazard_strip(1.0, (0, -0.55, 0.05), axis="X", w=0.06, h=0.12, n=6)
    cyl(0.4, 0.3, (0, 0, 0.3), "M_Steel_metal", verts=16, bevel=0.04)
    j1 = Vector((0, 0, 0.8))
    for s in (-1, 1):
        box(0.12, 0.4, 0.6, (s * 0.25, 0, 0.5), "M_Warning", bevel=0.04, segs=1)
    cyl(0.18, 0.62, j1 + Vector((-0.31, 0, 0)), "M_Brass_metal", verts=14, bevel=0.04, rot=(0, 90, 0))
    j2 = j1 + Vector((0, -0.55, 0.95))
    tube([j1, j2], 0.15, "M_Warning", segs=10)
    cyl(0.16, 0.5, j2 + Vector((-0.25, 0, 0)), "M_Brass_metal", verts=14, bevel=0.04, rot=(0, 90, 0))
    j3 = j2 + Vector((0, -0.75, -0.25))
    tube([j2, j3], 0.11, "M_Warning", segs=10)
    tube(spline([j1 + Vector((0.2, 0.05, 0.1)), j1 + Vector((0.25, -0.3, 0.6)), j2 + Vector((0.2, 0.05, 0))], 3),
         0.035, "M_Soot", segs=5)
    cyl(0.12, 0.2, j3, "M_Steel_metal", verts=12, bevel=0.03, rot=(180, 0, 0))
    wrist = j3 + Vector((0, 0, -0.2))
    box(0.36, 0.2, 0.1, wrist, "M_Steel_metal", bevel=0.03, segs=1, rot=None, base=False)
    for s in (-1, 1):
        prism([(0, 0), (0.06, 0), (0.12, -0.25), (0.05, -0.35), (0.0, -0.3)], 0.12,
              wrist + Vector((s * 0.12, 0, -0.03)), "M_Iron_metal", bevel=0.015, segs=1,
              rot=(0, 0, 0 if s > 0 else 180))
    sphere(0.06, j2 + Vector((0, -0.15, 0.17)), "M_EnergyOrange_emit", seg=8, rings=5)


@asset("factory_crate_stack", "medium", category="factory", notes="Stack of three steel-banded crates.")
def factory_crate_stack():
    crate(1.0, (-0.52, 0, 0), panel="M_FactoryPurpleLight", frame="M_Steel_metal", brace=False, banded=True)
    crate(1.0, (0.55, 0.05, 0), panel="M_FactoryPurpleLight", frame="M_Steel_metal", rotz=6, banded=True)
    crate(0.9, (0.0, 0.0, 1.0), panel="M_FactoryPurple", frame="M_Warning", rotz=-10, brace=True)
    prism([(-0.15, -0.13), (0.15, -0.13), (0.0, 0.14)], 0.02, (-0.52, -0.515, 0.55), "M_Warning", bevel=0.005,
          segs=1)


@asset("warning_sign", category="factory", notes="~1.9 m triangular warning sign on a post.")
def warning_sign():
    cyl(0.05, 1.4, (0, 0.05, 0), "M_Steel_metal", verts=8, bevel=0.0)
    lathe([(0.22, 0), (0.22, 0.06), (0.1, 0.1), (0, 0.1)], (0, 0.05, 0), "M_Soot", segs=10)
    tri = [(-0.5, 0), (0.5, 0), (0, 0.85)]
    prism(tri, 0.06, (0, 0, 1.15), "M_Soot", bevel=0.05, segs=2)
    tri2 = [(-0.38, 0.08), (0.38, 0.08), (0, 0.72)]
    prism(tri2, 0.08, (0, -0.005, 1.15), "M_Warning", bevel=0.02, segs=1)
    box(0.07, 0.1, 0.3, (0, -0.0, 1.47), "M_Soot", bevel=0.025, segs=1, taper=(1.3, 1))
    sphere(0.045, (0, -0.03, 1.38), "M_Soot", seg=8, rings=5)


@asset("energy_tube", category="factory", notes="~2.1 m glass energy tube with emissive core.")
def energy_tube():
    lathe([(0.45, 0), (0.45, 0.15), (0.35, 0.3), (0, 0.3)], mat="M_FactoryPurple", segs=16)
    cyl(0.32, 0.12, (0, 0, 0.28), "M_Brass_metal", verts=16, bevel=0.03)
    cyl(0.26, 1.4, (0, 0, 0.38), "M_Glass_glass", verts=16, bevel=0.0, smooth=50)
    cyl(0.12, 1.4, (0, 0, 0.38), "M_EnergyOrange_emit", verts=10, bevel=0.0)
    for z in (0.7, 1.1, 1.5):
        torus(0.27, 0.025, (0, 0, z), "M_Brass_metal", seg=16, mseg=4)
    cyl(0.32, 0.14, (0, 0, 1.75), "M_Brass_metal", verts=16, bevel=0.03)
    lathe([(0.3, 1.88), (0.22, 2.0), (0.08, 2.05), (0, 2.05)], mat="M_FactoryPurpleLight", segs=16)
    tube(spline([(0.3, 0, 1.82), (0.55, 0, 1.6), (0.55, 0, 0.5), (0.3, 0, 0.32)], 3), 0.04, "M_Copper_metal", segs=6)


@asset("clock_face_broken", "medium", category="factory", notes="~2 m broken clock face standing on its rim, facing front.")
def clock_face_broken():
    r = rng()
    R = 0.95
    c = Vector((0, 0, R + 0.08))
    # disc with a missing wedge (upper right)
    a0, a1 = math.radians(20), math.radians(65)
    pts = [(0.12, 0.08)] + [(math.cos(a) * R, math.sin(a) * R) for a in
                            [a1 + (2 * math.pi - (a1 - a0)) * i / 30 for i in range(31)]]
    prism(pts, 0.1, c, "M_ClockFace", bevel=0.02, segs=1)
    rim = [(math.cos(a) * (R + 0.08), math.sin(a) * (R + 0.08)) for a in
           [a1 + (2 * math.pi - (a1 - a0)) * i / 30 for i in range(31)]]
    rimi = [(math.cos(a) * (R - 0.02), math.sin(a) * (R - 0.02)) for a in
            [a1 + (2 * math.pi - (a1 - a0)) * i / 30 for i in range(31)]]
    ring_prism(rim, rimi, 0.18, c, "M_Brass_metal", bevel=0.03, segs=1, closed=False)
    for k in range(12):
        a = math.radians(90 - 30 * k)
        if a0 < (a % (2 * math.pi)) < a1:
            continue
        p = c + Vector((math.cos(a) * R * 0.82, -0.06, math.sin(a) * R * 0.82))
        box(0.06, 0.04, 0.16 if k % 3 == 0 else 0.1, p, "M_Soot", bevel=0.01, segs=1,
            rot=(0, -math.degrees(a) + 90, 0), base=False)
    box(0.06, 0.04, 0.55, c + Vector((0, -0.08, 0)), "M_Soot", bevel=0.015, segs=1, rot=(0, -125, 0))
    tube([c + Vector((0, -0.1, 0)), c + Vector((-0.2, -0.1, 0.25)), c + Vector((-0.12, -0.1, 0.62))], 0.025,
         "M_Soot", segs=5)
    cyl(0.07, 0.08, c + Vector((0, -0.04, 0)), "M_Brass_metal", verts=10, bevel=0.02, rot=(90, 0, 0))
    # cracks
    for k in range(3):
        a = math.radians(r.uniform(160, 330))
        p = c + Vector((math.cos(a) * 0.2, -0.055, math.sin(a) * 0.2))
        pts = [p]
        for s in range(4):
            pts.append(pts[-1] + Vector((math.cos(a) * 0.15 + r.uniform(-0.05, 0.05), 0,
                                         math.sin(a) * 0.15 + r.uniform(-0.05, 0.05))))
        tube(pts, 0.012, "M_Soot", segs=4, flat=0.4)
    # fallen shards and stand
    for k, (x, y, rz) in enumerate(((0.9, -0.4, 20), (1.15, -0.2, -35))):
        prism([(0, 0), (0.3, 0), (0.12, 0.22)], 0.08, (x, y, 0.04), "M_ClockFace", bevel=0.01, segs=1,
              rot=(90, 0, rz))
    box(0.9, 0.5, 0.12, (0, 0.05, 0), "M_FactoryPurple", bevel=0.04, segs=1)


# ================================================================ HUB

@asset("fountain", "large", category="hub", notes="~4.2 m wide festival fountain with water basin.")
def fountain():
    basin = [(0, 0), (2.1, 0), (2.1, 0.55), (1.95, 0.7), (1.8, 0.62), (1.75, 0.2), (0, 0.2)]
    lathe(basin, mat="M_Cobble", segs=16, cap=False, smooth=25)
    for k in range(16):
        a = 2 * math.pi * (k + 0.5) / 16
        box(0.6, 0.3, 0.08, (math.cos(a) * 1.95, math.sin(a) * 1.95, 0.66), "M_Teal" if k % 2 else "M_StoneLight",
            bevel=0.03, segs=1, rot=(0, 0, math.degrees(a) + 90))
    cyl(1.78, 0.32, (0, 0, 0.18), "M_Water_glass", verts=24, bevel=0.0, smooth=60)
    lathe([(0.45, 0.2), (0.4, 0.5), (0.25, 0.7), (0.22, 1.3), (0.28, 1.4), (0, 1.4)], mat="M_StoneLight", segs=16)
    bowl = [(0.2, 1.35), (0.9, 1.5), (1.05, 1.7), (0.98, 1.74), (0.85, 1.62), (0, 1.6)]
    lathe(bowl, mat="M_StoneLight", segs=20, smooth=40)
    cyl(0.88, 0.08, (0, 0, 1.58), "M_Water_glass", verts=20, bevel=0.0)
    lathe([(0.16, 1.6), (0.13, 2.2), (0.2, 2.3), (0, 2.3)], mat="M_StoneLight", segs=12)
    lathe([(0.12, 2.25), (0.45, 2.35), (0.52, 2.5), (0.44, 2.5), (0, 2.42)], mat="M_Teal", segs=16)
    sphere(0.35, (0, 0, 2.55), "M_Water_glass", seg=16, rings=8, scale=(1, 1, 0.6))
    star = star_pts(0.22, 0.1)
    prism(star, 0.1, (0, 0, 2.95), "M_SunnyYellow", bevel=0.02, segs=1)
    for k in range(6):
        a = 2 * math.pi * k / 6
        d = Vector((math.cos(a), math.sin(a), 0))
        tube(spline([d * 0.45 + Vector((0, 0, 2.5)), d * 0.75 + Vector((0, 0, 2.55)), d * 0.95 + Vector((0, 0, 1.75))],
                    3), 0.05, "M_Water_glass", segs=6, radii=lambda t: 0.05 + 0.03 * t)
        tube(spline([d * 1.0 + Vector((0, 0, 1.7)), d * 1.35 + Vector((0, 0, 1.6)), d * 1.55 + Vector((0, 0, 0.5))],
                    3), 0.05, "M_Water_glass", segs=6, radii=lambda t: 0.05 + 0.03 * t)


def heart_core(size, depth, loc, mat="M_HeartCore_emit"):
    pts = heart_pts(size, 36)
    return prism(pts, depth, loc, mat, bevel=depth * 0.35, segs=3, bevel_angle=50, smooth=50)


@asset("heart_machine", "large", category="hub",
       notes="~9 m hub centrepiece. Child node 'CoreSlot' = the emissive heart core (swap/animate in Godot).")
def heart_machine():
    lathe([(4.0, 0), (4.0, 0.35), (3.6, 0.45), (3.4, 0.75), (3.0, 0.85), (0, 0.85)], mat="M_Cobble", segs=32, smooth=30)
    torus(3.4, 0.09, (0, 0, 0.75), "M_Teal", seg=32, mseg=5)
    lathe([(2.0, 0.85), (2.0, 1.4), (1.7, 1.6), (1.5, 3.0), (1.65, 3.2), (0, 3.2)], mat="M_Pearl", segs=24, smooth=35)
    for z in (1.5, 2.3, 3.1):
        torus(1.7 - (z - 1.5) * 0.1, 0.07, (0, 0, z), "M_Brass_metal", seg=24, mseg=5)
    # heart frame (socket) facing front
    hc = Vector((0, -0.2, 3.3))
    outer = heart_pts(4.2, 40)
    inner = [(x * 0.74, 0.32 + z * 0.78) for (x, z) in outer]
    ring_prism(outer, inner, 0.6, hc, "M_Gold_metal", bevel=0.1, segs=2, smooth=40)
    back = [(x * 0.8, 0.25 + z * 0.82) for (x, z) in outer]
    prism(back, 0.15, hc + Vector((0, 0.32, 0)), "M_Violet", bevel=0.03, segs=1)
    for k in range(10):
        i = int(k * len(outer) / 10)
        x, z = outer[i]
        sphere(0.11, hc + Vector((x * 0.87, -0.32, 0.16 + z * 0.89)), "M_BulbWarm_emit", seg=8, rings=5)
    with child_group("CoreSlot"):
        heart_core(2.4, 0.55, hc + Vector((0, -0.05, 0.75)))
    # side towers with gears
    for s in (-1, 1):
        x = s * 2.9
        lathe([(0.6, 0.8), (0.55, 4.5), (0.65, 4.7), (0.4, 5.2), (0, 5.4)], (x, 0.6, 0.0), "M_Teal", segs=16)
        for z in (2.0, 3.6):
            torus(0.56, 0.05, (x, 0.6, z), "M_Brass_metal", seg=16, mseg=4)
        gear(0.75, 12, 0.22, (x, -0.05, 4.6), rim="M_Copper_metal", hub="M_Brass_metal", spokes=4)
        sphere(0.2, (x, 0.6, 5.5), "M_BulbWarm_emit", seg=10, rings=6)
        tube(spline([(x, 0.6, 2.8), (x - s * 0.8, 0.9, 3.4), (s * 1.3, 0.9, 5.4), (s * 0.4, 0.5, 6.9)], 4), 0.16,
             "M_Copper_metal", segs=10)
    gear(0.9, 14, 0.25, (0, 0.5, 7.6), rim="M_Brass_metal", hub="M_Copper_metal", spokes=5)
    # crown dome + spire + pinwheel
    lathe([(1.1, 7.4), (1.15, 7.6), (0.9, 8.2), (0.45, 8.55), (0, 8.65)], (0, 0.9, 0), "M_RoofTerracotta", segs=20)
    cyl(0.05, 0.6, (0, 0.9, 8.6), "M_Gold_metal", verts=8, bevel=0.0)
    for k in range(4):
        prism([(0, 0), (0.35, 0.05), (0.3, 0.25)], 0.03, (0, 0.85, 9.15), ["M_FabricRed", "M_SunnyYellow",
              "M_Teal", "M_PetalPink"][k], bevel=0.0, rot=(0, 90 * k, 0))
    sphere(0.08, (0, 0.82, 9.15), "M_Gold_metal", seg=8, rings=5)
    cyl(0.9, 4.2, (0, 0.9, 3.2), "M_Pearl", verts=16, bevel=0.05, r2=0.75)
    # front stairs
    for k in range(3):
        box(2.4 - k * 0.3, 0.5, 0.28, (0, -3.45 + k * 0.4, k * 0.28), "M_StoneLight", bevel=0.05, segs=1)


@asset("festival_arch", "large", category="hub", notes="~6.4 m festival gate, 4 m opening, faces front.")
def festival_arch():
    for s in (-1, 1):
        x = s * 2.4
        box(1.1, 1.1, 0.4, (x, 0, 0), "M_StoneLight", bevel=0.08, segs=2)
        for k, m in enumerate(("M_Teal", "M_WallCream", "M_RoofTerracotta", "M_WallCream")):
            lathe([(0.42, 0), (0.45, 0.05), (0.45, 0.95), (0.42, 1.0)], (x, 0, 0.4 + k * 1.0), m, segs=16,
                  cap=True, smooth=40)
            torus(0.46, 0.05, (x, 0, 0.4 + k * 1.0), "M_SunnyYellow", seg=16, mseg=4)
        lathe([(0.55, 4.4), (0.6, 4.5), (0.3, 4.9), (0, 5.05)], (x, 0, 0), "M_RoofTerracotta", segs=12)
        cyl(0.03, 0.8, (x, 0, 5.0), "M_Iron_metal", verts=6, bevel=0.0)
        prism([(0, 0), (0.55, 0.15), (0, 0.32)], 0.03, (x + 0.02, 0, 5.4), "M_SunnyYellow" if s < 0 else "M_Teal",
              bevel=0.0)
    # arch beam
    ring_prism(arc_pts(2.95, 0, math.pi, 20), arc_pts(2.45, 0, math.pi, 20), 0.5, (0, 0, 3.6), "M_WoodWarm",
               bevel=0.06, segs=1, closed=False)
    for k in range(9):
        a = math.pi * (k + 0.5) / 9
        sphere(0.09, (math.cos(a) * 2.7, -0.27, 3.6 + math.sin(a) * 2.7), "M_BulbWarm_emit", seg=8, rings=5)
    # sign board
    box(2.8, 0.2, 0.85, (0, -0.25, 5.45), "M_SunnyYellow", bevel=0.08, segs=2)
    box(2.5, 0.06, 0.6, (0, -0.37, 5.57), "M_RoofTerracotta", bevel=0.03, segs=1)
    heart_core(0.45, 0.1, (0, -0.42, 5.62), mat="M_HeartRed")
    # bunting under the arch
    pts = catenary((-1.95, -0.1, 3.9), (1.95, -0.1, 3.9), 0.4, 14)
    tube(pts, 0.02, "M_Rope", segs=4)
    mats = ["M_FabricRed", "M_SunnyYellow", "M_Teal", "M_PetalPink"]
    for i in range(9):
        t = (i + 0.5) / 9
        x = -1.95 + 3.9 * t
        z = 3.9 - 0.4 * 4 * t * (1 - t)
        prism([(0, -0.3), (0.14, 0), (-0.14, 0)], 0.02, (x, -0.1, z - 0.01), mats[i % 4], bevel=0.0)


@asset("museum_building", "large", category="hub", notes="~8.5 m museum with columns, pediment and dome.")
def museum_building():
    for k in range(3):
        box(8.0 - k * 0.4, 6.4 - k * 0.3, 0.25, (0, k * 0.15, k * 0.25), "M_StoneLight", bevel=0.05, segs=1)
    box(7.0, 5.0, 4.0, (0, 0.5, 0.75), "M_WallCream", bevel=0.08, segs=1)
    box(7.3, 5.3, 0.35, (0, 0.5, 4.75), "M_StoneLight", bevel=0.06, segs=1)
    for i in range(6):
        x = -3.0 + i * 1.2
        box(0.65, 0.65, 0.2, (x, -2.4, 0.75), "M_StoneLight", bevel=0.04, segs=1)
        lathe([(0.26, 0.95), (0.26, 2.2), (0.23, 4.3), (0.2, 4.4)], mat="M_Pearl", segs=16,
              rfunc=lambda a, z, r: r * (1 - 0.05 * abs(math.cos(6 * a))), smooth=60, loc=(x, -2.4, 0))
        box(0.6, 0.6, 0.15, (x, -2.4, 4.4), "M_StoneLight", bevel=0.04, segs=1)
    box(7.4, 1.0, 0.3, (0, -2.4, 4.55), "M_StoneLight", bevel=0.05, segs=1)
    # pediment
    prism([(-3.8, 0), (3.8, 0), (0, 1.5)], 1.2, (0, -2.25, 4.85), "M_WallCream", bevel=0.04, segs=1)
    for s in (-1, 1):
        L = math.hypot(3.9, 1.5)
        ang = math.degrees(math.atan2(1.5, 3.9))
        box(L + 0.2, 6.4, 0.2, (s * 1.95, 0.4, 4.85 + 0.75 + 0.1), "M_RoofTerracotta", bevel=0.05, segs=1,
            rot=(0, s * ang, 0), base=False)
    round_window(0, 5.4, 0.35, -2.86, frame="M_SunnyYellow")
    # dome
    lathe([(1.7, 5.1), (1.7, 5.6), (1.6, 5.8), (0, 5.8)], (0, 1.0, 0), "M_StoneLight", segs=24)
    lathe([(1.55, 5.75), (1.5, 6.4), (1.1, 7.2), (0.5, 7.6), (0, 7.68)], (0, 1.0, 0), "M_Teal", segs=24, smooth=50)
    for k in range(8):
        a = 2 * math.pi * k / 8
        tube(spline([(math.cos(a) * 1.56, 1.0 + math.sin(a) * 1.56, 5.8), (math.cos(a) * 1.4, 1.0 + math.sin(a) * 1.4, 6.8),
                     (math.cos(a) * 0.55, 1.0 + math.sin(a) * 0.55, 7.58)], 3), 0.05, "M_Gold_metal", segs=5)
    cyl(0.12, 0.5, (0, 1.0, 7.6), "M_Gold_metal", verts=8, bevel=0.03)
    sphere(0.18, (0, 1.0, 8.25), "M_Gold_metal", seg=10, rings=6)
    # doors and windows
    door(0, -2.0, w=1.6, h=2.8, z=0.75, mat="M_Teal", frame="M_SunnyYellow")
    for x in (-2.4, 2.4):
        window(x, 1.8, 0.9, 1.6, -2.02, shutters=None, frame="M_SunnyYellow")
    for y in (-0.5, 1.5):
        window(y, 1.8, 0.9, 1.4, -3.52, rotz=90, shutters=None, frame="M_SunnyYellow")
        window(-y, 1.8, 0.9, 1.4, -3.52, rotz=-90, shutters=None, frame="M_SunnyYellow")
    # banners between columns
    for x in (-2.4, 2.4):
        prism([(-0.3, 0), (0, 0.25), (0.3, 0), (0.3, 1.6), (-0.3, 1.6)], 0.04, (x, -2.45, 2.6), "M_FabricRed",
              bevel=0.01, segs=1)
        prism(star_pts(0.15, 0.07), 0.05, (x, -2.46, 3.5), "M_SunnyYellow", bevel=0.0)
