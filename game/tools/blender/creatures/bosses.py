"""Bosses (4-9 m, 6000-20000 tris). Front faces -Y, Root at ground."""
import math
import random
from mathutils import Vector
from .core import Creature, rot_matrix

L, R_ = -1, 1


def boss_gardening_machine():
    c = Creature('boss_gardening_machine', 'boss')
    c.detail = 0.8
    c.notes = ('Wheels spin around X (axle pivots). Mower reel spins around X. Arms swing at shoulders, '
               'Shear* snap at wrists. Head (sprinkler) turns around Z. WeakPoint valve on the back.')
    body = c.part('Body', (0, 0, 1.0))
    # chassis
    body.box('M_TractorGreen', (0, 0.1, 1.35), (2.5, 3.6, 0.8), bevel=0.25, seg=3)
    body.box('M_TractorYellow', (0, 0.1, 0.98), (2.6, 3.7, 0.16), bevel=0.06, seg=2)
    # engine hood (front) with grille smile
    body.box('M_TractorGreen', (0, -0.85, 2.15), (1.9, 1.7, 1.0), bevel=0.35, seg=3, taper=(0.9, 0.85))
    body.box('M_SteelDark_metal', (0, -1.72, 1.85), (1.3, 0.12, 0.7), bevel=0.08, seg=2)
    for i in range(7):
        body.box('M_Chrome_metal', (-0.54 + i * 0.18, -1.79, 1.85), (0.07, 0.06, 0.55), bevel=0.02, seg=1)
    for s in (L, R_):
        body.cyl('M_Chrome_metal', (s * 0.75, -1.72, 2.38), 0.17, 0.14, axis='Y', seg=18, bevel=0.03)
        body.cyl('M_Lamp_emit', (s * 0.75, -1.8, 2.38), 0.12, 0.04, axis='Y', seg=18)
    # cab / seed hopper behind
    body.box('M_TractorYellow', (0, 0.75, 2.45), (2.0, 1.6, 1.6), bevel=0.3, seg=3, taper=(0.85, 0.85))
    body.box('M_TractorRed', (0, 0.75, 3.3), (1.6, 1.3, 0.14), bevel=0.06, seg=2)
    body.cyl('M_SteelDark_metal', (0, 0.6, 3.55), 0.22, 0.5, seg=16, bevel=0.05)
    # flower decals (cute)
    for s in (L, R_):
        fc = Vector((s * 1.0, 0.7, 2.45))
        body.sphere('M_PetalYellow', fc, 0.1, scale=(0.4, 1, 1), seg=10, rings=6)
        for k in range(5):
            a = 2 * math.pi * k / 5
            body.sphere('M_Petal', fc + Vector((0, 0.18 * math.cos(a), 0.18 * math.sin(a))), 0.1, scale=(0.3, 1, 1), seg=10, rings=6)
    # exhaust stacks
    for s in (L, R_):
        body.tube('M_Chrome_metal', [(s * 0.55, -0.3, 2.5), (s * 0.55, -0.3, 3.2), (s * 0.6, -0.25, 3.45)], 0.09, seg=12)
        body.cyl('M_SteelDark_metal', (s * 0.6, -0.25, 3.5), 0.12, 0.12, seg=12, bevel=0.03)
    # rear fenders over big wheels
    for s in (L, R_):
        body.torus('M_TractorGreen', (s * 1.55, 1.2, 1.0), 1.12, 0.12, axis='X', seg=24, cseg=8,
                   arc=150, arc_start=105, scale=(1, 1, 3.0))
        body.torus('M_TractorGreen', (s * 1.45, -1.2, 0.65), 0.78, 0.09, axis='X', seg=18, cseg=8,
                   arc=130, arc_start=115, scale=(1, 1, 2.5))
        # axle stubs
        body.cyl('M_SteelDark_metal', (s * 1.3, 1.2, 1.0), 0.15, 0.5, axis='X', seg=12)
        body.cyl('M_SteelDark_metal', (s * 1.25, -1.2, 0.65), 0.12, 0.4, axis='X', seg=12)
    # mower housing (static) + support arms
    body.box('M_TractorRed', (0, -2.15, 0.95), (3.2, 1.0, 0.22), bevel=0.08, seg=2)
    for s in (L, R_):
        body.box('M_TractorRed', (s * 1.55, -2.15, 0.55), (0.12, 1.0, 0.8), bevel=0.05, seg=2)
        body.box_between('M_SteelDark_metal', (s * 1.0, -1.1, 1.1), (s * 1.0, -1.8, 0.95), 0.15, 0.15)
    body.cyl('M_Rubber', (0, -2.65, 0.18), 0.17, 2.9, axis='X', seg=16, bevel=0.04)
    # piping to the back valve
    body.tube('M_Copper_metal', [(0, 1.55, 2.0), (0, 1.75, 2.0), (0, 1.9, 2.15)], 0.1, seg=10)
    # shoulder mounts
    for s in (L, R_):
        body.cyl('M_SteelDark_metal', (s * 1.2, -0.35, 2.25), 0.3, 0.4, axis='X', seg=16, bevel=0.06)
    # sprinkler mast
    body.cyl('M_Steel_metal', (0, 0.6, 3.9), 0.12, 0.8, seg=12)

    head = c.part('Head', (0, 0.6, 4.15), body)
    head.cyl('M_TractorRed', (0, 0.6, 4.2), 0.35, 0.18, seg=20, bevel=0.05)
    head.sphere('M_RobotBlue', (0, 0.6, 4.75), 0.62, scale=(1, 1, 0.9), seg=28, rings=14)
    head.torus('M_TractorYellow', (0, 0.6, 4.5), 0.6, 0.06, seg=28, cseg=8)
    # rotating sprinkler arms + water drops
    head.cyl('M_Brass_metal', (0, 0.6, 5.4), 0.08, 0.3, seg=10)
    for s in (L, R_):
        head.tube('M_Brass_metal', [(0, 0.6, 5.5), (s * 0.45, 0.6, 5.55), (s * 0.6, 0.6 + s * 0.15, 5.5)], 0.05, seg=8)
        head.sphere('M_Water_glass', (s * 0.85, 0.6 + s * 0.3, 5.6), 0.09, scale=(1, 1, 1.4), seg=10, rings=6)
        head.sphere('M_Water_glass', (s * 1.05, 0.6 + s * 0.45, 5.45), 0.07, scale=(1, 1, 1.4), seg=10, rings=6)
    # determined brow
    head.box_between('M_TractorRed', (-0.42, 0.05, 5.33), (0.42, 0.05, 5.2), 0.12, 0.16, bevel=0.05)
    eye = c.part('Eye', (0, 0.05, 4.85), head)
    eye.eye((0, 0.12, 4.85), 0.36, gaze=(0, -0.12), pupil=0.5, lid=30, lid_mat='M_RobotBlue', seg=24)

    for side, s in (('L', L), ('R', R_)):
        sh = Vector((s * 1.4, -0.35, 2.25))
        el = Vector((s * 2.1, -1.0, 2.55))
        wr = Vector((s * 2.15, -2.0, 2.15))
        arm = c.part('Arm' + side, sh, body)
        arm.sphere('M_TractorYellow', sh, 0.3, seg=16, rings=8)
        arm.box_between('M_TractorYellow', sh, el, 0.34, 0.34, bevel=0.1)
        arm.sphere('M_SteelDark_metal', el, 0.24, seg=14, rings=8)
        arm.box_between('M_TractorYellow', el, wr, 0.28, 0.28, bevel=0.09)
        arm.tube('M_Chrome_metal', [sh + Vector((0, 0, -0.25)), el + Vector((0, 0, -0.25))], 0.06, seg=8)
        arm.cyl('M_SteelDark_metal', wr, 0.2, 0.3, axis='Y', seg=14, bevel=0.04)
        sr = c.part('Shear' + side, wr, arm)
        sr.box('M_TractorRed', wr + Vector((0, -0.25, 0)), (0.42, 0.55, 0.38), bevel=0.12, seg=2)
        sr.box('M_SteelDark_metal', wr + Vector((0, -0.6, 0)), (0.5, 0.2, 0.14), bevel=0.04, seg=1)
        sr.box('M_Chrome_metal', wr + Vector((0, -1.45, 0)), (0.2, 1.6, 0.06), bevel=0.03, seg=2)
        for k in range(11):
            y = -0.75 - k * 0.15
            for t in (L, R_):
                sr.box('M_Chrome_metal', wr + Vector((t * 0.13, y, 0)), (0.12, 0.07, 0.05), bevel=0.02, seg=1,
                       rot=(0, 0, t * 20))
        sr.sphere('M_TractorYellow', wr + Vector((0, -2.25, 0)), 0.08, scale=(1, 1, 0.6), seg=10, rings=6)

    mower = c.part('Mower', (0, -2.15, 0.45), body)
    mc = Vector((0, -2.15, 0.45))
    mower.cyl('M_SteelDark_metal', mc, 0.12, 3.0, axis='X', seg=14)
    for s in (L, R_):
        mower.cyl('M_TractorYellow', mc + Vector((s * 1.4, 0, 0)), 0.38, 0.08, axis='X', seg=24, bevel=0.02)
    for k in range(6):
        pts = []
        for i in range(13):
            t = i / 12
            a = 2 * math.pi * k / 6 + t * math.pi * 0.6
            pts.append(mc + Vector((-1.35 + 2.7 * t, 0.33 * math.cos(a), 0.33 * math.sin(a))))
        mower.tube('M_Chrome_metal', pts, 0.035, seg=6)

    for name, pos, R, w in (('WheelBL', (-1.55, 1.2, 1.0), 1.0, 0.7), ('WheelBR', (1.55, 1.2, 1.0), 1.0, 0.7),
                            ('WheelFL', (-1.45, -1.2, 0.65), 0.65, 0.5), ('WheelFR', (1.45, -1.2, 0.65), 0.65, 0.5)):
        wh = c.part(name, pos, body)
        wh.wheel(pos, R, w, hub='M_TractorYellow', cap_mat='M_SteelDark_metal', seg=32, spokes=0)
        # tread lugs
        n = 16 if R > 0.8 else 12
        for i in range(n):
            a = 360.0 * i / n
            p = Vector(pos) + rot_matrix((a, 0, 0)).to_3x3() @ Vector((0, 0, R - 0.07))
            wh.box('M_Rubber', p, (w * 0.8, 0.14, 0.12), bevel=0.04, seg=1, rot=(a, 0, 0))

    wp = c.part('WeakPoint', (0, 1.98, 2.2), body)
    wpc = Vector((0, 2.02, 2.2))
    wp.torus('M_Valve_emit', wpc, 0.4, 0.07, axis='Y', seg=28, cseg=10)
    for i in range(3):
        wp.box('M_Valve_emit', wpc, (0.8, 0.06, 0.08), bevel=0.02, seg=1, rot=(0, 60 * i, 0))
    wp.sphere('M_Valve_emit', wpc, 0.13, seg=14, rings=8)
    wp.cyl('M_Brass_metal', wpc + Vector((0, -0.08, 0)), 0.2, 0.1, axis='Y', seg=16, bevel=0.03)
    return c


