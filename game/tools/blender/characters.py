"""
Ćaki & Defko character generator (Blender bpy 5.x, run with: python3 characters.py)

Builds the two heroes as ORIGINAL TEMPORARY PROXY characters (no owner art
was supplied), each with:
  * stylised cartoon mesh (single skinned mesh, rigid per-part weights)
  * adaptive skeleton: root, pelvis, spine, chest, neck, head, jaw, lid.L/R,
    shoulder/upper_arm/forearm/hand L/R, thigh/shin/foot L/R and accessory bones
  * ~60 keyframed actions (all shared + character-specific animations)
Exports game-ready GLB to game/assets/characters/<id>/<id>.glb, saves an
editable .blend in game/assets/source/blend/, renders preview sheets and
portraits (game/assets/icons/portrait_<id>.png).

Axes: Blender Z up, character front faces -Y (=> Godot +Z after glTF export).
Keyframe poses are authored as rotations in ARMATURE axes relative to the
parent (X right, Y back, Z up) and converted to bone-local quaternions, so
"thigh X -30" always swings the leg forward regardless of bone roll.
"""
import math
import os
import sys

import bpy
import bmesh
from mathutils import Euler, Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.abspath(os.path.join(HERE, "..", ".."))
FPS = 30


# ---------------------------------------------------------------------------
# Scene helpers
# ---------------------------------------------------------------------------

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scn = bpy.context.scene
    scn.render.fps = FPS
    return scn


_MATS = {}


def mat(name, color, emit=False, rough=0.6):
    key = name
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new("M_" + name + ("_emit" if emit else ""))
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    c = tuple(int(color[i:i + 2], 16) / 255.0 for i in (1, 3, 5)) + (1.0,)
    # sRGB -> linear for Blender
    lin = tuple(((v / 12.92) if v <= 0.04045 else (((v + 0.055) / 1.055) ** 2.4)) for v in c[:3]) + (1.0,)
    bsdf.inputs["Base Color"].default_value = lin
    bsdf.inputs["Roughness"].default_value = rough
    if emit:
        bsdf.inputs["Emission Color"].default_value = lin
        bsdf.inputs["Emission Strength"].default_value = 1.0
    m.diffuse_color = lin
    _MATS[key] = m
    return m


def _finish(obj, material, bone, smooth=True, subdiv=0):
    obj.data.materials.clear()
    obj.data.materials.append(material)
    if subdiv > 0:
        mod = obj.modifiers.new("sub", "SUBSURF")
        mod.levels = subdiv
        mod.render_levels = subdiv
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if smooth:
        n = len(obj.data.polygons)
        obj.data.polygons.foreach_set("use_smooth", [True] * n)
    vg = obj.vertex_groups.new(name=bone)
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    obj["bone"] = bone
    return obj


def _active(obj):
    bpy.context.view_layer.objects.active = obj
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    obj.select_set(True)


