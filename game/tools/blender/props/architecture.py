"""Architecture kit (Festival Town / Workshop palettes)."""

import math

from mathutils import Matrix, Vector

from .core import (arc_pts, box, circle_pts, cyl, ico, lathe, mrot, prism, ring_prism, rng,
                   sphere, spline, torus, tube, catenary, gear_pts)
from .registry import asset


# ---------------------------------------------------------------- reusable pieces

def box1(*a, **k):
    """Box with a single-segment chamfer (cheap detail pieces)."""
    k.setdefault("segs", 1)
    return box(*a, **k)


def window(x, z, w, h, y0, frame="M_WoodWarm", shutters="M_Teal", sill=True, cross=True,
           rotz=0.0, flowers=False):
    """Rectangular window on a wall whose outer face is the plane y=y0 (facing -Y).
    rotz rotates the whole window around the world Z axis (for side walls)."""
    R = mrot(0, 0, rotz)

    def P(px, py, pz):
        return R @ Vector((px, py, pz))
    rr = (0, 0, rotz)
    box1(w, 0.06, h, P(x, y0 + 0.02, z), "M_WindowGlow_emit", bevel=0.0, rot=rr)
    t = 0.1
    box1(w + 2 * t, 0.14, t, P(x, y0 - 0.03, z - t), frame, bevel=0.03, rot=rr)
    box1(w + 2 * t, 0.14, t, P(x, y0 - 0.03, z + h), frame, bevel=0.03, rot=rr)
    box1(t, 0.14, h, P(x - w / 2 - t / 2, y0 - 0.03, z), frame, bevel=0.03, rot=rr)
    box1(t, 0.14, h, P(x + w / 2 + t / 2, y0 - 0.03, z), frame, bevel=0.03, rot=rr)
    if cross:
        box1(0.05, 0.08, h, P(x, y0 - 0.02, z), frame, bevel=0.015, rot=rr)
        box1(w, 0.08, 0.05, P(x, y0 - 0.02, z + h * 0.5 - 0.025), frame, bevel=0.015, rot=rr)
    if sill:
        box1(w + 0.35, 0.24, 0.08, P(x, y0 - 0.08, z - t - 0.08), frame, bevel=0.03, rot=rr)
    if shutters:
        for s in (-1, 1):
            sw = w * 0.5
            box1(sw, 0.06, h + 0.05, P(x + s * (w / 2 + t + sw / 2 + 0.02), y0 - 0.06, z - 0.02), shutters,
                bevel=0.025, rot=rr)
            box1(sw * 0.7, 0.03, 0.05, P(x + s * (w / 2 + t + sw / 2 + 0.02), y0 - 0.1, z + h * 0.3),
                "M_WoodDark", bevel=0.01, rot=rr)
            box1(sw * 0.7, 0.03, 0.05, P(x + s * (w / 2 + t + sw / 2 + 0.02), y0 - 0.1, z + h * 0.7),
                "M_WoodDark", bevel=0.01, rot=rr)
    if flowers:
        box1(w + 0.2, 0.25, 0.2, P(x, y0 - 0.16, z - t - 0.3), "M_WoodDark", bevel=0.03, rot=rr)
        r = rng()
        for k in range(4):
            px = x - w / 2 + (k + 0.5) * w / 4
            ico(0.12, P(px, y0 - 0.17, z - t - 0.06), "M_LeafLight", sub=1, jitter=0.2, smooth=60)
            sphere(0.055, P(px + r.uniform(-0.04, 0.04), y0 - 0.25, z - t - 0.0),
                   "M_PetalPink" if k % 2 else "M_FlowerYellow", seg=8, rings=4)


def round_window(x, z, r, y0, frame="M_WoodWarm", rotz=0.0):
    R = mrot(0, 0, rotz)

    def P(px, py, pz):
        return R @ Vector((px, py, pz))
    cyl(r, 0.06, P(x, y0 + 0.04, z), "M_WindowGlow_emit", verts=20, bevel=0.0, rot=(90, 0, rotz))
    torus(r + 0.04, 0.07, P(x, y0 - 0.02, z), frame, seg=20, mseg=6, rot=(90, 0, rotz))
    box(0.04, 0.06, 2 * r, P(x, y0 - 0.01, z - r), frame, bevel=0.01, rot=(0, 0, rotz))
    box(2 * r, 0.06, 0.04, P(x, y0 - 0.01, z - 0.02), frame, bevel=0.01, rot=(0, 0, rotz))


