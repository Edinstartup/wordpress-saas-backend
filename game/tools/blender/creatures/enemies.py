"""Enemy creatures (0.8-1.6 m, 1500-6000 tris). Front faces -Y, Root at ground."""
import math
from mathutils import Vector
from .core import Creature, rot_matrix

L, R_ = -1, 1


def spring_bot():
    c = Creature('spring_bot', 'enemy')
    c.notes = ('Hop: Spring pivot at top (body bottom); scale Spring on Z and move Foot (ankle pivot) '
               'together. Antenna wobbles from its base.')
    body = c.part('Body', (0, 0, 0.50))
    prof = [(0, 0.50), (0.18, 0.50), (0.28, 0.53), (0.34, 0.61), (0.36, 0.74), (0.35, 0.86),
            (0.31, 0.96), (0.23, 1.03), (0.12, 1.07), (0, 1.08)]
    body.lathe('M_RobotOrange', (0, 0, 0), prof, seg=28)
    body.torus('M_RobotYellow', (0, 0, 0.62), 0.345, 0.035, seg=28, cseg=8)
    body.cyl('M_SteelDark_metal', (0, 0, 0.49), 0.17, 0.05, seg=20, bevel=0.015)
    # eye socket rim
    body.torus('M_Chrome_metal', (0, -0.27, 0.84), 0.19, 0.03, axis='Y', seg=28, cseg=8)
    # smile + cheeks
    body.mouth_smile((0, -0.335, 0.62), 0.18, depth=0.035, r=0.018)
    for s in (L, R_):
        body.sphere('M_Blush', (s * 0.2, -0.28, 0.66), 0.045, scale=(1, 0.4, 0.7), seg=10, rings=6)
        # stubby arms with ball hands
        body.capsule('M_RobotYellow', (s * 0.33, 0, 0.74), (s * 0.45, -0.04, 0.62), 0.045, seg=10)
        body.sphere('M_Chrome_metal', (s * 0.47, -0.05, 0.59), 0.075, seg=14, rings=8)
        # bolts
        body.sphere('M_Chrome_metal', (s * 0.355, 0.0, 0.86), 0.03, seg=8, rings=5)
    eye = c.part('Eye', (0, -0.27, 0.84), body)
    eye.eye((0, -0.24, 0.84), 0.17, gaze=(0.0, 0.05))
    ant = c.part('Antenna', (0, 0, 1.07), body)
    ant.tube('M_Steel_metal', [(0, 0, 1.04), (0, 0.01, 1.18), (0.02, 0.03, 1.26)], 0.015, seg=8)
    ant.sphere('M_LampRed_emit', (0.02, 0.03, 1.3), 0.05, seg=12, rings=8)
    spring = c.part('Spring', (0, 0, 0.50), body)
    spring.helix('M_Chrome_metal', (0, 0, 0.17), 0.12, 0.32, 4.5, 0.026, seg=8, steps_per_turn=18)
    spring.cyl('M_SteelDark_metal', (0, 0, 0.48), 0.13, 0.04, seg=16)
    foot = c.part('Foot', (0, 0, 0.16), body)
    foot.cyl('M_Rubber', (0, -0.03, 0.07), 0.27, 0.14, seg=28, bevel=0.05)
    foot.cyl('M_RobotYellow', (0, -0.03, 0.15), 0.19, 0.05, seg=24, bevel=0.015)
    foot.box('M_RobotYellow', (0, -0.27, 0.05), (0.22, 0.1, 0.08), bevel=0.03)
    return c


