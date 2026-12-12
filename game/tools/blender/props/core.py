"""Core modelling toolkit for the procedural prop library.

Everything here is plain bpy/bmesh (no operators except the glTF exporter),
so it runs headless with the `bpy` Python module.

Conventions (see documentation/ART_STYLE.md):
  * 1 unit = 1 m, Z up inside Blender (exported +Y up by glTF).
  * Front of every asset faces Blender -Y.
  * Origin at bottom centre unless an asset declares another origin mode.
  * Materials are Principled BSDF called M_<Name>[_emit|_glass|_metal].

Usage inside an asset function:

    def tree(ctx):
        cyl(0.2, 2.0, (0, 0, 0), "M_Bark")
        ico(1.0, (0, 0, 2.5), "M_LeafLight", jitter=0.15)

The registry (`asset` decorator) wraps begin()/finish() around the function.
"""

import math
import random
import zlib

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise

# --------------------------------------------------------------------------
# Palette / materials
# --------------------------------------------------------------------------

PALETTE = {
    # Workshop / nature
    "M_LeafLight": "#5DBB4C", "M_LeafDark": "#3E8E41", "M_Grass": "#7BC950",
    "M_GrassDark": "#58A33A", "M_Moss": "#6FAE3E",
    "M_WoodWarm": "#B7793F", "M_WoodDark": "#8A5A2B", "M_Bark": "#7A4E2A",
    "M_BarkDark": "#5E3B20",
    "M_Copper_metal": "#C87533", "M_PetalPink": "#F27BA9", "M_PetalWhite": "#FFF6EA",
    "M_FlowerYellow": "#FFD35C", "M_Water_glass": "#5EC8E5", "M_WaterFoam": "#DDF6FF",
    "M_StoneGrey": "#A39B93", "M_StoneDark": "#7A736D", "M_StoneLight": "#C9C0B5",
    "M_MushroomRed": "#E8473F", "M_MushroomOrange": "#F39A3D", "M_MushroomStem": "#F6E8CF",
    "M_SpotWhite": "#FFFDF5", "M_Rope": "#D9BE85",
    # Hub / festival town
    "M_RoofTerracotta": "#E2725B", "M_RoofDark": "#B95441", "M_WallCream": "#F3E3C3",
    "M_Teal": "#2FA4A9", "M_TealDark": "#1F7C80", "M_SunnyYellow": "#F6C945",
    "M_Cobble": "#B9A58F", "M_CobbleDark": "#957F69", "M_WindowGlow_emit": "#FFE19A",
    "M_DoorBlue": "#3F78B5", "M_FabricRed": "#E63946", "M_FabricCream": "#FFF1DA",
    "M_Paper": "#FBF3DF", "M_BookBlue": "#3F6FB5", "M_BookGreen": "#4C9A5A",
    "M_BookPurple": "#8257B5", "M_Iron_metal": "#4A4656", "M_Steel_metal": "#6E6A7C",
    "M_Brass_metal": "#C9A227", "M_Gold_metal": "#FFC94A", "M_BulbWarm_emit": "#FFE066",
    "M_RubberDark": "#33303A", "M_Black": "#26222C",
    # Gameplay
    "M_SparkGold_emit": "#FFD447", "M_SparkWhite_emit": "#FFF7D6",
    "M_TicketRed": "#D93A3A", "M_CoreViolet_emit": "#8E6CFF", "M_CoreCyan_emit": "#59F0FF",
    "M_HeartRed": "#EE3E55", "M_HeartPink": "#FF9DB0", "M_Pearl": "#F4F0FF",
    "M_Violet": "#8E6CFF", "M_GemTeal_emit": "#3FE0C5", "M_Arrow_emit": "#FFB21A",
    "M_PlateGreen_emit": "#7CF26A",
    # Candy
    "M_CandyPink": "#FFB3C8", "M_CandyMint": "#A8E6CF", "M_CandyLavender": "#C9B6F2",
    "M_Chocolate": "#6B3E26", "M_ChocolateLight": "#8C5638", "M_Biscuit": "#E8B96A",
    "M_Cream": "#FFF4E0", "M_Cloud": "#FFFFFF", "M_CandyRed": "#F04A5E",
    # City
    "M_CityIndigo": "#2E2A5A", "M_CityIndigoLight": "#433D7A", "M_NeonMagenta_emit": "#FF4FD8",
    "M_NeonCyan_emit": "#3EF2FF", "M_NeonLime_emit": "#C6FF4A", "M_LilacConcrete": "#8C86A8",
    "M_CityGold_metal": "#FFC94A", "M_CityRock": "#5E587E",
    # Carnival / underwater
    "M_Turquoise": "#2EC4B6", "M_DeepBlue": "#1B6CA8", "M_Coral": "#FF7F6B",
    "M_Sand": "#F2D6A2", "M_CarnivalRed": "#E63946", "M_BulbYellow_emit": "#FFE066",
    "M_White": "#FBF7F0", "M_CoralPurple": "#B260C8",
    # Factory
    "M_FactoryPurple": "#3B2350", "M_FactoryPurpleLight": "#5A3A78",
    "M_EnergyOrange_emit": "#FF8C1A", "M_Soot": "#2A2230", "M_Warning": "#F2C94C",
    "M_Brick": "#9A4B3C", "M_HeartCore_emit": "#FF5A7A", "M_Glass_glass": "#BFEFFF", "M_TubeGlass_glass": "#FFD9A8", "M_ClockFace": "#F4E9D0",
}


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(h, linear=True):
    h = h.lstrip("#")
    rgb = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    if linear:
        rgb = [srgb_to_linear(c) for c in rgb]
    return (rgb[0], rgb[1], rgb[2], 1.0)


