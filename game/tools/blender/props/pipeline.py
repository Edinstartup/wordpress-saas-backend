"""Build / export / verify / preview pipeline for the prop library."""

import json
import math
import os
import time

import bpy
from mathutils import Vector

from . import core
from .registry import ASSETS, BUDGETS


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def _select_only(objs):
    for o in bpy.context.scene.objects:
        if o is not None:
            o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]


def export_glb(root, path):
    objs = [root] + list(root.children_recursive)
    _select_only(objs)
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_apply=True,
        export_yup=True, export_materials="EXPORT", export_cameras=False,
        export_lights=False, export_extras=False, export_animations=False,
        export_texcoords=True, export_normals=True, export_loglevel=-1)


def build_all(out_dir, blend_path, names=None, log=print):
    reset_scene()
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(os.path.dirname(blend_path), exist_ok=True)
    scene = bpy.context.scene
    lib = bpy.data.collections.new("PropsLibrary")
    scene.collection.children.link(lib)
    cat_colls = {}
    selected = [n for n in ASSETS if names is None or n in names]
    cols = 10
    spacing = 12.0
    results = {}
    for i, name in enumerate(selected):
        info = ASSETS[name]
        t0 = time.time()
        cat = info["category"]
        if cat not in cat_colls:
            c = bpy.data.collections.new("Props_" + cat)
            lib.children.link(c)
            cat_colls[cat] = c
        core.begin(name)
        info["fn"]()
        root = core.finish(name, origin=info["origin"], deform=getattr(info["fn"], "deform", None),
                           target_collection=cat_colls[cat])
        objs = [root] + list(root.children)
        tris = core.tri_count(objs)
        path = os.path.join(out_dir, name + ".glb")
        export_glb(root, path)
        root.location = ((i % cols) * spacing, (i // cols) * spacing, 0)
        results[name] = tris
        log("  built %-28s %6d tris  (%.1fs)" % (name, tris, time.time() - t0))
    # drop the scratch collection, keep everything else editable
    bc = bpy.data.collections.get("_build_parts")
    if bc:
        bpy.data.collections.remove(bc)
    try:
        bpy.context.preferences.filepaths.save_version = 0  # no .blend1 backups
    except Exception:
        pass
    bpy.ops.wm.save_as_mainfile(filepath=blend_path, compress=True)
    return results


# --------------------------------------------------------------------------
# Verification
# --------------------------------------------------------------------------

def _world_bbox(objs):
    pts = []
    for o in objs:
        if o.type != "MESH":
            continue
        mw = o.matrix_world
        for v in o.data.vertices:
            pts.append(mw @ v.co)
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def _setup_render(res):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = False
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.show_object_outline = True
    sh.object_outline_color = (0.12, 0.1, 0.15)
    sh.show_backface_culling = True
    sh.show_specular_highlight = True
    sh.background_type = "VIEWPORT"
    sh.background_color = (0.86, 0.88, 0.92)
    try:
        sc.display.render_aa = "8"
    except Exception:
        pass
    sc.render.image_settings.file_format = "PNG"


def _frame_camera(mn, mx):
    sc = bpy.context.scene
    cam_data = bpy.data.cameras.new("PreviewCam")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("PreviewCam", cam_data)
    sc.collection.objects.link(cam)
    ctr = (mn + mx) / 2
    d = Vector((0.55, -1.0, 0.6)).normalized()  # front-right-above (front = -Y)
    size = (mx - mn).length
    cam.location = ctr + d * (size * 2 + 2)
    rot = (-d).to_track_quat("-Z", "Y")
    cam.rotation_euler = rot.to_euler()
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    xs, ys = [], []
    for x in (mn.x, mx.x):
        for y in (mn.y, mx.y):
            for z in (mn.z, mx.z):
                p = inv @ Vector((x, y, z))
                xs.append(p.x)
                ys.append(p.y)
    w = max(xs) - min(xs)
    h = max(ys) - min(ys)
    cam_data.ortho_scale = max(w, h) * 1.12 + 1e-3
    # centre the projected box
    cx = (max(xs) + min(xs)) / 2
    cy = (max(ys) + min(ys)) / 2
    cam.location = cam.matrix_world @ Vector((cx, cy, 0))
    cam_data.clip_end = size * 10 + 50
    sc.camera = cam


def _origin_marker(size):
    """Small magenta cross at the origin (verification renders only)."""
    m = bpy.data.materials.new("_marker")
    m.diffuse_color = (1, 0, 0.8, 1)
    for i, dims in enumerate([(size, size * 0.08, size * 0.08), (size * 0.08, size, size * 0.08),
                              (size * 0.08, size * 0.08, size)]):
        me = bpy.data.meshes.new("_mk")
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            v.co.x *= dims[0]
            v.co.y *= dims[1]
            v.co.z *= dims[2]
        bm.to_mesh(me)
        me.materials.append(m)
        o = bpy.data.objects.new("_mk", me)
        bpy.context.scene.collection.objects.link(o)


def verify(out_dir, thumb_dir, names=None, res=320, log=print):
    os.makedirs(thumb_dir, exist_ok=True)
    manifest = []
    problems = []
    selected = [n for n in ASSETS if names is None or n in names]
    for name in selected:
        info = ASSETS[name]
        path = os.path.join(out_dir, name + ".glb")
        reset_scene()
        bpy.ops.import_scene.gltf(filepath=path, loglevel=50) if "loglevel" in \
            bpy.ops.import_scene.gltf.get_rna_type().properties.keys() else \
            bpy.ops.import_scene.gltf(filepath=path)
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        tris = 0
        mats = set()
        for o in objs:
            o.data.calc_loop_triangles()
            tris += len(o.data.loop_triangles)
            for m in o.data.materials:
                if m:
                    mats.add(m.name)
                    # workbench colour from the imported principled base colour
                    if m.node_tree:
                        for n in m.node_tree.nodes:
                            if n.type == "BSDF_PRINCIPLED":
                                m.diffuse_color = n.inputs["Base Color"].default_value
                    m.use_backface_culling = False
        mn, mx = _world_bbox(objs)
        dims = mx - mn
        ctr = (mn + mx) / 2
        origin = info["origin"]
        ok_origin = True
        tol = 0.02
        if origin == "ground":
            ok_origin = abs(mn.z) < tol and abs(ctr.x) < tol and abs(ctr.y) < tol
        elif origin == "top":
            ok_origin = abs(mx.z) < tol and abs(ctr.x) < tol and abs(ctr.y) < tol
        elif origin == "center":
            ok_origin = ctr.length < tol
        lo, hi = BUDGETS[info["budget"]]
        ok_budget = tris <= hi
        if not ok_origin:
            problems.append("%s: origin check failed (min %s max %s)" % (name, tuple(round(c, 3) for c in mn), tuple(round(c, 3) for c in mx)))
        if not ok_budget:
            problems.append("%s: %d tris exceeds %s budget %d" % (name, tris, info["budget"], hi))
        children = sorted(o.name for o in bpy.context.scene.objects if o.parent is not None)
        entry = dict(
            name=name, file="%s.glb" % name, triangles=tris,
            # glTF / Godot axes: X width, Y height (up), Z depth (+Z = front)
            dimensions_m=[round(dims.x, 3), round(dims.z, 3), round(dims.y, 3)],
            materials=sorted(mats), category=info["category"], budget=info["budget"],
            budget_max=hi, origin=origin, origin_ok=ok_origin,
        )
        if children:
            entry["child_nodes"] = children
        if info["notes"]:
            entry["notes"] = info["notes"]
        manifest.append(entry)
        # thumbnail
        _setup_render(res)
        _origin_marker(max(dims.x, dims.y, dims.z) * 0.12)
        _frame_camera(mn, mx)
        bpy.context.scene.render.filepath = os.path.join(thumb_dir, name + ".png")
        bpy.ops.render.render(write_still=True)
        log("  verified %-28s %6d tris  dims %.2f x %.2f x %.2f  %s%s" % (
            name, tris, dims.x, dims.y, dims.z, "" if ok_origin else "ORIGIN! ",
            "" if ok_budget else "BUDGET!"))
    return manifest, problems


def contact_sheets(manifest, thumb_dir, out_prefix, per_sheet=40, cols=8, font_path=None):
    from PIL import Image, ImageDraw, ImageFont
    files = []
    tile = 256
    label_h = 34
    font = None
    small = None
    if font_path and os.path.exists(font_path):
        font = ImageFont.truetype(font_path, 17)
        small = ImageFont.truetype(font_path, 13)
    else:
        font = small = ImageFont.load_default()
    for s in range(0, len(manifest), per_sheet):
        chunk = manifest[s:s + per_sheet]
        rows = math.ceil(len(chunk) / cols)
        sheet = Image.new("RGB", (cols * tile, rows * (tile + label_h)), (40, 36, 52))
        d = ImageDraw.Draw(sheet)
        for i, e in enumerate(chunk):
            x = (i % cols) * tile
            y = (i // cols) * (tile + label_h)
            p = os.path.join(thumb_dir, e["name"] + ".png")
            if os.path.exists(p):
                im = Image.open(p).convert("RGB").resize((tile - 4, tile - 4))
                sheet.paste(im, (x + 2, y + 2))
            d.text((x + 6, y + tile - 2), e["name"], fill=(255, 255, 255), font=font)
            dm = e["dimensions_m"]
            d.text((x + 6, y + tile + 16), "%d tris  %.1fx%.1fx%.1fm" % (e["triangles"], dm[0], dm[1], dm[2]),
                   fill=(200, 200, 220), font=small)
        fn = "%s_%d.png" % (out_prefix, s // per_sheet + 1)
        sheet.save(fn)
        files.append(fn)
    return files
