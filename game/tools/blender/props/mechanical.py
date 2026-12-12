"""Mechanical kit (Workshop copper/brass + Factory palettes)."""

import math

from mathutils import Vector

from .core import (arc_pts, box, circle_pts, cyl, gear_pts, lathe, mrot, prism, ring_prism, rng,
                   sphere, spline, torus, tube)
from .registry import asset


def gear(r_tip, teeth, thick, loc=(0, 0, 0), rim="M_Brass_metal", hub="M_Copper_metal",
         spokes=5, rot=(0, 0, 0), bolts=True):
    """Gear facing the front (axis along Blender Y), centred at loc."""
    r_root = r_tip * 0.84
    gp = gear_pts(teeth, r_root, r_tip)
    r_in = r_root * 0.72
    ring_prism(gp, circle_pts(r_in, len(gp)), thick, loc, rim, bevel=thick * 0.12, segs=1 if teeth < 14 else 2,
               rot=rot, smooth=35)
    L = Vector(loc)
    R = mrot(*rot)
    cyl(r_tip * 0.22, thick * 1.35, L + R @ Vector((0, thick * 0.675, 0)), hub, verts=16, bevel=thick * 0.15,
        rot=(R @ mrot(90, 0, 0)).to_3x3())
    cyl(r_tip * 0.09, thick * 1.5, L + R @ Vector((0, thick * 0.75, 0)), "M_Iron_metal", verts=10,
        bevel=thick * 0.06, rot=(R @ mrot(90, 0, 0)).to_3x3())
    for k in range(spokes):
        a = 360 * k / spokes
        box(r_tip * 0.13, thick * 0.7, r_in + thick * 0.1, L, hub, bevel=thick * 0.1, segs=1,
            rot=(R @ mrot(0, a, 0)).to_3x3())
    if bolts:
        for k in range(spokes):
            a = 2 * math.pi * (k + 0.5) / spokes
            p = Vector((math.cos(a) * r_tip * 0.15, -thick * 0.68, math.sin(a) * r_tip * 0.15))
            cyl(r_tip * 0.025 + 0.01, 0.05, L + R @ p, "M_Iron_metal", verts=6, bevel=0.008,
                rot=(R @ mrot(90, 0, 0)).to_3x3())


def flange(center, axis_rot, r_pipe, mat="M_Iron_metal", bolts=6):
    """Pipe flange; axis_rot orients local +Z along the pipe."""
    c = Vector(center)
    cyl(r_pipe * 1.45, 0.1, c + axis_rot @ Vector((0, 0, -0.05)), mat, verts=14, bevel=0.03, segs=1,
        rot=axis_rot.to_3x3())
    for k in range(bolts):
        a = 2 * math.pi * k / bolts
        p = Vector((math.cos(a) * r_pipe * 1.2, math.sin(a) * r_pipe * 1.2, -0.08))
        cyl(0.03, 0.16, c + axis_rot @ p, "M_Brass_metal", verts=6, bevel=0.0, rot=axis_rot.to_3x3())


def hazard_strip(length, loc, axis="X", n=None, h=0.03, w=0.12, rotz=0):
    n = n or max(2, int(length / 0.22))
    seg = length / n
    for k in range(n):
        off = -length / 2 + (k + 0.5) * seg
        p = Vector(loc) + (Vector((off, 0, 0)) if axis == "X" else Vector((0, off, 0)))
        size = (seg * 0.98, w, h) if axis == "X" else (w, seg * 0.98, h)
        box(*size, loc=p, mat="M_Warning" if k % 2 == 0 else "M_Soot", bevel=0.01, segs=1)


@asset("gear_small", "medium", category="mechanical", notes="1 m gear, axis along Blender Y (faces front).")
def gear_small():
    gear(0.5, 10, 0.22, (0, 0, 0.5), spokes=4)