# Thin sheet materials rendered double-sided (flags, petals, paper, leaves...)
DOUBLE_SIDED = {"M_FabricRed", "M_FabricCream", "M_Paper", "M_Water_glass", "M_TicketRed",
                "M_LeafLight", "M_LeafDark", "M_PetalWhite", "M_PetalPink", "M_Grass",
                "M_GrassDark", "M_Teal", "M_SunnyYellow", "M_CandyPink", "M_CandyMint",
                "M_TubeGlass_glass", "M_WaterFoam"}


def get_mat(name):
    """Get or create a palette material. Name suffix decides the shading kind."""
    m = bpy.data.materials.get(name)
    if m:
        return m
    if name not in PALETTE:
        raise KeyError("Material %s not in palette" % name)
    col = hex_rgba(PALETTE[name])
    m = bpy.data.materials.new(name)
    m.use_nodes = True if hasattr(m, "use_nodes") else None
    bsdf = None
    for n in m.node_tree.nodes:
        if n.type == "BSDF_PRINCIPLED":
            bsdf = n
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Roughness"].default_value = 0.55
    bsdf.inputs["Metallic"].default_value = 0.0
    if name.endswith("_metal"):
        bsdf.inputs["Metallic"].default_value = 0.6
        bsdf.inputs["Roughness"].default_value = 0.35
    elif name.endswith("_emit"):
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = 2.0
    elif name.endswith("_glass"):
        bsdf.inputs["Alpha"].default_value = 0.55
        bsdf.inputs["Roughness"].default_value = 0.1
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    m.diffuse_color = col  # viewport / workbench colour
    m.use_backface_culling = name not in DOUBLE_SIDED
    return m


# --------------------------------------------------------------------------
# Build state
# --------------------------------------------------------------------------

class _State:
    parts = []          # list of (obj, child_name or None)
    coll = None
    rng = random.Random(0)
    name = ""
    child = None        # current child group name


S = _State()


def rng():
    return S.rng


def seed_for(name):
    return zlib.crc32(name.encode("utf8")) & 0xFFFFFFFF


def build_collection():
    c = bpy.data.collections.get("_build_parts")
    if c is None:
        c = bpy.data.collections.new("_build_parts")
        bpy.context.scene.collection.children.link(c)
    return c


def begin(name):
    S.parts = []
    S.name = name
    S.child = None
    S.rng = random.Random(seed_for(name))
    S.coll = build_collection()


