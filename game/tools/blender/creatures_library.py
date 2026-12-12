"""Creature library: procedurally models part-based (unskinned) enemies, bosses and NPCs
for "Caki & Defko: The Broken Dimensions" and exports them as .glb.

Run:  python3 game/tools/blender/creatures_library.py [--only name,name] [--no-render] [--no-export]

Every model = Empty "Root" at the ground point + hierarchy of mesh parts whose origins sit at
their pivots (hips, hinges, axles ...). Rest pose has identity rotations and unit scale so the
game can animate procedurally by rotating/moving named child nodes.

Steps: build -> export .glb -> save editable .blend -> re-import every .glb in a fresh scene to
verify (hierarchy, triangles, bounds, transforms) -> write creatures_manifest.json -> render
preview tiles (Workbench) and compose contact sheets with Pillow.
"""
import argparse
import json
import math
import os
import sys
import tempfile

import bpy
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from creatures import enemies, bosses, npcs  # noqa: E402

GAME = os.path.abspath(os.path.join(HERE, '..', '..'))
OUT_DIRS = {
    'enemy': os.path.join(GAME, 'assets', 'environments', 'enemies'),
    'boss': os.path.join(GAME, 'assets', 'environments', 'bosses'),
    'npc': os.path.join(GAME, 'assets', 'environments', 'npcs'),
}
MANIFEST = os.path.join(GAME, 'assets', 'environments', 'creatures_manifest.json')
BLEND = os.path.join(GAME, 'assets', 'source', 'blend', 'creatures_library.blend')
SHOTS = os.path.join(GAME, 'documentation', 'screenshots')
TMP = os.environ.get('CREATURES_TMP', os.path.join(tempfile.gettempdir(), 'creatures_tiles'))

REQUIRED = {
    'spring_bot': ['Body', 'Eye', 'Spring', 'Foot'],
    'clean_bot': ['Body', 'Head', 'BrushL', 'BrushR', 'Wheel'],
    'flyer_bot': ['Body', 'Propeller', 'Eye', 'ClawL', 'ClawR'],
    'roller_clock': ['Body', 'Face', 'HandHour', 'HandMinute'],
    'candy_blob': ['Body', 'EyeL', 'EyeR', 'Cherry'],
    'mech_plant': ['Pot', 'LegL', 'LegR', 'Stem', 'Head', 'Jaw'],
    'gravity_orb': ['Core', 'RingA', 'RingB', 'Eye'],
    'carnival_puppet': ['Body', 'Head', 'ArmL', 'ArmR', 'LegL', 'LegR', 'Control'],
    'mech_fish': ['Body', 'Tail', 'FinL', 'FinR', 'Jaw'],
    'factory_inspector': ['Body', 'Head', 'Eye', 'ArmL', 'ArmR', 'Clipboard', 'Wheel'],
    'boss_gardening_machine': ['Body', 'Head', 'Eye', 'ArmL', 'ArmR', 'ShearL', 'ShearR', 'Mower',
                               'WheelFL', 'WheelFR', 'WheelBL', 'WheelBR', 'WeakPoint'],
    'boss_chef_bonbon': ['Body', 'Hat', 'Mustache', 'Eyes', 'ArmL', 'ArmR', 'WeakPoint'],
    'boss_gravity_inspector': ['Body', 'Head', 'Monocle', 'ArmL', 'ArmR', 'Stamp', 'RingA', 'RingB', 'WeakPoint'],
    'boss_captain_carousel': ['Base', 'Torso', 'Head', 'Hat', 'ArmL', 'ArmR', 'Cane', 'WeakPoint'],
    'boss_factory_supervisor': ['Body', 'Monitor', 'ArmL', 'ArmR', 'ClawL', 'ClawR', 'WeakPoint'],
    'boss_director_zero': ['Body', 'Head', 'Visor', 'HandL', 'HandR', 'Baton', 'Halo', 'WeakPoint'],
    'npc_professor_skripac': ['Body', 'Head', 'Hair', 'ArmL', 'ArmR', 'LegL', 'LegR'],
    'npc_citizen_a': ['Body', 'Head', 'ArmL', 'ArmR', 'LegL', 'LegR'],
    'npc_citizen_b': ['Body', 'Head', 'ArmL', 'ArmR', 'LegL', 'LegR'],
    'npc_citizen_c': ['Body', 'Head', 'ArmL', 'ArmR', 'LegL', 'LegR'],
    'npc_mayor': ['Body', 'Head', 'ArmL', 'ArmR', 'LegL', 'LegR'],
}
BUDGET = {'enemy': (1500, 6000), 'boss': (6000, 20000), 'npc': (1500, 5000)}
CAT_LABEL = {'enemy': 'enemies', 'boss': 'bosses', 'npc': 'npcs'}


