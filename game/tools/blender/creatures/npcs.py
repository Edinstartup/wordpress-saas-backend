"""NPCs (1.0-1.8 m, 1500-5000 tris). Part-based cartoon humanoids, front faces -Y."""
import math
from mathutils import Vector
from .core import Creature, rot_matrix

L, R_ = -1, 1


def humanoid(c, *, hip=0.75, shoulder=1.22, neck=None, head_r=0.22, torso_r=0.2, belly=1.0,
             depth=0.8, shirt='M_ClothTeal', pants='M_Denim', sleeve=None, skin='M_SkinLight',
             shoe='M_Shoe', hip_w=0.09, leg_r=0.065, arm_r=0.05, shoulder_w=None, head_fwd=0.0,
             eye_r=None, nose=True, brows='M_HairBrown', smile=True, ears=True, torso_bottom=None,
             leg_mat=None, hand_mat=None, arm_out=0.1):
    """Builds Body/Head/ArmL/ArmR/LegL/LegR and returns dict of parts + key points."""
    sleeve = sleeve or shirt
    neck = neck if neck is not None else shoulder + 0.04
    shoulder_w = shoulder_w if shoulder_w is not None else torso_r * 0.95 + arm_r
    tb = torso_bottom if torso_bottom is not None else hip - 0.06
    body = c.part('Body', (0, 0, hip))
    # torso lathe (belly makes it rounder)
    h = shoulder - tb
    prof = [(0, tb), (torso_r * 0.85, tb), (torso_r * 1.0 * belly, tb + h * 0.25),
            (torso_r * 1.05 * belly, tb + h * 0.5), (torso_r * 0.98, tb + h * 0.8),
            (torso_r * 0.75, shoulder + 0.02), (torso_r * 0.3, shoulder + 0.06), (0, shoulder + 0.065)]
    body.lathe(shirt, (0, 0, 0), prof, seg=20, scale=(1, depth, 1))
    body.lathe(pants, (0, 0, 0), [(0, tb - 0.04), (torso_r * 0.8, tb - 0.04), (torso_r * 0.9, tb + 0.02),
                                  (torso_r * 0.92 * min(belly, 1.1), tb + h * 0.18), (0, tb + h * 0.18)], seg=20,
               scale=(1, depth, 1))
    body.cyl(skin, (0, head_fwd * 0.5, neck + 0.02), head_r * 0.32, 0.1, seg=12)
    head = c.part('Head', (0, head_fwd * 0.5, neck), body)
    hc = Vector((0, head_fwd, neck + head_r * 0.92))
    head.sphere(skin, hc, head_r, scale=(1, 0.95, 1), seg=24, rings=12)
    er = eye_r or head_r * 0.24
    front = -head_r * 0.95
    for s in (L, R_):
        head.eye(hc + Vector((s * head_r * 0.36, front * 0.78, head_r * 0.12)), er, gaze=(0, 0.05),
                 pupil=0.6, seg=14)
        if brows:
            head.capsule(brows, hc + Vector((s * head_r * 0.2, front * 0.86, head_r * 0.42)),
                         hc + Vector((s * head_r * 0.52, front * 0.78, head_r * 0.45)), head_r * 0.045, seg=6)
        head.sphere('M_Blush', hc + Vector((s * head_r * 0.55, front * 0.72, -head_r * 0.2)), head_r * 0.14,
                    scale=(1, 0.4, 0.7), seg=10, rings=6)
        if ears:
            head.sphere(skin, hc + Vector((s * head_r * 0.98, 0, 0)), head_r * 0.2, scale=(0.5, 0.8, 1), seg=10, rings=6)
    if nose:
        head.sphere(skin, hc + Vector((0, front * 1.02, -head_r * 0.08)), head_r * 0.17, seg=12, rings=8)
    if smile:
        head.mouth_smile(hc + Vector((0, front * 0.93, -head_r * 0.48)), head_r * 0.6, depth=head_r * 0.12,
                         r=head_r * 0.045)
    arms = {}
    for side, s in (('L', L), ('R', R_)):
        sh = Vector((s * shoulder_w, 0, shoulder - arm_r * 0.6))
        el = sh + Vector((s * arm_out, 0.0, -(shoulder - hip) * 0.55))
        hd = el + Vector((s * arm_out * 0.4, -0.04, -(shoulder - hip) * 0.5))
        a = c.part('Arm' + side, sh, body)
        a.sphere(sleeve, sh, arm_r * 1.2, seg=12, rings=8)
        a.capsule(sleeve, sh, el, arm_r * 1.1, r2=arm_r, seg=12)
        a.capsule(sleeve, el, hd + (el - hd).normalized() * arm_r * 1.2, arm_r, seg=12)
        a.sphere(hand_mat or skin, hd, arm_r * 1.45, seg=12, rings=8)
        a.capsule(hand_mat or skin, hd, hd + Vector((-s * arm_r * 0.9, -arm_r * 0.9, arm_r * 0.7)), arm_r * 0.55, seg=8)
        arms[side] = (sh, el, hd, a)
    legs = {}
    for side, s in (('L', L), ('R', R_)):
        hp = Vector((s * hip_w, 0, hip))
        an = Vector((s * hip_w * 1.05, 0.0, 0.1))
        g = c.part('Leg' + side, hp, body)
        g.capsule(leg_mat or pants, hp, an, leg_r, r2=leg_r * 0.85, seg=12)
        g.sphere(shoe, an + Vector((0, -0.05, -0.04)), leg_r * 1.5, scale=(1.0, 1.6, 0.75), seg=14, rings=8)
        g.box(shoe, an + Vector((0, -0.04, -0.08)), (leg_r * 2.6, leg_r * 4.4, 0.04), bevel=0.018, seg=2)
        legs[side] = (hp, an, g)
    return {'body': body, 'head': head, 'hc': hc, 'arms': arms, 'legs': legs, 'head_r': head_r}