class child_group:
    """Context manager: parts created inside become a separate named child object."""

    def __init__(self, name):
        self.name = name

    def __enter__(self):
        self.prev = S.child
        S.child = self.name

    def __exit__(self, *a):
        S.child = self.prev


def _rot_matrix(rot):
    if rot is None:
        return Matrix.Identity(4)
    if isinstance(rot, Matrix):
        return rot.to_4x4()
    return Euler([math.radians(a) for a in rot], "XYZ").to_matrix().to_4x4()


def _finalize_bm(bm, recalc=True):
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])


def make_part(bm, mat, loc=(0, 0, 0), rot=None, bevel=0.0, segs=2, bevel_angle=40,
              sub=0, smooth=35, recalc=True, name="part", jitter=0.0, jitter_scale=1.0,
              weld=False, solid=0.0):
    """Turn a bmesh into a scene object part registered for the current asset."""
    if jitter > 0:
        off = Vector((S.rng.uniform(-50, 50), S.rng.uniform(-50, 50), S.rng.uniform(-50, 50)))
        for v in bm.verts:
            n = noise.noise_vector(v.co * jitter_scale + off)
            v.co += n * jitter
    if weld:
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    _finalize_bm(bm, recalc)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(get_mat(mat))
    ob = bpy.data.objects.new(name, me)
    S.coll.objects.link(ob)
    ob.matrix_world = Matrix.Translation(Vector(loc)) @ _rot_matrix(rot)
    if bevel > 0:
        md = ob.modifiers.new("Bevel", "BEVEL")
        md.width = bevel
        md.segments = segs
        md.limit_method = "ANGLE"
        md.angle_limit = math.radians(bevel_angle)
        md.use_clamp_overlap = True
    if solid > 0:
        md = ob.modifiers.new("Solidify", "SOLIDIFY")
        md.thickness = solid
        md.offset = 0.0
    if sub > 0:
        md = ob.modifiers.new("Subsurf", "SUBSURF")
        md.levels = sub
        md.render_levels = sub
    ob["smooth_angle"] = smooth
    S.parts.append((ob, S.child))
    return ob


# --------------------------------------------------------------------------
# Primitive builders.  All sizes are baked into the mesh (object scale stays 1).
# --------------------------------------------------------------------------

def box(sx, sy, sz, loc=(0, 0, 0), mat="M_WoodWarm", bevel=0.04, segs=2, rot=None,
        base=True, taper=None, **kw):
    """Box. `loc` is the bottom centre when base=True. taper=(fx,fy) scales the top."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        top = v.co.z > 0
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
        if base:
            v.co.z += sz / 2
        if taper and top:
            v.co.x *= taper[0]
            v.co.y *= taper[1]
    bevel = min(bevel, 0.45 * min(sx, sy, sz))
    return make_part(bm, mat, loc, rot, bevel=bevel, segs=segs, **kw)


def cyl(r, h, loc=(0, 0, 0), mat="M_WoodWarm", verts=16, r2=None, bevel=0.03, segs=2,
        rot=None, cap=True, **kw):
    """Cylinder / cone from local z=0 to z=h (base at loc)."""
    bm = bmesh.new()
    r2 = r if r2 is None else r2
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=verts,
                          radius1=r, radius2=max(r2, 0.0), depth=h)
    for v in bm.verts:
        v.co.z += h / 2
    if r2 <= 0.0:
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    bevel = min(bevel, 0.45 * min(h, max(r, 1e-3)))
    return make_part(bm, mat, loc, rot, bevel=bevel, segs=segs, recalc=cap, **kw)


def sphere(r, loc=(0, 0, 0), mat="M_LeafLight", seg=16, rings=10, scale=(1, 1, 1),
           rot=None, **kw):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    for v in bm.verts:
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
    return make_part(bm, mat, loc, rot, **kw)


def ico(r, loc=(0, 0, 0), mat="M_LeafLight", sub=2, scale=(1, 1, 1), rot=None,
        jitter=0.0, jscale=1.5, flatten_bottom=None, **kw):
    """Icosphere blob, optionally noise-jittered (seeded) and flattened at the bottom."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=r)  # sub=1 -> 80 faces
    off = Vector((S.rng.uniform(-50, 50), S.rng.uniform(-50, 50), S.rng.uniform(-50, 50)))
    for v in bm.verts:
        if jitter > 0:
            d = noise.noise(v.co * (jscale / max(r, 0.05)) + off)
            v.co *= 1.0 + d * jitter
        v.co.x *= scale[0]
        v.co.y *= scale[1]
        v.co.z *= scale[2]
        if flatten_bottom is not None and v.co.z < flatten_bottom:
            v.co.z = flatten_bottom + (v.co.z - flatten_bottom) * 0.15
    return make_part(bm, mat, loc, rot, **kw)