def boss_chef_bonbon():
    c = Creature('boss_chef_bonbon', 'boss')
    c.notes = 'Body bounces (pivot at ground). Hat wobbles; cherry WeakPoint sits on the hat. ArmL = whisk, ArmR = rolling pin.'
    c.detail = 0.8
    body = c.part('Body', (0, 0, 0))
    # pleated bonbon paper cup
    n = 28
    for i in range(n):
        a = 2 * math.pi * i / n
        d = Vector((math.cos(a), math.sin(a), 0))
        body.capsule('M_Frosting' if i % 2 else 'M_ClothPink', d * 1.15 + Vector((0, 0, 0.45)), d * 1.5 + Vector((0, 0, 1.35)), 0.15, seg=8)
    body.cyl('M_Frosting', (0, 0, 0.45), 1.18, 0.2, seg=28, bevel=0.06)
    # choux puff
    body.sphere('M_Choux', (0, 0, 2.15), 1.55, scale=(1, 0.92, 0.82), seg=32, rings=16)
    rnd = random.Random(3)
    for i in range(10):
        a = 2 * math.pi * i / 10 + 0.3
        if abs(math.sin(a) + 1) < 0.35:  # keep the face (front, -Y) clear
            continue
        p = Vector((1.25 * math.cos(a), 1.15 * math.sin(a), 2.5 + rnd.uniform(-0.1, 0.15)))
        body.sphere('M_ChouxDark', p, 0.5, scale=(1, 1, 0.75), seg=16, rings=8)
    body.sphere('M_Choux', (0, 0.1, 3.0), 0.85, scale=(1, 1, 0.55), seg=24, rings=10)
    # chocolate glaze + drizzle on top
    body.lathe('M_Chocolate', (0, 0, 0), [(0, 3.42), (0.6, 3.36), (1.0, 3.2), (1.2, 3.0), (1.15, 2.92), (0, 3.0)], seg=28)
    for i in range(10):
        a = 2 * math.pi * i / 10
        d = Vector((math.cos(a), math.sin(a), 0))
        body.capsule('M_Chocolate', d * 1.12 + Vector((0, 0, 2.98)), d * 1.27 + Vector((0, 0, 2.62 - 0.12 * (i % 3))), 0.09, seg=8)
    for i in range(14):
        a = rnd.uniform(0, 2 * math.pi)
        rr = rnd.uniform(0.2, 1.0)
        p = Vector((rr * math.cos(a), rr * math.sin(a), 3.42 - 0.2 * rr * rr - 0.02))
        body.capsule('M_Sprinkle' if i % 2 else 'M_Mint', p, p + Vector((0.08, 0.05, 0.01)), 0.03, seg=6)
    # face: nose, cheeks, mouth
    body.sphere('M_Biscuit', (0, -1.5, 2.15), 0.2, scale=(1, 0.8, 0.9), seg=16, rings=8)
    for s in (L, R_):
        body.sphere('M_Blush', (s * 0.8, -1.25, 1.95), 0.18, scale=(1, 0.4, 0.7), rot=(0, 0, s * -30), seg=12, rings=6)
    body.sphere('M_MouthDark', (0, -1.35, 1.6), 0.32, scale=(1.2, 0.3, 0.55), seg=18, rings=8)
    body.sphere('M_Tongue', (0, -1.42, 1.53), 0.16, scale=(1.3, 0.3, 0.5), seg=12, rings=6)
    # chunky feet
    for s in (L, R_):
        body.sphere('M_Chocolate', (s * 0.6, -0.35, 0.22), 0.32, scale=(1, 1.4, 0.7), seg=16, rings=8)
    eyes = c.part('Eyes', (0, -1.25, 2.55), body)
    for s in (L, R_):
        eyes.eye((s * 0.45, -1.18, 2.55), 0.3, gaze=(s * -0.05, 0.1), pupil=0.55, seg=22)
        eyes.box_between('M_Chocolate', (s * 0.2, -1.42, 3.02), (s * 0.72, -1.3, 3.14), 0.12, 0.14, bevel=0.05)
    mu = c.part('Mustache', (0, -1.5, 1.98), body)
    mu.sphere('M_Mustache', (0, -1.52, 1.98), 0.14, seg=12, rings=8)
    for s in (L, R_):
        pts = []
        for i in range(16):
            t = i / 15
            ang = t * 1.6 * math.pi
            rad = 0.32 * (1 - 0.65 * t)
            cx, cz = s * 0.42, 2.05
            # sweep outward then curl upward into a spiral
            x = cx + s * (-math.cos(ang) * rad)
            z = cz - math.sin(ang) * rad * 0.9 if t < 0.5 else cz - math.sin(ang) * rad
            pts.append((x, -1.47 + 0.1 * t * t, z))
        mu.tube('M_Mustache', [(s * 0.05, -1.53, 1.98)] + pts, 0.12, r_end=0.045, seg=10)
    hat = c.part('Hat', (0, 0.05, 3.35), body)
    hat.cyl('M_ChefHat', (0, 0.05, 3.62), 0.72, 0.6, seg=28, bevel=0.08, r2=0.8)
    for i in range(6):
        a = 2 * math.pi * i / 6
        hat.sphere('M_ChefHat', (0.55 * math.cos(a), 0.05 + 0.55 * math.sin(a), 4.2), 0.5, seg=16, rings=10)
    hat.sphere('M_ChefHat', (0, 0.05, 4.45), 0.6, seg=20, rings=10)
    hat.torus('M_Frosting', (0, 0.05, 3.42), 0.76, 0.06, seg=28, cseg=6)
    wp = c.part('WeakPoint', (0, 0.05, 4.98), hat)
    wp.sphere('M_Cherry_emit', (0, 0.05, 5.22), 0.28, seg=20, rings=12)
    wp.sphere('M_Cream', (0, 0.05, 5.0), 0.25, scale=(1, 1, 0.5), seg=14, rings=8)
    wp.tube('M_Stem', [(0, 0.05, 5.45), (0.05, 0.1, 5.65), (0.18, 0.12, 5.8)], 0.04, seg=6)
    for side, s in (('L', L), ('R', R_)):
        sh = Vector((s * 1.42, -0.2, 2.15))
        hand = Vector((s * 2.15, -0.75, 1.95))
        arm = c.part('Arm' + side, sh, body)
        arm.capsule('M_Cream', sh, hand + Vector((s * -0.1, 0.1, 0)), 0.16, seg=12)
        arm.torus('M_Frosting', hand + Vector((s * -0.12, 0.12, 0)), 0.18, 0.06, axis=(s * 1, -0.7, 0), seg=16, cseg=6)
        arm.sphere('M_White', hand, 0.26, seg=16, rings=10)
        if s < 0:  # whisk pointing up
            arm.cyl('M_Chocolate', hand + Vector((0, 0, 0.35)), 0.08, 0.75, seg=12, bevel=0.03)
            top = hand + Vector((0, 0, 0.72))
            for k in range(5):
                ka = math.pi * k / 5
                pts = []
                for i in range(19):
                    t = 2 * math.pi * i / 18
                    rad = 0.32 * math.sin(t)
                    pts.append(top + Vector((rad * math.cos(ka), rad * math.sin(ka), 0.75 * (1 - math.cos(t)) / 2)))
                arm.tube('M_Chrome_metal', pts, 0.022, seg=5, cap=False)
            arm.sphere('M_Chrome_metal', top, 0.07, seg=10, rings=6)
        else:  # rolling pin
            arm.cyl('M_Wood', hand, 0.2, 1.4, axis='Y', seg=20, bevel=0.06)
            for t in (-1, 1):
                arm.cyl('M_WoodDark', hand + Vector((0, t * 0.9, 0)), 0.07, 0.4, axis='Y', seg=12, bevel=0.03)
                arm.sphere('M_WoodDark', hand + Vector((0, t * 1.12, 0)), 0.09, seg=10, rings=6)
    return c