def npc_professor_skripac():
    c = Creature('npc_professor_skripac', 'npc')
    c.notes = 'Eccentric inventor. Hair is a child of Head (bounce it). Lab coat skirt is part of Body.'
    c.detail = 0.6
    H = humanoid(c, hip=0.72, shoulder=1.16, head_r=0.24, torso_r=0.19, shirt='M_LabCoat', pants='M_ClothBrown',
                 brows=None, smile=False, hip_w=0.085, leg_r=0.055)
    body, head, hc, hr = H['body'], H['head'], H['hc'], H['head_r']
    # lab coat skirt + lapels + stains + shirt/tie
    body.lathe('M_LabCoat', (0, 0, 0), [(0.2, 0.76), (0.23, 0.62), (0.26, 0.46), (0.245, 0.44), (0.2, 0.6), (0.18, 0.76)],
               seg=20, scale=(1, 0.8, 1))
    body.box('M_ClothBlue', (0, -0.15, 1.08), (0.14, 0.05, 0.2), bevel=0.02, seg=1, taper=(0.4, 1))
    body.box('M_ClothRed', (0, -0.165, 1.0), (0.05, 0.03, 0.2), bevel=0.01, seg=1, taper=(1.8, 1))
    for (x, z, m) in ((0.12, 0.9, 'M_Stain'), (-0.1, 0.55, 'M_StainB'), (0.17, 0.58, 'M_Stain'), (-0.14, 1.0, 'M_StainB')):
        body.sphere(m, (x, -0.16 if z > 0.75 else -0.2, z), 0.035, scale=(1.3, 0.35, 1), seg=10, rings=6)
    body.sphere('M_ClothBlue', (-0.13, -0.15, 0.93), 0.012, seg=6, rings=4)
    body.cyl('M_RobotBlue', (-0.12, -0.15, 0.96), 0.01, 0.08, seg=6)
    body.cyl('M_RobotRed', (-0.1, -0.15, 0.96), 0.01, 0.08, seg=6)
    # tool belt with pouches and wrench
    body.torus('M_Leather', (0, 0, 0.76), 0.205, 0.025, seg=20, cseg=6, scale=(1, 0.82, 1))
    body.box('M_Brass_metal', (0, -0.17, 0.76), (0.06, 0.03, 0.05), bevel=0.01, seg=1)
    for s in (L, R_):
        body.box('M_Leather', (s * 0.16, -0.12, 0.71), (0.08, 0.06, 0.1), bevel=0.02, seg=1, rot=(0, 0, s * 30))
    body.box_between('M_Steel_metal', (0.2, -0.04, 0.74), (0.24, -0.02, 0.58), 0.025, 0.012, bevel=0.005, seg=1)
    body.torus('M_Steel_metal', (0.245, -0.02, 0.56), 0.025, 0.01, axis='Y', seg=10, cseg=4)
    # huge round glasses + bushy mustache + bushy brows
    for s in (L, R_):
        e = hc + Vector((s * hr * 0.36, -hr * 0.82, hr * 0.12))
        head.torus('M_Black', e + Vector((0, -0.03, 0)), hr * 0.36, 0.012, axis='Y', seg=20, cseg=5)
        head.cyl('M_Monocle_glass', e + Vector((0, -0.03, 0)), hr * 0.35, 0.004, axis='Y', seg=20)
        head.tube('M_Black', [e + Vector((s * hr * 0.36, -0.03, 0)), e + Vector((s * hr * 0.62, 0.05, 0.02)),
                              e + Vector((s * hr * 0.66, 0.2, 0.02))], 0.008, seg=4)
        for k in range(3):
            head.sphere('M_HairWhite', hc + Vector((s * (0.08 + k * 0.05), -hr * 0.88, hr * 0.5 + k * 0.01)), 0.03, seg=8, rings=5)
        for k in range(4):
            head.sphere('M_HairWhite', hc + Vector((s * (0.025 + k * 0.035), -hr * 0.98, -hr * 0.3 - k * k * 0.006)),
                        0.035 - k * 0.004, seg=10, rings=6)
    head.box('M_Black', hc + Vector((0, -hr * 0.88, hr * 0.12)), (0.04, 0.01, 0.012), bevel=0.0, seg=1)
    head.tube('M_MouthDark', [hc + Vector((-0.04, -hr * 0.9, -hr * 0.5)), hc + Vector((0.0, -hr * 0.92, -hr * 0.53)),
                              hc + Vector((0.05, -hr * 0.9, -hr * 0.48))], 0.009, seg=5)
    hair = c.part('Hair', hc + Vector((0, 0.05, hr * 0.4)), head)
    import random
    rnd = random.Random(11)
    for i in range(19):
        # wild tufts around the sides/back, bald-ish crown front
        a = rnd.uniform(-0.2, math.pi + 0.2) if i < 14 else rnd.uniform(0, 2 * math.pi)
        el = rnd.uniform(-0.25, 0.7)
        d = Vector((math.cos(a) * math.cos(el), abs(math.sin(a)) * math.cos(el) * 0.9 + 0.15, math.sin(el))).normalized()
        if i >= 14:
            d = Vector((rnd.uniform(-0.5, 0.5), rnd.uniform(0.0, 0.6), 1)).normalized()
        p0 = hc + d * hr * 0.85
        p1 = hc + d * hr * (1.32 + rnd.uniform(0, 0.25)) + Vector((0, 0, 0.02))
        hair.tube('M_HairWhite', [p0, (p0 + p1) / 2 + Vector((0, 0, 0.03)), p1], 0.055, r_end=0.012, seg=7)
        hair.sphere('M_HairWhite', p0, 0.055, seg=8, rings=5)
    return c