def arched_outline(w, h, n=10):
    pts = [(-w / 2, 0), (w / 2, 0)]
    pts += arc_pts(w / 2, 0, math.pi, n, 0, h - w / 2)
    return pts


def door(x, y0, w=1.1, h=2.1, mat="M_DoorBlue", frame="M_WoodDark", rotz=0.0, z=0.0):
    R = mrot(0, 0, rotz)

    def P(px, py, pz):
        return R @ Vector((px, py, pz))
    rr = (0, 0, rotz)
    prism(arched_outline(w, h, 12), 0.1, P(x, y0 - 0.02, z), mat, bevel=0.025, rot=rr)
    # plank grooves as raised strips
    for k in (-1, 0, 1):
        box1(0.05, 0.03, h - w / 2 - 0.1, P(x + k * w * 0.27, y0 - 0.08, z + 0.05), frame, bevel=0.01, rot=rr)
    # arched frame
    arc = [(-w / 2 - 0.06, 0)] + arc_pts(w / 2 + 0.06, math.pi, 0, 12, 0, h - w / 2) + [(w / 2 + 0.06, 0)]
    pts = [P(x + px, y0 - 0.04, z + pz) for (px, pz) in arc]
    tube(pts, 0.08, frame, segs=6)
    for hz in (0.45, h - w / 2 - 0.1):
        box1(w * 0.45, 0.03, 0.08, P(x - w * 0.2, y0 - 0.09, z + hz), "M_Iron_metal", bevel=0.01, rot=rr)
    sphere(0.06, P(x + w * 0.32, y0 - 0.12, z + 1.0), "M_Brass_metal", seg=10, rings=6)


def gable_roof(width, depth, z0, pitch_deg, mat="M_RoofTerracotta", overhang=0.35, thick=0.22,
               gable_mat="M_WallCream", ridge_mat="M_RoofDark", ridge_axis="Y", rows=3):
    """Two roof slabs meeting at a ridge. ridge_axis 'Y' = gable faces the front.
    width = span across the slopes, depth = length along the ridge. Returns the rise."""
    a = math.radians(pitch_deg)
    half = width / 2
    rise = half * math.tan(a)
    total = math.hypot(half, rise) + overhang
    L = depth + 2 * overhang
    apex = Vector((0, 0, z0 + rise))
    for s in (-1, 1):
        if ridge_axis == "Y":
            u = Vector((s * math.cos(a), 0, -math.sin(a)))
            n = Vector((s * math.sin(a), 0, math.cos(a)))
            dims, strip, rot = (total, L, thick), (0.12, L - 0.05, 0.08), (0, s * pitch_deg, 0)
        else:
            u = Vector((0, s * math.cos(a), -math.sin(a)))
            n = Vector((0, s * math.sin(a), math.cos(a)))
            dims, strip, rot = (L, total, thick), (L - 0.05, 0.12, 0.08), (-s * pitch_deg, 0, 0)
        c = apex + u * (total / 2 - 0.05) + n * (thick / 2)
        box(*dims, loc=c, mat=mat, bevel=0.06, rot=rot, base=False)
        for k in range(rows):
            along = -total / 2 + (k + 0.6) * total / rows
            p = c + u * along + n * (thick / 2 + 0.03)
            box(*strip, loc=p, mat=ridge_mat if k % 2 else mat, bevel=0.03, rot=rot, base=False)
    tri = [(-half, 0), (half, 0), (0, rise)]
    if ridge_axis == "Y":
        cyl(0.16, L + 0.05, (0, -L / 2 - 0.025, z0 + rise + thick * 0.9), ridge_mat, verts=10, rot=(-90, 0, 0))
        prism(tri, depth - 0.02, (0, 0, z0), gable_mat, bevel=0.0)
    else:
        cyl(0.16, L + 0.05, (-L / 2 - 0.025, 0, z0 + rise + thick * 0.9), ridge_mat, verts=10, rot=(0, 90, 0))
        prism(tri, depth - 0.02, (0, 0, z0), gable_mat, bevel=0.0, rot=(0, 0, 90))
    return rise


def crooked(amount=0.012, twist=0.012):
    def f(co):
        co.x += amount * co.z * co.z
        a = twist * co.z
        x, y = co.x, co.y
        co.x = x * math.cos(a) - y * math.sin(a)
        co.y = x * math.sin(a) + y * math.cos(a)
        return co
    return f