@asset("gear_large", "medium", category="mechanical",
       notes="3 m gear, axis along Blender Y (faces front). Origin at bottom (ground rule); hub centre at z=1.5.")
def gear_large():
    gear(1.5, 18, 0.42, (0, 0, 1.5), rim="M_Copper_metal", hub="M_Brass_metal", spokes=6)


@asset("pipe_straight", category="mechanical", notes="2 m copper pipe along X, flanged ends.")
def pipe_straight():
    r = 0.22
    z = r * 1.45
    cyl(r, 2.0, (-1.0, 0, z), "M_Copper_metal", verts=16, bevel=0.0, rot=(0, 90, 0), smooth=50)
    for x, s in ((-1.0, 1), (1.0, -1)):
        flange((x + s * 0.05, 0, z), mrot(0, 90 * s, 0), r)
    torus(r + 0.02, 0.025, (0, 0, z), "M_Brass_metal", seg=16, mseg=4, rot=(0, 90, 0))


@asset("pipe_elbow", category="mechanical",
       notes="90 degree elbow: one flanged end points down (-Z), the other points -X.")
def pipe_elbow():
    r = 0.22
    R = 0.55
    torus(R, r, (0, 0, 0), "M_Copper_metal", seg=8, mseg=12, arc=math.pi / 2, rot=(90, 0, 0), smooth=50)
    cyl(r, 0.25, (R, 0, -0.25), "M_Copper_metal", verts=14, bevel=0.0)
    cyl(r, 0.25, (-0.25, 0, R), "M_Copper_metal", verts=14, bevel=0.0, rot=(0, 90, 0))
    flange((R, 0, -0.25), mrot(0, 0, 0), r)
    flange((-0.25, 0, R), mrot(0, -90, 0), r)


@asset("valve_wheel", category="mechanical", notes="Valve wheel (~0.9 m) facing front on a stem; ground origin.")
def valve_wheel():
    box(0.5, 0.4, 0.15, (0, 0.05, 0), "M_Iron_metal", bevel=0.04)
    cyl(0.09, 0.5, (0, 0.05, 0.15), "M_Steel_metal", verts=10, bevel=0.02)
    cyl(0.12, 0.25, (0, 0.05, 0.6), "M_Brass_metal", verts=12, bevel=0.03)
    c = Vector((0, -0.22, 0.75))
    cyl(0.06, 0.3, c + Vector((0, 0.3, 0)), "M_Steel_metal", verts=10, bevel=0.01, rot=(90, 0, 0))
    torus(0.38, 0.055, c, "M_CarnivalRed", seg=20, mseg=6, rot=(90, 0, 0))
    for k in range(5):
        box(0.05, 0.05, 0.36, c, "M_CarnivalRed", bevel=0.015, segs=1, rot=(0, 72 * k, 0))
    for k in range(10):
        a = 2 * math.pi * k / 10
        sphere(0.06, c + Vector((math.cos(a) * 0.38, 0, math.sin(a) * 0.38)), "M_CarnivalRed", seg=6, rings=4)
    cyl(0.09, 0.14, c + Vector((0, 0.07, 0)), "M_Brass_metal", verts=12, bevel=0.03, rot=(90, 0, 0))


@asset("piston", "medium", category="mechanical", notes="~2 m piston: housing + rod + head plate.")
def piston():
    box(0.9, 0.9, 0.25, (0, 0, 0), "M_Iron_metal", bevel=0.05)
    lathe([(0.35, 0.25), (0.38, 0.32), (0.36, 0.4), (0.33, 1.2), (0.36, 1.25), (0.25, 1.35), (0, 1.35)],
          mat="M_Steel_metal", segs=18)
    for z in (0.55, 0.85):
        torus(0.345, 0.04, (0, 0, z), "M_Brass_metal", seg=18, mseg=5)
    cyl(0.12, 0.75, (0, 0, 1.3), "M_PetalWhite", verts=12, bevel=0.0)
    cyl(0.45, 0.15, (0, 0, 2.0), "M_Copper_metal", verts=18, bevel=0.04)
    for k in range(4):
        a = 2 * math.pi * k / 4 + math.pi / 4
        cyl(0.04, 0.06, (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.25), "M_Brass_metal", verts=6, bevel=0.01)
    tube(spline([(0.33, 0, 0.9), (0.6, -0.1, 0.8), (0.65, -0.1, 0.3), (0.45, 0, 0.25)], 3), 0.05,
         "M_Copper_metal", segs=8)