def npc_citizen_a():
    c = Creature('npc_citizen_a', 'npc')
    c.notes = 'Baker with apron and baker cap, carrying a baguette (part of ArmR).'
    c.detail = 0.68
    H = humanoid(c, hip=0.66, shoulder=1.1, head_r=0.23, torso_r=0.25, belly=1.18, shirt='M_White',
                 pants='M_ClothNavy', skin='M_SkinTan', brows='M_HairBrown', hip_w=0.1, leg_r=0.07,
                 arm_r=0.055)
    body, head, hc, hr = H['body'], H['head'], H['hc'], H['head_r']
    # apron
    body.lathe('M_ClothTerracotta', (0, 0, 0), [(0.0, 0.45), (0.3, 0.45), (0.315, 0.56), (0.31, 0.78), (0.285, 0.92), (0, 0.92)],
               seg=20, scale=(1, 0.82, 1), basis=None)
    body.box('M_ClothTerracotta', (0, -0.205, 0.99), (0.24, 0.04, 0.16), bevel=0.02, seg=1)
    body.box('M_Cream', (0, -0.27, 0.69), (0.18, 0.03, 0.12), bevel=0.02, seg=1)
    for s in (L, R_):
        body.tube('M_ClothTerracotta', [(s * 0.11, -0.2, 1.05), (s * 0.16, -0.12, 1.11), (s * 0.15, 0.0, 1.14)], 0.014, seg=5)
    body.sphere('M_ClothTerracotta', (0, 0.26, 0.83), 0.04, scale=(1.5, 0.5, 0.8), seg=8, rings=5)
    # baker cap + mustache
    head.cyl('M_White', hc + Vector((0, 0, hr * 0.78)), hr * 0.8, 0.08, seg=20, bevel=0.02)
    head.sphere('M_White', hc + Vector((0, 0, hr * 1.12)), hr * 0.85, scale=(1, 1, 0.55), seg=18, rings=8)
    for s in (L, R_):
        head.sphere('M_HairBrown', hc + Vector((s * 0.05, -hr * 0.93, -hr * 0.26)), 0.045, scale=(1.4, 0.8, 0.7), seg=10, rings=6)
        head.sphere('M_HairBrown', hc + Vector((s * hr * 0.85, 0.02, hr * 0.35)), 0.06, seg=8, rings=5)
    sh, el, hd, armR = H['arms']['R']
    armR.cyl('M_Biscuit', hd + Vector((0, -0.05, 0.12)), 0.045, 0.55, seg=12, bevel=0.03, rot=(-35, 0, 0))
    for k in range(3):
        armR.box('M_ChouxDark', hd + Vector((0, -0.05, 0.12)) + rot_matrix((-35, 0, 0)).to_3x3() @ Vector((0, -0.035, -0.15 + k * 0.15)),
                 (0.05, 0.02, 0.012), bevel=0.0, seg=1, rot=(-35, 0, 25))
    return c