def plank_wall(w, h, y0, z0, mat_a="M_WoodWarm", mat_b="M_WoodDark", plank=0.3, depth=0.12,
               x0=0.0, axis="X", vertical=False):
    """Row of slightly irregular planks forming a wall face."""
    r = rng()
    n = max(1, int(round((h if not vertical else w) / plank)))
    for k in range(n):
        if vertical:
            px = x0 - w / 2 + (k + 0.5) * w / n
            size = (w / n - 0.02, depth, h * r.uniform(0.97, 1.0))
            loc = (px, y0, z0)
        else:
            size = (w * r.uniform(0.98, 1.0), depth, h / n - 0.025)
            loc = (x0 + r.uniform(-0.03, 0.03), y0 + r.uniform(-0.01, 0.01), z0 + k * h / n)
        if axis == "Y":
            size = (size[1], size[0], size[2])
            loc = (loc[1], loc[0], loc[2])
        box1(*size, loc=loc, mat=mat_a if k % 3 else mat_b, bevel=0.025, rot=(0, r.uniform(-0.6, 0.6), 0) if axis == "X" else None)


# ---------------------------------------------------------------- houses

@asset("house_a", "large", category="architecture",
       notes="Cozy gable-front cottage ~5.9 m, slightly crooked.")
def house_a():
    box(4.4, 3.8, 0.45, (0, 0, 0), "M_Cobble", bevel=0.1)
    box(4.0, 3.4, 2.7, (0, 0, 0.45), "M_WallCream", bevel=0.08, taper=(0.97, 0.97))
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(0.22, 0.22, 2.75, (sx * 1.92, sy * 1.62, 0.45), "M_WoodDark", bevel=0.05)
    box(4.15, 3.55, 0.22, (0, 0, 3.08), "M_WoodDark", bevel=0.05)
    rise = gable_roof(4.0, 3.4, 3.25, 42, overhang=0.4)
    round_window(0, 3.25 + rise * 0.42, 0.38, -1.72)
    door(0, -1.7, w=1.15, h=2.15, z=0.45)
    box(1.5, 0.5, 0.2, (0, -2.05, 0.0), "M_StoneGrey", bevel=0.06)
    window(-1.25, 1.35, 0.75, 0.95, -1.72, flowers=True)
    window(1.25, 1.35, 0.75, 0.95, -1.72, flowers=True)
    window(0, 1.3, 0.8, 0.9, -2.02, rotz=90, shutters="M_SunnyYellow")
    window(0, 1.3, 0.8, 0.9, -2.02, rotz=-90, shutters="M_SunnyYellow")
    # crooked chimney
    box(0.55, 0.55, 1.6, (1.15, 0.7, 3.9), "M_Brick", bevel=0.06, rot=(0, -6, 0), taper=(0.9, 0.9))
    box(0.7, 0.7, 0.18, (1.3, 0.7, 5.45), "M_StoneDark", bevel=0.05, rot=(0, -6, 0))
    # lantern by the door
    box(0.06, 0.4, 0.06, (0.85, -1.9, 2.25), "M_Iron_metal", bevel=0.01)
    cyl(0.1, 0.25, (0.85, -2.08, 2.0), "M_BulbWarm_emit", verts=8, bevel=0.02)


house_a.deform = crooked(0.01, 0.015)


@asset("house_b", "large", category="architecture",
       notes="Tall jettied cottage with side-gable teal roof, dormer, balcony; ~6.2 m.")