def lathe(profile, loc=(0, 0, 0), mat="M_WoodWarm", segs=20, rot=None, cap=True,
          rfunc=None, **kw):
    """Revolve a (radius, z) profile listed bottom -> top around local Z.

    rfunc(angle, z, r) -> r allows scalloping / wobbles.
    A radius of 0 creates a pole vertex.
    """
    bm = bmesh.new()
    rings = []
    for (r, z) in profile:
        if r <= 1e-6:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            ring = []
            for i in range(segs):
                a = 2 * math.pi * i / segs
                rr = rfunc(a, z, r) if rfunc else r
                ring.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z)))
            rings.append(ring)
    for ra, rb in zip(rings[:-1], rings[1:]):
        if len(ra) == 1 and len(rb) == 1:
            continue
        if len(ra) == 1:
            for i in range(segs):
                bm.faces.new((ra[0], rb[i], rb[(i + 1) % segs]))
        elif len(rb) == 1:
            for i in range(segs):
                bm.faces.new((ra[(i + 1) % segs], ra[i], rb[0]))
        else:
            for i in range(segs):
                j = (i + 1) % segs
                bm.faces.new((ra[i], ra[j], rb[j], rb[i]))
    if cap:
        if len(rings[0]) > 1:
            bm.faces.new(list(reversed(rings[0])))
        if len(rings[-1]) > 1:
            bm.faces.new(rings[-1])
    closed = cap or (len(rings[0]) == 1 and len(rings[-1]) == 1)
    return make_part(bm, mat, loc, rot, recalc=closed, **kw)


def prism(pts, depth, loc=(0, 0, 0), mat="M_WoodWarm", rot=None, bevel=0.0, segs=2, **kw):
    """Extrude a 2D outline [(x, z), ...] (counter-clockwise seen from front, -Y)
    along Y, centred on y=0."""
    bm = bmesh.new()
    front = [bm.verts.new((x, -depth / 2, z)) for (x, z) in pts]
    back = [bm.verts.new((x, depth / 2, z)) for (x, z) in pts]
    n = len(pts)
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[j], front[i], back[i], back[j]))
    return make_part(bm, mat, loc, rot, bevel=bevel, segs=segs, **kw)


def ring_prism(outer, inner, depth, loc=(0, 0, 0), mat="M_Steel_metal", rot=None,
               bevel=0.0, segs=2, closed=True, **kw):
    """Outline with a hole; outer/inner are equal-length [(x, z)] loops."""
    bm = bmesh.new()
    n = len(outer)
    of = [bm.verts.new((x, -depth / 2, z)) for (x, z) in outer]
    ob_ = [bm.verts.new((x, depth / 2, z)) for (x, z) in outer]
    inf = [bm.verts.new((x, -depth / 2, z)) for (x, z) in inner]
    inb = [bm.verts.new((x, depth / 2, z)) for (x, z) in inner]
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        bm.faces.new((of[i], of[j], inf[j], inf[i]))
        bm.faces.new((ob_[j], ob_[i], inb[i], inb[j]))
        bm.faces.new((of[j], of[i], ob_[i], ob_[j]))
        bm.faces.new((inf[i], inf[j], inb[j], inb[i]))
    if not closed:
        bm.faces.new((of[0], inf[0], inb[0], ob_[0]))
        bm.faces.new((of[-1], ob_[-1], inb[-1], inf[-1]))
    return make_part(bm, mat, loc, rot, bevel=bevel, segs=segs, **kw)