@asset("generator", "medium", category="mechanical", notes="Workshop generator ~1.8 m with coils, gauge and glow tube.")
def generator():
    box(1.7, 1.0, 0.18, (0, 0, 0), "M_Iron_metal", bevel=0.05)
    for x in (-0.7, 0.7):
        for y in (-0.38, 0.38):
            cyl(0.08, 0.12, (x, y, -0.0), "M_RubberDark", verts=8, bevel=0.02)
    box(1.2, 0.85, 1.0, (-0.15, 0, 0.18), "M_Teal", bevel=0.1)
    box(1.25, 0.9, 0.1, (-0.15, 0, 1.15), "M_TealDark", bevel=0.04)
    # copper coil drum on the side (axis X)
    cyl(0.32, 0.5, (0.45, 0, 0.62), "M_Iron_metal", verts=16, bevel=0.03, rot=(0, 90, 0))
    for k in range(5):
        torus(0.34, 0.035, (0.52 + k * 0.08, 0, 0.62), "M_Copper_metal", seg=16, mseg=5, rot=(0, 90, 0))
    # gauge
    c = Vector((-0.45, -0.44, 0.75))
    cyl(0.18, 0.06, c + Vector((0, 0.03, 0)), "M_Brass_metal", verts=16, bevel=0.02, rot=(90, 0, 0))
    cyl(0.14, 0.03, c + Vector((0, -0.01, 0)), "M_PetalWhite", verts=16, bevel=0.0, rot=(90, 0, 0))
    box(0.02, 0.02, 0.12, c + Vector((0, -0.045, 0)), "M_FabricRed", bevel=0.0, rot=(0, 35, 0))
    # buttons and glowing tube
    for k, m in enumerate(("M_FabricRed", "M_PlateGreen_emit", "M_SunnyYellow")):
        cyl(0.05, 0.05, (0.0 + k * 0.14, -0.44, 0.45), m, verts=10, bevel=0.015, rot=(90, 0, 0))
    cyl(0.1, 0.55, (-0.5, 0.15, 1.25), "M_EnergyOrange_emit", verts=12, bevel=0.03)
    for z in (1.25, 1.78):
        cyl(0.13, 0.07, (-0.5, 0.15, z), "M_Brass_metal", verts=12, bevel=0.02)
    tube(spline([(0.1, 0.2, 1.25), (0.15, 0.25, 1.6), (0.45, 0.2, 1.7), (0.55, 0.0, 1.0)], 3), 0.06,
         "M_Copper_metal", segs=8)
    cyl(0.07, 0.4, (0.3, -0.2, 1.25), "M_Iron_metal", verts=10, bevel=0.02)
    cyl(0.1, 0.06, (0.3, -0.2, 1.65), "M_Iron_metal", verts=10, bevel=0.02)


@asset("lever_base", category="mechanical",
       notes="Lever housing; attach lever_handle at pivot (0, 0, 0.42) in Blender coords = Godot (0, 0.42, 0).")