def house_b():
    box(3.6, 3.3, 0.35, (0, 0, 0), "M_Cobble", bevel=0.08)
    box(3.2, 3.0, 2.3, (0, 0, 0.35), "M_WallCream", bevel=0.07)
    # jettied upper floor with timber framing
    box(3.7, 3.4, 0.2, (0, 0, 2.62), "M_WoodDark", bevel=0.05)
    box(3.6, 3.3, 1.9, (0, 0, 2.8), "M_SunnyYellow", bevel=0.07)
    for x in (-1.75, -0.6, 0.6, 1.75):
        box(0.14, 0.14, 1.9, (x, -1.68, 2.8), "M_WoodDark", bevel=0.03)
    box(3.65, 0.14, 0.14, (0, -1.68, 3.7), "M_WoodDark", bevel=0.03)
    for (x, s) in ((-1.17, 1), (1.17, -1)):
        box(0.12, 0.12, 1.25, (x, -1.69, 3.05), "M_WoodDark", bevel=0.03, rot=(0, s * 40, 0))
    box(3.75, 3.45, 0.16, (0, 0, 4.7), "M_WoodDark", bevel=0.04)
    rise = gable_roof(3.4, 3.6, 4.85, 50, mat="M_Teal", ridge_mat="M_TealDark", gable_mat="M_SunnyYellow",
                      ridge_axis="X", overhang=0.35)
    # dormer
    box(1.1, 1.0, 0.9, (0, -1.25, 5.15), "M_SunnyYellow", bevel=0.05)
    window(0, 5.3, 0.55, 0.5, -1.76, shutters=None, sill=False)
    box(1.35, 1.25, 0.12, (-0.32, -1.25, 6.05), "M_Teal", bevel=0.04, rot=(0, -35, 0))
    box(1.35, 1.25, 0.12, (0.32, -1.25, 6.05), "M_Teal", bevel=0.04, rot=(0, 35, 0))
    door(-0.7, -1.5, w=1.0, h=2.0, z=0.35, mat="M_RoofTerracotta")
    window(0.85, 1.05, 0.7, 0.85, -1.52, shutters="M_Teal")
    window(0, 3.1, 0.9, 0.9, -1.67, shutters=None)
    window(1.3, 3.15, 0.5, 0.7, -1.67, shutters=None, cross=False)
    window(-1.3, 3.15, 0.5, 0.7, -1.67, shutters=None, cross=False)
    # balcony under the middle upper window
    box(1.7, 0.7, 0.12, (0, -2.0, 2.65), "M_WoodWarm", bevel=0.04)
    for k in range(7):
        x = -0.8 + k * 1.6 / 6
        cyl(0.03, 0.55, (x, -2.3, 2.77), "M_WoodWarm", verts=6, bevel=0.0)
    box(1.75, 0.08, 0.08, (0, -2.3, 3.3), "M_WoodDark", bevel=0.02)
    for x in (-0.75, 0.75):
        box(0.1, 0.1, 0.6, (x, -1.9, 2.1), "M_WoodDark", bevel=0.02, rot=(35, 0, 0))
    # awning over the door
    box(1.4, 0.7, 0.08, (-0.7, -1.85, 2.45), "M_FabricRed", bevel=0.03, rot=(-20, 0, 0))
    # bent copper chimney pipe
    tube(spline([(1.2, 0.6, 5.0), (1.25, 0.6, 6.0), (1.45, 0.55, 6.5), (1.75, 0.5, 6.6)], 4), 0.13,
         "M_Copper_metal", segs=10)
    cyl(0.18, 0.15, (1.78, 0.5, 6.45), "M_Copper_metal", verts=10, rot=(0, 90, 0))


house_b.deform = crooked(-0.008, -0.02)


@asset("workshop_building", "large", category="architecture",
       notes="Big inventor workshop hall ~7 m with copper barrel roof and gear emblem.")
