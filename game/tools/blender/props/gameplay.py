"""Gameplay objects: collectibles, checkpoints, interactables."""

import math

import bmesh
from mathutils import Vector

from .core import (arc_pts, box, child_group, circle_pts, cyl, heart_pts, ico, lathe, make_part, mrot,
                   prism, ring_prism, rng, sphere, spline, star_pts, torus, tube)
from .items import crate
from .mechanical import hazard_strip
from .registry import asset


def star_crystal(r_out, r_in, depth, loc=(0, 0, 0), mat="M_SparkGold_emit", points=5, rot=None, bevel=0.0):
    """Faceted bipyramid star (front apex -Y, back apex +Y)."""
    bm = bmesh.new()
    ring = [bm.verts.new((x, 0, z)) for (x, z) in star_pts(r_out, r_in, points)]
    f = bm.verts.new((0, -depth, 0))
    b = bm.verts.new((0, depth, 0))
    n = len(ring)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((ring[i], ring[j], f))
        bm.faces.new((ring[j], ring[i], b))
    return make_part(bm, mat, loc, rot, smooth=5, bevel=bevel, segs=1)


def gem(r, h, loc=(0, 0, 0), mat="M_GemTeal_emit", sides=8, crown=0.35, rot=None):
    """Cut gem: crown table + pavilion point."""
    bm = bmesh.new()
    top = [bm.verts.new((math.cos(2 * math.pi * i / sides) * r * 0.55, math.sin(2 * math.pi * i / sides) * r * 0.55,
                         h * (1 - crown) + h * crown)) for i in range(sides)]
    gir = [bm.verts.new((math.cos(2 * math.pi * (i + 0.5) / sides) * r, math.sin(2 * math.pi * (i + 0.5) / sides) * r,
                         h * (1 - crown))) for i in range(sides)]
    tip = bm.verts.new((0, 0, 0))
    bm.faces.new(top)
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((top[i], gir[i], top[j]))
        bm.faces.new((gir[i], gir[j], top[j]))
        bm.faces.new((gir[j], gir[i], tip))
    return make_part(bm, mat, loc, rot, smooth=5)


@asset("spark", category="gameplay", origin="center",
       notes="Imagination spark collectible ~0.35 m, origin at centre, faces front (-Y).")
def spark():
    star_crystal(0.175, 0.08, 0.08, (0, 0, 0), "M_SparkGold_emit", bevel=0.004)
    star_crystal(0.1, 0.05, 0.105, (0, 0, 0), "M_SparkWhite_emit")


@asset("golden_ticket", category="gameplay", notes="0.5 x 0.26 m golden ticket standing upright, facing front.")
def golden_ticket():
    w, h, nr = 0.5, 0.26, 0.045
    pts = []
    corners = [(w / 2, h / 2, math.pi, 1.5 * math.pi), (-w / 2, h / 2, 1.5 * math.pi, 2 * math.pi),
               (-w / 2, -h / 2, 0, 0.5 * math.pi), (w / 2, -h / 2, 0.5 * math.pi, math.pi)]
    # concave quarter-circle notches at each corner (ticket shape), CCW from bottom-right
    order = [corners[3], corners[0], corners[1], corners[2]]
    for (cx, cz, a0, a1) in order:
        arc = arc_pts(nr, a1, a0, 5, cx, cz)
        pts += arc
    pts = [(x, z + h / 2 + 0.02) for (x, z) in pts]
    prism(pts, 0.03, (0, 0, 0), "M_Gold_metal", bevel=0.008, segs=2)
    inner = [(x * 0.82, (z - h / 2 - 0.02) * 0.72 + h / 2 + 0.02) for (x, z) in pts]
    prism(inner, 0.036, (0, 0, 0), "M_TicketRed", bevel=0.004, segs=1)
    star = star_pts(0.07, 0.032)
    prism(star, 0.044, (-0.12, 0, h / 2 + 0.02), "M_Gold_metal", bevel=0.004, segs=1)
    for k in range(4):
        box(0.17 - k * 0.03, 0.042, 0.018, (0.07, 0, h / 2 + 0.06 - k * 0.035), "M_Gold_metal", bevel=0.004, segs=1)
    for k in range(7):
        sphere(0.008, (0.2, -0.016, 0.06 + k * 0.026), "M_TicketRed", seg=6, rings=3)