def torus(R, r, loc=(0, 0, 0), mat="M_Steel_metal", seg=24, mseg=8, rot=None,
          arc=2 * math.pi, scale_minor=(1, 1), **kw):
    """Torus in the local XY plane (axis Z). arc < 2pi gives an open, capped bend."""
    bm = bmesh.new()
    full = arc >= 2 * math.pi - 1e-6
    nseg = seg if full else seg + 1
    rings = []
    for i in range(nseg):
        a = arc * i / seg
        c = Vector((math.cos(a) * R, math.sin(a) * R, 0))
        out = Vector((math.cos(a), math.sin(a), 0))
        ring = []
        for k in range(mseg):
            b = 2 * math.pi * k / mseg
            p = c + out * (math.cos(b) * r * scale_minor[0]) + Vector((0, 0, math.sin(b) * r * scale_minor[1]))
            ring.append(bm.verts.new(p))
        rings.append(ring)
    pairs = list(zip(rings[:-1], rings[1:]))
    if full:
        pairs.append((rings[-1], rings[0]))
    for ra, rb in pairs:
        for k in range(mseg):
            l = (k + 1) % mseg
            bm.faces.new((ra[k], rb[k], rb[l], ra[l]))
    if not full:
        bm.faces.new(rings[0])
        bm.faces.new(list(reversed(rings[-1])))
    return make_part(bm, mat, loc, rot, **kw)


def tube(points, r, mat="M_WoodWarm", segs=8, radii=None, caps=True, closed=False,
         loc=(0, 0, 0), rot=None, flat=1.0, **kw):
    """Sweep a circle along a polyline. radii: per-point radius list (or callable t->r).
    flat < 1 squashes the profile (ribbon-like)."""
    pts = [Vector(p) for p in points]
    n = len(pts)
    if callable(radii):
        rad = [radii(i / max(n - 1, 1)) for i in range(n)]
    elif radii is None:
        rad = [r] * n
    else:
        rad = list(radii)
    tans = []
    for i in range(n):
        if closed:
            t = pts[(i + 1) % n] - pts[i - 1]
        elif i == 0:
            t = pts[1] - pts[0]
        elif i == n - 1:
            t = pts[-1] - pts[-2]
        else:
            t = (pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()
        tans.append(t.normalized())
    # parallel transport frame
    up = Vector((0, 0, 1)) if abs(tans[0].z) < 0.9 else Vector((1, 0, 0))
    nrm = tans[0].cross(up).normalized()
    bm = bmesh.new()
    rings = []
    for i in range(n):
        if i > 0:
            axis = tans[i - 1].cross(tans[i])
            if axis.length > 1e-6:
                ang = tans[i - 1].angle(tans[i])
                nrm = (Matrix.Rotation(ang, 3, axis.normalized()) @ nrm)
        bin_ = tans[i].cross(nrm).normalized()
        ring = []
        for k in range(segs):
            a = 2 * math.pi * k / segs
            rr = rad[i]
            p = pts[i] + nrm * math.cos(a) * rr + bin_ * math.sin(a) * rr * flat
            ring.append(bm.verts.new(p))
        rings.append(ring)
    pairs = list(zip(rings[:-1], rings[1:]))
    if closed:
        pairs.append((rings[-1], rings[0]))
    for ra, rb in pairs:
        for k in range(segs):
            l = (k + 1) % segs
            bm.faces.new((ra[k], ra[l], rb[l], rb[k]))
    if caps and not closed:
        if rad[0] > 1e-5:
            bm.faces.new(list(reversed(rings[0])))
        else:
            bmesh.ops.pointmerge(bm, verts=rings[0], merge_co=pts[0])
        if rad[-1] > 1e-5:
            bm.faces.new(rings[-1])
        else:
            bmesh.ops.pointmerge(bm, verts=rings[-1], merge_co=pts[-1])
    return make_part(bm, mat, loc, rot, **kw)


# --------------------------------------------------------------------------
# 2D outline helpers
# --------------------------------------------------------------------------

def circle_pts(r, n=24, cx=0.0, cz=0.0, start=0.0, sx=1.0, sz=1.0):
    return [(cx + math.cos(start + 2 * math.pi * i / n) * r * sx,
             cz + math.sin(start + 2 * math.pi * i / n) * r * sz) for i in range(n)]


def heart_pts(size=1.0, n=40):
    """Heart outline, width ~size, bottom tip at z=0."""
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x, z))
    minz = min(p[1] for p in pts)
    w = max(p[0] for p in pts) - min(p[0] for p in pts)
    s = size / w
    pts = [(x * s, (z - minz) * s) for (x, z) in pts]
    # ensure CCW seen from front (x right, z up)
    area = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    if area < 0:
        pts.reverse()
    return pts