def workshop_building():
    W, D, H = 6.0, 5.0, 3.4
    box(W + 0.4, D + 0.4, 0.4, (0, 0, 0), "M_Cobble", bevel=0.1)
    # plank walls
    plank_wall(W, H, -D / 2 + 0.06, 0.4, depth=0.14)
    plank_wall(W, H, D / 2 - 0.06, 0.4, depth=0.14)
    plank_wall(D - 0.2, H, -W / 2 + 0.06, 0.4, depth=0.14, axis="Y")
    plank_wall(D - 0.2, H, W / 2 - 0.06, 0.4, depth=0.14, axis="Y")
    box(W - 0.2, D - 0.2, H, (0, 0, 0.4), "M_WoodDark", bevel=0.0)  # inner core
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(0.3, 0.3, H + 0.1, (sx * W / 2, sy * D / 2, 0.4), "M_StoneGrey", bevel=0.06)
    # barrel vault roof (arch faces the front)
    R = W / 2 + 0.35
    outer = arc_pts(R + 0.2, 0, math.pi, 18)
    inner = arc_pts(R - 0.05, 0, math.pi, 18)
    ring_prism(outer, inner, D + 0.8, (0, 0, H + 0.4), "M_Copper_metal", bevel=0.05, smooth=40, closed=False)
    # front & back half-disc gable walls
    half = [(x, z) for (x, z) in arc_pts(R - 0.05, 0, math.pi, 18)]
    prism(half, 0.2, (0, -D / 2 + 0.15, H + 0.4), "M_WallCream")
    prism(half, 0.2, (0, D / 2 - 0.15, H + 0.4), "M_WallCream")
    # roof ribs
    for y in (-D / 2 - 0.1, -D / 4, 0, D / 4, D / 2 + 0.1):
        ring_prism(arc_pts(R + 0.3, 0, math.pi, 14), arc_pts(R + 0.1, 0, math.pi, 14), 0.18,
                   (0, y, H + 0.4), "M_Brass_metal", bevel=0.03, segs=1, closed=False)
    # big round window with gear frame in the gable
    gz = H + 0.4 + 1.5
    cyl(1.0, 0.08, (0, -D / 2 + 0.02, gz), "M_WindowGlow_emit", verts=24, bevel=0.0, rot=(90, 0, 0))
    gp = gear_pts(12, 1.15, 1.38)
    ring_prism(gp, circle_pts(1.0, len(gp)), 0.2, (0, -D / 2 - 0.05, gz), "M_Brass_metal", bevel=0.03,
               rot=(0, 7, 0))
    for a in range(3):
        box(0.08, 0.06, 2.0, (0, -D / 2 - 0.02, gz), "M_Brass_metal", bevel=0.01, base=False,
            rot=(0, a * 60, 0))
    # sliding barn door
    box(2.4, 0.16, 2.6, (0, -D / 2 - 0.08, 0.4), "M_Teal", bevel=0.05)
    for s in (-1, 1):
        box(0.14, 0.06, 3.3, (0, -D / 2 - 0.18, 0.4 + 1.3), "M_WoodWarm", bevel=0.02, rot=(0, s * 42.7, 0),
            base=False)
    box(2.4, 0.06, 0.14, (0, -D / 2 - 0.18, 1.65), "M_WoodWarm", bevel=0.02)
    box(3.2, 0.2, 0.16, (0, -D / 2 - 0.15, 3.05), "M_Iron_metal", bevel=0.03)
    # side windows
    for y in (-1.2, 1.2):
        window(y, 1.6, 0.9, 1.0, -W / 2 - 0.08, rotz=-90, shutters=None)
        window(-y, 1.6, 0.9, 1.0, -W / 2 - 0.08, rotz=90, shutters=None)
    # front windows either side of the door
    window(-2.1, 1.6, 0.7, 1.0, -D / 2 - 0.02, shutters=None)
    window(2.1, 1.6, 0.7, 1.0, -D / 2 - 0.02, shutters=None)
    # chimney stack + pipes
    cyl(0.45, 6.2, (2.4, 1.6, 0.4), "M_Brick", verts=14, r2=0.38, bevel=0.05)
    torus(0.44, 0.08, (2.4, 1.6, 6.5), "M_Iron_metal", seg=14, mseg=6)
    torus(0.43, 0.06, (2.4, 1.6, 3.0), "M_Iron_metal", seg=14, mseg=6)
    tube(spline([(-2.2, D / 2 + 0.2, 1.2), (-3.1, D / 2 + 0.2, 1.4), (-3.3, D / 2, 3.0), (-2.6, 1.2, 4.6),
                 (-1.6, 0.8, 6.1)], 4), 0.15, "M_Copper_metal", segs=10)
    # water tank on roof
    lathe([(0.6, 0), (0.65, 0.1), (0.65, 1.0), (0.55, 1.2), (0, 1.3)], (-1.2, 1.2, H + 0.4 + 2.7),
          "M_WoodWarm", segs=16)
    for z in (0.25, 0.8):
        torus(0.66, 0.04, (-1.2, 1.2, H + 0.4 + 2.7 + z), "M_Iron_metal", seg=16, mseg=5)
    # little gear on the side
    gp = gear_pts(8, 0.5, 0.65)
    ring_prism(gp, circle_pts(0.18, len(gp)), 0.15, (W / 2 + 0.12, 0, 2.6), "M_Copper_metal",
               bevel=0.02, rot=(0, 0, 90))
    # hanging sign
    box(0.08, 1.1, 0.08, (-W / 2 - 0.0, -D / 2 - 0.5, 3.0), "M_Iron_metal", bevel=0.02)
    box(0.07, 0.8, 0.5, (-W / 2, -D / 2 - 0.65, 2.35), "M_SunnyYellow", bevel=0.03)


# ---------------------------------------------------------------- modular kit