def lever_base():
    box(0.7, 0.5, 0.22, (0, 0, 0), "M_Iron_metal", bevel=0.05)
    box(0.5, 0.36, 0.08, (0, 0, 0.22), "M_Steel_metal", bevel=0.02)
    for x in (-0.15, 0.15):
        prism([(-0.15, 0), (0.15, 0), (0.1, 0.25), (0, 0.29), (-0.1, 0.25)], 0.06, (x, 0, 0.22), "M_Brass_metal",
              bevel=0.015, rot=(0, 0, 90))
    cyl(0.05, 0.36, (-0.18, 0, 0.42), "M_Steel_metal", verts=10, bevel=0.01, rot=(0, 90, 0))
    # arc indicator plate (red / green)
    for k, m in enumerate(("M_FabricRed", "M_PlateGreen_emit")):
        box(0.08, 0.06, 0.05, (0, -0.22 + k * 0.44, 0.3), m, bevel=0.01, segs=1)


@asset("lever_handle", category="mechanical", origin="custom",
       notes="Pivot at origin (rotate around X). Handle points up (+Z).")
def lever_handle():
    cyl(0.075, 0.12, (-0.06, 0, 0), "M_Brass_metal", verts=12, bevel=0.02, rot=(0, 90, 0))
    cyl(0.035, 0.65, (0, 0, 0), "M_Steel_metal", verts=8, bevel=0.0)
    cyl(0.05, 0.22, (0, 0, 0.5), "M_RubberDark", verts=10, bevel=0.02)
    sphere(0.09, (0, 0, 0.75), "M_CarnivalRed", seg=12, rings=8)


@asset("pressure_plate", category="mechanical", notes="1.6 m round floor plate, 0.2 m high.")
def pressure_plate():
    lathe([(0, 0), (0.8, 0), (0.8, 0.08), (0.74, 0.14), (0.66, 0.14), (0, 0.14)], mat="M_StoneGrey", segs=32)
    torus(0.64, 0.025, (0, 0, 0.14), "M_PlateGreen_emit", seg=32, mseg=4)
    cyl(0.6, 0.08, (0, 0, 0.12), "M_Copper_metal", verts=32, bevel=0.03, segs=2)
    for k in range(4):
        a = 90 * k
        R = mrot(0, 0, a)
        p = R @ Vector((0, -0.38, 0.205))
        prism([(-0.1, -0.06), (0.1, -0.06), (0.0, 0.1)], 0.025, p, "M_Brass_metal", bevel=0.006, segs=1,
              rot=(R @ mrot(90, 0, 0)).to_3x3())
    cyl(0.16, 0.04, (0, 0, 0.2), "M_Brass_metal", verts=16, bevel=0.015)


@asset("conveyor_segment", "medium", category="mechanical", notes="2 m long (Y) x 1.6 m wide (X) roller conveyor.")
def conveyor_segment():
    for s in (-1, 1):
        box(0.14, 2.0, 0.3, (s * 0.73, 0, 0.42), "M_FactoryPurpleLight", bevel=0.04, segs=1)
        hazard_strip(2.0, (s * 0.73, 0, 0.72), axis="Y", w=0.15)
        for y in (-0.8, 0.8):
            box(0.12, 0.12, 0.45, (s * 0.7, y, 0), "M_Steel_metal", bevel=0.03, segs=1)
            box(0.22, 0.22, 0.04, (s * 0.7, y, 0), "M_Iron_metal", bevel=0.01, segs=1)
    for y in (-0.8, 0.8):
        box(1.36, 0.08, 0.08, (0, y, 0.2), "M_Steel_metal", bevel=0.02, segs=1)
    n = 9
    for k in range(n):
        y = -0.9 + k * 1.8 / (n - 1)
        cyl(0.1, 1.34, (-0.67, y, 0.58), "M_Steel_metal", verts=12, bevel=0.02, rot=(0, 90, 0), smooth=50)
        cyl(0.04, 1.44, (-0.72, y, 0.58), "M_Iron_metal", verts=6, bevel=0.0, rot=(0, 90, 0))