def boss_gravity_inspector():
    c = Creature('boss_gravity_inspector', 'boss')
    c.notes = 'RingA/RingB spin around Body centre (Z / Y). Stamp is a child of ArmR (slam down). Monocle child of Head.'
    body = c.part('Body', (0, 0, 1.6))
    # legs
    for s in (L, R_):
        body.box('M_BureauDark', (s * 0.55, 0, 0.95), (0.55, 0.6, 1.4), bevel=0.15, seg=2)
        body.box('M_Black', (s * 0.55, -0.15, 0.2), (0.75, 1.0, 0.4), bevel=0.15, seg=2)
    body.box('M_BureauDark', (0, 0, 1.75), (1.6, 1.0, 0.5), bevel=0.15, seg=2)
    body.box('M_Bureau', (0, 0, 3.0), (2.2, 1.4, 2.3), bevel=0.3, seg=3, taper=(1.1, 1.05))
    body.box('M_DeskOrange', (0, 0, 4.18), (2.5, 1.55, 0.18), bevel=0.06, seg=2)
    # shirt, tie, badge
    body.box('M_White', (0, -0.68, 3.65), (0.7, 0.1, 0.85), bevel=0.04, seg=1, taper=(0.4, 1))
    body.box('M_StampInk', (0, -0.75, 3.4), (0.18, 0.06, 0.8), bevel=0.03, seg=1, taper=(2.0, 1))
    body.box('M_StampInk', (0, -0.76, 3.92), (0.22, 0.08, 0.15), bevel=0.04, seg=1)
    body.cyl('M_GoldTrim_metal', (0.62, -0.73, 3.55), 0.17, 0.06, axis='Y', seg=6, bevel=0.02)
    for i in range(3):
        body.cyl('M_GoldTrim_metal', (-0.5, -0.72, 2.4 + i * 0.35), 0.06, 0.05, axis='Y', seg=12, bevel=0.015)
    # filing-cabinet drawers on the belly
    for i in range(2):
        body.box('M_BureauLight', (0.35, -0.7, 2.25 + i * 0.4), (0.7, 0.06, 0.32), bevel=0.04, seg=1)
        body.box('M_Chrome_metal', (0.35, -0.75, 2.27 + i * 0.4), (0.22, 0.04, 0.05), bevel=0.015, seg=1)
    # back reactor housing
    body.cyl('M_SteelDark_metal', (0, 0.72, 3.2), 0.42, 0.22, axis='Y', seg=24, bevel=0.05)
    head = c.part('Head', (0, 0, 4.27), body)
    head.cyl('M_SteelDark_metal', (0, 0, 4.35), 0.3, 0.2, seg=16)
    head.box('M_BureauLight', (0, 0, 5.0), (1.6, 1.25, 1.2), bevel=0.28, seg=3)
    for s in (L, R_):
        head.eye((s * 0.36, -0.55, 5.1), 0.2 if s < 0 else 0.24, gaze=(0, -0.05), pupil=0.5, lid=35,
                 lid_mat='M_BureauLight', seg=20)
        head.box_between('M_HairGrey', (s * 0.16, -0.63, 5.42), (s * 0.6, -0.6, 5.36), 0.12, 0.12, bevel=0.05)
        head.cyl('M_Steel_metal', (s * 0.82, 0, 5.0), 0.2, 0.1, axis='X', seg=16, bevel=0.03)
    head.box('M_HairGrey', (0, -0.65, 4.72), (0.55, 0.12, 0.12), bevel=0.05, seg=2)
    head.tube('M_MouthDark', [(-0.2, -0.63, 4.56), (0, -0.635, 4.53), (0.2, -0.63, 4.56)], 0.03, seg=6)
    # peaked official cap
    head.cyl('M_BureauDark', (0, 0.0, 5.82), 0.62, 0.45, seg=28, bevel=0.08, r2=0.75)
    head.box('M_Black', (0, -0.6, 5.66), (1.0, 0.5, 0.06), bevel=0.03, seg=2)
    head.box('M_GoldTrim_metal', (0, -0.62, 5.88), (0.25, 0.06, 0.2), bevel=0.03, seg=1)
    mono = c.part('Monocle', (0.36, -0.62, 5.1), head)
    mono.torus('M_GoldTrim_metal', (0.36, -0.82, 5.1), 0.3, 0.04, axis='Y', seg=28, cseg=8)
    mono.cyl('M_Monocle_glass', (0.36, -0.82, 5.1), 0.28, 0.02, axis='Y', seg=28)
    chain = [(0.66, -0.8, 5.05)]
    for i in range(1, 9):
        t = i / 8
        chain.append((0.66 + 0.15 * t, -0.8 + 0.2 * t, 5.05 - 0.6 * math.sin(t * math.pi * 0.8)))
    mono.tube('M_GoldTrim_metal', chain, 0.015, seg=5)
    for side, s in (('L', L), ('R', R_)):
        sh = Vector((s * 1.3, 0, 3.85))
        arm = c.part('Arm' + side, sh, body)
        arm.sphere('M_DeskOrange', sh, 0.35, seg=18, rings=10)
        if s < 0:
            el, hd = Vector((-1.65, -0.3, 3.0)), Vector((-1.4, -0.95, 2.75))
        else:
            el, hd = Vector((1.85, -0.35, 4.45)), Vector((1.75, -1.0, 5.05))
        arm.capsule('M_BureauLight', sh, el, 0.2, seg=12)
        arm.sphere('M_SteelDark_metal', el, 0.22, seg=12, rings=8)
        arm.capsule('M_BureauLight', el, hd, 0.18, seg=12)
        arm.sphere('M_White', hd, 0.26, seg=16, rings=8)
        if s < 0:  # ledger book
            arm.box('M_ClothRed', hd + Vector((0.05, -0.2, 0.15)), (0.8, 0.12, 1.0), bevel=0.04, seg=1, rot=(0, 0, 15))
            arm.box('M_Paper', hd + Vector((0.05, -0.2, 0.15)), (0.74, 0.14, 0.94), bevel=0.0, seg=1, rot=(0, 0, 15))
    st = c.part('Stamp', Vector((1.75, -1.0, 5.05)), c.parts[-1])
    sc = Vector((1.75, -1.0, 5.05))
    st.cyl('M_WoodDark', sc + Vector((0, 0, 0.2)), 0.1, 0.5, seg=12, bevel=0.03)
    st.sphere('M_WoodDark', sc + Vector((0, 0, 0.55)), 0.2, seg=14, rings=8)
    st.cyl('M_Brass_metal', sc + Vector((0, 0, -0.15)), 0.18, 0.2, seg=16)
    st.box('M_WoodDark', sc + Vector((0, 0, -0.38)), (0.8, 0.6, 0.3), bevel=0.06, seg=2)
    st.box('M_StampInk', sc + Vector((0, 0, -0.58)), (0.74, 0.54, 0.12), bevel=0.04, seg=1)
    cc = Vector((0, 0, 3.0))
    ra = c.part('RingA', cc, body)
    ra.torus('M_Gravity_emit', cc + Vector((0, 0, -0.9)), 2.0, 0.07, seg=48, cseg=8)
    for i in range(8):
        a = 2 * math.pi * i / 8
        ra.box('M_SteelDark_metal', cc + Vector((2.0 * math.cos(a), 2.0 * math.sin(a), -0.9)), (0.3, 0.3, 0.22),
               bevel=0.06, seg=1, rot=(0, 0, math.degrees(a)))
    rb = c.part('RingB', cc, body)
    rb.torus('M_Gravity_emit', cc + Vector((0, 1.1, 0.5)), 2.4, 0.06, axis='Y', seg=48, cseg=8)
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.26
        rb.sphere('M_SteelDark_metal', cc + Vector((2.4 * math.cos(a), 1.1, 0.5 + 2.4 * math.sin(a))), 0.16, seg=12, rings=6)
    wp = c.part('WeakPoint', (0, 0.85, 3.2), body)
    wp.sphere('M_Gravity_emit', (0, 0.85, 3.2), 0.3, seg=20, rings=10)
    wp.torus('M_GoldTrim_metal', (0, 0.84, 3.2), 0.32, 0.04, axis='Y', seg=24, cseg=6)
    return c


