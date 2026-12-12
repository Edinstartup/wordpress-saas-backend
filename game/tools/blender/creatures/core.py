"""Core helpers for the part-based creature library.

Conventions (see documentation/ART_STYLE.md):
  * 1 unit = 1 m, Z up in Blender (exported as +Y up glTF), front faces -Y.
  * Every creature = Empty "Root" at the ground point + a hierarchy of mesh parts.
  * Geometry is authored in *creature space* (Root at the origin) and every part
    gets its object origin at its pivot. Rest-pose rotations are identity and
    scale is 1, so Godot can animate from identity.
"""
import math
import bmesh
import bpy
from mathutils import Matrix, Vector, Euler

# --------------------------------------------------------------------------- #
# Materials
# --------------------------------------------------------------------------- #

def hex_rgb(h):
    h = h.lstrip('#')
    srgb = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb]
    return (*lin, 1.0)


# name -> hex. Suffix rules: _emit emissive, _glass translucent, _metal metallic 0.6
PALETTE = {
    # generic
    'M_EyeWhite': '#FFFFFF', 'M_EyePupil': '#15121C', 'M_EyeHighlight': '#FFFFFF',
    'M_MouthDark': '#3A1A24', 'M_Tongue': '#F07A8A', 'M_Rubber': '#2C2833',
    'M_Steel_metal': '#9A97A8', 'M_SteelDark_metal': '#5E5A6C', 'M_Chrome_metal': '#D6D9E2',
    'M_Brass_metal': '#C9A227', 'M_Copper_metal': '#C87533', 'M_GoldTrim_metal': '#FFC94A',
    'M_Black': '#22202A', 'M_White': '#F7F5F0', 'M_Cream': '#FFF4E0',
    # skin / hair / cloth
    'M_SkinLight': '#F6C9A4', 'M_SkinTan': '#D9A066', 'M_SkinDeep': '#9A6440',
    'M_Blush': '#F28B8B', 'M_HairWhite': '#F2F0EA', 'M_HairBrown': '#7A4A2A', 'M_HairGrey': '#B9B6B0',
    'M_HairGinger': '#C4642D',
    'M_LabCoat': '#F2F4F7', 'M_Stain': '#7BC950', 'M_StainB': '#C9B6F2', 'M_Leather': '#8A5A2B',
    'M_ClothTeal': '#2FA4A9', 'M_ClothRed': '#E63946', 'M_ClothYellow': '#F6C945',
    'M_ClothBlue': '#3A6FB8', 'M_ClothNavy': '#2E3A5A', 'M_ClothGreen': '#5DBB4C',
    'M_ClothBrown': '#8A5A2B', 'M_ClothPurple': '#5A3A78', 'M_ClothOlive': '#7C7A3A',
    'M_ClothPink': '#FFB3C8', 'M_ClothTerracotta': '#E2725B', 'M_Shoe': '#4A3428',
    'M_Denim': '#4C6FA0', 'M_Sash': '#C8102E',
    # enemies
    'M_RobotOrange': '#FF8C1A', 'M_RobotYellow': '#F6C945', 'M_RobotTeal': '#2FA4A9',
    'M_RobotMint': '#A8E6CF', 'M_RobotPurple': '#7A55B0', 'M_RobotLilac': '#C9B6F2',
    'M_RobotRed': '#E63946', 'M_RobotBlue': '#3E7CC9', 'M_RobotCream': '#F3E3C3',
    'M_RobotGreen': '#5DBB4C',
    'M_JellyPink_glass': '#FF7FA8', 'M_CherryRed': '#D7263D', 'M_Stem': '#3E8E41',
    'M_Sprinkle': '#FFE066', 'M_SprinkleB': '#5EC8E5',
    'M_PotTerracotta': '#D96B4A', 'M_Leaf': '#5DBB4C', 'M_LeafDark': '#3E8E41', 'M_Petal': '#F27BA9',
    'M_PetalYellow': '#FFD35C', 'M_Seed': '#8A5A2B',
    'M_OrbCore_emit': '#8E6CFF', 'M_OrbRing': '#3EF2FF', 'M_OrbShell': '#2E2A5A',
    'M_PuppetRed': '#E63946', 'M_PuppetYellow': '#FFE066', 'M_PuppetBlue': '#2EC4B6',
    'M_Wood': '#B7793F', 'M_WoodDark': '#8A5A2B', 'M_String': '#F2EEE0', 'M_ClownNose': '#FF4F4F',
    'M_FishCoral': '#FF7F6B', 'M_FishTurq': '#2EC4B6', 'M_Porthole_glass': '#9FE7F5',
    'M_ClockFace': '#FFF4E0', 'M_Paper': '#FFFFFF', 'M_Clipboard': '#B7793F',
    'M_Lamp_emit': '#FFE066', 'M_LampRed_emit': '#FF5A4F', 'M_LampGreen_emit': '#9BFF6A',
    # bosses
    'M_TractorGreen': '#4FAE48', 'M_TractorYellow': '#FFD35C', 'M_TractorRed': '#E05A3B',
    'M_Hedge': '#3E8E41', 'M_Valve_emit': '#FF8C1A', 'M_Water_glass': '#5EC8E5',
    'M_Choux': '#E8B96A', 'M_ChouxDark': '#C98E45', 'M_Chocolate': '#6B3E26', 'M_Frosting': '#FFB3C8',
    'M_ChefHat': '#FFFFFF', 'M_Mustache': '#5A3420', 'M_Cherry_emit': '#FF3355', 'M_Mint': '#A8E6CF',
    'M_Lavender': '#C9B6F2', 'M_Biscuit': '#E8B96A',
    'M_Bureau': '#5A3A78', 'M_BureauDark': '#3B2350', 'M_BureauLight': '#8C86A8',
    'M_Gravity_emit': '#C6FF4A', 'M_StampInk': '#E63946', 'M_Monocle_glass': '#CFF6FF',
    'M_CarouselRed': '#E63946', 'M_CarouselGold': '#FFC94A', 'M_CarouselCream': '#FFF4E0',
    'M_CarouselTeal': '#2EC4B6', 'M_RingmasterRed': '#C8102E', 'M_Bulb_emit': '#FFE066',
    'M_Horse': '#F7F5F0', 'M_HorseMane': '#FF7F6B', 'M_WeakPink_emit': '#FF4FD8',
    'M_DeskPurple': '#5A3A78', 'M_DeskOrange': '#FF8C1A', 'M_Screen_emit': '#3EF2FF',
    'M_ScreenFace': '#1B1630', 'M_Warning': '#F2C94C', 'M_Energy_emit': '#FF8C1A',
    'M_Pearl': '#F4F0FF', 'M_PearlGrey': '#B8B6C8', 'M_PearlDark': '#6E6A7C',
    'M_Visor_emit': '#3EF2FF', 'M_Violet_emit': '#8E6CFF',
}