def sphere(loc, radius, scale=(1, 1, 1), material=None, bone="root", segs=24, rings=14, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return _finish(o, material, bone)


def cyl(loc, radius, depth, material, bone, rot=(0, 0, 0), verts=20, r2=None, subdiv=0, scale=(1, 1, 1)):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=r2, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    # Soften caps with a bevel for the cartoon look.
    bev = o.modifiers.new("bev", "BEVEL")
    bev.width = min(radius, depth) * 0.25
    bev.segments = 3
    bev.limit_method = "ANGLE"
    _active(o)
    bpy.ops.object.modifier_apply(modifier=bev.name)
    return _finish(o, material, bone, subdiv=subdiv)


def cone(loc, r1, r2, depth, material, bone, rot=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    return _finish(o, material, bone)


def torus(loc, major, minor, material, bone, rot=(0, 0, 0), scale=(1, 1, 1), seg=32, mseg=10):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=seg, minor_segments=mseg, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return _finish(o, material, bone)


def rbox(loc, size, material, bone, bevel=0.03, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bev = o.modifiers.new("bev", "BEVEL")
    bev.width = bevel
    bev.segments = 3
    _active(o)
    bpy.ops.object.modifier_apply(modifier=bev.name)
    return _finish(o, material, bone)


def smile(loc, width, depth, material, bone, thickness=0.018, curve=0.5, arc=150):
    """Curved mouth: a partial torus lying in the face plane."""
    bpy.ops.mesh.primitive_torus_add(major_radius=width, minor_radius=thickness, major_segments=28, minor_segments=8, location=(0, 0, 0))
    o = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(o.data)
    # Keep the lower arc only.
    lim = math.cos(math.radians(arc * 0.5))
    kill = [v for v in bm.verts if (v.co.y / max(width, 1e-6)) > -lim + 0.02 or v.co.y > 0]
    bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(o.data)
    bm.free()
    # Rotate into the XZ (face) plane, curve flattened.
    o.rotation_euler = (math.radians(90), 0, 0)
    o.scale = (1.0, 1.0, curve)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    o.location = loc
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    return _finish(o, material, bone)


# ---------------------------------------------------------------------------
# Skeleton
# ---------------------------------------------------------------------------

def build_armature(name, bones):
    """bones: list of (name, head, tail, parent). Returns armature object."""
    arm_data = bpy.data.armatures.new(name + "_Armature")
    arm = bpy.data.objects.new(name + "_Rig", arm_data)
    bpy.context.collection.objects.link(arm)
    _active(arm)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones
    for bname, head, tail, parent in bones:
        b = eb.new(bname)
        b.head = Vector(head)
        b.tail = Vector(tail)
        b.roll = 0.0
        if parent:
            b.parent = eb[parent]
            b.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def join_and_skin(parts, arm, name):
    _active(parts[0])
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    body = bpy.context.active_object
    body.name = name + "_Mesh"
    body.data.name = name + "_Mesh"
    # Merge per-material duplicates is unnecessary; just parent to the rig.
    body.parent = arm
    mod = body.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    return body


# ---------------------------------------------------------------------------
# Animation authoring
# ---------------------------------------------------------------------------

class Animator:
    def __init__(self, arm):
        self.arm = arm
        self.rest = {}
        for b in arm.data.bones:
            self.rest[b.name] = b.matrix_local.to_3x3().normalized()
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
        if arm.animation_data is None:
            arm.animation_data_create()
        self.actions = []

    def local_quat(self, bone, rot_deg):
        r = Euler([math.radians(a) for a in rot_deg], "XYZ").to_matrix()
        B = self.rest[bone]
        return (B.inverted() @ r @ B).to_quaternion()

    def action(self, name, keys, loop=True, root_motion=None):
        """keys: list of (time_s, {bone: (rx, ry, rz)}, {bone: (sx, sy, sz)} optional, root offset optional)."""
        act = bpy.data.actions.new(name)
        act.use_fake_user = True
        self.arm.animation_data.action = act
        bones_used = set()
        for k in keys:
            bones_used.update(k[1].keys())
            if len(k) > 2 and k[2]:
                bones_used.update(k[2].keys())
        bones_used.add("root")
        if loop and keys[-1][0] != keys[0][0]:
            pass
        for k in keys:
            t, rots = k[0], k[1]
            scales = k[2] if len(k) > 2 and k[2] else {}
            loc = k[3] if len(k) > 3 and k[3] else None
            frame = 1 + t * FPS
            for bname in bones_used:
                pb = self.arm.pose.bones.get(bname)
                if pb is None:
                    continue
                pb.rotation_quaternion = self.local_quat(bname, rots.get(bname, (0, 0, 0)))
                pb.keyframe_insert("rotation_quaternion", frame=frame)
                if bname in scales or bname.startswith("lid"):
                    pb.scale = Vector(scales.get(bname, (1, 1, 1)))
                    pb.keyframe_insert("scale", frame=frame)
            pr = self.arm.pose.bones["pelvis"]
            if loc is not None:
                # root offsets are in armature axes; convert to pelvis local
                B = self.rest["pelvis"]
                pr.location = B.inverted() @ Vector(loc)
            else:
                pr.location = Vector((0, 0, 0))
            pr.keyframe_insert("location", frame=frame)
        self.actions.append(act)
        return act


def mirror(p):
    """Mirror a pose dict L<->R (negating Y/Z rotations)."""
    out = {}
    for b, r in p.items():
        if b.endswith(".L"):
            nb = b[:-2] + ".R"
        elif b.endswith(".R"):
            nb = b[:-2] + ".L"
        else:
            nb = b
        out[nb] = (r[0], -r[1], -r[2])
    return out


def merge(*ps):
    out = {}
    for p in ps:
        for b, r in p.items():
            if b in out:
                o = out[b]
                out[b] = (o[0] + r[0], o[1] + r[1], o[2] + r[2])
            else:
                out[b] = r
    return out


# Arms hang down with the rig's rest pose; "relaxed" brings them slightly out.
REST_ARMS = {"upper_arm.L": (0, 0, 8), "upper_arm.R": (0, 0, -8), "forearm.L": (-8, 0, 0), "forearm.R": (-8, 0, 0)}


def gait(phase, amp_leg, amp_arm, bounce, lean, knee, cfg):
    """One locomotion pose at phase (0..1)."""
    s = math.sin(phase * 2 * math.pi)
    c = math.cos(phase * 2 * math.pi)
    p = {
        "thigh.L": (-amp_leg * s, 0, 0),
        "thigh.R": (amp_leg * s, 0, 0),
        "shin.L": (knee * max(0.0, c), 0, 0),
        "shin.R": (knee * max(0.0, -c), 0, 0),
        "foot.L": (-amp_leg * 0.3 * s, 0, 0),
        "foot.R": (amp_leg * 0.3 * s, 0, 0),
        "upper_arm.L": (amp_arm * s, 0, 10 + cfg.get("arm_out", 0)),
        "upper_arm.R": (-amp_arm * s, 0, -10 - cfg.get("arm_out", 0)),
        "forearm.L": (-25 - amp_arm * 0.3, 0, 0),
        "forearm.R": (-25 - amp_arm * 0.3, 0, 0),
        "spine": (lean, 0, 4 * s),
        "chest": (lean * 0.4, 6 * s * cfg.get("twist", 1.0), 0),
        "head": (-lean * 0.8, -3 * s, 0),
    }
    up = abs(c) * bounce
    return p, (0, 0, up)


def locomotion(anim, name, period, amp_leg, amp_arm, bounce, lean, knee, cfg):
    keys = []
    n = 8
    for i in range(n + 1):
        ph = i / n
        p, loc = gait(ph, amp_leg, amp_arm, bounce, lean, knee, cfg)
        keys.append((ph * period, p, None, loc))
    anim.action(name, keys)


def author_shared(anim, cfg):
    """All shared animations (45) + attack. cfg tunes per-character feel."""
    big = cfg["heavy"]
    A = anim.action
    breath = 2.0 if big else 3.0
    idle0 = merge(REST_ARMS, {"spine": (0, 0, 0), "chest": (0, 0, 0)})
    idle1 = merge(REST_ARMS, {"spine": (2, 0, 0), "chest": (breath, 0, 0), "head": (-2, 0, 0), "upper_arm.L": (0, 0, 2), "upper_arm.R": (0, 0, -2)})
    A("idle", [(0, idle0, {"chest": (1, 1, 1)}), (1.2, idle1, {"chest": (1.03, 1.03, 1.03)}), (2.4, idle0, {"chest": (1, 1, 1)})])
    # Idle variations: stretch, scratch head / pat belly, bounce on toes.
    A("idle_a", [(0, idle0), (0.5, merge(idle0, {"upper_arm.L": (-150, 0, 20), "upper_arm.R": (-150, 0, -20), "forearm.L": (-20, 0, 0), "forearm.R": (-20, 0, 0), "spine": (-10, 0, 0), "head": (-15, 0, 0)}), {"jaw": (1, 1.4, 1)}),
                 (1.3, merge(idle0, {"upper_arm.L": (-160, 0, 25), "upper_arm.R": (-160, 0, -25), "spine": (-12, 0, 0), "head": (-20, 0, 0)})), (2.0, idle0)], loop=False)
    if big:
        A("idle_b", [(0, idle0), (0.4, merge(idle0, {"upper_arm.R": (-40, 0, -10), "forearm.R": (-80, 0, 30), "head": (8, 0, 0)})), (0.7, merge(idle0, {"upper_arm.R": (-40, 0, -10), "forearm.R": (-95, 0, 30), "head": (10, 0, 5)})),
                     (1.0, merge(idle0, {"upper_arm.R": (-40, 0, -10), "forearm.R": (-80, 0, 30), "head": (8, 0, -5)})), (1.6, idle0)], loop=False)
    else:
        A("idle_b", [(0, idle0), (0.4, merge(idle0, {"upper_arm.R": (-150, 0, -30), "forearm.R": (-90, 0, 0), "head": (5, 0, 10)})), (0.8, merge(idle0, {"upper_arm.R": (-150, 0, -30), "forearm.R": (-110, 0, 0), "head": (5, 0, -10)})),
                     (1.2, merge(idle0, {"upper_arm.R": (-150, 0, -30), "forearm.R": (-90, 0, 0), "head": (5, 0, 10)})), (1.7, idle0)], loop=False)
    A("idle_c", [(0, idle0, None, (0, 0, 0)), (0.2, idle0, None, (0, 0, 0.06)), (0.4, idle0, None, (0, 0, 0)), (0.6, idle0, None, (0, 0, 0.06)), (0.8, idle0, None, (0, 0, 0))], loop=False)
    A("look_around", [(0, idle0), (0.5, merge(idle0, {"head": (0, 0, 45), "chest": (0, 0, 10)})), (1.2, merge(idle0, {"head": (0, 0, -45), "chest": (0, 0, -10)})), (1.8, idle0)], loop=False)
    s = cfg["stride"]
    locomotion(anim, "walk", 0.9 if big else 0.75, 28 * s, 22, 0.03, 4, 30, cfg)
    locomotion(anim, "run", 0.6 if big else 0.48, 45 * s, 45, 0.07, 14, 70, cfg)
    locomotion(anim, "sprint", 0.48 if big else 0.38, 60 * s, 65, 0.09, 22, 95, cfg)
    locomotion(anim, "carry_walk", 0.9, 26 * s, 0, 0.03, -4, 30, merge(cfg, {}))
    A("move_start", [(0, idle0), (0.12, merge(REST_ARMS, {"spine": (18, 0, 0), "thigh.L": (-30, 0, 0), "shin.L": (40, 0, 0), "upper_arm.L": (30, 0, 10), "upper_arm.R": (-30, 0, -10)}))], loop=False)
    A("move_stop", [(0, merge(REST_ARMS, {"spine": (-12, 0, 0), "thigh.L": (-35, 0, 0), "shin.R": (30, 0, 0)})), (0.15, merge(REST_ARMS, {"spine": (-6, 0, 0)})), (0.35, idle0)], loop=False)
    A("turn_left", [(0, idle0), (0.15, merge(idle0, {"chest": (0, 0, 25), "head": (0, 0, 30), "spine": (0, 0, 10)})), (0.35, idle0)], loop=False)
    A("turn_right", [(0, idle0), (0.15, merge(idle0, {"chest": (0, 0, -25), "head": (0, 0, -30), "spine": (0, 0, -10)})), (0.35, idle0)], loop=False)
    crouch = {"thigh.L": (-40, 0, 0), "thigh.R": (-40, 0, 0), "shin.L": (70, 0, 0), "shin.R": (70, 0, 0), "foot.L": (-30, 0, 0), "foot.R": (-30, 0, 0), "spine": (20, 0, 0), "upper_arm.L": (40, 0, 20), "upper_arm.R": (40, 0, -20)}
    A("jump_anticipation", [(0, idle0, None, (0, 0, 0)), (0.1, crouch, None, (0, 0, -0.12))], loop=False)
    jump_up = {"thigh.L": (-50, 0, 0), "shin.L": (70, 0, 0), "thigh.R": (10, 0, 0), "shin.R": (20, 0, 0), "upper_arm.L": (-150, 0, 25), "upper_arm.R": (-150, 0, -25), "spine": (-8, 0, 0), "head": (-10, 0, 0)}
    A("jump", [(0, jump_up), (0.3, merge(jump_up, {"upper_arm.L": (-10, 0, 0), "upper_arm.R": (-10, 0, 0)}))], loop=False)
    apex = {"thigh.L": (-45, 0, 0), "thigh.R": (-30, 0, 0), "shin.L": (80, 0, 0), "shin.R": (60, 0, 0), "upper_arm.L": (-80, 0, 50), "upper_arm.R": (-80, 0, -50), "forearm.L": (-30, 0, 0), "forearm.R": (-30, 0, 0)}
    A("jump_apex", [(0, apex), (0.3, merge(apex, {"upper_arm.L": (-70, 0, 60), "upper_arm.R": (-70, 0, -60)}))], loop=False)
    fall1 = {"thigh.L": (-20, 0, 5), "thigh.R": (-5, 0, -5), "shin.L": (30, 0, 0), "shin.R": (20, 0, 0), "upper_arm.L": (-100, 0, 70), "upper_arm.R": (-100, 0, -70), "forearm.L": (-20, 0, 0), "forearm.R": (-20, 0, 0), "head": (-10, 0, 0)}
    fall2 = merge(fall1, {"upper_arm.L": (-15, 0, 10), "upper_arm.R": (-15, 0, -10), "thigh.L": (15, 0, 0), "thigh.R": (-15, 0, 0)})
    A("fall", [(0, fall1), (0.2, fall2), (0.4, fall1)])
    A("land_soft", [(0, crouch, None, (0, 0, -0.08)), (0.22, idle0, None, (0, 0, 0))], loop=False)
    hard = merge(crouch, {"spine": (35, 0, 0), "head": (-20, 0, 0), "upper_arm.L": (60, 0, 50), "upper_arm.R": (60, 0, -50)})
    A("land_hard", [(0, hard, None, (0, 0, -0.18)), (0.3, hard, None, (0, 0, -0.16)), (0.55, idle0, None, (0, 0, 0))], loop=False)
    A("slip", [(0, idle0), (0.15, {"thigh.L": (-80, 0, 0), "thigh.R": (20, 0, 0), "spine": (-30, 0, 0), "upper_arm.L": (-120, 0, 60), "upper_arm.R": (-120, 0, -60), "head": (-20, 0, 0)}, None, (0, 0, -0.1)), (0.6, idle0)], loop=False)
    slide = {"thigh.L": (-70, 0, 10), "thigh.R": (-40, 0, -10), "shin.R": (60, 0, 0), "spine": (-25, 0, 0), "upper_arm.L": (-60, 0, 70), "upper_arm.R": (-60, 0, -70), "head": (15, 0, 0)}
    A("slide", [(0, slide, None, (0, 0, -0.15)), (0.5, merge(slide, {"upper_arm.L": (-50, 0, 75)}), None, (0, 0, -0.15)), (1.0, slide, None, (0, 0, -0.15))])
    hang = {"upper_arm.L": (-170, 0, 15), "upper_arm.R": (-170, 0, -15), "forearm.L": (-10, 0, 0), "forearm.R": (-10, 0, 0), "thigh.L": (-10, 0, 0), "thigh.R": (5, 0, 0), "shin.L": (20, 0, 0), "head": (-15, 0, 0)}
    A("ledge_grab", [(0, hang), (0.6, merge(hang, {"thigh.L": (5, 0, 0), "thigh.R": (-10, 0, 0)})), (1.2, hang)])
    A("ledge_climb", [(0, hang), (0.15, merge(hang, {"forearm.L": (-90, 0, 0), "forearm.R": (-90, 0, 0), "thigh.L": (-70, 0, 0), "shin.L": (90, 0, 0)})),
                      (0.3, merge(crouch, {"upper_arm.L": (-30, 0, 20), "upper_arm.R": (-30, 0, -20)})), (0.4, idle0)], loop=False)
    swim_i = {"upper_arm.L": (-20, 0, 60), "upper_arm.R": (-20, 0, -60), "forearm.L": (-30, 0, 0), "forearm.R": (-30, 0, 0), "thigh.L": (-20, 0, 0), "thigh.R": (10, 0, 0), "shin.L": (30, 0, 0), "shin.R": (30, 0, 0)}
    A("swim_idle", [(0, swim_i), (0.6, merge(swim_i, {"upper_arm.L": (10, 0, 75), "upper_arm.R": (10, 0, -75), "thigh.L": (10, 0, 0), "thigh.R": (-20, 0, 0)})), (1.2, swim_i)])
    sw = {"spine": (55, 0, 0), "head": (-50, 0, 0)}
    A("swim_forward", [(0, merge(sw, {"upper_arm.L": (-170, 0, 20), "upper_arm.R": (20, 0, -30), "thigh.L": (-25, 0, 0), "thigh.R": (25, 0, 0)})),
                       (0.4, merge(sw, {"upper_arm.L": (20, 0, 30), "upper_arm.R": (-170, 0, -20), "thigh.L": (25, 0, 0), "thigh.R": (-25, 0, 0)})),
                       (0.8, merge(sw, {"upper_arm.L": (-170, 0, 20), "upper_arm.R": (20, 0, -30), "thigh.L": (-25, 0, 0), "thigh.R": (25, 0, 0)}))])
    reach = {"upper_arm.R": (-80, 0, -10), "forearm.R": (-20, 0, 0), "spine": (12, 0, 0), "chest": (0, 0, -10)}
    A("interact", [(0, idle0), (0.15, merge(REST_ARMS, reach)), (0.3, merge(REST_ARMS, reach, {"forearm.R": (-50, 0, 0)})), (0.55, idle0)], loop=False)
    push = {"spine": (35, 0, 0), "upper_arm.L": (-85, 0, 10), "upper_arm.R": (-85, 0, -10), "forearm.L": (-30, 0, 0), "forearm.R": (-30, 0, 0), "head": (-25, 0, 0)}
    keys = []
    for i in range(5):
        ph = i / 4
        sn = math.sin(ph * 2 * math.pi)
        keys.append((ph * 1.0, merge(push, {"thigh.L": (-30 * sn - 15, 0, 0), "thigh.R": (30 * sn - 15, 0, 0), "shin.L": (20 + 20 * max(0, sn), 0, 0), "shin.R": (20 + 20 * max(0, -sn), 0, 0)})))
    A("push", keys)
    pull = {"spine": (-20, 0, 0), "upper_arm.L": (-70, 0, 10), "upper_arm.R": (-70, 0, -10), "forearm.L": (-60, 0, 0), "forearm.R": (-60, 0, 0), "thigh.L": (-30, 0, 0), "shin.L": (40, 0, 0)}
    A("pull", [(0, pull), (0.5, merge(pull, {"spine": (-28, 0, 0), "thigh.R": (-25, 0, 0), "thigh.L": (0, 0, 0)})), (1.0, pull)])
    A("pick_up", [(0, idle0), (0.2, merge(crouch, {"upper_arm.L": (-60, 0, 20), "upper_arm.R": (-60, 0, -20), "spine": (40, 0, 0)}), None, (0, 0, -0.1)),
                  (0.45, {"upper_arm.L": (-170, 0, 25), "upper_arm.R": (-170, 0, -25), "forearm.L": (-40, 0, 0), "forearm.R": (-40, 0, 0)})], loop=False)
    carry = {"upper_arm.L": (-170, 0, 25), "upper_arm.R": (-170, 0, -25), "forearm.L": (-40, 0, 0), "forearm.R": (-40, 0, 0), "spine": (-6, 0, 0)}
    A("carry_idle", [(0, carry), (1.0, merge(carry, {"spine": (-4, 0, 0)}), None, (0, 0, -0.02)), (2.0, carry)])
    # carry_walk overlay: rebuild with arms up
    keys = []
    for i in range(9):
        ph = i / 8
        p, loc = gait(ph, 26 * s, 0, 0.03, -4, 30, cfg)
        p.update(carry)
        keys.append((ph * (0.9 if big else 0.75), p, None, loc))
    A("carry_walk", keys)
    A("throw", [(0, carry), (0.12, merge(carry, {"spine": (-20, 0, 0), "upper_arm.L": (-190, 0, 20), "upper_arm.R": (-190, 0, -20)})),
                (0.25, {"spine": (30, 0, 0), "upper_arm.L": (-80, 0, 20), "upper_arm.R": (-80, 0, -20), "thigh.L": (-30, 0, 0), "shin.R": (20, 0, 0)}), (0.5, idle0)], loop=False)
    hurt = {"spine": (-25, 0, 0), "head": (-25, 0, 10), "upper_arm.L": (-60, 0, 70), "upper_arm.R": (-60, 0, -70), "thigh.L": (-30, 0, 0), "shin.L": (40, 0, 0)}
    A("hurt", [(0, hurt, {"head": (1.1, 0.9, 1.1)}), (0.35, merge(hurt, {"spine": (-15, 0, 0)})), (0.5, idle0)], loop=False)
    kb = merge(hurt, {"spine": (-40, 0, 0), "thigh.L": (-60, 0, 0), "thigh.R": (-40, 0, 0)})
    A("knockback", [(0, kb), (0.5, kb), (0.7, idle0)], loop=False)
    st = merge(REST_ARMS, {"spine": (10, 0, 0), "head": (5, 0, 0), "upper_arm.L": (0, 0, 30), "upper_arm.R": (0, 0, -30)})
    A("stunned", [(0, merge(st, {"head": (5, 15, 15)})), (0.4, merge(st, {"head": (5, -15, -15), "spine": (10, 0, 6)})), (0.8, merge(st, {"head": (5, 15, 15)}))])
    ko = {"spine": (-70, 0, 0), "head": (-20, 0, 25), "upper_arm.L": (-100, 0, 80), "upper_arm.R": (-100, 0, -80), "thigh.L": (-80, 0, 15), "thigh.R": (-70, 0, -15)}
    A("knockout", [(0, hurt), (0.3, ko, None, (0, 0.2, -0.35)), (1.5, merge(ko, {"head": (-20, 0, -25)}), None, (0, 0.2, -0.38))], loop=False)
    A("respawn", [(0, merge(idle0, {"upper_arm.L": (-120, 0, 60), "upper_arm.R": (-120, 0, -60)}), {"spine": (0.6, 0.6, 0.6)}, (0, 0, 0.1)),
                  (0.25, merge(idle0, {"upper_arm.L": (-150, 0, 40), "upper_arm.R": (-150, 0, -40)}), {"spine": (1.1, 1.1, 1.1)}), (0.5, idle0, {"spine": (1, 1, 1)})], loop=False)
    cel = {"upper_arm.L": (-160, 0, 30), "upper_arm.R": (-160, 0, -30), "forearm.L": (-10, 0, 0), "forearm.R": (-10, 0, 0), "head": (-15, 0, 0), "spine": (-10, 0, 0)}
    A("celebrate", [(0, idle0, None, (0, 0, 0)), (0.2, cel, None, (0, 0, 0.25)), (0.4, merge(cel, {"upper_arm.L": (-140, 0, 50)}), None, (0, 0, 0)), (0.6, cel, None, (0, 0, 0.25)), (0.9, idle0, None, (0, 0, 0))], loop=False)
    laugh = merge(REST_ARMS, {"spine": (-15, 0, 0), "head": (-25, 0, 0), "upper_arm.L": (10, 0, 30), "upper_arm.R": (10, 0, -30), "forearm.L": (-90, 0, 0), "forearm.R": (-90, 0, 0)})
    A("laugh", [(0, idle0), (0.15, laugh, {"jaw": (1, 1.5, 1)}), (0.3, merge(laugh, {"spine": (5, 0, 0)}), {"jaw": (1, 1.2, 1)}), (0.45, laugh, {"jaw": (1, 1.5, 1)}), (0.6, merge(laugh, {"spine": (5, 0, 0)})), (1.0, idle0)], loop=False)
    sur = {"spine": (-15, 0, 0), "head": (-20, 0, 0), "upper_arm.L": (-90, 0, 60), "upper_arm.R": (-90, 0, -60), "forearm.L": (-60, 0, 0), "forearm.R": (-60, 0, 0)}
    A("surprise", [(0, idle0, {"head": (1, 1, 1)}, (0, 0, 0)), (0.1, sur, {"head": (1.15, 1.15, 1.15)}, (0, 0, 0.12)), (0.6, sur, {"head": (1, 1, 1)}, (0, 0, 0)), (0.9, idle0)], loop=False)
    fear = merge(crouch, {"upper_arm.L": (-120, 0, -20), "upper_arm.R": (-120, 0, 20), "forearm.L": (-110, 0, 0), "forearm.R": (-110, 0, 0), "head": (20, 0, 0), "spine": (25, 0, 0)})
    A("fear", [(0, fear, None, (0, 0, -0.08)), (0.1, merge(fear, {"spine": (25, 0, 3)}), None, (0, 0, -0.08)), (0.2, merge(fear, {"spine": (25, 0, -3)}), None, (0, 0, -0.08)), (0.3, fear, None, (0, 0, -0.08))])
    conf = merge(REST_ARMS, {"head": (0, 20, 15), "upper_arm.R": (-140, 0, -40), "forearm.R": (-100, 0, 0), "upper_arm.L": (0, 0, 25)})
    A("confusion", [(0, idle0), (0.3, conf), (0.8, merge(conf, {"head": (0, -15, -15)})), (1.2, idle0)], loop=False)
    wave = merge(REST_ARMS, {"upper_arm.R": (-10, 0, -150), "forearm.R": (0, 0, -20)})
    A("wave", [(0, idle0), (0.2, wave), (0.4, merge(wave, {"forearm.R": (0, 0, 20)})), (0.6, wave), (0.8, merge(wave, {"forearm.R": (0, 0, 20)})), (1.1, idle0)], loop=False)
    A("switch_reaction", [(0, idle0, {"spine": (1, 1, 1)}), (0.1, merge(idle0, {"spine": (-12, 0, 0), "upper_arm.L": (-40, 0, 40), "upper_arm.R": (-40, 0, -40)}), {"spine": (1.08, 1.08, 1.08)}, (0, 0, 0.08)), (0.35, idle0, {"spine": (1, 1, 1)})], loop=False)
    call = merge(REST_ARMS, {"upper_arm.R": (-100, 0, -30), "forearm.R": (-90, 0, 0), "upper_arm.L": (-100, 0, 30), "forearm.L": (-90, 0, 0), "head": (-10, 0, 0), "spine": (-5, 0, 0)})
    A("companion_call", [(0, idle0), (0.15, call, {"jaw": (1, 1.5, 1)}), (0.45, call), (0.7, idle0)], loop=False)
    vic = {"upper_arm.R": (-175, 0, -5), "forearm.R": (0, 0, 0), "upper_arm.L": (0, 0, 40), "forearm.L": (-110, 0, 0), "spine": (-10, 0, 0), "head": (-15, 0, 10), "thigh.L": (-20, 0, 10), "shin.L": (30, 0, 0)}
    A("victory", [(0, idle0, None, (0, 0, 0)), (0.25, vic, None, (0, 0, 0.35)), (0.5, vic, None, (0, 0, 0)), (2.0, merge(vic, {"head": (-15, 0, -10)}), None, (0, 0, 0))], loop=False)
    if big:
        atk = [(0, idle0), (0.12, merge(idle0, {"spine": (-25, 0, 0), "upper_arm.L": (-30, 0, 50), "upper_arm.R": (-30, 0, -50)}), {"spine": (1.1, 0.95, 1.1)}),
               (0.22, merge(idle0, {"spine": (25, 0, 0), "upper_arm.L": (20, 0, 60), "upper_arm.R": (20, 0, -60)}), {"spine": (1.2, 0.9, 1.2)}, (0, -0.25, 0)), (0.45, idle0, {"spine": (1, 1, 1)})]
    else:
        atk = [(0, idle0), (0.08, merge(idle0, {"chest": (0, 0, 90), "spine": (0, 0, 90), "thigh.R": (-90, 0, -20), "upper_arm.L": (0, 0, 80), "upper_arm.R": (0, 0, -80)}), None, (0, 0, 0.1)),
               (0.2, merge(idle0, {"chest": (0, 0, 200), "spine": (0, 0, 160), "thigh.R": (-90, 0, -20), "upper_arm.L": (0, 0, 80), "upper_arm.R": (0, 0, -80)}), None, (0, 0, 0.1)),
               (0.38, idle0, None, (0, 0, 0))]
    A("attack", atk, loop=False)


def author_caki(anim):
    A = anim.action
    tuck = {"thigh.L": (-100, 0, 0), "thigh.R": (-100, 0, 0), "shin.L": (130, 0, 0), "shin.R": (130, 0, 0), "upper_arm.L": (-40, 0, 40), "upper_arm.R": (-40, 0, -40), "spine": (40, 0, 0), "head": (-30, 0, 0)}
    A("double_jump", [(0, tuck), (0.12, merge(tuck, {"spine": (160, 0, 0)})), (0.24, merge(tuck, {"spine": (330, 0, 0)})), (0.32, {"upper_arm.L": (-150, 0, 30), "upper_arm.R": (-150, 0, -30), "spine": (360, 0, 0)})], loop=False)
    A("wall_jump", [(0, {"thigh.L": (-60, 0, 0), "shin.L": (90, 0, 0), "thigh.R": (-30, 0, 0), "spine": (-25, 0, 0), "upper_arm.L": (-120, 0, 70), "upper_arm.R": (-120, 0, -70)}),
                    (0.3, {"thigh.L": (20, 0, 0), "thigh.R": (-40, 0, 0), "shin.R": (40, 0, 0), "upper_arm.L": (-160, 0, 40), "upper_arm.R": (-60, 0, -40), "head": (-10, 0, 0)})], loop=False)
    dash = {"spine": (60, 0, 0), "head": (-55, 0, 0), "upper_arm.L": (40, 0, 20), "upper_arm.R": (40, 0, -20), "thigh.L": (20, 0, 0), "thigh.R": (40, 0, 0), "shin.R": (30, 0, 0)}
    A("air_dash", [(0, dash, {"spine": (0.85, 1.25, 0.85)}), (0.2, dash, {"spine": (1, 1, 1)})], loop=False)
    A("grapple_start", [(0, {"upper_arm.R": (-150, 0, -10), "forearm.R": (-60, 0, 0), "spine": (-10, 0, 0)}), (0.12, {"upper_arm.R": (-170, 0, -5), "forearm.R": (0, 0, 0), "spine": (-15, 0, 0), "head": (-20, 0, 0)})], loop=False)
    gt = {"upper_arm.R": (-175, 0, -5), "upper_arm.L": (-30, 0, 50), "thigh.L": (-50, 0, 0), "thigh.R": (-20, 0, 0), "shin.L": (70, 0, 0), "shin.R": (40, 0, 0), "spine": (-10, 0, 0), "head": (-25, 0, 0)}
    A("grapple_travel", [(0, gt), (0.25, merge(gt, {"thigh.L": (-30, 0, 0), "thigh.R": (-45, 0, 0)})), (0.5, gt)])
    A("grapple_release", [(0, gt), (0.15, {"upper_arm.L": (-160, 0, 40), "upper_arm.R": (-160, 0, -40), "thigh.L": (-60, 0, 0), "shin.L": (90, 0, 0), "spine": (-20, 0, 0)}), (0.4, {"upper_arm.L": (-90, 0, 60), "upper_arm.R": (-90, 0, -60)})], loop=False)
    crawl_keys = []
    for i in range(9):
        ph = i / 8
        sn = math.sin(ph * 2 * math.pi)
        crawl_keys.append((ph * 0.8, {"spine": (80, 0, 4 * sn), "chest": (10, 0, 0), "head": (-75, 0, 0),
                                      "upper_arm.L": (-80 + 30 * sn, 0, 10), "upper_arm.R": (-80 - 30 * sn, 0, -10), "forearm.L": (-10, 0, 0), "forearm.R": (-10, 0, 0),
                                      "thigh.L": (-80 - 25 * sn, 0, 5), "thigh.R": (-80 + 25 * sn, 0, -5), "shin.L": (100, 0, 0), "shin.R": (100, 0, 0)}, None, (0, 0, -0.42)))
    A("crawl", crawl_keys)
    mech = {"upper_arm.L": (-80, 0, 10), "upper_arm.R": (-80, 0, -10), "forearm.L": (-40, 0, 20), "forearm.R": (-40, 0, -20), "spine": (15, 0, 0), "head": (10, 0, 0)}
    A("mechanism", [(0, mech), (0.15, merge(mech, {"forearm.R": (-60, 0, -40), "forearm.L": (-20, 0, 40)})), (0.3, merge(mech, {"forearm.R": (-20, 0, 10), "forearm.L": (-60, 0, -10)})),
                    (0.45, merge(mech, {"forearm.R": (-60, 0, -40)})), (0.7, {"upper_arm.R": (-160, 0, -20), "forearm.R": (0, 0, 0), "head": (-10, 0, 0)}), (0.9, REST_ARMS)], loop=False)


def author_defko(anim):
    A = anim.action
    ant = {"thigh.L": (-90, 0, 15), "thigh.R": (-90, 0, -15), "shin.L": (110, 0, 0), "shin.R": (110, 0, 0), "upper_arm.L": (-170, 0, 20), "upper_arm.R": (-170, 0, -20), "spine": (-15, 0, 0), "head": (-20, 0, 0)}
    A("slam_anticipation", [(0, ant, {"spine": (1, 1, 1)}), (0.2, merge(ant, {"spine": (-25, 0, 0)}), {"spine": (0.9, 1.15, 0.9)})], loop=False)
    desc = {"thigh.L": (-20, 0, 25), "thigh.R": (-20, 0, -25), "shin.L": (30, 0, 0), "shin.R": (30, 0, 0), "upper_arm.L": (-10, 0, 20), "upper_arm.R": (-10, 0, -20), "spine": (25, 0, 0), "head": (-30, 0, 0)}
    A("slam_descent", [(0, desc, {"spine": (0.9, 1.2, 0.9)}), (0.2, merge(desc, {"spine": (30, 0, 0)}), {"spine": (0.88, 1.25, 0.88)})])
    imp = {"thigh.L": (-60, 0, 30), "thigh.R": (-60, 0, -30), "shin.L": (90, 0, 0), "shin.R": (90, 0, 0), "upper_arm.L": (40, 0, 70), "upper_arm.R": (40, 0, -70), "spine": (30, 0, 0), "head": (-15, 0, 0)}
    A("slam_impact", [(0, imp, {"spine": (1.25, 0.8, 1.25)}, (0, 0, -0.25)), (0.32, imp, {"spine": (1.05, 0.95, 1.05)}, (0, 0, -0.2))], loop=False)
    A("heavy_push", [(0, {"spine": (40, 0, 0), "upper_arm.L": (-90, 0, 15), "upper_arm.R": (-90, 0, -15), "forearm.L": (-20, 0, 0), "forearm.R": (-20, 0, 0), "thigh.L": (-50, 0, 0), "thigh.R": (10, 0, 0), "shin.L": (50, 0, 0), "head": (-30, 0, 0)}),
                     (0.6, {"spine": (42, 0, 0), "upper_arm.L": (-90, 0, 15), "upper_arm.R": (-90, 0, -15), "forearm.L": (-20, 0, 0), "forearm.R": (-20, 0, 0), "thigh.L": (10, 0, 0), "thigh.R": (-50, 0, 0), "shin.R": (50, 0, 0), "head": (-30, 0, 0)}),
                     (1.2, {"spine": (40, 0, 0), "upper_arm.L": (-90, 0, 15), "upper_arm.R": (-90, 0, -15), "forearm.L": (-20, 0, 0), "forearm.R": (-20, 0, 0), "thigh.L": (-50, 0, 0), "thigh.R": (10, 0, 0), "shin.L": (50, 0, 0), "head": (-30, 0, 0)})])
    crouch = {"thigh.L": (-60, 0, 15), "thigh.R": (-60, 0, -15), "shin.L": (90, 0, 0), "shin.R": (90, 0, 0), "spine": (35, 0, 0)}
    A("heavy_lift", [(0, merge(crouch, {"upper_arm.L": (-60, 0, 20), "upper_arm.R": (-60, 0, -20)}), {"spine": (1, 1, 1)}, (0, 0, -0.15)),
                     (0.3, merge(crouch, {"upper_arm.L": (-120, 0, 25), "upper_arm.R": (-120, 0, -25)}), {"spine": (1.08, 0.92, 1.08)}, (0, 0, -0.12)),
                     (0.6, {"upper_arm.L": (-175, 0, 20), "upper_arm.R": (-175, 0, -20), "forearm.L": (-40, 0, 0), "forearm.R": (-40, 0, 0), "spine": (-8, 0, 0)}, {"spine": (1, 1, 1)})], loop=False)
    A("heavy_throw", [(0, {"upper_arm.L": (-175, 0, 20), "upper_arm.R": (-175, 0, -20), "spine": (-25, 0, 0), "head": (-15, 0, 0)}),
                      (0.18, {"upper_arm.L": (-60, 0, 20), "upper_arm.R": (-60, 0, -20), "spine": (35, 0, 0), "thigh.L": (-40, 0, 0), "shin.R": (30, 0, 0)}, {"spine": (1.1, 0.95, 1.1)}),
                      (0.55, REST_ARMS, {"spine": (1, 1, 1)})], loop=False)
    prep = {"spine": (35, 0, 0), "head": (-35, 0, 0), "thigh.L": (-60, 0, 0), "shin.L": (80, 0, 0), "thigh.R": (20, 0, 0), "shin.R": (30, 0, 0), "upper_arm.L": (30, 0, 25), "upper_arm.R": (30, 0, -25), "forearm.L": (-90, 0, 0), "forearm.R": (-90, 0, 0)}
    A("charge_prep", [(0, REST_ARMS, {"spine": (1, 1, 1)}), (0.1, prep, {"spine": (1.1, 0.9, 1.1)}, (0, 0.05, -0.1)), (0.2, merge(prep, {"thigh.R": (25, 0, 0)}), {"spine": (1.12, 0.88, 1.12)}, (0, 0.08, -0.1))], loop=False)
    ch = []
    for i in range(5):
        ph = i / 4
        sn = math.sin(ph * 2 * math.pi)
        ch.append((ph * 0.32, {"spine": (45, 0, 0), "head": (-45, 0, 0), "thigh.L": (-60 * sn, 0, 0), "thigh.R": (60 * sn, 0, 0), "shin.L": (40 + 50 * max(0, sn), 0, 0), "shin.R": (40 + 50 * max(0, -sn), 0, 0),
                                "upper_arm.L": (20, 0, 30), "upper_arm.R": (20, 0, -30), "forearm.L": (-80, 0, 0), "forearm.R": (-80, 0, 0)}))
    A("charge", ch)
    A("charge_recovery", [(0, {"spine": (-30, 0, 0), "head": (-10, 0, 20), "upper_arm.L": (-60, 0, 60), "upper_arm.R": (-60, 0, -60)}, {"head": (1.1, 0.9, 1.1)}),
                          (0.15, {"spine": (-10, 0, 5), "head": (5, 15, 15)}), (0.28, REST_ARMS, {"head": (1, 1, 1)})], loop=False)
    A("companion_launch", [(0, merge(crouch, {"upper_arm.L": (-50, 0, 10), "upper_arm.R": (-50, 0, -10), "forearm.L": (-60, 0, 0), "forearm.R": (-60, 0, 0)}), None, (0, 0, -0.18)),
                           (0.3, merge(crouch, {"upper_arm.L": (-60, 0, 10), "upper_arm.R": (-60, 0, -10)}), None, (0, 0, -0.2)),
                           (0.42, {"upper_arm.L": (-175, 0, 10), "upper_arm.R": (-175, 0, -10), "spine": (-15, 0, 0), "head": (-30, 0, 0)}, None, (0, 0, 0.1)),
                           (0.6, merge(REST_ARMS, {"head": (-20, 0, 0)}))], loop=False)


# ---------------------------------------------------------------------------
# Character models
# ---------------------------------------------------------------------------

def build_caki():
    skin = mat("SkinCaki", "#f2c49b")
    hoodie = mat("HoodieOrange", "#e8742c")
    hoodie_d = mat("HoodieTrim", "#c45a1c")
    shorts = mat("ShortsTeal", "#2fa4a9")
    hair = mat("HairAuburn", "#8a3b1e")
    white = mat("EyeWhite", "#ffffff", rough=0.2)
    pupil = mat("EyePupil", "#2b1d3a", rough=0.2)
    shoe = mat("SneakerWhite", "#f4f0e8")
    sole = mat("SoleOrange", "#e8742c")
    gog = mat("GoggleBrass_metal", "#c9a227")
    lens = mat("GoggleLens_glass", "#7fd6f0")
    mouth = mat("MouthDark", "#5a1e2a")
    cheek = mat("Cheek", "#f29a8a")
    parts = []
    # Torso (hoodie) — spine lower, chest upper.
    parts.append(sphere((0, 0, 0.47), 0.19, (1.0, 0.85, 0.85), hoodie, "spine"))
    parts.append(sphere((0, 0, 0.58), 0.18, (1.05, 0.88, 0.9), hoodie, "chest"))
    parts.append(torus((0, 0.02, 0.66), 0.12, 0.04, hoodie_d, "chest", rot=(math.radians(80), 0, 0)))
    parts.append(cyl((0, -0.155, 0.49), 0.06, 0.02, hoodie_d, "spine", rot=(math.radians(90), 0, 0)))  # pocket
    parts.append(cyl((0, 0, 0.70), 0.05, 0.08, skin, "neck"))
    # Head
    parts.append(sphere((0, 0, 0.90), 0.25, (1.0, 0.95, 0.92), skin, "head", segs=32, rings=18))
    parts.append(sphere((0.24, 0.01, 0.89), 0.06, (0.6, 1, 1), skin, "head"))
    parts.append(sphere((-0.24, 0.01, 0.89), 0.06, (0.6, 1, 1), skin, "head"))
    parts.append(sphere((0, -0.235, 0.86), 0.038, (1, 1, 0.9), skin, "head"))  # nose
    for sx in (-1, 1):
        parts.append(sphere((0.095 * sx, -0.2, 0.92), 0.068, (1, 0.6, 1.25), white, "head"))
        parts.append(sphere((0.09 * sx, -0.245, 0.915), 0.032, (1, 0.5, 1.2), pupil, "head"))
        parts.append(sphere((0.08 * sx, -0.262, 0.935), 0.01, (1, 1, 1), white, "head"))
        # eyelid cap (scaled along bone axis by blink)
        parts.append(sphere((0.095 * sx, -0.205, 0.995), 0.07, (1.02, 0.62, 0.22), skin, "lid." + ("L" if sx > 0 else "R")))
        parts.append(sphere((0.15 * sx, -0.19, 0.84), 0.035, (1, 0.4, 0.7), cheek, "head"))
        # brows
        parts.append(rbox((0.1 * sx, -0.215, 1.03), (0.08, 0.02, 0.022), hair, "head", bevel=0.009, rot=(0, math.radians(-12 * sx), 0)))
    parts.append(smile((0, -0.232, 0.81), 0.06, 0.02, mouth, "jaw", thickness=0.016, curve=0.55))
    # Hair tuft + fringe
    for i, (x, y, z, r, tilt) in enumerate([(0, 0.02, 1.13, 0.07, 0), (0.07, 0.04, 1.11, 0.055, 25), (-0.07, 0.05, 1.11, 0.055, -25), (0.02, 0.1, 1.08, 0.06, 0)]):
        parts.append(cone((x, y, z + 0.05), r, 0.0, 0.16, hair, "hair", rot=(math.radians(-25), math.radians(tilt), 0)))
    parts.append(sphere((0, 0.03, 1.02), 0.235, (1.02, 1.0, 0.55), hair, "hair"))
    # Goggles on forehead
    parts.append(torus((0, 0.0, 1.02), 0.235, 0.018, gog, "goggles", rot=(math.radians(-12), 0, 0), scale=(1.03, 0.97, 1)))
    for sx in (-1, 1):
        parts.append(cyl((0.075 * sx, -0.215, 1.065), 0.055, 0.05, gog, "goggles", rot=(math.radians(78), 0, 0)))
        parts.append(cyl((0.075 * sx, -0.24, 1.07), 0.045, 0.02, lens, "goggles", rot=(math.radians(78), 0, 0)))
    # Arms
    for side, sx in (("L", 1), ("R", -1)):
        parts.append(sphere((0.2 * sx, 0, 0.63), 0.065, (1, 1, 1), hoodie, "upper_arm." + side))
        parts.append(cyl((0.215 * sx, 0, 0.555), 0.055, 0.15, hoodie, "upper_arm." + side, r2=0.05))
        parts.append(torus((0.215 * sx, 0, 0.485), 0.045, 0.015, hoodie_d, "forearm." + side))
        parts.append(cyl((0.215 * sx, 0, 0.43), 0.04, 0.12, skin, "forearm." + side, r2=0.036))
        parts.append(sphere((0.215 * sx, -0.01, 0.345), 0.055, (0.9, 0.8, 1.05), skin, "hand." + side))
        parts.append(sphere((0.19 * sx, -0.045, 0.36), 0.022, (1, 1, 1.3), skin, "hand." + side))  # thumb
        # Legs
        parts.append(cyl((0.085 * sx, 0, 0.36), 0.075, 0.14, shorts, "thigh." + side, r2=0.068))
        parts.append(cyl((0.085 * sx, 0, 0.21), 0.04, 0.17, skin, "shin." + side))
        parts.append(sphere((0.085 * sx, -0.045, 0.075), 0.075, (0.85, 1.45, 0.7), shoe, "foot." + side))
        parts.append(cyl((0.085 * sx, -0.045, 0.025), 0.07, 0.03, sole, "foot." + side, scale=(0.85, 1.45, 1)))
    bones = [
        ("root", (0, 0, 0), (0, 0, 0.15), None),
        ("pelvis", (0, 0, 0.40), (0, 0, 0.46), "root"),
        ("spine", (0, 0, 0.42), (0, 0, 0.55), "pelvis"),
        ("chest", (0, 0, 0.55), (0, 0, 0.68), "spine"),
        ("neck", (0, 0, 0.68), (0, 0, 0.74), "chest"),
        ("head", (0, 0, 0.74), (0, 0, 1.1), "neck"),
        ("jaw", (0, -0.2, 0.84), (0, -0.2, 0.78), "head"),
        ("lid.L", (0.095, -0.2, 0.99), (0.095, -0.2, 0.93), "head"),
        ("lid.R", (-0.095, -0.2, 0.99), (-0.095, -0.2, 0.93), "head"),
        ("hair", (0, 0.02, 1.08), (0, 0.02, 1.2), "head"),
        ("goggles", (0, 0, 1.0), (0, -0.1, 1.05), "head"),
    ]
    for side, sx in (("L", 1), ("R", -1)):
        bones += [
            ("shoulder." + side, (0.06 * sx, 0, 0.64), (0.17 * sx, 0, 0.64), "chest"),
            ("upper_arm." + side, (0.2 * sx, 0, 0.63), (0.215 * sx, 0, 0.49), "shoulder." + side),
            ("forearm." + side, (0.215 * sx, 0, 0.49), (0.215 * sx, 0, 0.37), "upper_arm." + side),
            ("hand." + side, (0.215 * sx, 0, 0.37), (0.215 * sx, 0, 0.3), "forearm." + side),
            ("thigh." + side, (0.085 * sx, 0, 0.42), (0.085 * sx, 0, 0.29), "pelvis"),
            ("shin." + side, (0.085 * sx, 0, 0.29), (0.085 * sx, 0, 0.11), "thigh." + side),
            ("foot." + side, (0.085 * sx, 0, 0.11), (0.085 * sx, -0.12, 0.04), "shin." + side),
        ]
    cfg = {"heavy": False, "stride": 1.0, "arm_out": 0, "twist": 1.0}
    return parts, bones, cfg


def build_defko():
    skin = mat("SkinDefko", "#e9b48a")
    shirt = mat("ShirtYellow", "#f6c945")
    overall = mat("OverallsGreen", "#3e8e41")
    button = mat("ButtonBrass_metal", "#c9a227")
    cap = mat("CapRed", "#d6453b")
    cap_d = mat("CapBrim", "#a8322a")
    boot = mat("BootBrown", "#7a4a2a")
    white = mat("EyeWhite", "#ffffff", rough=0.2)
    pupil = mat("EyePupil", "#2b1d3a", rough=0.2)
    mouth = mat("MouthDark", "#5a1e2a")
    teeth = mat("Teeth", "#fffaf0")
    tongue = mat("Tongue", "#f07a8a")
    brow = mat("BrowBrown", "#5a3420")
    satchel = mat("SatchelLeather", "#b7793f")
    cheek = mat("Cheek", "#f29a8a")
    parts = []
    # Big round torso: shirt upper, overalls lower.
    parts.append(sphere((0, 0, 0.80), 0.37, (1.05, 0.95, 0.95), shirt, "chest", segs=32, rings=18))
    parts.append(sphere((0, 0, 0.62), 0.385, (1.05, 0.96, 0.78), overall, "spine", segs=32, rings=18))
    parts.append(rbox((0, -0.3, 0.82), (0.32, 0.08, 0.22), overall, "chest", bevel=0.04))  # bib
    for sx in (-1, 1):
        parts.append(rbox((0.13 * sx, -0.12, 0.98), (0.07, 0.4, 0.05), overall, "chest", bevel=0.02, rot=(math.radians(-35), 0, 0)))  # straps
        parts.append(sphere((0.12 * sx, -0.345, 0.9), 0.028, (1, 0.5, 1), button, "chest"))
    parts.append(cyl((0, 0, 1.12), 0.12, 0.1, skin, "neck"))
    # Head
    parts.append(sphere((0, -0.01, 1.32), 0.27, (1.05, 0.98, 0.95), skin, "head", segs=32, rings=18))
    parts.append(sphere((0.27, 0.02, 1.32), 0.07, (0.55, 1, 1.1), skin, "head"))
    parts.append(sphere((-0.27, 0.02, 1.32), 0.07, (0.55, 1, 1.1), skin, "head"))
    parts.append(sphere((0, -0.27, 1.3), 0.065, (1.15, 0.9, 0.95), skin, "head"))  # round nose
    for sx in (-1, 1):
        parts.append(sphere((0.1 * sx, -0.215, 1.39), 0.062, (1, 0.6, 1.15), white, "head"))
        parts.append(sphere((0.095 * sx, -0.258, 1.385), 0.03, (1, 0.5, 1.15), pupil, "head"))
        parts.append(sphere((0.085 * sx, -0.272, 1.4), 0.009, (1, 1, 1), white, "head"))
        parts.append(sphere((0.1 * sx, -0.222, 1.457), 0.064, (1.02, 0.6, 0.22), skin, "lid." + ("L" if sx > 0 else "R")))
        # Friendly raised brows (angled up toward the middle-top: happy, not angry)
        parts.append(rbox((0.11 * sx, -0.228, 1.535), (0.1, 0.025, 0.026), brow, "head", bevel=0.01, rot=(0, math.radians(-14 * sx), 0)))
        parts.append(sphere((0.17 * sx, -0.2, 1.24), 0.045, (1, 0.4, 0.7), cheek, "head"))
    # Big friendly open smile: dark mouth + teeth + tongue (on jaw).
    # Wide upturned "D" smile: dark open mouth (lower half-ellipse), teeth on top, tongue.
    parts.append(smile((0, -0.252, 1.235), 0.115, 0.02, mouth, "jaw", thickness=0.03, curve=0.75, arc=170))
    parts.append(sphere((0, -0.238, 1.2), 0.085, (1.15, 0.35, 0.42), mouth, "jaw"))
    parts.append(rbox((0, -0.262, 1.228), (0.15, 0.02, 0.022), teeth, "jaw", bevel=0.008))
    parts.append(sphere((0, -0.262, 1.183), 0.04, (1.2, 0.4, 0.4), tongue, "jaw"))
    # Backwards red cap
    parts.append(sphere((0, 0.0, 1.47), 0.262, (1.04, 1.04, 0.62), cap, "cap"))
    parts.append(cyl((0, 0.27, 1.45), 0.15, 0.025, cap_d, "cap", rot=(math.radians(-8), 0, 0), scale=(1.2, 0.9, 1)))
    parts.append(sphere((0, 0.0, 1.63), 0.03, (1, 1, 1), cap_d, "cap"))
    # Arms (thick) with big hands
    for side, sx in (("L", 1), ("R", -1)):
        parts.append(sphere((0.37 * sx, 0, 0.98), 0.1, (1, 1, 1), shirt, "upper_arm." + side))
        parts.append(cyl((0.4 * sx, 0, 0.86), 0.085, 0.2, shirt, "upper_arm." + side, r2=0.08))
        parts.append(cyl((0.41 * sx, 0, 0.66), 0.075, 0.2, skin, "forearm." + side, r2=0.07))
        parts.append(sphere((0.41 * sx, -0.01, 0.52), 0.11, (0.95, 0.85, 1.0), skin, "hand." + side))
        parts.append(sphere((0.37 * sx, -0.08, 0.55), 0.04, (1, 1, 1.3), skin, "hand." + side))
        # Legs (short and stout)
        parts.append(cyl((0.15 * sx, 0, 0.3), 0.11, 0.18, overall, "thigh." + side, r2=0.1))
        parts.append(cyl((0.15 * sx, 0, 0.16), 0.09, 0.12, overall, "shin." + side))
        parts.append(sphere((0.15 * sx, -0.05, 0.07), 0.11, (0.95, 1.35, 0.72), boot, "foot." + side))
    # Satchel for "unusual objects"
    parts.append(rbox((0.38, 0.12, 0.55), (0.1, 0.24, 0.2), satchel, "satchel", bevel=0.03))
    parts.append(rbox((0.0, -0.05, 0.85), (0.04, 0.72, 0.03), satchel, "satchel", bevel=0.01, rot=(0, math.radians(-42), math.radians(90))))
    bones = [
        ("root", (0, 0, 0), (0, 0, 0.15), None),
        ("pelvis", (0, 0, 0.42), (0, 0, 0.5), "root"),
        ("spine", (0, 0, 0.45), (0, 0, 0.72), "pelvis"),
        ("chest", (0, 0, 0.72), (0, 0, 1.08), "spine"),
        ("neck", (0, 0, 1.08), (0, 0, 1.16), "chest"),
        ("head", (0, 0, 1.16), (0, 0, 1.55), "neck"),
        ("jaw", (0, -0.2, 1.26), (0, -0.2, 1.18), "head"),
        ("lid.L", (0.1, -0.21, 1.45), (0.1, -0.21, 1.39), "head"),
        ("lid.R", (-0.1, -0.21, 1.45), (-0.1, -0.21, 1.39), "head"),
        ("cap", (0, 0, 1.48), (0, 0, 1.62), "head"),
        ("satchel", (0.36, 0.1, 0.7), (0.38, 0.12, 0.5), "spine"),
    ]
    for side, sx in (("L", 1), ("R", -1)):
        bones += [
            ("shoulder." + side, (0.12 * sx, 0, 0.98), (0.33 * sx, 0, 0.98), "chest"),
            ("upper_arm." + side, (0.37 * sx, 0, 0.98), (0.41 * sx, 0, 0.76), "shoulder." + side),
            ("forearm." + side, (0.41 * sx, 0, 0.76), (0.41 * sx, 0, 0.56), "upper_arm." + side),
            ("hand." + side, (0.41 * sx, 0, 0.56), (0.41 * sx, 0, 0.44), "forearm." + side),
            ("thigh." + side, (0.15 * sx, 0, 0.4), (0.15 * sx, 0, 0.22), "pelvis"),
            ("shin." + side, (0.15 * sx, 0, 0.22), (0.15 * sx, 0, 0.1), "thigh." + side),
            ("foot." + side, (0.15 * sx, 0, 0.1), (0.15 * sx, -0.14, 0.04), "shin." + side),
        ]
    cfg = {"heavy": True, "stride": 0.85, "arm_out": 12, "twist": 0.6}
    return parts, bones, cfg


# ---------------------------------------------------------------------------
# Export / preview
# ---------------------------------------------------------------------------

def export_character(cid, builder, author_specific):
    reset_scene()
    _MATS.clear()
    parts, bones, cfg = builder()
    arm = build_armature(cid, bones)
    body = join_and_skin(parts, arm, cid)
    anim = Animator(arm)
    author_shared(anim, cfg)
    author_specific(anim)
    # Rest/default action = idle
    arm.animation_data.action = bpy.data.actions.get("idle")
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
    out_dir = os.path.join(GAME, "assets", "characters", cid)
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, cid + ".glb")
    _active(arm)
    body.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animations=True,
                              export_animation_mode="ACTIONS", export_apply=True, export_yup=True,
                              export_skins=True, export_def_bones=False, export_force_sampling=True,
                              export_frame_range=False, export_anim_slide_to_zero=True)
    blend_dir = os.path.join(GAME, "assets", "source", "blend")
    os.makedirs(blend_dir, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, cid + ".blend"))
    info = {"id": cid, "triangles": tris, "bones": len(arm.data.bones), "actions": sorted(a.name for a in anim.actions), "file": os.path.relpath(path, GAME)}
    render_previews(cid, arm, body)
    return info