@asset("wall_segment", "medium", category="architecture", notes="4 m long (X), 0.6 m thick, ~2.4 m tall.")
def wall_segment():
    r = rng()
    L = 4.0
    box(L, 0.7, 0.3, (0, 0, 0), "M_StoneDark", bevel=0.06)
    z = 0.3
    rows = 4
    for row in range(rows):
        h = 0.45
        offs = 0.0 if row % 2 == 0 else 0.5
        edges = [-L / 2] + [(-L / 2 + (k + offs) * 1.0) for k in range(1, 5) if -L / 2 < -L / 2 + (k + offs) * 1.0 < L / 2] + [L / 2]
        for a, b in zip(edges[:-1], edges[1:]):
            w = b - a - 0.04
            box(w, 0.6 + r.uniform(-0.03, 0.03), h - 0.04, ((a + b) / 2, r.uniform(-0.02, 0.02), z + 0.02),
                "M_StoneGrey" if r.random() > 0.3 else "M_StoneLight", bevel=0.07, segs=2)
        z += h
    box(L - 0.02, 0.6, 0.3, (0, 0, z), "M_StoneDark", bevel=0.05)  # mortar core
    for k in range(4):
        box(0.98, 0.8, 0.22, (-L / 2 + 0.5 + k, 0, z), "M_Cobble", bevel=0.07)
    for x in (-1.2, 0.6, 1.5):
        ico(0.22, (x, -0.28, z + 0.2), "M_Moss", sub=1, scale=(1.5, 0.9, 0.5), jitter=0.2, smooth=55)


@asset("floor_tile", category="architecture", notes="Exactly 2 x 2 m, 0.3 m thick, top at 0.3.")
def floor_tile():
    r = rng()
    box(2.0, 2.0, 0.22, (0, 0, 0), "M_CobbleDark", bevel=0.05)
    for i in range(2):
        for j in range(2):
            h = 0.08 + r.uniform(0, 0.02)
            box(0.94, 0.94, h, (-0.5 + i, -0.5 + j, 0.2), "M_Cobble" if (i + j) % 2 == 0 else "M_StoneLight",
                bevel=0.05, rot=(0, 0, r.uniform(-2, 2)))


@asset("roof_piece", category="architecture",
       notes="2 m wide roof panel sloping 35 deg up toward +Y, staggered shingles and ridge cap.")
def roof_piece():
    r = rng()
    ang = 35
    L = 2.2
    M = mrot(ang, 0, 0)
    box(2.0, L, 0.12, M @ Vector((0, L / 2, 0)), "M_RoofDark", bevel=0.03, rot=(ang, 0, 0), base=False)
    rows = 5
    for k in range(rows):
        y = (k + 0.5) * L / rows
        n = 5 if k % 2 == 0 else 6
        for t in range(n):
            w = 2.0 / 5
            x = -1.0 + (t + 0.5) * w - (0 if k % 2 == 0 else w / 2)
            x0, x1 = max(-1.0, x - w / 2), min(1.0, x + w / 2)
            p = M @ Vector(((x0 + x1) / 2, y, 0.1))
            box((x1 - x0) - 0.03, L / rows + 0.12, 0.07, p, "M_RoofTerracotta" if (t + k) % 3 else "M_RoofDark",
                bevel=0.03, segs=1, rot=(ang - 6 + r.uniform(-1.5, 1.5), 0, r.uniform(-2, 2)), base=False)
    top = M @ Vector((0, L, 0.12))
    cyl(0.13, 2.05, top + Vector((-1.025, 0, 0)), "M_RoofDark", verts=10, rot=(0, 90, 0))


@asset("window_frame", category="architecture", notes="Standalone 0.8x1.0 window with shutters and flower box.")
def window_frame():
    box(1.6, 0.12, 1.5, (0, 0.06, 0.05), "M_WallCream", bevel=0.04)
    window(0, 0.45, 0.8, 1.0, 0.0, flowers=True)


@asset("door_round", category="architecture", notes="Arched door 1.2 x 2.3 m with frame and step.")
def door_round():
    box(1.7, 0.12, 2.6, (0, 0.08, 0.1), "M_WallCream", bevel=0.04)
    door(0, 0.0, w=1.2, h=2.3, z=0.12)
    box(1.6, 0.5, 0.12, (0, -0.15, 0), "M_StoneGrey", bevel=0.04)