@asset("dimensional_core", category="gameplay", notes="0.8 m caged gem core, gem is _emit.")
def dimensional_core():
    lathe([(0.3, 0), (0.3, 0.06), (0.24, 0.1), (0, 0.1)], mat="M_Brass_metal", segs=20)
    torus(0.24, 0.035, (0, 0, 0.1), "M_Copper_metal", seg=20, mseg=5)
    torus(0.22, 0.035, (0, 0, 0.66), "M_Copper_metal", seg=20, mseg=5)
    for k in range(6):
        a = 2 * math.pi * k / 6
        p0 = Vector((math.cos(a) * 0.24, math.sin(a) * 0.24, 0.1))
        p2 = Vector((math.cos(a) * 0.22, math.sin(a) * 0.22, 0.66))
        p1 = (p0 + p2) / 2 + Vector((math.cos(a), math.sin(a), 0)) * 0.06
        tube(spline([p0, p1, p2], 3), 0.022, "M_Brass_metal", segs=6)
    lathe([(0.22, 0.66), (0.16, 0.74), (0.05, 0.78), (0, 0.78)], mat="M_Brass_metal", segs=16)
    sphere(0.04, (0, 0, 0.8), "M_CoreCyan_emit", seg=8, rings=5)
    gem(0.14, 0.26, (0, 0, 0.18), "M_CoreViolet_emit", sides=6, crown=0.45)
    gem(0.14, 0.16, (0, 0, 0.6), "M_CoreViolet_emit", sides=6, crown=0.0, rot=(180, 0, 30))
    sphere(0.07, (0, 0, 0.42), "M_CoreCyan_emit", seg=10, rings=6)


@asset("heart_pickup", category="gameplay", notes="0.4 m puffy heart, faces front.")
def heart_pickup():
    prism(heart_pts(0.4, 40), 0.12, (0, 0, 0), "M_HeartRed", bevel=0.05, segs=3, bevel_angle=50, smooth=50)
    sphere(0.045, (-0.09, -0.1, 0.28), "M_HeartPink", seg=10, rings=6, scale=(1, 0.4, 1.4), rot=(0, 30, 0))


@asset("checkpoint_totem", "medium", category="gameplay",
       notes="1.8 m totem; child node 'Gem' (separate mesh) can be recoloured/animated when activated.")
def checkpoint_totem():
    lathe([(0.45, 0), (0.45, 0.12), (0.38, 0.2), (0, 0.2)], mat="M_StoneGrey", segs=16)
    segs_ = [("M_WoodWarm", 0.32), ("M_Teal", 0.3), ("M_WoodWarm", 0.3), ("M_SunnyYellow", 0.28)]
    z = 0.2
    for i, (m, h) in enumerate(segs_):
        r = 0.26 - i * 0.02
        lathe([(r * 0.9, z), (r, z + 0.04), (r, z + h - 0.04), (r * 0.9, z + h)], mat=m, segs=12, smooth=40)
        # carved face details
        sphere(0.04, (-0.08, -r + 0.01, z + h * 0.6), "M_Black", seg=8, rings=5, scale=(1, 0.5, 1.2))
        sphere(0.04, (0.08, -r + 0.01, z + h * 0.6), "M_Black", seg=8, rings=5, scale=(1, 0.5, 1.2))
        box(0.12, 0.04, 0.03, (0, -r + 0.01, z + h * 0.25), "M_Black", bevel=0.01, segs=1)
        z += h
    for s in (-1, 1):
        prism([(0, 0), (0.42, 0.18), (0.38, 0.3), (0, 0.18)], 0.06, (s * 0.18, 0, z - 0.32),
              "M_RoofTerracotta", bevel=0.02, rot=(0, 0, 0 if s > 0 else 180))
    lathe([(0.2, z), (0.26, z + 0.06), (0.16, z + 0.12), (0, z + 0.12)], mat="M_Brass_metal", segs=12)
    with child_group("Gem"):
        gem(0.17, 0.42, (0, 0, z + 0.14), "M_GemTeal_emit", sides=8, crown=0.4)