def all_builders():
    return enemies.ALL + bosses.ALL + npcs.ALL


def glb_path(c):
    return os.path.join(OUT_DIRS[c.category], c.name + '.glb')


# --------------------------------------------------------------------------- #
# Build + export
# --------------------------------------------------------------------------- #

def build_and_export(builders, do_export=True):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    built = []
    for fn in builders:
        c = fn()
        c.build_objects()
        bpy.context.view_layer.update()
        print('[build] %-26s parts=%2d tris=%6d' % (c.name, len(c.parts), c.triangles()))
        if do_export:
            os.makedirs(OUT_DIRS[c.category], exist_ok=True)
            bpy.ops.object.select_all(action='DESELECT')
            for ob in c.collection.objects:
                ob.select_set(True)
            bpy.context.view_layer.objects.active = c.root
            bpy.ops.export_scene.gltf(
                filepath=glb_path(c), export_format='GLB', use_selection=True,
                export_apply=True, export_yup=True, export_cameras=False, export_lights=False,
                export_extras=False, export_animations=False)
        # rename so the next creature can reuse clean part names
        for ob in list(c.collection.objects):
            base = ob.name
            ob.name = '%s.%s' % (c.name, base)
            if ob.data is not None:
                ob.data.name = '%s.%s' % (c.name, base)
        built.append(c)
    return built