@asset("stairs_short", category="architecture", notes="4 steps, 0.25 m rise, 1.6 m wide, climbs toward +Y.")
def stairs_short():
    r = rng()
    for k in range(4):
        box(1.6, 0.4, 0.25, (0, -0.6 + k * 0.4 + 0.0, k * 0.25), "M_StoneGrey" if k % 2 == 0 else "M_StoneLight",
            bevel=0.05)
        box(1.6, 1.6 - k * 0.4, 0.25, (0, 0.2 + k * 0.2, k * 0.25), "M_StoneDark", bevel=0.0)
    for s in (-1, 1):
        prism([(-0.8, 0), (0.8, 0), (0.8, 1.15), (0.4, 1.15)], 0.18, (s * 0.89, 0, 0), "M_Cobble",
              rot=(0, 0, 90), bevel=0.05)


@asset("railing", category="architecture", notes="2 m railing along X.")
def railing():
    for x in (-0.95, 0.0, 0.95):
        box(0.12, 0.12, 0.95, (x, 0, 0), "M_WoodDark", bevel=0.03)
        sphere(0.08, (x, 0, 1.0), "M_WoodDark", seg=10, rings=6)
    box(2.0, 0.1, 0.08, (0, 0, 0.88), "M_WoodWarm", bevel=0.03)
    box(2.0, 0.08, 0.06, (0, 0, 0.12), "M_WoodWarm", bevel=0.02)
    for k in range(8):
        x = -0.95 + (k + 0.5) * 1.9 / 8
        if abs(x) < 0.08:
            continue
        lathe([(0.035, 0.18), (0.05, 0.3), (0.03, 0.45), (0.05, 0.62), (0.035, 0.86)], (x, 0, 0),
              "M_WoodWarm", segs=6, cap=True, smooth=60)


@asset("bridge_planks", "medium", category="architecture", notes="4 m long along Y, 1.8 m wide, rope rails.")
def bridge_planks():
    r = rng()
    for s in (-1, 1):
        box(0.14, 4.0, 0.16, (s * 0.8, 0, 0), "M_WoodDark", bevel=0.04)
    n = 13
    for k in range(n):
        y = -2.0 + (k + 0.5) * 4.0 / n
        box(1.8 * r.uniform(0.95, 1.05), 4.0 / n - 0.04, 0.08, (r.uniform(-0.04, 0.04), y, 0.16),
            "M_WoodWarm" if k % 3 else "M_WoodDark", bevel=0.025, rot=(0, r.uniform(-1.5, 1.5), r.uniform(-2, 2)))
    for s in (-1, 1):
        for y in (-1.9, 0, 1.9):
            cyl(0.07, 1.15, (s * 0.85, y, 0.0), "M_WoodDark", verts=8, bevel=0.02)
            sphere(0.08, (s * 0.85, y, 1.15), "M_WoodDark", seg=8, rings=5)
        for (y0, y1) in ((-1.9, 0), (0, 1.9)):
            tube(catenary((s * 0.85, y0, 1.05), (s * 0.85, y1, 1.05), 0.15, 8), 0.035, "M_Rope", segs=6)
            tube(catenary((s * 0.85, y0, 0.55), (s * 0.85, y1, 0.55), 0.1, 8), 0.03, "M_Rope", segs=6)


@asset("tower_round", "large", category="architecture", notes="~10 m stone tower with conical roof.")
def tower_round():
    lathe([(2.3, 0), (2.3, 0.5), (2.05, 0.7), (1.85, 6.8), (0, 6.8)], mat="M_StoneLight", segs=24, smooth=40)
    for z in (0.6, 3.4, 6.6):
        torus(2.07 - z * 0.032, 0.12, (0, 0, z), "M_StoneDark", seg=24, mseg=6)
    # overhanging wooden gallery
    lathe([(1.8, 6.6), (2.35, 6.9), (2.35, 7.4), (0, 7.4)], mat="M_WoodWarm", segs=24)
    for k in range(12):
        a = 2 * math.pi * k / 12
        box(0.16, 0.16, 0.5, (math.cos(a) * 2.2, math.sin(a) * 2.2, 6.45), "M_WoodDark", bevel=0.03,
            rot=(0, 0, math.degrees(a)))
    # conical roof with flare and a pennant
    lathe([(2.65, 7.3), (2.55, 7.55), (1.6, 8.3), (0.6, 9.3), (0.12, 10.0), (0, 10.05)], mat="M_RoofTerracotta",
          segs=24, smooth=40)
    lathe([(0, 7.31), (2.6, 7.31), (0, 7.32)], mat="M_RoofDark", segs=24, cap=False)
    cyl(0.04, 0.9, (0, 0, 9.9), "M_Iron_metal", verts=6, bevel=0.0)
    prism([(0, 0), (0.6, 0.15), (0, 0.32)], 0.03, (0.03, 0, 10.42), "M_FabricRed", bevel=0.0)
    # door + windows (placed on the tapered wall)
    door(0, -2.08, w=1.2, h=2.2, z=0.5, mat="M_WoodWarm")
    for (ang, z) in ((40, 4.4), (-40, 4.4), (180, 2.4), (90, 2.6), (-90, 5.2), (0, 5.0)):
        rr = 2.05 - z * 0.032
        window(0, z, 0.55, 0.8, -rr - 0.02, rotz=ang, shutters=None, cross=True, sill=True)