def clean_bot():
    c = Creature('clean_bot', 'enemy')
    c.detail = 0.8
    c.notes = 'BrushL/BrushR spin around local Z. Wheel spins around X. Head bobs/tilts at neck.'
    body = c.part('Body', (0, 0, 0.26))
    prof = [(0, 0.24), (0.3, 0.24), (0.37, 0.28), (0.38, 0.36), (0.36, 0.7), (0.33, 0.8),
            (0.26, 0.86), (0, 0.87)]
    body.lathe('M_RobotMint', (0, 0, 0), prof, seg=28)
    body.torus('M_RobotTeal', (0, 0, 0.31), 0.385, 0.05, seg=28, cseg=8)
    body.torus('M_RobotTeal', (0, 0, 0.74), 0.355, 0.025, seg=28, cseg=6)
    # front intake grill
    body.box('M_SteelDark_metal', (0, -0.35, 0.5), (0.3, 0.08, 0.16), bevel=0.03)
    for i in range(4):
        body.box('M_Chrome_metal', (-0.105 + i * 0.07, -0.39, 0.5), (0.025, 0.02, 0.12), bevel=0.008, seg=1)
    # soap tank on the back with bubbles
    body.cyl('M_Water_glass', (0, 0.36, 0.56), 0.12, 0.34, seg=16, bevel=0.04)
    body.cyl('M_RobotTeal', (0, 0.36, 0.75), 0.07, 0.06, seg=12, bevel=0.015)
    for p in ((0.03, 0.47, 0.5), (-0.04, 0.47, 0.6), (0.02, 0.46, 0.66)):
        body.sphere('M_White', p, 0.025, seg=8, rings=5)
    # caster forks + brush struts
    for s in (L, R_):
        body.tube('M_Steel_metal', [(s * 0.3, -0.1, 0.45), (s * 0.4, -0.25, 0.32), (s * 0.34, -0.32, 0.2)], 0.025, seg=8)
        body.sphere('M_Steel_metal', (s * 0.3, -0.1, 0.45), 0.045, seg=10, rings=6)
    # wheel fork
    for s in (L, R_):
        body.box('M_SteelDark_metal', (s * 0.12, 0.05, 0.22), (0.04, 0.12, 0.12), bevel=0.015)
    # rear caster
    body.sphere('M_Rubber', (0, 0.28, 0.06), 0.06, seg=12, rings=8)
    body.cyl('M_SteelDark_metal', (0, 0.28, 0.16), 0.03, 0.16, seg=8)

    head = c.part('Head', (0, 0, 0.86), body)
    head.box('M_RobotTeal', (0, 0, 0.9), (0.14, 0.14, 0.1), bevel=0.03)
    head.box('M_White', (0, 0, 1.08), (0.56, 0.42, 0.32), bevel=0.12, seg=3)
    head.box('M_RobotTeal', (0, 0, 1.24), (0.4, 0.3, 0.05), bevel=0.02)
    # siren light
    head.cyl('M_SteelDark_metal', (0, 0, 1.28), 0.07, 0.04, seg=14)
    head.sphere('M_Lamp_emit', (0, 0, 1.32), 0.07, scale=(1, 1, 1.2), seg=14, rings=8)
    # huge excited eyes + open grin
    for s in (L, R_):
        head.eye((s * 0.12, -0.19, 1.12), 0.1, gaze=(s * -0.05, 0.12), pupil=0.62)
        head.capsule('M_RobotTeal', (s * 0.07, -0.22, 1.24), (s * 0.19, -0.2, 1.26), 0.015, seg=6)
        head.sphere('M_Blush', (s * 0.21, -0.2, 1.0), 0.035, scale=(1, 0.4, 0.7), seg=10, rings=6)
    head.sphere('M_MouthDark', (0, -0.2, 0.98), 0.075, scale=(1.3, 0.4, 0.75), seg=16, rings=8)
    head.sphere('M_Tongue', (0, -0.225, 0.955), 0.04, scale=(1.3, 0.4, 0.6), seg=10, rings=6)
    head.box('M_White', (0, -0.235, 1.0), (0.12, 0.02, 0.03), bevel=0.008, seg=1)

    for name, s in (('BrushL', L), ('BrushR', R_)):
        b = c.part(name, (s * 0.34, -0.32, 0.1), body)
        b.cyl('M_RobotYellow', (s * 0.34, -0.32, 0.12), 0.09, 0.08, seg=16, bevel=0.025)
        b.sphere('M_RobotTeal', (s * 0.34, -0.32, 0.17), 0.04, seg=10, rings=6)
        n = 14
        for i in range(n):
            a = 2 * math.pi * i / n
            d = Vector((math.cos(a), math.sin(a), 0))
            p0 = Vector((s * 0.34, -0.32, 0.1)) + d * 0.06
            p1 = Vector((s * 0.34, -0.32, 0.015)) + d * 0.19
            b.tube('M_ClothPink' if i % 2 else 'M_RobotRed', [p0, p1], 0.018, r_end=0.008, seg=5)
    w = c.part('Wheel', (0, 0.05, 0.16), body)
    w.wheel((0, 0.05, 0.16), 0.16, 0.14, seg=20)
    return c


def flyer_bot():
    c = Creature('flyer_bot', 'enemy')
    c.notes = 'Propeller spins around Z. Claws open by rotating around Y at shoulder pivots. Hover offset is game-side.'
    body = c.part('Body', (0, 0, 0.56))
    body.sphere('M_RobotPurple', (0, 0, 0.56), 0.3, scale=(1, 1, 0.86), seg=28, rings=14)
    body.torus('M_RobotLilac', (0, 0, 0.53), 0.3, 0.04, seg=28, cseg=8)
    body.cyl('M_Chrome_metal', (0, 0, 0.32), 0.12, 0.06, seg=18, bevel=0.02)
    body.cyl('M_SteelDark_metal', (0, 0, 0.83), 0.035, 0.12, seg=10)
    body.torus('M_Chrome_metal', (0, -0.24, 0.6), 0.165, 0.025, axis='Y', seg=24, cseg=8)
    # smirk + little tail fins
    body.tube('M_MouthDark', [(-0.1, -0.265, 0.42), (-0.02, -0.275, 0.4), (0.06, -0.27, 0.41), (0.11, -0.255, 0.44)], 0.014, seg=6)
    for s in (L, R_):
        body.sphere('M_RobotLilac', (s * 0.28, 0.12, 0.66), 0.12, scale=(0.25, 1, 0.5), rot=(0, s * 30, 0), seg=12, rings=8)
        body.sphere('M_LampGreen_emit', (s * 0.31, -0.02, 0.56), 0.03, seg=8, rings=5)
    body.sphere('M_RobotLilac', (0, 0.28, 0.6), 0.1, scale=(0.25, 1.2, 0.8), seg=12, rings=8)
    prop = c.part('Propeller', (0, 0, 0.9), body)
    prop.sphere('M_RobotYellow', (0, 0, 0.92), 0.05, scale=(1, 1, 0.7), seg=12, rings=6)
    for i in range(3):
        a = 120 * i
        m = rot_matrix((0, 0, a))
        p = m.to_3x3() @ Vector((0.2, 0, 0))
        prop.box('M_RobotOrange', (p.x, p.y, 0.915), (0.34, 0.09, 0.02), bevel=0.01, seg=2, rot=(15, 0, a))
    eye = c.part('Eye', (0, -0.2, 0.6), body)
    eye.eye((0, -0.19, 0.6), 0.15, gaze=(0.22, -0.05), lid=55, lid_mat='M_RobotPurple')
    for name, s in (('ClawL', L), ('ClawR', R_)):
        cl = c.part(name, (s * 0.15, -0.02, 0.33), body)
        cl.sphere('M_SteelDark_metal', (s * 0.15, -0.02, 0.33), 0.045, seg=10, rings=6)
        cl.tube('M_Steel_metal', [(s * 0.15, -0.02, 0.33), (s * 0.2, -0.05, 0.22), (s * 0.2, -0.06, 0.14)], 0.022, seg=8)
        cl.sphere('M_RobotOrange', (s * 0.2, -0.06, 0.13), 0.04, seg=10, rings=6)
        for k in (-1, 1):
            cl.arc_tube('M_RobotOrange', (s * 0.2, -0.06 + k * 0.0, 0.07), 0.07,
                        90 + k * 10, 90 + k * 100 if k > 0 else 90 - 100, 0.018, plane='YZ', steps=8, seg=6, r_end=0.01)
    return c