def npc_citizen_b():
    c = Creature('npc_citizen_b', 'npc')
    c.notes = 'Old man with cane (part of ArmR), glasses, cardigan, slight hunch (head forward).'
    c.detail = 0.66
    H = humanoid(c, hip=0.66, shoulder=1.08, head_r=0.21, torso_r=0.2, belly=1.05, shirt='M_ClothOlive',
                 pants='M_ClothBrown', skin='M_SkinLight', brows='M_HairWhite', head_fwd=-0.06,
                 hip_w=0.085, leg_r=0.055, arm_r=0.048)
    body, head, hc, hr = H['body'], H['head'], H['hc'], H['head_r']
    for i in range(4):
        body.sphere('M_Wood', (0, -0.165, 0.75 + i * 0.09), 0.015, seg=8, rings=5)
    body.box('M_White', (0, -0.14, 1.06), (0.12, 0.05, 0.1), bevel=0.02, seg=1, taper=(0.3, 1))
    # bald with white side tufts, glasses, big mustache
    for s in (L, R_):
        head.sphere('M_HairWhite', hc + Vector((s * hr * 0.85, 0.06, hr * 0.15)), 0.08, scale=(0.7, 1, 0.9), seg=10, rings=6)
        head.sphere('M_HairWhite', hc + Vector((s * hr * 0.6, hr * 0.6, hr * 0.1)), 0.075, seg=10, rings=6)
        e = hc + Vector((s * hr * 0.36, -hr * 0.82, hr * 0.12))
        head.torus('M_GoldTrim_metal', e + Vector((0, -0.03, 0)), hr * 0.3, 0.008, axis='Y', seg=16, cseg=4)
        head.sphere('M_HairWhite', hc + Vector((s * 0.05, -hr * 0.94, -hr * 0.3)), 0.05, scale=(1.4, 0.7, 0.75), seg=10, rings=6)
    head.sphere('M_HairWhite', hc + Vector((0, hr * 0.8, -hr * 0.1)), 0.09, scale=(1.5, 0.6, 0.8), seg=10, rings=6)
    head.box('M_GoldTrim_metal', hc + Vector((0, -hr * 0.88, hr * 0.12)), (0.04, 0.008, 0.008), bevel=0.0, seg=1)
    # flat cap
    head.cyl('M_ClothBrown', hc + Vector((0, 0.01, hr * 0.78)), hr * 0.82, 0.08, seg=20, bevel=0.03, r2=hr * 0.7)
    head.box('M_ClothBrown', hc + Vector((0, -hr * 0.75, hr * 0.74)), (hr * 1.0, hr * 0.5, 0.03), bevel=0.012, seg=1)
    sh, el, hd, armR = H['arms']['R']
    armR.tube('M_WoodDark', [hd + Vector((0, -0.02, 0.06)), hd + Vector((0.02, -0.06, -0.5)), Vector((hd.x + 0.03, hd.y - 0.08, 0.02))],
              0.017, seg=8)
    armR.arc_tube('M_WoodDark', hd + Vector((-0.06, -0.02, 0.06)), 0.06, 0, 180, 0.018, plane='XZ', steps=8, seg=6)
    armR.sphere('M_Rubber', Vector((hd.x + 0.03, hd.y - 0.08, 0.02)), 0.022, seg=8, rings=5)
    return c