@asset("column", category="architecture", notes="3 m chunky fluted column.")
def column():
    box(0.9, 0.9, 0.3, (0, 0, 0), "M_StoneLight", bevel=0.06)
    torus(0.36, 0.08, (0, 0, 0.38), "M_StoneLight", seg=20, mseg=6)
    lathe([(0.36, 0.3), (0.36, 1.2), (0.33, 2.4), (0.3, 2.62)], mat="M_WallCream", segs=32, cap=True,
          rfunc=lambda a, z, r: r * (1 - 0.06 * abs(math.cos(8 * a))), smooth=60)
    torus(0.33, 0.07, (0, 0, 2.62), "M_StoneLight", seg=20, mseg=6)
    lathe([(0.3, 2.6), (0.5, 2.78), (0, 2.78)], mat="M_StoneLight", segs=20)
    box(0.95, 0.95, 0.22, (0, 0, 2.78), "M_StoneLight", bevel=0.05)


@asset("archway", "medium", category="architecture", notes="Stone arch, 2.4 m opening, ~4 m tall.")
def archway():
    r = rng()
    W = 2.4
    for s in (-1, 1):
        x = s * (W / 2 + 0.35)
        box(0.9, 0.9, 0.3, (x, 0, 0), "M_StoneDark", bevel=0.06)
        for k in range(4):
            box(0.7 + r.uniform(-0.03, 0.03), 0.7, 0.55, (x, 0, 0.3 + k * 0.57), "M_StoneLight" if k % 2 else "M_StoneGrey",
                bevel=0.06)
    zc = 0.3 + 4 * 0.57
    n = 9
    for k in range(n):
        a0 = math.pi * k / n
        a1 = math.pi * (k + 1) / n
        ri, ro = W / 2, W / 2 + 0.7
        pts = [(math.cos(a0) * ro, math.sin(a0) * ro), (math.cos(a0) * ri, math.sin(a0) * ri),
               (math.cos(a1) * ri, math.sin(a1) * ri), (math.cos(a1) * ro, math.sin(a1) * ro)]
        # shrink slightly for visible joints
        cx = sum(p[0] for p in pts) / 4
        cz = sum(p[1] for p in pts) / 4
        pts = [(cx + (p[0] - cx) * 0.94, cz + (p[1] - cz) * 0.94) for p in pts]
        pts = list(reversed(pts))
        mat = "M_Teal" if k == n // 2 else ("M_StoneGrey" if k % 2 else "M_StoneLight")
        prism(pts, 0.8 if k == n // 2 else 0.7, (0, 0, zc), mat, bevel=0.05)
    ico(0.3, (0.9, -0.2, zc + 1.6), "M_Moss", sub=1, scale=(1.4, 1.2, 0.4), jitter=0.2, smooth=55)
    tube(spline([(-1.6, -0.36, zc + 0.9), (-1.4, -0.42, zc + 0.2), (-1.6, -0.4, zc - 0.6)], 3), 0.04,
         "M_LeafDark", segs=5)


@asset("fence", category="architecture", notes="2 m picket fence along X.")
def fence():
    r = rng()
    for x in (-0.95, 0.95):
        box(0.14, 0.14, 1.05, (x, 0, 0), "M_WoodDark", bevel=0.03)
        cyl(0.1, 0.1, (x, 0, 1.05), "M_WoodDark", verts=8, r2=0.02, bevel=0.01)
    for z in (0.25, 0.7):
        box(2.0, 0.07, 0.11, (0, 0.06, z), "M_WoodWarm", bevel=0.025)
    for k in range(7):
        x = -0.78 + k * 1.56 / 6
        h = 0.95 + r.uniform(-0.05, 0.05)
        prism([(-0.075, 0), (0.075, 0), (0.075, h - 0.12), (0, h), (-0.075, h - 0.12)], 0.05,
              (x, -0.01, 0.0), "M_WallCream", bevel=0.015, rot=(0, r.uniform(-3, 3), 0))