def roller_clock():
    c = Creature('roller_clock', 'enemy')
    c.detail = 0.85
    c.notes = ('Coin-style wheel: the axle runs along Y (front-back). Spin Body around local Y while moving '
               'sideways (local X); Face stays upright and looks forward. Hands rotate around Y on the dial.')
    ax = Vector((0, 0, 0.65))
    body = c.part('Body', ax)
    body.torus('M_Brass_metal', ax, 0.52, 0.09, axis='Y', seg=40, cseg=10)
    n = 18
    for i in range(n):
        a = 360.0 * i / n
        rm = rot_matrix((0, a, 0)).to_3x3()
        p = ax + rm @ Vector((0, 0, 0.6))
        body.box('M_Copper_metal', p, (0.1, 0.16, 0.08), bevel=0.025, rot=(0, a, 0))
    body.cyl('M_Brass_metal', ax + Vector((0, 0.07, 0)), 0.5, 0.06, axis='Y', seg=36, bevel=0.02)
    for i in range(6):
        a = 60 * i + 30
        body.box('M_Copper_metal', ax + Vector((0, 0.11, 0)), (0.06, 0.03, 0.9), bevel=0.01, seg=1, rot=(0, a, 0))
    face = c.part('Face', ax)
    face.cyl('M_ClockFace', ax + Vector((0, -0.05, 0)), 0.44, 0.06, axis='Y', seg=36, bevel=0.02)
    face.cyl('M_Brass_metal', ax + Vector((0, 0.03, 0)), 0.08, 0.14, axis='Y', seg=16)
    for i in range(12):
        a = 30 * i
        rm = rot_matrix((0, a, 0)).to_3x3()
        p = ax + rm @ Vector((0, 0, 0.37)) + Vector((0, -0.085, 0))
        big = (i % 3 == 0)
        face.box('M_Black', p, (0.03 if big else 0.02, 0.02, 0.08 if big else 0.045), bevel=0.006, seg=1, rot=(0, a, 0))
    for s in (L, R_):
        face.eye((s * 0.16, -0.1, 0.8), 0.095, gaze=(s * -0.08, 0.0), seg=16)
        face.sphere('M_Blush', (s * 0.25, -0.085, 0.55), 0.04, scale=(1, 0.3, 0.7), seg=10, rings=6)
        face.capsule('M_Black', (s * 0.1, -0.095, 0.93), (s * 0.22, -0.095, 0.95), 0.012, seg=6)
    face.mouth_smile((0, -0.09, 0.42), 0.24, depth=0.05, r=0.02)
    # winding key behind the axle (does not touch the rotating rim)
    face.cyl('M_Brass_metal', ax + Vector((0, 0.2, 0)), 0.03, 0.2, axis='Y', seg=10)
    face.torus('M_Brass_metal', ax + Vector((0.09, 0.3, 0)), 0.07, 0.022, axis='Y', seg=14, cseg=6)
    face.torus('M_Brass_metal', ax + Vector((-0.09, 0.3, 0)), 0.07, 0.022, axis='Y', seg=14, cseg=6)
    piv = ax + Vector((0, -0.1, 0))
    hh = c.part('HandHour', piv, face)
    hh.box('M_Black', piv + Vector((0.09, -0.01, 0)), (0.18, 0.015, 0.035), bevel=0.008, seg=1)
    hh.sphere('M_Black', piv + Vector((0.18, -0.01, 0)), 0.03, scale=(1, 0.4, 1), seg=10, rings=6)
    hm = c.part('HandMinute', piv + Vector((0, -0.02, 0)), face)
    hm.box('M_Black', piv + Vector((0, -0.03, 0.13)), (0.025, 0.015, 0.26), bevel=0.006, seg=1)
    hm.sphere('M_RobotRed', piv + Vector((0, -0.035, 0)), 0.035, scale=(1, 0.5, 1), seg=12, rings=6)
    return c