def npc_citizen_c():
    c = Creature('npc_citizen_c', 'npc')
    c.notes = 'Kid with a balloon. Balloon is a child of ArmL (sway it); string included in Balloon.'
    c.detail = 0.55
    H = humanoid(c, hip=0.42, shoulder=0.72, head_r=0.19, torso_r=0.14, shirt='M_ClothYellow', pants='M_ClothBlue',
                 skin='M_SkinDeep', brows='M_Black', hip_w=0.065, leg_r=0.045, arm_r=0.038, eye_r=0.055)
    body, head, hc, hr = H['body'], H['head'], H['hc'], H['head_r']
    for z in (0.5, 0.58, 0.66):
        body.torus('M_ClothRed', (0, 0, z), 0.145, 0.012, seg=20, cseg=4, scale=(1, 0.8, 1))
    # curly hair puff + two pom buns
    import random
    rnd = random.Random(5)
    for i in range(14):
        a = rnd.uniform(0, 2 * math.pi)
        el = rnd.uniform(0.25, 1.3)
        d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        if d.y < -0.4 and d.z < 0.75:
            continue
        head.sphere('M_Black', hc + d * hr * 0.92, 0.07, seg=10, rings=6)
    for s in (L, R_):
        head.sphere('M_Black', hc + Vector((s * hr * 0.75, 0.04, hr * 0.75)), 0.08, seg=12, rings=6)
    sh, el, hd, armL = H['arms']['L']
    bal = c.part('Balloon', hd, armL)
    top = Vector((hd.x - 0.12, hd.y + 0.05, 1.3))
    bal.tube('M_String', [hd + Vector((0, 0, 0.03)), hd + Vector((-0.04, 0.02, 0.35)), hd + Vector((-0.09, 0.05, 0.7)), top], 0.004, seg=4)
    bal.lathe('M_ClothRed', top, [(0, 0.0), (0.025, 0.0), (0.03, 0.025), (0.0, 0.025)], seg=8)
    bal.sphere('M_CherryRed', top + Vector((0, 0, 0.18)), 0.16, scale=(1, 1, 1.18), seg=18, rings=10)
    bal.sphere('M_White', top + Vector((-0.06, -0.11, 0.25)), 0.03, scale=(1, 0.5, 1.4), seg=8, rings=5)
    return c