def render_previews(cid, arm, body):
    """Workbench renders: portrait + pose sheet."""
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_WORKBENCH"
    scn.display.shading.light = "STUDIO"
    scn.display.shading.color_type = "MATERIAL"
    scn.display.shading.show_cavity = True
    scn.render.film_transparent = True
    scn.render.resolution_x = 512
    scn.render.resolution_y = 512
    h = max((body.matrix_world @ v.co).z for v in body.data.vertices)
    cam_data = bpy.data.cameras.new("Cam")
    cam = bpy.data.objects.new("Cam", cam_data)
    scn.collection.objects.link(cam)
    scn.camera = cam
    shots = os.path.join(GAME, "documentation", "screenshots")
    icons = os.path.join(GAME, "assets", "icons")
    os.makedirs(shots, exist_ok=True)
    os.makedirs(icons, exist_ok=True)
    # Portrait (head close-up, idle pose)
    arm.animation_data.action = bpy.data.actions["idle"]
    scn.frame_set(1)
    head_z = h * 0.8
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = h * 0.62
    cam.location = (0.42, -2.2, head_z)
    cam.rotation_euler = (math.radians(90), 0, math.radians(11))
    scn.render.filepath = os.path.join(icons, "portrait_%s.png" % cid)
    bpy.ops.render.render(write_still=True)
    # Pose sheet frames
    cam_data.ortho_scale = h * 1.6
    cam.location = (1.4, -2.3, h * 0.55)
    cam.rotation_euler = (math.radians(90), 0, math.radians(31))
    poses = ["idle", "run", "jump_apex", "fall", "celebrate", "wave", "carry_idle", "attack"]
    poses += ["double_jump", "grapple_travel", "crawl", "air_dash"] if cid == "caki" else ["slam_descent", "charge", "heavy_push", "companion_launch"]
    tiles = []
    for i, p in enumerate(poses):
        act = bpy.data.actions.get(p)
        if act is None:
            continue
        arm.animation_data.action = act
        f0, f1 = act.frame_range
        scn.frame_set(int((f0 + f1) * 0.5) if p not in ("idle",) else 1)
        fp = os.path.join(os.environ.get("TMPDIR", "/tmp"), "char_%s_%02d.png" % (cid, i))
        scn.render.filepath = fp
        bpy.ops.render.render(write_still=True)
        tiles.append((p, fp))
    try:
        from PIL import Image, ImageDraw
        cols = 6
        rows = (len(tiles) + cols - 1) // cols
        sheet = Image.new("RGBA", (cols * 300, rows * 330 + 40), (40, 34, 52, 255))
        d = ImageDraw.Draw(sheet)
        d.text((12, 10), "%s — proxy character pose sheet (Workbench preview)" % cid, fill=(255, 220, 120, 255))
        for i, (p, fp) in enumerate(tiles):
            im = Image.open(fp).resize((300, 300))
            x, y = (i % cols) * 300, (i // cols) * 330 + 40
            sheet.alpha_composite(im, (x, y))
            d.text((x + 10, y + 302), p, fill=(255, 255, 255, 255))
        sheet.save(os.path.join(shots, "character_%s_poses.png" % cid))
    except Exception as exc:  # pragma: no cover
        print("sheet failed", exc)


def main():
    infos = []
    infos.append(export_character("caki", build_caki, author_caki))
    infos.append(export_character("defko", build_defko, author_defko))
    import json
    with open(os.path.join(GAME, "assets", "characters", "characters_manifest.json"), "w") as f:
        json.dump(infos, f, indent=2)
    for i in infos:
        print("CHARACTER", i["id"], "tris", i["triangles"], "bones", i["bones"], "actions", len(i["actions"]))


if __name__ == "__main__":
    main()