def candy_blob():
    c = Creature('candy_blob', 'enemy')
    c.notes = 'Body pivot is at the ground: squash/stretch by scaling Body. Cherry wobbles from its stem base.'
    body = c.part('Body', (0, 0, 0))
    prof = [(0, 0.0), (0.36, 0.0), (0.45, 0.04), (0.49, 0.14), (0.48, 0.28), (0.42, 0.44),
            (0.32, 0.57), (0.18, 0.65), (0, 0.68)]
    body.lathe('M_JellyPink_glass', (0, 0, 0), prof, seg=32)
    body.lathe('M_Frosting', (0, 0, 0), [(0, 0.012), (0.34, 0.012), (0.43, 0.05), (0.45, 0.1), (0, 0.1)], seg=28)
    # cream swirl on top
    body.torus('M_Cream', (0, 0, 0.66), 0.12, 0.05, seg=20, cseg=8)
    body.torus('M_Cream', (0, 0, 0.72), 0.075, 0.04, seg=16, cseg=8)
    body.sphere('M_Cream', (0, 0, 0.76), 0.05, seg=12, rings=6)
    # sprinkles
    import random
    rnd = random.Random(7)
    for i in range(16):
        a = rnd.uniform(0, 2 * math.pi)
        el = rnd.uniform(0.55, 1.2)
        rr, zz = 0.44 * math.cos(el) + 0.02, 0.1 + 0.55 * math.sin(el)
        p = Vector((rr * math.cos(a), rr * math.sin(a), zz))
        if p.y < -0.2 and abs(p.x) < 0.3 and zz < 0.6:
            continue
        d = Vector((math.cos(a + 1.3), math.sin(a + 1.3), rnd.uniform(-0.5, 0.5))).normalized() * 0.035
        body.capsule('M_Sprinkle' if i % 2 else 'M_SprinkleB', p - d, p + d, 0.012, seg=6)
    # open happy mouth
    body.sphere('M_MouthDark', (0, -0.47, 0.25), 0.09, scale=(1.2, 0.35, 0.7), seg=16, rings=8)
    body.sphere('M_Tongue', (0, -0.49, 0.22), 0.045, scale=(1.3, 0.4, 0.6), seg=10, rings=6)
    for s in (L, R_):
        body.sphere('M_Blush', (s * 0.3, -0.38, 0.3), 0.05, scale=(1, 0.4, 0.65), rot=(0, 0, s * -35), seg=10, rings=6)
    for name, s in (('EyeL', L), ('EyeR', R_)):
        e = c.part(name, (s * 0.15, -0.37, 0.42), body)
        e.eye((s * 0.15, -0.37, 0.42), 0.12, gaze=(s * -0.05, 0.08), pupil=0.6, seg=18)
    ch = c.part('Cherry', (0, 0, 0.78), body)
    ch.sphere('M_CherryRed', (0, 0, 0.86), 0.09, scale=(1.05, 1, 0.95), seg=16, rings=10)
    ch.sphere('M_White', (-0.035, -0.06, 0.9), 0.018, seg=8, rings=5)
    ch.tube('M_Stem', [(0, 0, 0.93), (0.01, 0.02, 1.0), (0.04, 0.03, 1.06), (0.08, 0.03, 1.09)], 0.012, seg=6)
    return c