@asset("portal_ring", "medium", category="gameplay", notes="3 m portal ring frame facing front, origin at base.")
def portal_ring():
    c = Vector((0, 0, 1.75))
    ring_prism(circle_pts(1.5, 40), circle_pts(1.2, 40), 0.4, c, "M_Violet", bevel=0.06, segs=2, smooth=40)
    torus(1.2, 0.05, c, "M_CoreViolet_emit", seg=40, mseg=6, rot=(90, 0, 0))
    torus(1.5, 0.06, c + Vector((0, -0.2, 0)), "M_Gold_metal", seg=40, mseg=5, rot=(90, 0, 0))
    torus(1.5, 0.06, c + Vector((0, 0.2, 0)), "M_Gold_metal", seg=40, mseg=5, rot=(90, 0, 0))
    for k in range(8):
        a = 2 * math.pi * k / 8 + math.pi / 8
        p = c + Vector((math.cos(a) * 1.35, -0.21, math.sin(a) * 1.35))
        gem(0.07, 0.12, p, "M_CoreCyan_emit", sides=6, rot=(90, 0, 0))
    # base
    box(2.4, 1.0, 0.25, (0, 0, 0), "M_StoneGrey", bevel=0.06)
    for s in (-1, 1):
        prism([(-0.35, 0), (0.35, 0), (0.18, 0.75), (-0.18, 0.75)], 0.6, (s * 0.7, 0, 0.2), "M_Pearl",
              bevel=0.05, rot=(0, 0, 0))
    box(1.2, 0.7, 0.2, (0, 0, 0.2), "M_Pearl", bevel=0.05)
    gem(0.18, 0.4, c + Vector((0, 0, 1.55)), "M_CoreViolet_emit", sides=6, crown=0.4, rot=(180, 0, 0))


@asset("grapple_anchor", category="gameplay", origin="custom",
       notes="Origin at the centre of the hook ring (ring faces front). Post extends ~0.55 m below.")
def grapple_anchor():
    torus(0.24, 0.055, (0, 0, 0), "M_Gold_metal", seg=24, mseg=8, rot=(90, 0, 0))
    torus(0.15, 0.025, (0, 0, 0), "M_SparkGold_emit", seg=20, mseg=5, rot=(90, 0, 0))
    cyl(0.08, 0.12, (0, 0, -0.34), "M_Brass_metal", verts=10, bevel=0.02)
    cyl(0.055, 0.45, (0, 0, -0.75), "M_Iron_metal", verts=10, bevel=0.01)
    lathe([(0.2, -0.8), (0.2, -0.74), (0.1, -0.68), (0, -0.68)], mat="M_Iron_metal", segs=12)
    sphere(0.06, (0, 0, 0.3), "M_Gold_metal", seg=8, rings=5)


@asset("launch_pad", category="gameplay", notes="1.4 m spring launch pad with arrow markings.")
def launch_pad():
    lathe([(0.7, 0), (0.7, 0.1), (0.62, 0.16), (0, 0.16)], mat="M_Steel_metal", segs=24)
    pts = []
    for i in range(48):
        t = i / 47
        a = t * 2 * math.pi * 3
        pts.append((math.cos(a) * 0.42, math.sin(a) * 0.42, 0.16 + t * 0.2))
    tube(pts, 0.035, "M_Iron_metal", segs=6)
    cyl(0.62, 0.12, (0, 0, 0.35), "M_Arrow_emit", verts=24, bevel=0.04, segs=2)
    torus(0.6, 0.04, (0, 0, 0.42), "M_SunnyYellow", seg=24, mseg=4)
    for k in range(3):
        y = -0.25 + k * 0.22
        prism([(-0.28, 0.0), (0.0, 0.16), (0.28, 0.0), (0.28, 0.1), (0.0, 0.26), (-0.28, 0.1)], 0.03,
              (0, y + 0.0, 0.47), "M_FabricCream", bevel=0.006, segs=1, rot=(90, 0, 180))