def boss_captain_carousel():
    c = Creature('boss_captain_carousel', 'boss')
    c.notes = 'Base rotates around Z (pivot at centre/ground). Torso turns on the centre drum. Cane child of ArmR. WeakPoint = glowing wind-up key on his back.'
    c.detail = 0.9
    base = c.part('Base', (0, 0, 0))
    base.cyl('M_CarouselRed', (0, 0, 0.25), 3.0, 0.5, seg=48, bevel=0.1)
    base.cyl('M_CarouselCream', (0, 0, 0.52), 2.85, 0.08, seg=48)
    base.torus('M_CarouselGold', (0, 0, 0.5), 3.0, 0.07, seg=48, cseg=6)
    n = 24
    for i in range(n):
        a = 2 * math.pi * i / n
        base.sphere('M_Bulb_emit', (3.02 * math.cos(a), 3.02 * math.sin(a), 0.25), 0.07, seg=8, rings=5)
    # central drum
    base.cyl('M_CarouselTeal', (0, 0, 1.4), 0.75, 1.8, seg=28, bevel=0.06)
    base.torus('M_CarouselGold', (0, 0, 0.62), 0.8, 0.08, seg=28, cseg=6)
    base.torus('M_CarouselGold', (0, 0, 2.28), 0.8, 0.09, seg=28, cseg=6)
    for i in range(8):
        a = 2 * math.pi * i / 8
        base.cyl('M_Lamp_emit', (0.76 * math.cos(a), 0.76 * math.sin(a), 1.4), 0.1, 0.06,
                 axis=(math.cos(a), math.sin(a), 0), seg=10)
    # poles with horses / finials
    for i in range(6):
        a = 2 * math.pi * (i + 0.5) / 6
        d = Vector((math.cos(a), math.sin(a), 0))
        p = d * 2.25
        base.cyl('M_CarouselGold', p + Vector((0, 0, 1.9)), 0.06, 2.8, seg=10)
        base.torus('M_CarouselGold', p + Vector((0, 0, 0.6)), 0.12, 0.04, seg=10, cseg=5)
        base.sphere('M_CarouselGold', p + Vector((0, 0, 3.35)), 0.13, seg=10, rings=6)
        base.lathe('M_CarouselRed', p + Vector((0, 0, 3.45)), [(0, 0.4), (0.1, 0.2), (0.16, 0.0), (0, 0.0)], seg=10)
        if i % 2 == 0:
            # cute carousel horse facing along the travel direction (tangent)
            t = Vector((-math.sin(a), math.cos(a), 0))
            hb = p + Vector((0, 0, 1.5))
            base.capsule('M_Horse', hb - t * 0.35, hb + t * 0.35, 0.25, seg=12)
            hd = hb + t * 0.55 + Vector((0, 0, 0.35))
            base.capsule('M_Horse', hb + t * 0.3 + Vector((0, 0, 0.1)), hd, 0.14, seg=10)
            base.sphere('M_Horse', hd + t * 0.08, 0.2, scale=(1, 1, 0.9), seg=12, rings=8)
            base.sphere('M_Horse', hd + t * 0.26 + Vector((0, 0, -0.05)), 0.12, seg=10, rings=6)
            n_ = d.cross(Vector((0, 0, 1)))
            for s in (-1, 1):
                base.sphere('M_EyePupil', hd + t * 0.15 + n_ * s * 0.15 + Vector((0, 0, 0.06)), 0.04, seg=8, rings=5)
                base.lathe('M_Horse', hd + n_ * s * 0.08 + Vector((0, 0, 0.18)), [(0, 0.15), (0.05, 0.0), (0, 0.0)], seg=8)
            for k in range(4):
                base.sphere('M_HorseMane', hd - t * (0.15 + k * 0.12) + Vector((0, 0, 0.15 - k * 0.07)), 0.09, seg=8, rings=5)
            base.capsule('M_HorseMane', hb - t * 0.4, hb - t * 0.65 + Vector((0, 0, -0.3)), 0.07, seg=8)
            for fwd in (-1, 1):
                for s in (-1, 1):
                    k0 = hb + t * fwd * 0.25 + n_ * s * 0.12
                    base.capsule('M_Horse', k0, k0 + t * fwd * 0.15 + Vector((0, 0, -0.4)), 0.06, seg=8)
            base.box('M_CarouselRed', hb + Vector((0, 0, 0.22)), (0.38, 0.38, 0.08), bevel=0.03, seg=1,
                     rot=(0, 0, math.degrees(a)))
    torso = c.part('Torso', (0, 0, 2.35), base)
    prof = [(0, 2.3), (0.55, 2.3), (0.72, 2.6), (0.8, 3.2), (0.85, 3.7), (0.7, 4.0), (0.35, 4.15), (0, 4.18)]
    torso.lathe('M_RingmasterRed', (0, 0, 0), prof, seg=24, scale=(1, 0.8, 1))
    torso.box('M_White', (0, -0.55, 3.45), (0.5, 0.12, 1.0), bevel=0.05, seg=1, taper=(0.6, 1))
    for i in range(3):
        torso.sphere('M_CarouselGold', (0, -0.62, 3.15 + i * 0.25), 0.06, seg=10, rings=6)
    for s in (L, R_):
        torso.sphere('M_CarouselGold', (s * 0.3, -0.58, 3.0 + 0.0), 0.07, seg=10, rings=6)
        torso.sphere('M_CarouselGold', (s * 0.75, 0, 3.95), 0.28, scale=(1, 1, 0.45), seg=14, rings=8)
        for k in range(5):
            torso.cyl('M_CarouselGold', (s * (0.6 + k * 0.08), 0, 3.78), 0.025, 0.25, seg=6)
        # coat tails
        torso.box('M_RingmasterRed', (s * 0.3, 0.55, 2.35), (0.4, 0.12, 0.9), bevel=0.05, seg=1, rot=(-12, 0, s * 8))
    # bow tie
    for s in (L, R_):
        torso.sphere('M_Black', (s * 0.13, -0.6, 3.98), 0.12, scale=(1, 0.5, 0.7), seg=10, rings=6)
    torso.sphere('M_CarouselGold', (0, -0.65, 3.98), 0.05, seg=8, rings=5)
    head = c.part('Head', (0, 0, 4.15), torso)
    hc = Vector((0, 0, 4.7))
    head.sphere('M_CarouselCream', hc, 0.55, seg=24, rings=12)
    head.sphere('M_Blush', hc + Vector((0, -0.55, -0.05)), 0.1, seg=12, rings=6)
    for s in (L, R_):
        head.eye(hc + Vector((s * 0.2, -0.43, 0.15)), 0.13, gaze=(s * -0.1, 0.05), pupil=0.55, seg=16)
        head.capsule('M_Black', hc + Vector((s * 0.1, -0.52, 0.35)), hc + Vector((s * 0.33, -0.44, 0.38)), 0.03, seg=6)
        head.sphere('M_Blush', hc + Vector((s * 0.33, -0.42, -0.1)), 0.09, scale=(1, 0.4, 0.7), seg=10, rings=6)
        pts = []
        for i in range(13):
            t = i / 12
            ang = t * 1.5 * math.pi
            rad = 0.2 * (1 - 0.6 * t)
            pts.append((s * (0.2 - 0.0 + math.cos(ang - math.pi) * -rad), -0.6 + 0.05 * t, hc.z - 0.13 + math.sin(ang) * rad))
        head.tube('M_Black', [(0, -0.6, hc.z - 0.13)] + pts, 0.06, r_end=0.025, seg=8)
    head.mouth_smile(hc + Vector((0, -0.48, -0.35)), 0.25, depth=0.05, r=0.025)
    hat = c.part('Hat', (0, 0, 5.15), head)
    hat.cyl('M_Black', (0, 0, 5.2), 0.75, 0.08, seg=28, bevel=0.03)
    hat.cyl('M_Black', (0, 0, 5.75), 0.45, 1.05, seg=28, bevel=0.05, r2=0.5)
    hat.cyl('M_RingmasterRed', (0, 0, 5.35), 0.465, 0.2, seg=28)
    hat.sphere('M_CarouselGold', (0, -0.47, 5.35), 0.1, scale=(1, 0.5, 1), seg=10, rings=6)
    for side, s in (('L', L), ('R', R_)):
        sh = Vector((s * 0.82, 0, 3.85))
        if s < 0:
            el, hd = Vector((-1.3, -0.15, 4.4)), Vector((-1.55, -0.45, 5.15))
        else:
            el, hd = Vector((1.25, -0.2, 3.35)), Vector((1.45, -0.7, 3.2))
        arm = c.part('Arm' + side, sh, torso)
        arm.capsule('M_RingmasterRed', sh, el, 0.17, seg=12)
        arm.capsule('M_RingmasterRed', el, hd, 0.15, seg=12)
        arm.torus('M_CarouselGold', hd + (el - hd).normalized() * 0.12, 0.15, 0.04, axis=(el - hd), seg=14, cseg=5)
        arm.sphere('M_White', hd, 0.2, seg=14, rings=8)
        for k in range(3):
            arm.capsule('M_White', hd, hd + Vector((s * 0.15, -0.12 - k * 0.04, 0.15 - k * 0.1)), 0.06, seg=6)
    cane = c.part('Cane', Vector((1.45, -0.7, 3.2)), c.parts[-1])
    cc = Vector((1.45, -0.7, 3.2))
    cane.tube('M_Black', [cc + Vector((0, 0, 0.3)), cc + Vector((0.05, -0.15, -1.5))], 0.05, seg=10)
    cane.arc_tube('M_CarouselGold', cc + Vector((0, 0.15, 0.3)), 0.15, 180, 0, 0.055, plane='YZ', steps=10, seg=8)
    cane.sphere('M_CarouselGold', cc + Vector((0.05, -0.15, -1.52)), 0.07, seg=8, rings=5)
    wp = c.part('WeakPoint', (0, 0.62, 3.3), torso)
    wp.cyl('M_CarouselGold', (0, 0.75, 3.3), 0.06, 0.3, axis='Y', seg=10)
    for s in (L, R_):
        wp.torus('M_WeakPink_emit', (s * 0.2, 0.92, 3.3), 0.18, 0.06, axis='Y', seg=16, cseg=8)
    wp.sphere('M_WeakPink_emit', (0, 0.92, 3.3), 0.1, seg=12, rings=6)
    return c