def mech_plant():
    c = Creature('mech_plant', 'enemy')
    c.detail = 0.75
    c.notes = 'Jaw opens around X at the back hinge (spits seeds forward). Legs swing from hip pivots. Head nods on the stem top.'
    pot = c.part('Pot', (0, 0, 0.55))
    prof = [(0, 0.36), (0.22, 0.36), (0.25, 0.38), (0.33, 0.76), (0.37, 0.78), (0.39, 0.82),
            (0.39, 0.88), (0.35, 0.9), (0.33, 0.86), (0, 0.86)]
    pot.lathe('M_PotTerracotta', (0, 0, 0), prof, seg=28)
    pot.cyl('M_Chocolate', (0, 0, 0.86), 0.33, 0.02, seg=28)
    pot.torus('M_Copper_metal', (0, 0, 0.55), 0.295, 0.025, seg=28, cseg=6)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        pot.sphere('M_Brass_metal', (0.31 * math.cos(a), 0.31 * math.sin(a), 0.55), 0.025, seg=8, rings=5)
    pot.box('M_SteelDark_metal', (0, 0, 0.36), (0.4, 0.2, 0.08), bevel=0.03)
    for name, s in (('LegL', L), ('LegR', R_)):
        lg = c.part(name, (s * 0.17, 0, 0.36), pot)
        lg.sphere('M_Steel_metal', (s * 0.17, 0, 0.36), 0.06, seg=12, rings=8)
        lg.capsule('M_Copper_metal', (s * 0.17, 0, 0.36), (s * 0.22, -0.06, 0.21), 0.04, seg=10)
        lg.sphere('M_SteelDark_metal', (s * 0.22, -0.06, 0.21), 0.05, seg=10, rings=6)
        lg.capsule('M_Steel_metal', (s * 0.22, -0.06, 0.21), (s * 0.2, 0.0, 0.08), 0.035, seg=10)
        lg.box('M_Copper_metal', (s * 0.2, -0.05, 0.045), (0.16, 0.26, 0.09), bevel=0.04, seg=2)
        for k in (-1, 0, 1):
            lg.sphere('M_Leaf', (s * 0.2 + k * 0.05, -0.18, 0.03), 0.035, seg=8, rings=5)
    stem = c.part('Stem', (0, 0, 0.86), pot)
    stem.tube('M_LeafDark', [(0, 0, 0.84), (0, 0.02, 0.95), (0, 0.0, 1.05), (0, 0.01, 1.12)], 0.045, r_end=0.04, seg=10)
    for s in (L, R_):
        stem.sphere('M_Leaf', (s * 0.16, -0.02, 0.97), 0.12, scale=(1, 0.45, 0.18), rot=(0, s * -25, 0), seg=14, rings=8)
    head = c.part('Head', (0, 0, 1.1), stem)
    hc = Vector((0, 0, 1.32))
    # upper dome
    prof = [(0, 0.25)]
    for i in range(1, 9):
        a = math.radians(90 - i * 90 / 8)
        prof.append((0.25 * math.cos(a), 0.25 * math.sin(a) * 0.9))
    prof.append((0.235, -0.01))
    prof.append((0, -0.01))
    head.lathe('M_Leaf', hc + Vector((0, 0, 0.01)), prof, seg=24)
    head.torus('M_PetalYellow', hc + Vector((0, 0, 0.0)), 0.245, 0.025, seg=24, cseg=6)
    head.cyl('M_LeafDark', (0, 0.05, 1.12), 0.05, 0.08, seg=10)
    # petals ring (behind and around)
    n = 9
    for i in range(n):
        a = 2 * math.pi * i / n
        d = Vector((math.cos(a), 0.0, math.sin(a)))
        p = hc + Vector((0, 0.12, 0)) + d * 0.3
        head.sphere('M_Petal', p, 0.11, scale=(1.0, 0.3, 0.55), basis=rot_matrix((0, -math.degrees(a), 0)), seg=12, rings=6)
    for s in (L, R_):
        head.eye((s * 0.1, -0.15, 1.47), 0.085, gaze=(s * -0.05, 0.05), seg=16)
    jaw = c.part('Jaw', (0, 0.2, 1.31), head)
    prof = [(0.235, 0.0)]
    for i in range(1, 9):
        a = math.radians(i * 90 / 8)
        prof.append((0.24 * math.cos(a), -0.2 * math.sin(a)))
    prof[-1] = (0, -0.2)
    prof = [(0, 0.0)] + prof
    jaw.lathe('M_LeafDark', hc + Vector((0, 0, -0.02)), list(reversed(prof)), seg=24)
    jaw.cyl('M_MouthDark', hc + Vector((0, 0, -0.012)), 0.2, 0.01, seg=24)
    jaw.sphere('M_Tongue', hc + Vector((0, -0.05, -0.01)), 0.08, scale=(1, 1, 0.25), seg=12, rings=6)
    jaw.sphere('M_Seed', hc + Vector((0, -0.12, 0.02)), 0.04, scale=(0.8, 1, 0.7), seg=10, rings=6)
    return c


def gravity_orb():
    c = Creature('gravity_orb', 'enemy')
    c.notes = 'Floating; lowest point ~0.32 m above Root. RingA (horizontal) spins around Z, RingB (vertical, tilted) around Y.'
    cc = Vector((0, 0, 0.95))
    core = c.part('Core', cc)
    core.sphere('M_OrbCore_emit', cc, 0.27, seg=28, rings=14)
    for sgn in (1, -1):
        prof = [(0, 0.31)]
        for i in range(1, 7):
            a = math.radians(90 - i * 55 / 6)
            prof.append((0.31 * math.cos(a), 0.31 * math.sin(a)))
        prof.append((0.27 * math.cos(math.radians(35)), 0.27 * math.sin(math.radians(35))))
        prof = [(r, z * sgn) for r, z in prof]
        if sgn < 0:
            prof = prof
        core.lathe('M_OrbShell', cc, prof, seg=28)
        core.torus('M_GoldTrim_metal', cc + Vector((0, 0, sgn * 0.31 * math.sin(math.radians(35)))),
                   0.31 * math.cos(math.radians(35)), 0.018, seg=28, cseg=6)
        core.cyl('M_GoldTrim_metal', cc + Vector((0, 0, sgn * 0.33)), 0.05, 0.05, seg=12, bevel=0.015)
    eye = c.part('Eye', cc + Vector((0, -0.24, 0.0)), core)
    eye.eye(cc + Vector((0, -0.19, 0.03)), 0.15, gaze=(0, 0), pupil=0.5, lid=40, lid_mat='M_OrbShell')
    ra = c.part('RingA', cc, core)
    rc = cc + Vector((0, 0, -0.2))
    ra.torus('M_OrbRing', rc, 0.46, 0.03, seg=40, cseg=8)
    for i in range(3):
        a = 2 * math.pi * i / 3 + 0.3
        ra.sphere('M_GoldTrim_metal', rc + Vector((0.46 * math.cos(a), 0.46 * math.sin(a), 0)), 0.05, seg=10, rings=6)
    rb = c.part('RingB', cc, core)
    rb.torus('M_OrbRing', cc, 0.6, 0.025, axis='Y', seg=44, cseg=8, rot=(0, 0, 0), basis=rot_matrix((0, 20, 0)))
    rb.sphere('M_GoldTrim_metal', cc + rot_matrix((0, 20, 0)).to_3x3() @ Vector((0, 0, 0.6)), 0.045, seg=10, rings=6)
    rb.sphere('M_GoldTrim_metal', cc + rot_matrix((0, 20, 0)).to_3x3() @ Vector((0, 0, -0.6)), 0.045, seg=10, rings=6)
    return c