def chunk_polys(size=2.0, n_inner=5, seed_shift=0.0):
    r = rng()
    hs = size / 2
    c = Vector((r.uniform(-0.1, 0.1), r.uniform(-0.1, 0.1)))
    inner = []
    angs = []
    for i in range(n_inner):
        a = 2 * math.pi * i / n_inner + r.uniform(-0.2, 0.2) + 0.3
        rr = size * r.uniform(0.18, 0.24)
        inner.append(c + Vector((math.cos(a) * rr, math.sin(a) * rr)))
        angs.append(a)

    def hit(a):
        d = Vector((math.cos(a), math.sin(a)))
        t = min(hs / abs(d.x) if abs(d.x) > 1e-6 else 1e9, hs / abs(d.y) if abs(d.y) > 1e-6 else 1e9)
        return d * t
    corners = [(math.atan2(hs, hs), Vector((hs, hs))), (math.atan2(hs, -hs), Vector((-hs, hs))),
               (math.atan2(-hs, -hs), Vector((-hs, -hs))), (math.atan2(-hs, hs), Vector((hs, -hs)))]
    polys = [inner]
    for i in range(n_inner):
        a0 = angs[i] % (2 * math.pi)
        a1 = angs[(i + 1) % n_inner] % (2 * math.pi)
        if a1 < a0:
            a1 += 2 * math.pi
        poly = [inner[i], hit(a0)]
        for ca, cv in sorted([((ca % (2 * math.pi)), cv) for ca, cv in corners], key=lambda x: x[0]):
            for off in (0, 2 * math.pi):
                if a0 < ca + off < a1:
                    poly.append(cv)
        poly += [hit(a1), inner[(i + 1) % n_inner]]
        polys.append(poly)
    return polys


@asset("breakable_floor_tile", category="gameplay", notes="2 x 2 m cracked slab made of separate chunks.")
def breakable_floor_tile():
    r = rng()
    box(1.9, 1.9, 0.08, (0, 0, 0), "M_Soot", bevel=0.02, segs=1)
    for i, poly in enumerate(chunk_polys(2.0)):
        cx = sum(p.x for p in poly) / len(poly)
        cy = sum(p.y for p in poly) / len(poly)
        shr = [(cx + (p.x - cx) * 0.93 - 0.0, cy + (p.y - cy) * 0.93) for p in poly]
        # clamp to tile bounds
        shr = [(max(-0.99, min(0.99, x)), max(-0.99, min(0.99, y))) for (x, y) in shr]
        h = 0.28 + r.uniform(-0.03, 0.02)
        prism([(x, y) for (x, y) in shr], h, (0, 0, h / 2 + 0.0), "M_Cobble" if i % 2 else "M_StoneLight",
              bevel=0.04, segs=1, rot=(90 + r.uniform(-1.2, 1.2), r.uniform(-1.2, 1.2), 0), smooth=30)


@asset("breakable_barrier", "medium", category="gameplay", notes="2.5 m wide wall of cracked crates.")
def breakable_barrier():
    r = rng()
    s = 0.82
    for row in range(2):
        for col in range(3):
            x = -s + col * s + r.uniform(-0.02, 0.02)
            crate(s - 0.02, (x, r.uniform(-0.03, 0.03), row * s), rotz=r.uniform(-3, 3), brace=(row + col) % 2 == 0)
            # cracks on the front face
            p0 = Vector((x + r.uniform(-0.2, 0.2), -s / 2 - 0.0, row * s + 0.2))
            pts = [p0]
            for k in range(4):
                pts.append(pts[-1] + Vector((r.uniform(-0.12, 0.12), 0, 0.11)))
            tube(pts, 0.018, "M_Soot", segs=4, flat=0.4)
    box(2.6, 0.3, 0.12, (0, 0, 2 * s), "M_WoodDark", bevel=0.03, segs=1, rot=(0, 2.5, 0))
    for x in (-1.25, 1.25):
        box(0.16, 0.16, 2 * s + 0.15, (x, 0.0, 0), "M_WoodDark", bevel=0.03, segs=1)
    prism([(-0.25, -0.2), (0.25, -0.2), (0.0, 0.25)], 0.03, (0, -s / 2 - 0.03, s * 1.5), "M_Warning",
          bevel=0.01, segs=1)