def boss_factory_supervisor():
    c = Creature('boss_factory_supervisor', 'boss')
    c.notes = 'Crane arms swing at shoulder pivots; Claw* open at wrists. Monitor cluster tilts on its neck. Treads are part of Body.'
    body = c.part('Body', (0, 0, 0.9))
    # tank treads
    for s in (L, R_):
        body.box('M_Rubber', (s * 1.45, 0, 0.42), (0.7, 3.0, 0.84), bevel=0.35, seg=3)
        for k in range(4):
            body.cyl('M_Steel_metal', (s * 1.82, -1.05 + k * 0.7, 0.42), 0.24, 0.06, axis='X', seg=16)
    # desk
    body.box('M_DeskPurple', (0, 0, 1.5), (3.8, 2.2, 1.3), bevel=0.2, seg=3)
    body.box('M_DeskOrange', (0, -0.1, 2.2), (4.1, 2.5, 0.18), bevel=0.07, seg=2)
    for i in range(3):
        for s in (L, R_):
            body.box('M_BureauLight', (s * 1.2, -1.12, 1.15 + i * 0.35), (0.9, 0.06, 0.28), bevel=0.04, seg=1)
            body.box('M_Chrome_metal', (s * 1.2, -1.16, 1.15 + i * 0.35), (0.3, 0.04, 0.06), bevel=0.015, seg=1)
    # warning stripes kick plate
    for i in range(8):
        body.box('M_Warning' if i % 2 else 'M_Black', (-1.4 + i * 0.4, -1.12, 0.95), (0.4, 0.05, 0.14), bevel=0.0, seg=1)
    # desk props: paper stacks, inbox tray, mug, desk lamp
    for k, x in enumerate((-1.5, -1.15)):
        body.box('M_Paper', (x, -0.8, 2.29 + 0.0), (0.4, 0.5, 0.06 + k * 0.1), bevel=0.01, seg=1)
    body.box('M_Paper', (-1.15, -0.8, 2.45), (0.4, 0.5, 0.2), bevel=0.01, seg=1)
    body.cyl('M_ClothRed', (1.5, -0.85, 2.42), 0.14, 0.26, seg=14, bevel=0.03)
    body.torus('M_ClothRed', (1.66, -0.85, 2.42), 0.08, 0.025, axis='Y', seg=10, cseg=5)
    body.box('M_DeskOrange', (1.0, -0.8, 2.34), (0.6, 0.45, 0.1), bevel=0.03, seg=1)
    # tower / torso
    body.box('M_DeskPurple', (0, 0.45, 3.3), (2.6, 1.1, 2.1), bevel=0.25, seg=3, taper=(0.9, 0.9))
    body.box('M_BureauDark', (0, 0.45, 4.38), (2.2, 0.9, 0.12), bevel=0.04, seg=1)
    for i in range(5):
        body.sphere('M_LampGreen_emit' if i % 2 else 'M_LampRed_emit', (-0.6 + i * 0.3, -0.12, 2.75), 0.07, seg=8, rings=5)
    for s in (L, R_):
        body.cyl('M_SteelDark_metal', (s * 1.25, 0.4, 3.9), 0.32, 0.3, axis='X', seg=18, bevel=0.05)
    body.cyl('M_SteelDark_metal', (0, 0.3, 4.6), 0.18, 0.5, seg=14)
    # back battery housing
    body.box('M_BureauDark', (0, 1.05, 3.3), (1.0, 0.25, 1.2), bevel=0.08, seg=2)
    mon = c.part('Monitor', (0, 0.3, 4.75), body)
    mon.sphere('M_SteelDark_metal', (0, 0.3, 4.8), 0.22, seg=14, rings=8)
    # centre big screen with face
    mon.box('M_DeskOrange', (0, 0.0, 5.45), (1.7, 0.45, 1.25), bevel=0.15, seg=2)
    mon.box('M_Screen_emit', (0, -0.22, 5.45), (1.45, 0.05, 1.0), bevel=0.04, seg=1)
    for s in (L, R_):
        mon.box('M_ScreenFace', (s * 0.33, -0.26, 5.6), (0.24, 0.03, 0.3), bevel=0.06, seg=2)
        mon.box('M_ScreenFace', (s * 0.33, -0.27, 5.82), (0.3, 0.03, 0.06), bevel=0.02, seg=1, rot=(0, s * 12, 0))
    mon.tube('M_ScreenFace', [(-0.3, -0.26, 5.2), (-0.1, -0.26, 5.12), (0.1, -0.26, 5.12), (0.3, -0.26, 5.2)], 0.035, seg=6)
    mon.cyl('M_LampRed_emit', (0, 0.0, 6.12), 0.08, 0.1, seg=10)
    # side screens: charts
    for s in (L, R_):
        ctr = Vector((s * 1.25, 0.15, 5.2))
        rz = s * 25
        m = rot_matrix((0, 0, rz)).to_3x3()
        mon.box_between('M_SteelDark_metal', (s * 0.8, 0.15, 5.3), ctr, 0.12, 0.12, bevel=0.03)
        mon.box('M_DeskOrange', ctr, (0.85, 0.3, 0.7), bevel=0.1, seg=2, rot=(0, 0, rz))
        mon.box('M_Screen_emit', ctr + m @ Vector((0, -0.15, 0)), (0.7, 0.04, 0.55), bevel=0.03, seg=1, rot=(0, 0, rz))
        for k in range(4):
            h = 0.12 + 0.08 * ((k * 3 + (s > 0)) % 4)
            mon.box('M_ScreenFace', ctr + m @ Vector((-0.24 + k * 0.16, -0.18, -0.2 + h / 2)), (0.09, 0.02, h),
                    bevel=0.0, seg=1, rot=(0, 0, rz))
    for side, s in (('L', L), ('R', R_)):
        sh = Vector((s * 1.45, 0.4, 3.9))
        el = Vector((s * 2.55, 0.0, 5.0))
        wr = Vector((s * 2.8, -1.5, 3.2))
        arm = c.part('Arm' + side, sh, body)
        arm.cyl('M_DeskOrange', sh, 0.34, 0.3, axis='X', seg=18, bevel=0.06)
        arm.box_between('M_Warning', sh, el, 0.34, 0.4, bevel=0.08)
        arm.box_between('M_Black', sh + Vector((0, -0.21, 0)), el + Vector((0, -0.21, 0)), 0.2, 0.03, bevel=0.01, seg=1)
        arm.sphere('M_SteelDark_metal', el, 0.3, seg=16, rings=8)
        arm.box_between('M_Warning', el, wr, 0.3, 0.34, bevel=0.07)
        arm.tube('M_Chrome_metal', [sh + Vector((0, 0.3, -0.1)), el + Vector((0, 0.3, -0.1))], 0.07, seg=8)
        arm.cyl('M_SteelDark_metal', wr, 0.26, 0.3, seg=16, bevel=0.05)
        cl = c.part('Claw' + side, wr, arm)
        cl.cyl('M_DeskOrange', wr + Vector((0, 0, -0.25)), 0.35, 0.3, seg=18, bevel=0.07)
        for k in range(3):
            a = 2 * math.pi * k / 3 + math.pi / 2
            d = Vector((math.cos(a), math.sin(a), 0))
            p0 = wr + Vector((0, 0, -0.35)) + d * 0.25
            pts = [p0, p0 + d * 0.3 + Vector((0, 0, -0.3)), p0 + d * 0.28 + Vector((0, 0, -0.7)),
                   p0 + d * 0.05 + Vector((0, 0, -0.9))]
            cl.tube('M_Steel_metal', pts, 0.09, r_end=0.04, seg=10)
            cl.sphere('M_SteelDark_metal', p0, 0.11, seg=10, rings=6)
    wp = c.part('WeakPoint', (0, 1.18, 3.3), body)
    wp.cyl('M_Energy_emit', (0, 1.2, 3.3), 0.28, 0.9, seg=18, bevel=0.06)
    for z in (2.95, 3.3, 3.65):
        wp.torus('M_SteelDark_metal', (0, 1.2, z), 0.29, 0.04, seg=18, cseg=5)
    wp.cyl('M_Chrome_metal', (0, 1.2, 3.8), 0.12, 0.12, seg=12, bevel=0.03)
    return c