def carnival_puppet():
    c = Creature('carnival_puppet', 'enemy')
    c.detail = 0.65
    c.notes = 'Marionette: Control bar sways; limbs dangle from shoulder/hip pivots. Strings are part of Control (rest pose).'
    body = c.part('Body', (0, 0, 0.46))
    prof = [(0, 0.44), (0.12, 0.44), (0.18, 0.5), (0.2, 0.62), (0.18, 0.76), (0.12, 0.84), (0, 0.86)]
    body.lathe('M_PuppetRed', (0, 0, 0), prof, seg=24, scale=(1, 0.85, 1))
    for z, r in ((0.52, 0.19), (0.64, 0.2), (0.76, 0.175)):
        body.torus('M_PuppetYellow', (0, 0, z), r, 0.022, seg=24, cseg=6, scale=(1, 0.85, 1))
    for z in (0.58, 0.7):
        body.sphere('M_PuppetBlue', (0, -0.18, z), 0.035, seg=10, rings=6)
    n = 12
    for i in range(n):
        a = 2 * math.pi * i / n
        body.sphere('M_White' if i % 2 else 'M_PuppetBlue', (0.17 * math.cos(a), 0.15 * math.sin(a), 0.87), 0.07,
                    scale=(1, 1, 0.55), seg=10, rings=6)
    body.cyl('M_Wood', (0, 0, 0.92), 0.04, 0.1, seg=10)
    head = c.part('Head', (0, 0, 0.9), body)
    hc = Vector((0, 0, 1.1))
    head.sphere('M_Cream', hc, 0.2, seg=24, rings=12)
    head.sphere('M_ClownNose', hc + Vector((0, -0.2, -0.02)), 0.05, seg=12, rings=8)
    for s in (L, R_):
        head.eye(hc + Vector((s * 0.075, -0.155, 0.05)), 0.055, gaze=(0, 0.05), pupil=0.6, seg=14)
        head.sphere('M_Blush', hc + Vector((s * 0.12, -0.15, -0.05)), 0.04, scale=(1, 0.4, 0.7), seg=10, rings=6)
        head.sphere('M_HairGinger', hc + Vector((s * 0.17, 0.02, 0.06)), 0.08, scale=(0.8, 1, 1), seg=12, rings=8)
        head.capsule('M_Black', hc + Vector((s * 0.04, -0.18, 0.12)), hc + Vector((s * 0.11, -0.165, 0.13)), 0.01, seg=6)
    head.mouth_smile(hc + Vector((0, -0.185, -0.12)), 0.13, depth=0.03, r=0.014)
    head.lathe('M_PuppetBlue', hc + Vector((0, 0, 0.15)), [(0, 0.22), (0.05, 0.12), (0.1, 0.02), (0.11, 0.0), (0, 0.0)], seg=16,
               basis=rot_matrix((0, 15, 0)))
    head.sphere('M_PuppetYellow', hc + rot_matrix((0, 15, 0)).to_3x3() @ Vector((0, 0, 0.38)), 0.035, seg=10, rings=6)
    head.sphere('M_Wood', hc + Vector((0, 0, 0.2)), 0.02, seg=8, rings=4)
    for name, s in (('ArmL', L), ('ArmR', R_)):
        a = c.part(name, (s * 0.19, 0, 0.8), body)
        a.sphere('M_Wood', (s * 0.19, 0, 0.8), 0.04, seg=10, rings=6)
        a.capsule('M_PuppetRed', (s * 0.21, 0, 0.78), (s * 0.27, -0.02, 0.65), 0.035, seg=10)
        a.sphere('M_Wood', (s * 0.27, -0.02, 0.64), 0.03, seg=8, rings=5)
        a.capsule('M_PuppetYellow', (s * 0.27, -0.02, 0.63), (s * 0.31, -0.05, 0.5), 0.03, seg=10)
        a.sphere('M_White', (s * 0.32, -0.06, 0.46), 0.055, scale=(0.9, 0.8, 1), seg=12, rings=8)
    for name, s in (('LegL', L), ('LegR', R_)):
        g = c.part(name, (s * 0.08, 0, 0.46), body)
        g.sphere('M_Wood', (s * 0.08, 0, 0.45), 0.04, seg=10, rings=6)
        g.capsule('M_PuppetBlue', (s * 0.08, 0, 0.44), (s * 0.09, 0, 0.29), 0.04, seg=10)
        g.sphere('M_Wood', (s * 0.09, 0, 0.28), 0.032, seg=8, rings=5)
        g.capsule('M_PuppetYellow', (s * 0.09, 0, 0.27), (s * 0.1, 0, 0.11), 0.035, seg=10)
        g.sphere('M_PuppetRed', (s * 0.11, -0.07, 0.06), 0.08, scale=(0.85, 1.6, 0.7), seg=14, rings=8)
        g.sphere('M_PuppetYellow', (s * 0.11, -0.17, 0.09), 0.03, seg=8, rings=5)
    ctl = c.part('Control', (0, 0, 1.52))
    ctl.box('M_WoodDark', (0, 0, 1.52), (0.62, 0.06, 0.05), bevel=0.02)
    ctl.box('M_WoodDark', (0, 0, 1.52), (0.06, 0.42, 0.05), bevel=0.02)
    ctl.sphere('M_Wood', (0, 0, 1.56), 0.04, seg=10, rings=6)
    for s in (L, R_):
        ctl.sphere('M_Wood', (s * 0.31, 0, 1.52), 0.035, seg=8, rings=5)
        ctl.tube('M_String', [(s * 0.31, 0, 1.5), (s * 0.32, -0.06, 0.51)], 0.004, seg=4)
        ctl.tube('M_String', [(s * 0.02, -0.19, 1.5), (s * 0.11, -0.02, 0.29)], 0.004, seg=4)
    ctl.sphere('M_Wood', (0, -0.2, 1.52), 0.035, seg=8, rings=5)
    ctl.tube('M_String', [(0, 0.2, 1.5), (0, 0, 1.32)], 0.004, seg=4)
    return c