def star_pts(r_out, r_in, points=5, start=math.pi / 2):
    pts = []
    for i in range(points * 2):
        a = start + math.pi * i / points
        r = r_out if i % 2 == 0 else r_in
        pts.append((math.cos(a) * r, math.sin(a) * r))
    return pts


def gear_pts(teeth, r_root, r_tip, tooth_frac=0.45):
    """Gear outline (4 pts per tooth)."""
    pts = []
    step = 2 * math.pi / teeth
    tw = step * tooth_frac
    for i in range(teeth):
        a0 = i * step
        pts.append((math.cos(a0) * r_root, math.sin(a0) * r_root))
        a1 = a0 + (step - tw) / 2 + tw * 0.1
        pts.append((math.cos(a1) * r_tip, math.sin(a1) * r_tip))
        a2 = a0 + (step + tw) / 2 - tw * 0.1
        pts.append((math.cos(a2) * r_tip, math.sin(a2) * r_tip))
        a3 = a0 + step - (step - tw) * 0.25
        pts.append((math.cos(a3) * r_root, math.sin(a3) * r_root))
    return pts


def arc_pts(r, a0, a1, n, cx=0.0, cz=0.0):
    return [(cx + math.cos(a0 + (a1 - a0) * i / (n - 1)) * r,
             cz + math.sin(a0 + (a1 - a0) * i / (n - 1)) * r) for i in range(n)]


def catenary(p0, p1, sag, n=16):
    p0, p1 = Vector(p0), Vector(p1)
    out = []
    for i in range(n):
        t = i / (n - 1)
        p = p0.lerp(p1, t)
        p.z -= sag * 4 * t * (1 - t)
        out.append(p)
    return out


# --------------------------------------------------------------------------
# Finish: apply modifiers, smooth/sharp, join, set origin
# --------------------------------------------------------------------------

def _eval_mesh(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev)
    me.transform(ob.matrix_world)
    if ob.matrix_world.determinant() < 0:
        me.flip_normals()
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(ob.get("smooth_angle", 35)))
    return me


def _merge(meshes, name):
    mats = []
    bm = bmesh.new()
    for me in meshes:
        idx_map = []
        for m in me.materials:
            if m.name not in [x.name for x in mats]:
                mats.append(m)
            idx_map.append([x.name for x in mats].index(m.name))
        if idx_map:
            for p in me.polygons:
                p.material_index = idx_map[p.material_index]
        bm.from_mesh(me)
    out = bpy.data.meshes.new(name)
    bm.to_mesh(out)
    bm.free()
    for m in mats:
        out.materials.append(m)
    return out