def boss_director_zero():
    c = Creature('boss_director_zero', 'boss')
    c.detail = 1.4
    c.notes = ('Floats: lowest point ~0.7 m above Root. Hands float free (no arms) and conduct; Baton child of HandR. '
               'Halo of metronome segments spins around Y behind the head. Visor line glows cyan.')
    body = c.part('Body', (0, 0, 2.2))
    prof = [(0, 0.75), (0.12, 0.85), (0.3, 1.2), (0.42, 1.7), (0.5, 2.2), (0.62, 2.7), (0.72, 3.05),
            (0.62, 3.25), (0.3, 3.38), (0.16, 3.45), (0, 3.47)]
    body.lathe('M_Pearl', (0, 0, 0), prof, seg=32, scale=(1, 0.78, 1))
    body.torus('M_PearlGrey', (0, 0, 3.32), 0.32, 0.06, seg=28, cseg=8)
    body.torus('M_PearlGrey', (0, 0, 2.2), 0.5, 0.04, seg=28, cseg=6, scale=(1, 0.78, 1))
    # lapels / tailcoat panels
    for s in (L, R_):
        body.box_between('M_PearlGrey', (s * 0.12, -0.5, 3.15), (s * 0.3, -0.42, 2.3), 0.16, 0.06, bevel=0.025)
        body.sphere('M_PearlGrey', (s * 0.75, 0, 3.0), 0.28, scale=(1, 0.9, 0.7), seg=20, rings=10)
        body.sphere('M_Visor_emit', (s * 0.75, -0.22, 3.0), 0.04, seg=8, rings=5)
        pts = [(s * 0.2, 0.38, 2.5), (s * 0.24, 0.46, 2.0), (s * 0.22, 0.48, 1.55), (s * 0.15, 0.42, 1.3)]
        body.tube('M_PearlGrey', pts, 0.12, r_end=0.05, seg=10)
    body.cyl('M_PearlDark', (0, -0.48, 2.7), 0.18, 0.08, axis=(0, -1, 0.15), seg=20, bevel=0.03)
    head = c.part('Head', (0, 0, 3.47), body)
    hc = Vector((0, 0, 3.95))
    head.cyl('M_PearlGrey', (0, 0, 3.52), 0.13, 0.15, seg=16)
    head.sphere('M_Pearl', hc, 0.42, scale=(0.82, 0.86, 1.18), seg=32, rings=16)
    head.torus('M_PearlDark', hc + Vector((0, 0, 0.0)), 0.345, 0.05, seg=32, cseg=6, arc=146, arc_start=-163,
               scale=(1, 1.04, 1))
    vis = c.part('Visor', hc + Vector((0, -0.36, 0)), head)
    vis.torus('M_Visor_emit', hc, 0.372, 0.036, seg=28, cseg=6, arc=130, arc_start=-155, scale=(1, 1.04, 1))
    for side, s in (('L', L), ('R', R_)):
        hp = Vector((s * 1.35, -0.45, 2.6))
        hand = c.part('Hand' + side, hp, body)
        hand.torus('M_PearlGrey', hp + Vector((0, 0.05, -0.32)), 0.15, 0.04, seg=16, cseg=6)
        hand.box('M_Pearl', hp + Vector((0, 0, -0.08)), (0.3, 0.14, 0.32), bevel=0.06, seg=2)
        for k in range(4):
            x = s * (-0.1 + k * 0.067) * -1
            hand.capsule('M_Pearl', hp + Vector((x, -0.02, 0.1)), hp + Vector((x, -0.08 - 0.02 * k, 0.32 - 0.03 * abs(k - 1.5))), 0.035, seg=8)
        hand.capsule('M_Pearl', hp + Vector((s * -0.14, -0.04, -0.05)), hp + Vector((s * -0.25, -0.14, 0.1)), 0.04, seg=8)
    bp = Vector((1.35, -0.5, 2.6))
    bat = c.part('Baton', bp, c.parts[-1])
    bat.sphere('M_PearlGrey', bp, 0.07, seg=12, rings=6)
    tip = bp + Vector((-0.35, -0.9, 1.0))
    bat.tube('M_Pearl', [bp, tip], 0.03, r_end=0.012, seg=8)
    bat.sphere('M_Visor_emit', tip, 0.025, seg=8, rings=5)
    hcen = Vector((0, 0.45, 4.15))
    halo = c.part('Halo', hcen, head)
    halo.torus('M_PearlGrey', hcen, 1.0, 0.03, axis='Y', seg=48, cseg=6)
    n = 12
    for i in range(n):
        a = 360.0 * i / n
        m = rot_matrix((0, a, 0))
        p = hcen + m.to_3x3() @ Vector((0, 0, 1.0))
        halo.box('M_Pearl', p, (0.16, 0.08, 0.26), bevel=0.02, seg=1, rot=(0, a, 0), taper=(0.45, 0.7))
        tick = 'M_Visor_emit' if i % 3 == 0 else 'M_PearlDark'
        halo.box(tick, p + m.to_3x3() @ Vector((0, -0.045, 0.02)), (0.018, 0.02, 0.2), bevel=0.0, seg=1,
                 rot=(0, a + (12 if i % 2 else -12), 0))
    wp = c.part('WeakPoint', (0, -0.54, 2.72), body)
    wp.sphere('M_Violet_emit', (0, -0.55, 2.72), 0.13, scale=(0.9, 0.6, 1.2), seg=8, rings=4)
    return c


ALL = [boss_gardening_machine, boss_chef_bonbon, boss_gravity_inspector, boss_captain_carousel,
       boss_factory_supervisor, boss_director_zero]