def mech_fish():
    c = Creature('mech_fish', 'enemy')
    c.notes = 'Swimmer; lowest point ~0.3 m above Root. Tail wags around Z, fins flap around Y, Jaw opens around X.'
    cc = Vector((0, 0, 0.62))
    body = c.part('Body', cc)
    prof = [(0, -0.5), (0.07, -0.49), (0.12, -0.42), (0.22, -0.25), (0.31, -0.02), (0.33, 0.18),
            (0.3, 0.32), (0.24, 0.42), (0.14, 0.48), (0, 0.5)]
    body.lathe('M_FishCoral', cc, prof, axis='Y', seg=28, scale=(0.78, 1, 1))
    for h, rr in ((-0.25, 0.22), (0.1, 0.33)):
        body.torus('M_FishTurq', cc + Vector((0, -h, 0)), rr, 0.03, axis='Y', seg=28, cseg=6, scale=(0.78, 1, 1))
    for i in range(6):
        a = 2 * math.pi * i / 6
        body.sphere('M_Brass_metal', cc + Vector((0.33 * 0.78 * math.cos(a), -0.1, 0.33 * math.sin(a))), 0.02, seg=8, rings=4)
    # dorsal fin
    body.sphere('M_FishTurq', cc + Vector((0, 0.05, 0.32)), 0.2, scale=(0.15, 1, 0.55), rot=(-20, 0, 0), seg=14, rings=8)
    body.cyl('M_Chrome_metal', cc + Vector((0, 0.03, 0.4)), 0.025, 0.14, seg=8)
    body.sphere('M_Lamp_emit', cc + Vector((0, 0.03, 0.48)), 0.04, seg=10, rings=6)
    # porthole eyes
    for s in (L, R_):
        d = Vector((s * 0.85, -0.55, 0.1)).normalized()
        ep = cc + Vector((s * 0.17, -0.3, 0.1))
        body.torus('M_Brass_metal', ep + d * 0.06, 0.1, 0.025, axis=d, seg=20, cseg=6)
        body.eye(ep, 0.1, look=d, gaze=(0, 0.05), pupil=0.55, seg=16)
    # mouth slot
    body.box('M_MouthDark', cc + Vector((0, -0.45, -0.1)), (0.2, 0.06, 0.04), bevel=0.015)
    jaw = c.part('Jaw', cc + Vector((0, -0.28, -0.18)), body)
    jaw.box('M_Steel_metal', cc + Vector((0, -0.42, -0.17)), (0.28, 0.24, 0.08), bevel=0.035, seg=2)
    for s in (-1, 0, 1):
        jaw.box('M_White', cc + Vector((s * 0.07, -0.52, -0.12)), (0.04, 0.03, 0.04), bevel=0.012, seg=1)
    tail = c.part('Tail', cc + Vector((0, 0.46, 0)), body)
    tail.cyl('M_SteelDark_metal', cc + Vector((0, 0.5, 0)), 0.06, 0.1, axis='Y', seg=12, bevel=0.02)
    for k in (1, -1):
        tail.sphere('M_FishTurq', cc + Vector((0, 0.66, k * 0.13)), 0.2, scale=(0.12, 0.85, 0.45),
                    rot=(-k * 40, 0, 0), seg=14, rings=8)
    for name, s in (('FinL', L), ('FinR', R_)):
        f = c.part(name, cc + Vector((s * 0.24, -0.05, -0.12)), body)
        f.sphere('M_FishTurq', cc + Vector((s * 0.34, 0.03, -0.18)), 0.16, scale=(0.7, 0.9, 0.12),
                 rot=(0, s * -25, s * -20), seg=14, rings=8)
        f.sphere('M_Brass_metal', cc + Vector((s * 0.24, -0.05, -0.12)), 0.035, seg=8, rings=5)
    return c