def get_mat(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    hexcol = PALETTE[name]
    col = hex_rgb(hexcol)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = col
    bsdf.inputs['Roughness'].default_value = 0.45
    if name.endswith('_metal'):
        bsdf.inputs['Metallic'].default_value = 0.6
        bsdf.inputs['Roughness'].default_value = 0.35
    if name.endswith('_emit'):
        bsdf.inputs['Emission Color'].default_value = col
        bsdf.inputs['Emission Strength'].default_value = 2.0
    if name.endswith('_glass'):
        bsdf.inputs['Alpha'].default_value = 0.72
        try:
            bsdf.inputs['Transmission Weight'].default_value = 0.4
        except KeyError:
            pass
        bsdf.inputs['Roughness'].default_value = 0.15
        try:
            m.surface_render_method = 'BLENDED'
        except Exception:
            pass
    if name in ('M_EyePupil', 'M_EyeWhite', 'M_EyeHighlight'):
        bsdf.inputs['Roughness'].default_value = 0.2
    m.diffuse_color = col  # workbench preview colour
    return m


# --------------------------------------------------------------------------- #
# Small math helpers
# --------------------------------------------------------------------------- #

def V(*a):
    if len(a) == 1:
        return Vector(a[0])
    return Vector(a)


def rot_matrix(rot):
    """rot = euler in degrees (x, y, z)."""
    if rot is None:
        return Matrix.Identity(4)
    return Euler([math.radians(r) for r in rot], 'XYZ').to_matrix().to_4x4()


def align_z_to(direction):
    """Rotation matrix (4x4) mapping +Z onto direction."""
    d = Vector(direction).normalized()
    return d.to_track_quat('Z', 'Y').to_matrix().to_4x4()


def mirror_x(p):
    return Vector((-p[0], p[1], p[2]))


# --------------------------------------------------------------------------- #
# Part: one mesh object with its pivot
# --------------------------------------------------------------------------- #

class Part:
    def __init__(self, creature, name, pivot, parent=None):
        self.creature = creature
        self.name = name
        self.pivot = Vector(pivot)
        self.parent = parent
        self.bm = bmesh.new()
        self.mats = []  # material names, index = slot
        self.obj = None

    # -- internal ---------------------------------------------------------- #
    def _n(self, n, lo=4):
        d = getattr(self.creature, 'detail', 1.0)
        return max(lo, int(round(n * d)))

    def _slot(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def _begin(self):
        self._faces_before = set(self.bm.faces)
        self._verts_before = set(self.bm.verts)

    def _end(self, mat, smooth=True):
        idx = self._slot(mat)
        new_faces = [f for f in self.bm.faces if f not in self._faces_before]
        for f in new_faces:
            f.material_index = idx
            f.smooth = smooth
        new_verts = [v for v in self.bm.verts if v not in self._verts_before]
        return new_verts, new_faces

    def _xform(self, verts, loc=(0, 0, 0), rot=None, scale=(1, 1, 1), basis=None):
        m = Matrix.Translation(Vector(loc))
        if basis is not None:
            m = m @ basis
        m = m @ rot_matrix(rot) @ Matrix.Diagonal((*scale, 1.0))
        bmesh.ops.transform(self.bm, matrix=m, verts=verts)

    # -- primitives (all in creature/world space) -------------------------- #
    def sphere(self, mat, loc, r, scale=(1, 1, 1), rot=None, seg=20, rings=10, basis=None):
        self._begin()
        bmesh.ops.create_uvsphere(self.bm, u_segments=self._n(seg, 6), v_segments=self._n(rings, 4), radius=r)
        v, f = self._end(mat)
        self._xform(v, loc, rot, scale, basis)
        return v

    def box(self, mat, loc, size, bevel=0.05, seg=2, rot=None, basis=None, taper=None):
        """Rounded box. size = full extents. taper=(sx, sy) scales the top face."""
        self._begin()
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = res['verts']
        bmesh.ops.scale(self.bm, vec=Vector(size), verts=verts)
        if taper:
            for vv in verts:
                if vv.co.z > 0:
                    vv.co.x *= taper[0]
                    vv.co.y *= taper[1]
        if bevel > 0:
            edges = list({e for vv in verts for e in vv.link_edges})
            bev = min(bevel, min(size) * 0.49)
            bmesh.ops.bevel(self.bm, geom=edges + verts, offset=bev, segments=seg,
                            affect='EDGES', profile=0.5, clamp_overlap=True)
        v, f = self._end(mat)
        self._xform(v, loc, rot, (1, 1, 1), basis)
        return v

    def cyl(self, mat, loc, r, depth, axis='Z', seg=16, r2=None, rot=None, bevel=0.0, basis=None):
        """Cylinder / cone centred at loc. axis: 'X','Y','Z' or vector."""
        if r2 is None:
            r2 = r
        if bevel > 0:
            # use lathe for a softened cylinder
            b = min(bevel, depth * 0.45, r * 0.45, max(r2, 0.001) * 0.45 if r2 > 0 else bevel)
            h = depth / 2
            prof = [(0, -h), (r - b, -h), (r - b * 0.3, -h + b * 0.3), (r, -h + b),
                    (r2, h - b), (r2 - b * 0.3, h - b * 0.3), (r2 - b, h), (0, h)]
            return self.lathe(mat, loc, prof, axis=axis, seg=seg, rot=rot, basis=basis)
        self._begin()
        bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=self._n(seg, 6),
                              radius1=r, radius2=r2, depth=depth)
        v, f = self._end(mat)
        for face in f:
            if len(face.verts) > 4:
                face.smooth = False
        self._xform(v, loc, rot, (1, 1, 1), _axis_basis(axis, basis))
        return v

    def lathe(self, mat, loc, profile, axis='Z', seg=20, rot=None, basis=None, scale=(1, 1, 1)):
        """Revolve profile [(radius, height), ...] around local Z. r==0 points become poles."""
        self._begin()
        bm = self.bm
        seg = self._n(seg, 6)
        rings = []
        for (r, z) in profile:
            if r <= 1e-6:
                rings.append([bm.verts.new((0, 0, z))])
            else:
                ring = []
                for i in range(seg):
                    a = 2 * math.pi * i / seg
                    ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
                rings.append(ring)
        for a_ring, b_ring in zip(rings[:-1], rings[1:]):
            if len(a_ring) == 1 and len(b_ring) == 1:
                continue
            if len(a_ring) == 1:
                for i in range(seg):
                    bm.faces.new((a_ring[0], b_ring[(i + 1) % seg], b_ring[i]))
            elif len(b_ring) == 1:
                for i in range(seg):
                    bm.faces.new((a_ring[i], a_ring[(i + 1) % seg], b_ring[0]))
            else:
                for i in range(seg):
                    j = (i + 1) % seg
                    bm.faces.new((a_ring[i], a_ring[j], b_ring[j], b_ring[i]))
        # cap open ends with ngons
        if len(rings[0]) > 1:
            bm.faces.new(list(reversed(rings[0])))
        if len(rings[-1]) > 1:
            bm.faces.new(rings[-1])
        v, f = self._end(mat)
        self._xform(v, loc, rot, scale, _axis_basis(axis, basis))
        return v

    def torus(self, mat, loc, R, r, axis='Z', seg=24, cseg=10, rot=None, basis=None,
              scale=(1, 1, 1), arc=360.0, arc_start=0.0):
        """Torus around local Z. arc < 360 makes an open (capped) arc."""
        self._begin()
        bm = self.bm
        seg = self._n(seg, 6)
        cseg = self._n(cseg, 4)
        closed = arc >= 359.9
        n = seg if closed else seg + 1
        rings = []
        for i in range(n):
            a = math.radians(arc_start + arc * i / seg)
            c, s = math.cos(a), math.sin(a)
            ring = []
            for j in range(cseg):
                b = 2 * math.pi * j / cseg
                rr = R + r * math.cos(b)
                ring.append(bm.verts.new((rr * c, rr * s, r * math.sin(b))))
            rings.append(ring)
        for i in range(n if closed else n - 1):
            ra, rb = rings[i], rings[(i + 1) % n]
            for j in range(cseg):
                k = (j + 1) % cseg
                bm.faces.new((ra[j], rb[j], rb[k], ra[k]))
        if not closed:
            bm.faces.new(list(reversed(rings[0])))
            bm.faces.new(rings[-1])
        v, f = self._end(mat)
        self._xform(v, loc, rot, scale, _axis_basis(axis, basis))
        return v

    def tube(self, mat, points, r, seg=10, r_end=None, cap=True, radii=None):
        """Sweep a circle along a polyline (world space). r_end tapers linearly."""
        self._begin()
        bm = self.bm
        pts = [Vector(p) for p in points]
        seg = self._n(seg, 4)
        n = len(pts)
        if radii is None:
            if r_end is None:
                r_end = r
            radii = [r + (r_end - r) * i / max(1, n - 1) for i in range(n)]
        tangents = []
        for i in range(n):
            if i == 0:
                t = pts[1] - pts[0]
            elif i == n - 1:
                t = pts[-1] - pts[-2]
            else:
                t = (pts[i + 1] - pts[i - 1])
            tangents.append(t.normalized())
        # parallel transport frame
        t0 = tangents[0]
        up = Vector((0, 0, 1)) if abs(t0.z) < 0.9 else Vector((1, 0, 0))
        nrm = t0.cross(up).normalized()
        rings = []
        for i in range(n):
            t = tangents[i]
            if i > 0:
                prev = tangents[i - 1]
                axis = prev.cross(t)
                if axis.length > 1e-6:
                    ang = prev.angle(t)
                    nrm = (Matrix.Rotation(ang, 3, axis.normalized()) @ nrm)
            nrm = (nrm - t * nrm.dot(t)).normalized()
            bnrm = t.cross(nrm)
            ring = []
            for j in range(seg):
                a = 2 * math.pi * j / seg
                off = (nrm * math.cos(a) + bnrm * math.sin(a)) * radii[i]
                ring.append(bm.verts.new(pts[i] + off))
            rings.append(ring)
        for i in range(n - 1):
            ra, rb = rings[i], rings[i + 1]
            for j in range(seg):
                k = (j + 1) % seg
                bm.faces.new((ra[j], ra[k], rb[k], rb[j]))
        if cap:
            bm.faces.new(list(reversed(rings[0])))
            bm.faces.new(rings[-1])
        v, f = self._end(mat)
        return v

    def capsule(self, mat, p1, p2, r, seg=12, r2=None):
        """Rounded limb between two points (tube + sphere caps)."""
        if r2 is None:
            r2 = r
        self.tube(mat, [p1, p2], r, seg=seg, r_end=r2, cap=True)
        self.sphere(mat, p1, r, seg=seg, rings=max(6, seg // 2))
        self.sphere(mat, p2, r2, seg=seg, rings=max(6, seg // 2))

    def box_between(self, mat, p1, p2, w, d, bevel=0.03, seg=2, extend=0.0):
        """Rounded beam from p1 to p2 with cross-section w (local X) x d (local Y)."""
        p1, p2 = Vector(p1), Vector(p2)
        axis = p2 - p1
        L = axis.length + 2 * extend
        basis = align_z_to(axis)
        return self.box(mat, (p1 + p2) / 2, (w, d, L), bevel=bevel, seg=seg, basis=basis)

    def helix(self, mat, base, radius, height, turns, r, seg=8, steps_per_turn=16):
        pts = []
        steps = int(turns * steps_per_turn)
        for i in range(steps + 1):
            a = 2 * math.pi * turns * i / steps
            pts.append((base[0] + radius * math.cos(a), base[1] + radius * math.sin(a),
                        base[2] + height * i / steps))
        return self.tube(mat, pts, r, seg=seg)

    def arc_tube(self, mat, center, radius, a0, a1, r, plane='XZ', steps=10, seg=8, r_end=None):
        """Tube following a circular arc (angles in degrees) in a plane through center."""
        pts = []
        for i in range(steps + 1):
            a = math.radians(a0 + (a1 - a0) * i / steps)
            c, s = math.cos(a) * radius, math.sin(a) * radius
            if plane == 'XZ':
                p = (center[0] + c, center[1], center[2] + s)
            elif plane == 'XY':
                p = (center[0] + c, center[1] + s, center[2])
            else:  # YZ
                p = (center[0], center[1] + c, center[2] + s)
            pts.append(p)
        return self.tube(mat, pts, r, seg=seg, r_end=r_end)

    # -- composite helpers ------------------------------------------------- #
    def eye(self, center, r, look=(0, -1, 0), pupil=0.55, lid=None, lid_mat='M_RobotTeal',
            gaze=(0, 0), white='M_EyeWhite', seg=20):
        """Cartoon eye: white ball + flat black pupil + highlight dot.
        look: facing direction. gaze: (x, z) pupil offset in units of r.
        lid: None or angle in degrees covered from the top (e.g. 50 = sleepy/mischief)."""
        c = Vector(center)
        d = Vector(look).normalized()
        basis = align_z_to(d)
        self.sphere(white, c, r, seg=seg, rings=seg // 2)
        right = basis.to_3x3() @ Vector((1, 0, 0))
        up = basis.to_3x3() @ Vector((0, 1, 0))
        # make sure "up" points to world +Z-ish
        if up.z < 0:
            up = -up
            right = -right
        gx, gz = gaze
        pc = c + d * (r * 0.86) + right * (gx * r) + up * (gz * r)
        pd = (pc - c).normalized()
        pb = align_z_to(pd)
        pr = r * pupil
        self.sphere('M_EyePupil', c + pd * (r * 0.9), pr, scale=(1, 1, 0.42), basis=pb, seg=16, rings=8)
        hl = c + pd * (r * 0.98) + (up * 0.45 + right * 0.35) * pr
        hl = c + (hl - c).normalized() * (r * 1.1)
        self.sphere('M_EyeHighlight', hl, pr * 0.32, seg=10, rings=6)
        if lid:
            # half-sphere shell lid covering the top part
            lr = r * 1.06
            prof = []
            steps = 8
            top = 90.0
            bottom = 90.0 - lid
            for i in range(steps + 1):
                a = math.radians(top - (top - bottom) * i / steps)
                prof.append((lr * math.cos(a) if i else 0.0, lr * math.sin(a)))
            # lid around 'up' axis: build around Z then align Z to up, tilt slightly forward
            self.lathe(lid_mat, c, prof, axis=up, seg=seg)
        return c

    def mouth_smile(self, center, width, depth=0.06, r=0.025, look=(0, -1, 0), mat='M_MouthDark',
                    frown=False, steps=10):
        """A curved smile line on a surface facing 'look' (only -Y faces supported well)."""
        c = Vector(center)
        pts = []
        for i in range(steps + 1):
            t = -1 + 2 * i / steps
            z = (t * t - 1) * depth * (-1 if frown else 1)
            x = t * width / 2
            pts.append((c.x + x, c.y + abs(t) * width * 0.08, c.z + z + depth))
        self.tube(mat, pts, r, seg=8)

    def wheel(self, loc, R, width, tire='M_Rubber', hub='M_Steel_metal', axis='X', seg=24, spokes=0,
              hub_r=None, cap_mat=None):
        """Tyre (torus-like lathe) + hub; axis = axle direction."""
        w = width / 2
        rr = R - width * 0.45
        prof = [(0, -w * 0.7), (rr * 0.6, -w * 0.7), (rr, -w), (R - w * 0.35, -w),
                (R, -w * 0.45), (R, w * 0.45), (R - w * 0.35, w), (rr, w), (rr * 0.6, w * 0.7), (0, w * 0.7)]
        self.lathe(tire, loc, prof, axis=axis, seg=seg)
        hr = hub_r if hub_r else rr * 0.75
        self.cyl(hub, loc, hr, width * 1.02, axis=axis, seg=seg, bevel=hr * 0.15)
        self.cyl(cap_mat or hub, loc, hr * 0.35, width * 1.25, axis=axis, seg=12, bevel=hr * 0.08)
        if spokes:
            for i in range(spokes):
                a = 360.0 * i / spokes
                b = _axis_basis(axis, None)
                self.box(hub, loc, (hr * 0.25, hr * 1.9, width * 1.08), bevel=0.01, seg=1,
                         basis=b @ rot_matrix((0, 0, a)))

    # -- finish ------------------------------------------------------------ #
    def tri_count(self):
        return sum(len(f.verts) - 2 for f in self.bm.faces)


def _axis_basis(axis, basis):
    if isinstance(axis, str):
        if axis == 'Z':
            m = Matrix.Identity(4)
        elif axis == 'X':
            m = rot_matrix((0, 90, 0))
        elif axis == 'Y':
            m = rot_matrix((90, 0, 0))
        else:
            raise ValueError(axis)
    else:
        m = align_z_to(axis)
    if basis is not None:
        m = basis @ m
    return m


# --------------------------------------------------------------------------- #
# Creature
# --------------------------------------------------------------------------- #

class Creature:
    def __init__(self, name, category):
        self.name = name
        self.category = category  # 'enemy' | 'boss' | 'npc'
        self.parts = []
        self.notes = ''
        self.detail = 1.0  # segment multiplier (lower to meet triangle budgets)

    def part(self, name, pivot, parent=None):
        p = Part(self, name, pivot, parent)
        self.parts.append(p)
        return p

    def build_objects(self):
        coll = bpy.data.collections.new(self.name)
        bpy.context.scene.collection.children.link(coll)
        root = bpy.data.objects.new('Root', None)
        root.empty_display_type = 'PLAIN_AXES'
        root.empty_display_size = 0.5
        coll.objects.link(root)
        self.collection = coll
        self.root = root
        for p in self.parts:
            bm = p.bm
            # move geometry so the pivot is the origin
            bmesh.ops.translate(bm, vec=-p.pivot, verts=bm.verts)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            me = bpy.data.meshes.new(p.name)
            bm.to_mesh(me)
            bm.free()
            for mname in p.mats:
                me.materials.append(get_mat(mname))
            me.set_sharp_from_angle(angle=math.radians(42))
            ob = bpy.data.objects.new(p.name, me)
            coll.objects.link(ob)
            p.obj = ob
        for p in self.parts:
            ob = p.obj
            if p.parent is None:
                ob.parent = root
                ob.location = p.pivot
            else:
                ob.parent = p.parent.obj
                ob.location = p.pivot - p.parent.pivot
            if ob.name != p.name:
                raise RuntimeError('name clash: %s -> %s' % (p.name, ob.name))
        return coll

    def triangles(self):
        tris = 0
        for p in self.parts:
            me = p.obj.data
            tris += sum(len(poly.vertices) - 2 for poly in me.polygons)
        return tris