@asset("push_block", category="gameplay", notes="1.5 m heavy stone push block with iron bands.")
def push_block():
    box(1.5, 1.5, 1.5, (0, 0, 0), "M_StoneGrey", bevel=0.12, segs=2)
    for z in (0.3, 1.1):
        box(1.56, 1.56, 0.14, (0, 0, z), "M_Iron_metal", bevel=0.03, segs=1)
    for rz in (0, 90):
        R = mrot(0, 0, rz)
        for s in (-1, 1):
            for z in (0.37, 1.17):
                for x in (-0.55, 0.0, 0.55):
                    sphere(0.04, R @ Vector((x, s * 0.785, z)), "M_Brass_metal", seg=6, rings=4)
            # push arrow inlay
            p = R @ Vector((0, s * 0.755, 0.72))
            prism([(-0.12, -0.18), (0.12, -0.18), (0.12, 0.0), (0.24, 0.0), (0.0, 0.22), (-0.24, 0.0), (-0.12, 0.0)],
                  0.03, p, "M_Teal", bevel=0.008, segs=1, rot=(0, 0, rz + (0 if s < 0 else 180)))


@asset("liftable_crate", category="gameplay", notes="0.8 m crate with rope handles.")
def liftable_crate():
    crate(0.8, banded=False)
    for s in (-1, 1):
        torus(0.13, 0.025, (s * 0.42, 0, 0.55), "M_Rope", seg=12, mseg=5, arc=math.pi, rot=(90, 0, 90))


@asset("color_socket", category="gameplay", notes="Pedestal with an open cup on top (~1.3 m).")
def color_socket():
    lathe([(0.45, 0), (0.45, 0.12), (0.34, 0.2), (0.24, 0.3), (0.2, 0.8), (0.26, 0.9), (0.3, 0.95), (0, 0.95)],
          mat="M_StoneLight", segs=18, smooth=40)
    for z in (0.35, 0.75):
        torus(0.215, 0.03, (0, 0, z), "M_Teal", seg=18, mseg=4)
    lathe([(0.12, 0.95), (0.22, 1.0), (0.34, 1.15), (0.4, 1.3), (0.36, 1.32), (0.3, 1.2), (0.18, 1.1),
           (0, 1.08)], mat="M_Brass_metal", segs=24, cap=False, smooth=50)
    lathe([(0, 0.95), (0.12, 0.95)], mat="M_Brass_metal", segs=24, cap=False)
    for k in range(4):
        a = 2 * math.pi * k / 4
        gem(0.04, 0.08, (math.cos(a) * 0.235, math.sin(a) * 0.235, 0.53), ["M_HeartRed", "M_GemTeal_emit",
            "M_SunnyYellow", "M_Violet"][k], sides=5, rot=(mrot(0, 0, math.degrees(a)) @ mrot(0, 90, 0)).to_3x3())


@asset("wall_jump_panel", category="gameplay", notes="2 x 3 m thin striped wall-jump panel facing front.")
def wall_jump_panel():
    box(2.0, 0.16, 3.0, (0, 0.04, 0), "M_Soot", bevel=0.04, segs=1)
    for (x, w) in ((-0.95, 0.1), (0.95, 0.1)):
        box(w, 0.22, 3.0, (x, 0.0, 0), "M_Teal", bevel=0.03, segs=1)
    for z in (0.0, 2.9):
        box(2.0, 0.22, 0.1, (0, 0.0, z), "M_Teal", bevel=0.03, segs=1)
    for k in range(5):
        z = 0.25 + k * 0.52
        prism([(-0.8, 0.0), (0.0, 0.45), (0.8, 0.0), (0.8, 0.22), (0.0, 0.67), (-0.8, 0.22)], 0.04,
              (0, -0.06, z), "M_Warning", bevel=0.01, segs=1)
    for x in (-0.95, 0.95):
        for z in (0.2, 1.5, 2.8):
            sphere(0.035, (x, -0.11, z), "M_Brass_metal", seg=6, rings=4)