def factory_inspector():
    c = Creature('factory_inspector', 'enemy')
    c.notes = 'Unicycle robot. Wheel spins around X. Clipboard is a child of ArmL. Eye can roll/scan.'
    body = c.part('Body', (0, 0, 0.36))
    body.box('M_BureauLight', (0, 0, 0.66), (0.56, 0.42, 0.56), bevel=0.1, seg=3)
    body.box('M_DeskOrange', (0, 0, 0.42), (0.6, 0.46, 0.08), bevel=0.03)
    # tie + badge + pocket pens
    body.box('M_White', (0, -0.21, 0.82), (0.16, 0.02, 0.12), bevel=0.01, seg=1)
    body.box('M_StampInk', (0, -0.225, 0.68), (0.06, 0.02, 0.22), bevel=0.01, seg=1, taper=(1.6, 1))
    body.box('M_StampInk', (0, -0.225, 0.81), (0.07, 0.025, 0.05), bevel=0.01, seg=1)
    body.cyl('M_GoldTrim_metal', (0.16, -0.215, 0.76), 0.045, 0.02, axis='Y', seg=14, bevel=0.006)
    body.box('M_BureauDark', (-0.16, -0.215, 0.62), (0.12, 0.02, 0.1), bevel=0.01, seg=1)
    for i, m in enumerate(('M_RobotBlue', 'M_RobotRed')):
        body.cyl(m, (-0.18 + i * 0.04, -0.215, 0.68), 0.012, 0.1, seg=8)
    # fork down to the wheel
    for s in (L, R_):
        body.box('M_SteelDark_metal', (s * 0.12, 0, 0.29), (0.04, 0.08, 0.2), bevel=0.015)
    body.cyl('M_SteelDark_metal', (0, 0, 0.18), 0.03, 0.3, axis='X', seg=10)
    head = c.part('Head', (0, 0, 0.94), body)
    head.cyl('M_SteelDark_metal', (0, 0, 0.97), 0.06, 0.08, seg=12)
    head.box('M_BureauLight', (0, 0, 1.13), (0.46, 0.36, 0.3), bevel=0.08, seg=3)
    head.torus('M_GoldTrim_metal', (0, -0.18, 1.12), 0.13, 0.025, axis='Y', seg=24, cseg=6)
    # inspector cap
    head.cyl('M_ClothNavy', (0, 0.0, 1.31), 0.2, 0.08, seg=24, bevel=0.03, r2=0.22)
    head.box('M_Black', (0, -0.2, 1.28), (0.3, 0.14, 0.02), bevel=0.01, seg=1)
    head.cyl('M_GoldTrim_metal', (0, -0.2, 1.31), 0.025, 0.01, axis='Y', seg=10)
    for s in (L, R_):
        head.cyl('M_Steel_metal', (s * 0.25, 0, 1.12), 0.05, 0.05, axis='X', seg=12, bevel=0.01)
    head.capsule('M_Black', (-0.18, -0.18, 1.25), (-0.05, -0.185, 1.22), 0.014, seg=6)
    head.tube('M_MouthDark', [(-0.06, -0.185, 1.0), (0.0, -0.185, 1.005), (0.07, -0.183, 1.0)], 0.012, seg=6)
    head.box('M_Black', (0.11, -0.17, 1.12), (0.006, 0.006, 0.12), bevel=0, seg=1)  # monocle chain hint
    eye = c.part('Eye', (0, -0.17, 1.12), head)
    eye.eye((0, -0.15, 1.12), 0.11, gaze=(0, -0.15), lid=45, lid_mat='M_BureauDark')
    for name, s in (('ArmL', L), ('ArmR', R_)):
        a = c.part(name, (s * 0.3, 0, 0.8), body)
        a.sphere('M_DeskOrange', (s * 0.3, 0, 0.8), 0.06, seg=12, rings=8)
        a.capsule('M_Steel_metal', (s * 0.31, 0, 0.8), (s * 0.34, -0.04, 0.6), 0.035, seg=10)
        a.capsule('M_Steel_metal', (s * 0.34, -0.04, 0.6), (s * 0.26, -0.26, 0.62), 0.032, seg=10)
        a.sphere('M_DeskOrange', (s * 0.25, -0.28, 0.63), 0.055, seg=12, rings=8)
    pen = c.parts[-1]
    pen.cyl('M_RobotBlue', (0.25, -0.3, 0.72), 0.012, 0.2, seg=8, rot=(-20, 0, 0))
    cb = c.part('Clipboard', (-0.25, -0.28, 0.63), c.parts[-2])
    m = rot_matrix((-55, 0, 0))
    base = Vector((-0.21, -0.36, 0.68))
    cb.box('M_Clipboard', base, (0.26, 0.02, 0.34), bevel=0.012, seg=1, basis=m)
    cb.box('M_Paper', base + m.to_3x3() @ Vector((0, -0.014, -0.015)), (0.22, 0.01, 0.28), bevel=0.0, seg=1, basis=m)
    for i in range(4):
        cb.box('M_ClothBlue', base + m.to_3x3() @ Vector((0, -0.021, 0.05 - i * 0.05)), (0.15, 0.004, 0.01), bevel=0, seg=1, basis=m)
    cb.box('M_Steel_metal', base + m.to_3x3() @ Vector((0, -0.02, 0.16)), (0.1, 0.03, 0.04), bevel=0.01, seg=1, basis=m)
    w = c.part('Wheel', (0, 0, 0.18), body)
    w.wheel((0, 0, 0.18), 0.18, 0.13, seg=20)
    return c


ALL = [spring_bot, clean_bot, flyer_bot, roller_clock, candy_blob, mech_plant, gravity_orb,
       carnival_puppet, mech_fish, factory_inspector]