def save_blend(built):
    # Lay the creatures out in a grid in the .blend so the source file is browsable.
    # (Exports above were done with every Root at the origin.)
    x = 0.0
    for cat in ('enemy', 'boss', 'npc'):
        x = 0.0
        y = {'enemy': 0.0, 'boss': 12.0, 'npc': -5.0}[cat]
        for c in built:
            if c.category != cat:
                continue
            c.root.location = (x, y, 0)
            dims = 2.5 if cat != 'boss' else 10.0
            x += dims
    os.makedirs(os.path.dirname(BLEND), exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
    print('[blend] saved', BLEND)


# --------------------------------------------------------------------------- #
# Verify (fresh scene per file) + render tiles
# --------------------------------------------------------------------------- #

def _world_bbox(objs):
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for ob in objs:
        if ob.type != 'MESH':
            continue
        for v in ob.data.vertices:
            w = ob.matrix_world @ v.co
            mn = Vector((min(mn[i], w[i]) for i in range(3)))
            mx = Vector((max(mx[i], w[i]) for i in range(3)))
    return mn, mx


def _hier(ob, depth=0):
    lines = ['  ' * depth + ob.name]
    for ch in sorted(ob.children, key=lambda o: o.name):
        lines += _hier(ch, depth + 1)
    return lines


def verify_file(name, category, path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    objs = list(bpy.context.scene.objects)
    names = [o.name for o in objs]
    problems = []
    root = bpy.data.objects.get('Root')
    if root is None:
        problems.append('no Root node')
    else:
        if root.type != 'EMPTY':
            problems.append('Root is not an empty')
        if root.matrix_world.translation.length > 1e-4:
            problems.append('Root not at origin')
    tris = 0
    parts = []
    pivots = {}
    for ob in objs:
        if ob.type == 'MESH':
            parts.append(ob.name)
            tris += sum(len(p.vertices) - 2 for p in ob.data.polygons)
            q = ob.matrix_basis.to_quaternion()
            if abs(abs(q.w) - 1.0) > 1e-4:
                problems.append('%s has rest rotation %s' % (ob.name, tuple(round(a, 3) for a in q)))
            s = ob.matrix_basis.to_scale()
            if max(abs(s[i] - 1.0) for i in range(3)) > 1e-4:
                problems.append('%s has scale %s' % (ob.name, tuple(s)))
            # pivot sanity: origin should be within (or near) the part's own bounds
            mn, mx = _world_bbox([ob])
            o = ob.matrix_world.translation
            pad = 0.15 * max((mx - mn).length, 0.2)
            if any(o[i] < mn[i] - pad or o[i] > mx[i] + pad for i in range(3)):
                problems.append('%s pivot %s outside its bounds' % (ob.name, tuple(round(a, 2) for a in o)))
            pivots[ob.name] = [round(a, 3) for a in o]
    missing = [r for r in REQUIRED.get(name, []) if r not in names]
    if missing:
        problems.append('missing parts: %s' % missing)
    mn, mx = _world_bbox(objs)
    dims = mx - mn
    lo, hi = BUDGET[category]
    if not (lo <= tris <= hi):
        problems.append('triangles %d outside budget %d-%d' % (tris, lo, hi))
    if mn.z < -0.02:
        problems.append('geometry below ground (min z %.3f)' % mn.z)
    info = {
        'name': name,
        'file': os.path.relpath(path, GAME).replace(os.sep, '/'),
        'category': category,
        'triangles': tris,
        'dimensions_m': [round(dims.x, 3), round(dims.y, 3), round(dims.z, 3)],
        'parts': sorted(parts),
        'hierarchy': _hier(root) if root else [],
        'pivots': pivots,
        'problems': problems,
    }
    return info


def setup_render(scene, res=480):
    scene.render.engine = 'BLENDER_WORKBENCH'
    sh = scene.display.shading
    sh.light = 'STUDIO'
    sh.color_type = 'MATERIAL'
    sh.show_cavity = True
    sh.cavity_type = 'WORLD'
    sh.show_object_outline = True
    sh.object_outline_color = (0.1, 0.1, 0.12)
    sh.show_specular_highlight = True
    scene.display.render_aa = '8'
    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.film_transparent = False
    world = bpy.data.worlds.new('W')
    world.color = (0.62, 0.66, 0.72)
    scene.world = world
    scene.view_settings.view_transform = 'Standard'


def render_tiles(name, views=(('front', -32, 14), ('back', 148, 14))):
    """Render the currently imported model from several views. Returns tile paths."""
    scene = bpy.context.scene
    setup_render(scene)
    objs = [o for o in scene.objects if o.type == 'MESH']
    mn, mx = _world_bbox(objs)
    ctr = (mn + mx) / 2
    cam_data = bpy.data.cameras.new('Cam')
    cam_data.type = 'ORTHO'
    cam = bpy.data.objects.new('Cam', cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    corners = [Vector((x, y, z)) for x in (mn.x, mx.x) for y in (mn.y, mx.y) for z in (mn.z, mx.z)]
    out = []
    for tag, az, el in views:
        a, e = math.radians(az), math.radians(el)
        # azimuth measured from -Y (front) towards +X
        d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
        cam.location = ctr + d * 40
        cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        bpy.context.view_layer.update()
        inv = cam.matrix_world.inverted()
        pts = [inv @ p for p in corners]
        w = max(p.x for p in pts) - min(p.x for p in pts)
        h = max(p.y for p in pts) - min(p.y for p in pts)
        cam_data.ortho_scale = max(w, h) * 1.12
        cam_data.clip_end = 200
        fp = os.path.join(TMP, '%s_%s.png' % (name, tag))
        scene.render.filepath = fp
        bpy.ops.render.render(write_still=True)
        out.append(fp)
    return out


def contact_sheet(entries, path, cols, title):
    from PIL import Image, ImageDraw, ImageFont
    tile = 360
    pair_w = tile * 2
    label_h = 46
    rows = (len(entries) + cols - 1) // cols
    W = cols * pair_w + (cols + 1) * 10
    H = 60 + rows * (tile + label_h) + (rows + 1) * 10
    sheet = Image.new('RGB', (W, H), (40, 38, 52))
    dr = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
        small = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 16)
    except OSError:
        font = small = ImageFont.load_default()
    dr.text((14, 16), title, fill=(255, 230, 150), font=font)
    for i, e in enumerate(entries):
        r, cidx = divmod(i, cols)
        x0 = 10 + cidx * (pair_w + 10)
        y0 = 60 + 10 + r * (tile + label_h + 10)
        for k, fp in enumerate(e['tiles']):
            im = Image.open(fp).convert('RGB').resize((tile, tile))
            sheet.paste(im, (x0 + k * tile, y0))
        dr.text((x0 + 6, y0 + tile + 4), e['name'], fill=(255, 255, 255), font=font)
        d = e['dimensions_m']
        dr.text((x0 + 6, y0 + tile + 28 - 2), '%d tris   %.2f x %.2f x %.2f m' % (e['triangles'], d[0], d[1], d[2]),
                fill=(200, 200, 215), font=small)
    sheet.save(path)
    print('[sheet]', path)


def main():
    ap = argparse.ArgumentParser()
    argv = sys.argv[1:]
    ap.add_argument('--only', default='')
    ap.add_argument('--no-render', action='store_true')
    ap.add_argument('--no-export', action='store_true')
    ap.add_argument('--no-blend', action='store_true')
    args = ap.parse_args(argv)
    builders = all_builders()
    if args.only:
        wanted = set(args.only.split(','))
        builders = [b for b in builders if b.__name__ in wanted]
    full_run = not args.only
    built = build_and_export(builders, do_export=not args.no_export)
    meta = [(c.name, c.category, glb_path(c), c.notes) for c in built]
    if full_run and not args.no_blend:
        save_blend(built)
    if args.no_export:
        return
    os.makedirs(TMP, exist_ok=True)
    results = []
    for name, cat, path, notes in meta:
        info = verify_file(name, cat, path)
        info['notes'] = notes
        if not args.no_render:
            info['tiles'] = render_tiles(name)
        results.append(info)
        print('[verify] %-26s tris=%6d dims=%s parts=%d %s' % (
            name, info['triangles'], info['dimensions_m'], len(info['parts']),
            ('PROBLEMS: ' + '; '.join(info['problems'])) if info['problems'] else 'OK'))
        for line in info['hierarchy']:
            print('           ' + line)
    if full_run:
        manifest = [{k: r[k] for k in ('name', 'file', 'category', 'triangles', 'dimensions_m', 'parts')}
                    for r in results]
        for m, r in zip(manifest, results):
            m['hierarchy'] = r['hierarchy']
            m['pivots'] = r['pivots']
            m['notes'] = r['notes']
        with open(MANIFEST, 'w') as f:
            json.dump(manifest, f, indent=2)
        print('[manifest]', MANIFEST)
    if not args.no_render:
        os.makedirs(SHOTS, exist_ok=True)
        suffix = '' if full_run else '_partial'
        for cat, cols in (('enemy', 4), ('boss', 3), ('npc', 3)):
            ents = [r for r in results if r['category'] == cat]
            if ents:
                folder = SHOTS if full_run else TMP
                contact_sheet(ents, os.path.join(folder, 'creatures_contact_sheet_%s%s.png' % (CAT_LABEL[cat], suffix)),
                              cols, 'Creatures - %s (front 3/4 | back 3/4)' % CAT_LABEL[cat])


if __name__ == '__main__':
    main()