def finish(name, origin="ground", deform=None, target_collection=None):
    """Bake the current parts into a root object (+ named child objects)."""
    groups = {}
    for ob, child in S.parts:
        groups.setdefault(child, []).append(_eval_mesh(ob))
    merged = {k: _merge(v, name if k is None else k) for k, v in groups.items()}
    for v in groups.values():
        for me in v:
            bpy.data.meshes.remove(me)
    for ob, _ in S.parts:
        me = ob.data
        bpy.data.objects.remove(ob)
        if me.users == 0:
            bpy.data.meshes.remove(me)
    S.parts = []
    if deform:
        for me in merged.values():
            for v in me.vertices:
                v.co = deform(v.co.copy())
            me.update()
    # bounding box of everything
    allco = [v.co for me in merged.values() for v in me.vertices]
    mn = Vector((min(c.x for c in allco), min(c.y for c in allco), min(c.z for c in allco)))
    mx = Vector((max(c.x for c in allco), max(c.y for c in allco), max(c.z for c in allco)))
    ctr = (mn + mx) / 2
    if origin == "ground":
        off = Vector((ctr.x, ctr.y, mn.z))
    elif origin == "top":
        off = Vector((ctr.x, ctr.y, mx.z))
    elif origin == "center":
        off = ctr
    elif origin == "ground_xy0":  # keep modelled x/y, ground z
        off = Vector((0, 0, mn.z))
    else:  # "custom": as modelled
        off = Vector((0, 0, 0))
    coll = target_collection or bpy.context.scene.collection
    root_me = merged.get(None)
    if root_me is None:
        root_me = bpy.data.meshes.new(name)
    root_me.transform(Matrix.Translation(-off))
    root = bpy.data.objects.new(name, root_me)
    coll.objects.link(root)
    for k, me in merged.items():
        if k is None:
            continue
        me.transform(Matrix.Translation(-off))
        c = Vector((0, 0, 0))
        for v in me.vertices:
            c += v.co
        c /= max(len(me.vertices), 1)
        bb_mn = Vector((min(v.co.x for v in me.vertices), min(v.co.y for v in me.vertices), min(v.co.z for v in me.vertices)))
        bb_mx = Vector((max(v.co.x for v in me.vertices), max(v.co.y for v in me.vertices), max(v.co.z for v in me.vertices)))
        c = (bb_mn + bb_mx) / 2
        me.transform(Matrix.Translation(-c))
        ch = bpy.data.objects.new(k, me)
        coll.objects.link(ch)
        ch.parent = root
        ch.location = c
    for me in list(merged.values()) + [root_me]:
        me.validate()
        me.update()
    return root


def tri_count(objs):
    t = 0
    for ob in objs:
        if ob.type != "MESH":
            continue
        for p in ob.data.polygons:
            t += len(p.vertices) - 2
    return t


def spline(points, n=6):
    """Catmull-Rom interpolate a polyline (n samples per segment)."""
    p = [Vector(x) for x in points]
    if len(p) < 3:
        return p
    ext = [p[0] + (p[0] - p[1])] + p + [p[-1] + (p[-1] - p[-2])]
    out = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 +
                              (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(p[-1])
    return out


def align_z(normal):
    """Rotation matrix whose local +Z points along `normal`."""
    return Vector(normal).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()


def mrot(rx=0.0, ry=0.0, rz=0.0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ").to_matrix().to_4x4()


def sheet(rows, mat, recalc=False, **kw):
    """Grid surface from a list of rows of points (each row same length)."""
    bm = bmesh.new()
    vs = [[bm.verts.new(Vector(p)) for p in row] for row in rows]
    for i in range(len(vs) - 1):
        for j in range(len(vs[i]) - 1):
            bm.faces.new((vs[i][j], vs[i][j + 1], vs[i + 1][j + 1], vs[i + 1][j]))
    return make_part(bm, mat, recalc=recalc, **kw)


def leaf(p0, direction, length, width, mat="M_LeafLight", up=(0, 0, 1), curl=0.15, segs=6):
    """Flat cartoon leaf: a flattened tube bulging in the middle."""
    d = Vector(direction).normalized()
    upv = Vector(up)
    side = d.cross(upv)
    if side.length < 1e-4:
        side = Vector((1, 0, 0))
    bend = side.cross(d).normalized()
    pts = []
    for i in range(6):
        t = i / 5
        pts.append(Vector(p0) + d * length * t + bend * (-curl * length * t * t))
    return tube(pts, width, mat, segs=segs, radii=lambda t: width * math.sin(math.pi * min(max(t, 0.02), 0.98)) ** 0.8,
                flat=0.22, smooth=60)