def npc_mayor():
    c = Creature('npc_mayor', 'npc')
    c.notes = 'Round mayor with sash, medal, top hat and mustache.'
    c.detail = 0.66
    H = humanoid(c, hip=0.6, shoulder=1.05, head_r=0.22, torso_r=0.29, belly=1.25, shirt='M_ClothNavy',
                 pants='M_ClothNavy', skin='M_SkinLight', brows='M_HairGrey', hip_w=0.11, leg_r=0.07,
                 arm_r=0.058, hand_mat='M_White', shoulder_w=0.31)
    body, head, hc, hr = H['body'], H['head'], H['hc'], H['head_r']
    body.box('M_White', (0, -0.19, 0.96), (0.16, 0.06, 0.18), bevel=0.02, seg=1, taper=(0.3, 1))
    for s in (L, R_):
        body.sphere('M_ClothRed', (s * 0.04, -0.215, 1.01), 0.03, scale=(1.3, 0.6, 0.8), seg=8, rings=5)
    # diagonal sash + medal + watch chain
    body.torus('M_Sash', (0, 0, 0.82), 0.37, 0.035, seg=28, cseg=6, scale=(1, 0.82, 1.0),
               basis=rot_matrix((0, -38, 0)))
    body.cyl('M_GoldTrim_metal', (0.1, -0.3, 0.76), 0.05, 0.02, axis='Y', seg=14, bevel=0.006)
    body.cyl('M_ClothRed', (0.1, -0.31, 0.76), 0.025, 0.02, axis='Y', seg=10)
    body.tube('M_GoldTrim_metal', [(-0.2, -0.26, 0.72), (-0.12, -0.31, 0.66), (-0.02, -0.32, 0.68)], 0.008, seg=4)
    for i in range(3):
        body.sphere('M_GoldTrim_metal', (0, -0.31, 0.6 + i * 0.1), 0.018, seg=8, rings=5)
    # big grey mustache, top hat
    for s in (L, R_):
        head.tube('M_HairGrey', [hc + Vector((s * 0.02, -hr * 0.97, -hr * 0.25)), hc + Vector((s * 0.1, -hr * 0.92, -hr * 0.3)),
                                 hc + Vector((s * 0.17, -hr * 0.8, -hr * 0.18)), hc + Vector((s * 0.2, -hr * 0.7, -hr * 0.05))],
                  0.035, r_end=0.012, seg=8)
        head.sphere('M_HairGrey', hc + Vector((s * hr * 0.88, 0.03, hr * 0.05)), 0.06, scale=(0.6, 1, 1), seg=8, rings=5)
    head.cyl('M_Black', hc + Vector((0, 0, hr * 0.78)), hr * 1.15, 0.03, seg=24, bevel=0.01)
    head.cyl('M_Black', hc + Vector((0, 0, hr * 0.78 + 0.15)), hr * 0.72, 0.29, seg=24, bevel=0.02, r2=hr * 0.78)
    head.cyl('M_Sash', hc + Vector((0, 0, hr * 0.78 + 0.06)), hr * 0.735, 0.06, seg=24)
    return c


ALL = [npc_professor_skripac, npc_citizen_a, npc_citizen_b, npc_citizen_c, npc_mayor]