@asset("elevator_platform", "medium", category="mechanical", notes="2.5 x 2.5 m lift platform, 0.35 m thick.")
def elevator_platform():
    box(2.5, 2.5, 0.25, (0, 0, 0), "M_Steel_metal", bevel=0.06)
    box(2.2, 2.2, 0.06, (0, 0, 0.24), "M_Iron_metal", bevel=0.02)
    for k in range(6):
        box(1.9, 0.07, 0.03, (0, -0.85 + k * 0.34, 0.3), "M_Steel_metal", bevel=0.01, segs=1)
    for s in (-1, 1):
        hazard_strip(2.5, (0, s * 1.19, 0.25), axis="X", w=0.12, h=0.04, n=10)
        hazard_strip(2.26, (s * 1.19, 0, 0.25), axis="Y", w=0.12, h=0.04, n=9)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.1, 0.3, (sx * 1.1, sy * 1.1, 0.25), "M_Brass_metal", verts=10, bevel=0.03)
            sphere(0.08, (sx * 1.1, sy * 1.1, 0.6), "M_BulbYellow_emit", seg=10, rings=6)
            torus(0.12, 0.03, (sx * 1.1, sy * 1.1, -0.0), "M_Iron_metal", seg=10, mseg=4, rot=(0, 0, 0))


@asset("rotating_platform_disc", "medium", category="mechanical", notes="3 m disc platform, 0.45 m tall.")
def rotating_platform_disc():
    lathe([(0, 0), (0.6, 0.0), (1.2, 0.12), (1.5, 0.2), (1.5, 0.38), (1.42, 0.45), (0, 0.45)], mat="M_Teal",
          segs=40, smooth=40)
    torus(1.2, 0.04, (0, 0, 0.45), "M_SunnyYellow", seg=40, mseg=4)
    cyl(0.35, 0.06, (0, 0, 0.43), "M_Brass_metal", verts=20, bevel=0.02)
    cyl(0.12, 0.08, (0, 0, 0.47), "M_Copper_metal", verts=12, bevel=0.02)
    for k in range(6):
        R = mrot(0, 0, 60 * k)
        p = R @ Vector((0, -0.8, 0.455))
        prism([(-0.16, -0.12), (0.16, -0.12), (0.16, 0.02), (0.26, 0.02), (0.0, 0.2), (-0.26, 0.02),
               (-0.16, 0.02)], 0.03, p, "M_FabricCream", bevel=0.006, segs=1,
              rot=(R @ mrot(90, 0, 90)).to_3x3())


@asset("switch_box", category="mechanical", notes="Post-mounted switch box with big button (~1.3 m).")
def switch_box():
    cyl(0.06, 0.9, (0, 0.05, 0), "M_Iron_metal", verts=8, bevel=0.02)
    lathe([(0.2, 0), (0.2, 0.06), (0.1, 0.1), (0, 0.1)], (0, 0.05, 0), "M_Iron_metal", segs=12)
    box(0.5, 0.3, 0.55, (0, 0, 0.8), "M_FactoryPurpleLight", bevel=0.06)
    box(0.42, 0.04, 0.47, (0, -0.15, 0.84), "M_Warning", bevel=0.02, segs=1)
    cyl(0.12, 0.08, (0, -0.17, 1.03), "M_Iron_metal", verts=14, bevel=0.02, rot=(90, 0, 0))
    cyl(0.09, 0.1, (0, -0.22, 1.03), "M_CarnivalRed", verts=14, bevel=0.03, rot=(90, 0, 0))
    sphere(0.045, (0.15, -0.18, 1.25), "M_PlateGreen_emit", seg=8, rings=5)
    sphere(0.045, (-0.15, -0.18, 1.25), "M_EnergyOrange_emit", seg=8, rings=5)
    box(0.5, 0.36, 0.06, (0, 0, 1.35), "M_FactoryPurple", bevel=0.02, segs=1)
    for x in (-0.12, 0.12):
        box(0.06, 0.02, 0.14, (x, -0.17, 0.88), "M_Soot", bevel=0.005, segs=1)
