class_name TerrainBuilder
extends RefCounted
## Procedural natural terrain that adapts to an already-built level.
## It scans the level's solid geometry with raycasts, then generates a
## heightfield:
##  * under thick ground slabs, rock rises to meet them (slabs become the top
##    of mesas / plateaus with cliff walls);
##  * open space next to the gameplay becomes deep canyons and valleys with a
##    river or sea at the bottom (always below the kill plane, so pits stay pits);
##  * further away, rolling hills and then mountain ranges with snowy (or themed) peaks.
## "valley" mode (hub, boss arenas): the ground continues outward as a valley floor
## that rises steeply into hills, with a winding river; enclosed holes (canals,
## hatches) stay open.

const MARGIN: float = 75.0
const MAX_CELLS: int = 130
const THICK_SLAB: float = 1.9  # thinner platforms stay floating (no rock spire)

const PALETTES: Dictionary = {
	&"hub": {"low": Color("74c24c"), "mid": Color("5aa83e"), "cliff": Color("9b7b5c"), "peak": Color("f4f6ff"), "shore": Color("e3d3a0"), "water_a": Color(0.37, 0.78, 0.9, 0.8), "water_b": Color(0.12, 0.45, 0.7, 0.95)},
	&"workshop": {"low": Color("6fbf4a"), "mid": Color("4f9e3a"), "cliff": Color("8f7155"), "peak": Color("f4f6ff"), "shore": Color("d9c68e"), "water_a": Color(0.37, 0.8, 0.85, 0.8), "water_b": Color(0.1, 0.45, 0.55, 0.95)},
	&"candy": {"low": Color("ffc2d8"), "mid": Color("f4a3c6"), "cliff": Color("c98a5a"), "peak": Color("fffaf0"), "shore": Color("e8b96a"), "water_a": Color(0.55, 0.3, 0.18, 0.95), "water_b": Color(0.33, 0.17, 0.1, 1.0)},
	&"gravity": {"low": Color("4a3f7a"), "mid": Color("3a3166"), "cliff": Color("2a2450"), "peak": Color("3ef2ff"), "shore": Color("8c86a8"), "water_a": Color(0.25, 0.85, 1.0, 0.6), "water_b": Color(0.12, 0.1, 0.4, 0.95)},
	&"carnival": {"low": Color("f2d6a2"), "mid": Color("e3c08a"), "cliff": Color("c79b63"), "peak": Color("fff6e0"), "shore": Color("f7e7c0"), "water_a": Color(0.18, 0.8, 0.74, 0.7), "water_b": Color(0.05, 0.35, 0.62, 0.95)},
	&"factory": {"low": Color("4a3a52"), "mid": Color("3b2d45"), "cliff": Color("2a2230"), "peak": Color("ff8c1a"), "shore": Color("6e6a7c"), "water_a": Color(1.0, 0.55, 0.12, 0.95), "water_b": Color(0.85, 0.22, 0.04, 1.0)},
	&"finale": {"low": Color("d6ccff"), "mid": Color("b8a8ff"), "cliff": Color("8e6cff"), "peak": Color("ffffff"), "shore": Color("f4f0ff"), "water_a": Color(0.6, 0.5, 1.0, 0.7), "water_b": Color(0.3, 0.2, 0.7, 0.95)},
}

static func build(level: Node3D, theme_id: StringName, kill_y: float, mode: StringName, kit: LevelKit) -> Node3D:
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	# 1. Bounds of the gameplay space.
	var bmin := Vector3(INF, INF, INF)
	var bmax := Vector3(-INF, -INF, -INF)
	var sources: Array[Node3D] = []
	for n: Node in kit.geometry_root.get_children():
		if n is Node3D:
			sources.append(n as Node3D)
	for n: Node in kit.gameplay_root.get_children():
		if n is Node3D:
			sources.append(n as Node3D)
	for n3: Node3D in sources:
		var p: Vector3 = n3.global_position
		bmin = bmin.min(p)
		bmax = bmax.max(p)
	for r: Dictionary in kit.route:
		bmin = bmin.min(r["pos"])
		bmax = bmax.max(r["pos"])
	if bmin.x == INF:
		return null
	var x0: float = bmin.x - MARGIN
	var z0: float = bmin.z - MARGIN
	var w: float = (bmax.x - bmin.x) + MARGIN * 2.0
	var d: float = (bmax.z - bmin.z) + MARGIN * 2.0
	var step: float = maxf(2.0, maxf(w, d) / float(MAX_CELLS))
	var nx: int = int(ceil(w / step)) + 1
	var nz: int = int(ceil(d / step)) + 1
	var y_top: float = bmax.y + 60.0
	var y_bot: float = kill_y - 60.0
	var deep_y: float = kill_y - 9.0
	# 2. Scan solid geometry: occupied cells, their top and bottom.
	var n: int = nx * nz
	var state := PackedByteArray()  # 0 free, 1 thin geometry (gameplay but no spire), 2 thick ground
	state.resize(n)
	var top := PackedFloat32Array()
	top.resize(n)
	var bottom := PackedFloat32Array()
	bottom.resize(n)
	var tops_sum: float = 0.0
	var tops_n: int = 0
	for iz: int in nz:
		for ix: int in nx:
			var i: int = iz * nx + ix
			var x: float = x0 + ix * step
			var z: float = z0 + iz * step
			var hit: Dictionary = _ray(space, Vector3(x, y_top, z), Vector3(x, y_bot, z))
			if hit.is_empty():
				continue
			var col: Object = hit["collider"]
			if col is AnimatableBody3D or (col is Node and ((col as Node).is_in_group(&"unsafe") or (col as Node).is_in_group(&"no_terrain"))):
				state[i] = 1
				continue
			top[i] = (hit["position"] as Vector3).y
			var hit2: Dictionary = _ray(space, Vector3(x, y_bot, z), Vector3(x, top[i] + 0.01, z))
			bottom[i] = (hit2["position"] as Vector3).y if not hit2.is_empty() else top[i] - 1.0
			if top[i] - bottom[i] >= THICK_SLAB:
				state[i] = 2
				tops_sum += top[i]
				tops_n += 1
			else:
				state[i] = 1
	var ref_y: float = tops_sum / float(tops_n) if tops_n > 0 else bmin.y
	# Mid-air gameplay (spark arcs, launch / grapple paths, route segments) must stay clear.
	var marks: Array[Vector3] = []
	for n3: Node3D in sources:
		if n3.get_parent() == kit.gameplay_root:
			marks.append(n3.global_position)
	for ri: int in kit.route.size():
		var a: Vector3 = kit.route[ri]["pos"]
		marks.append(a)
		if ri + 1 < kit.route.size():
			var b: Vector3 = kit.route[ri + 1]["pos"]
			var segs: int = int(a.distance_to(b) / step) + 1
			for si: int in segs:
				marks.append(a.lerp(b, float(si) / float(segs)))
	for m: Vector3 in marks:
		var cx: int = int(round((m.x - x0) / step))
		var cz: int = int(round((m.z - z0) / step))
		for oz: int in range(-1, 2):
			for ox: int in range(-1, 2):
				var jx: int = cx + ox
				var jz: int = cz + oz
				if jx >= 0 and jz >= 0 and jx < nx and jz < nz and state[jz * nx + jx] == 0:
					state[jz * nx + jx] = 3
	# 3. Distance to gameplay (chamfer transform) + nearest ground top.
	var dist := PackedFloat32Array()
	dist.resize(n)
	var near_top := PackedFloat32Array()
	near_top.resize(n)
	for i: int in n:
		dist[i] = 0.0 if state[i] != 0 else 1e9
		near_top[i] = top[i] if state[i] == 2 else ref_y
	for pass_i: int in 2:
		var order_z: Array = range(nz) if pass_i == 0 else range(nz - 1, -1, -1)
		var order_x: Array = range(nx) if pass_i == 0 else range(nx - 1, -1, -1)
		var nb: Array = [[-1, 0, 1.0], [0, -1, 1.0], [-1, -1, 1.414], [1, -1, 1.414]] if pass_i == 0 else [[1, 0, 1.0], [0, 1, 1.0], [1, 1, 1.414], [-1, 1, 1.414]]
		for iz: int in order_z:
			for ix: int in order_x:
				var i: int = iz * nx + ix
				for o: Array in nb:
					var jx: int = ix + int(o[0])
					var jz: int = iz + int(o[1])
					if jx < 0 or jz < 0 or jx >= nx or jz >= nz:
						continue
					var j: int = jz * nx + jx
					var nd: float = dist[j] + float(o[2]) * step
					if nd < dist[i]:
						dist[i] = nd
						near_top[i] = near_top[j]
	# 4. Enclosed holes (valley mode keeps them open).
	var outside := PackedByteArray()
	outside.resize(n)
	if mode == &"valley":
		var stack: Array[int] = []
		for ix: int in nx:
			stack.append(ix)
			stack.append((nz - 1) * nx + ix)
		for iz: int in nz:
			stack.append(iz * nx)
			stack.append(iz * nx + nx - 1)
		while not stack.is_empty():
			var i: int = stack.pop_back()
			if outside[i] == 1 or state[i] == 2:
				continue
			outside[i] = 1
			var ix: int = i % nx
			var iz: int = i / nx
			if ix > 0: stack.append(i - 1)
			if ix < nx - 1: stack.append(i + 1)
			if iz > 0: stack.append(i - nx)
			if iz < nz - 1: stack.append(i + nx)
	# 5. Heights.
	var noise := FastNoiseLite.new()
	noise.seed = hash(String(level.get("level_id")))
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var ridge := FastNoiseLite.new()
	ridge.seed = noise.seed + 7
	ridge.frequency = 0.006
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var warp := FastNoiseLite.new()
	warp.seed = noise.seed + 21
	warp.frequency = 0.009
	var river := FastNoiseLite.new()
	river.seed = noise.seed + 13
	river.frequency = 0.008
	var water_y: float = deep_y + 2.5 if mode != &"valley" else ref_y - 1.6
	var h := PackedFloat32Array()
	h.resize(n)
	for iz: int in nz:
		for ix: int in nx:
			var i: int = iz * nx + ix
			var x: float = x0 + ix * step
			var z: float = z0 + iz * step
			var hn: float = noise.get_noise_2d(x, z)
			var mountain: float = (ridge.get_noise_2d(x, z) * 0.5 + 0.5)
			var dd: float = dist[i]
			# Warped distance: ranges wander instead of tracing the level's rectangular outline.
			var dw: float = dd + warp.get_noise_2d(x, z) * 22.0
			# Rim of tall peaks at the edge of the terrain (no walking off the world).
			var edge_cells: int = mini(mini(ix, nx - 1 - ix), mini(iz, nz - 1 - iz))
			var rim: float = (1.0 - smoothstep(0.0, 4.0, float(edge_cells))) * 45.0
			if state[i] == 2:
				h[i] = bottom[i] - 0.1  # rock column right up to the underside of the ground
				continue
			if mode == &"valley":
				if outside[i] == 0:
					h[i] = deep_y  # canal / hatch / pits inside the play area stay open
					continue
				# Meadow flush with the ground edge, rolling hills, then a steep mountain wall.
				var base: float = near_top[i] - 0.03
				var hills: float = smoothstep(4.0, 30.0, maxf(dd, dw * 0.9)) * (3.0 + hn * 5.0)
				var mount: float = smoothstep(28.0, 70.0, dw) * (6.0 + pow(mountain, 1.6) * 60.0)
				var hv: float = base + maxf(hills, 0.0) + mount + rim
				# Winding river through the valley beyond the play area.
				var rv: float = absf(river.get_noise_2d(x, z))
				if dd > 10.0 and dd < 45.0 and rv < 0.07:
					hv = lerpf(water_y - 1.5, hv, smoothstep(0.02, 0.07, rv))
				h[i] = hv
			else:
				var canyon: float = deep_y + hn * 1.5
				var hills: float = smoothstep(9.0, 26.0, dd) * ((ref_y - deep_y) + 2.0 + hn * 6.0)
				var mount: float = smoothstep(26.0, 75.0, maxf(dd, dw)) * (4.0 + pow(mountain, 1.6) * 58.0)
				h[i] = canyon + hills + mount + rim
	# 6. Mesh.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz: int in nz:
		for ix: int in nx:
			var i: int = iz * nx + ix
			st.set_uv(Vector2(ix, iz) / 8.0)
			st.add_vertex(Vector3(x0 + ix * step, h[i], z0 + iz * step))
	for iz: int in nz - 1:
		for ix: int in nx - 1:
			var a: int = iz * nx + ix
			var b: int = a + 1
			var c: int = a + nx
			var e: int = c + 1
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(e)
			st.add_index(c)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var holder := Node3D.new()
	holder.name = "Terrain"
	level.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var pal: Dictionary = (PALETTES.get(theme_id, PALETTES[&"hub"]) as Dictionary).duplicate()
	# Terrain wears the level's own ground / wall colours so slabs and land read as one.
	var th_d: Dictionary = WorldThemes.get_theme(theme_id)
	if th_d.has("top"):
		pal["low"] = th_d["top"]
		pal["mid"] = (th_d["top"] as Color).darkened(0.12)
	if th_d.has("side"):
		pal["cliff"] = (th_d["side"] as Color).darkened(0.08)
	var mat := ShaderMaterial.new()
	mat.shader = MaterialLibrary.shader("res://assets/shaders/terrain.gdshader")
	mat.set_shader_parameter("low_color", pal["low"])
	mat.set_shader_parameter("mid_color", pal["mid"])
	mat.set_shader_parameter("cliff_color", pal["cliff"])
	mat.set_shader_parameter("peak_color", pal["peak"])
	mat.set_shader_parameter("shore_color", pal["shore"])
	mat.set_shader_parameter("water_level", water_y)
	mat.set_shader_parameter("hill_height", ref_y + 8.0)
	mat.set_shader_parameter("base_height", ref_y)
	mat.set_shader_parameter("peak_height", ref_y + 38.0)
	mi.material_override = mat
	holder.add_child(mi)
	# Collision (terrain is solid; it is outside the navmesh source on purpose).
	var body := StaticBody3D.new()
	body.collision_layer = GameCharacter.LAYER_WORLD
	body.add_to_group(&"unsafe")
	body.add_to_group(&"no_ledge")
	body.add_to_group(StringName("surface_" + str(WorldThemes.get_theme(theme_id).get("surface", "stone"))))
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	holder.add_child(body)
	# River / sea / lava surface.
	var water := MeshInstance3D.new()
	if mode == &"valley":
		water.mesh = _water_patches(h, outside, dist, nx, nz, step, water_y, x0 + w * 0.5, z0 + d * 0.5, x0, z0)
	else:
		var plane := PlaneMesh.new()
		plane.size = Vector2(w, d)
		plane.subdivide_width = 48
		plane.subdivide_depth = 48
		water.mesh = plane
	water.material_override = MaterialLibrary.water(pal["water_a"], pal["water_b"])
	water.position = Vector3(x0 + w * 0.5, water_y, z0 + d * 0.5)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(water)
	# Decoration that was standing on nothing now stands on the terrain.
	var grid := {"h": h, "nx": nx, "nz": nz, "x0": x0, "z0": z0, "step": step}
	if kit.decor_root != null:
		for c: Node in kit.decor_root.get_children():
			if not (c is Node3D):
				continue
			var p3: Vector3 = (c as Node3D).global_position
			if not _ray(space, p3 + Vector3.UP * 0.3, p3 + Vector3.DOWN * 0.8).is_empty():
				continue
			var th: float = sample(grid, p3.x, p3.z)
			if th > water_y and absf(th - p3.y) < 3.0:
				var dy: float = th - 0.15 - p3.y
				(c as Node3D).global_position.y += dy
				var sb: Object = c.get_meta(&"solid_body") if c.has_meta(&"solid_body") else null
				if sb is Node3D and is_instance_valid(sb):
					(sb as Node3D).global_position.y += dy
	holder.set_meta(&"grid", grid)
	# Decoration on gentle hill slopes (trees, rocks, themed props).
	_decorate(holder, theme_id, h, dist, state, nx, nz, x0, z0, step, water_y, noise.seed, 7.0 if mode == &"valley" else 16.0, 130 if mode == &"valley" else 70)
	if mode == &"valley":
		_meadow_grass(holder, pal["low"], h, dist, state, outside, nx, nz, x0, z0, step, water_y, noise.seed)
	holder.set_meta(&"water_y", water_y)
	holder.set_meta(&"ref_y", ref_y)
	return holder


## Water quads only over outer river beds (keeps canals / underground rooms dry).
static func _water_patches(h: PackedFloat32Array, outside: PackedByteArray, dist: PackedFloat32Array, nx: int, nz: int, step: float, water_y: float, cx: float, cz: float, x0: float, z0: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for iz: int in nz - 1:
		for ix: int in nx - 1:
			var i: int = iz * nx + ix
			var ok: bool = false
			for j: int in [i, i + 1, i + nx, i + nx + 1]:
				if outside[j] == 1 and dist[j] > 6.0 and h[j] < water_y:
					ok = true
			if not ok:
				continue
			var ax: float = x0 + ix * step - cx
			var az: float = z0 + iz * step - cz
			var quad: Array[Vector3] = [Vector3(ax, 0, az), Vector3(ax + step, 0, az), Vector3(ax, 0, az + step), Vector3(ax + step, 0, az + step)]
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.set_uv(Vector2(quad[k].x, quad[k].z) / 8.0)
				st.set_normal(Vector3.UP)
				st.add_vertex(quad[k])
			any = true
	if not any:
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3.ZERO)
	return st.commit()


## Bilinear terrain height at a world position.
static func sample(grid: Dictionary, x: float, z: float) -> float:
	var h: PackedFloat32Array = grid["h"]
	var nx: int = grid["nx"]
	var nz: int = grid["nz"]
	var fx: float = clampf((x - float(grid["x0"])) / float(grid["step"]), 0.0, nx - 1.001)
	var fz: float = clampf((z - float(grid["z0"])) / float(grid["step"]), 0.0, nz - 1.001)
	var ix: int = int(fx)
	var iz: int = int(fz)
	var tx: float = fx - ix
	var tz: float = fz - iz
	var a: float = lerpf(h[iz * nx + ix], h[iz * nx + ix + 1], tx)
	var b: float = lerpf(h[(iz + 1) * nx + ix], h[(iz + 1) * nx + ix + 1], tx)
	return lerpf(a, b, tz)


## Ray against level geometry, passing through decoration colliders.
static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, GameCharacter.LAYER_WORLD)
	var excl: Array[RID] = []
	for _i: int in 6:
		q.exclude = excl
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			return hit
		var col: Object = hit["collider"]
		if col is Node and (col as Node).is_in_group(&"decor_solid"):
			excl.append(hit["rid"])
			continue
		return hit
	return {}


## Grass carpet on the meadow around the hub (one MultiMesh draw).
static func _meadow_grass(holder: Node3D, base: Color, h: PackedFloat32Array, dist: PackedFloat32Array, state: PackedByteArray, outside: PackedByteArray, nx: int, nz: int, x0: float, z0: float, step: float, water_y: float, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v + 3
	var grid := {"h": h, "nx": nx, "nz": nz, "x0": x0, "z0": z0, "step": step}
	var xf: Array[Transform3D] = []
	for t: int in 9000:
		var x: float = x0 + rng.randf() * (nx - 1) * step
		var z: float = z0 + rng.randf() * (nz - 1) * step
		var ix: int = int(round((x - x0) / step))
		var iz: int = int(round((z - z0) / step))
		var i: int = iz * nx + ix
		if state[i] != 0 or outside[i] == 0 or dist[i] > 34.0:
			continue
		var y: float = sample(grid, x, z)
		if y < water_y + 0.2:
			continue
		var sc: float = rng.randf_range(0.7, 1.4)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.8, 1.5), sc)), Vector3(x, y, z)))
		if xf.size() >= 4000:
			break
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = LevelKit._grass_mesh()
	mm.instance_count = xf.size()
	for k: int in xf.size():
		mm.set_instance_transform(k, xf[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = MaterialLibrary.foliage(base.darkened(0.1), base.lightened(0.3), 0.12, 0.5)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 60.0
	holder.add_child(mmi)


static func _decorate(holder: Node3D, theme_id: StringName, h: PackedFloat32Array, dist: PackedFloat32Array, state: PackedByteArray, nx: int, nz: int, x0: float, z0: float, step: float, water_y: float, seed_v: int, min_dist: float = 16.0, max_count: int = 70) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var deco: Dictionary = {
		&"hub": ["tree_round", "tree_pine", "bush_a", "rock_a"], &"workshop": ["tree_round", "tree_pine", "mushroom_cluster", "rock_b", "tree_canopy_large"],
		&"candy": ["lollipop_tree", "candy_cane", "cloud_puff", "cupcake_house"], &"gravity": ["gravity_crystal", "city_block_building", "neon_sign_frame"],
		&"carnival": ["coral_a", "coral_b", "seashell", "buoy"], &"factory": ["smokestack", "gear_large", "factory_crate_stack", "rock_a"], &"finale": ["gravity_crystal", "tree_round", "lollipop_tree"],
	}
	var names: Array = deco.get(theme_id, deco[&"hub"])
	var placed: int = 0
	var tries: int = 0
	while placed < max_count and tries < 4000:
		tries += 1
		var ix: int = rng.randi_range(1, nx - 2)
		var iz: int = rng.randi_range(1, nz - 2)
		var i: int = iz * nx + ix
		if state[i] != 0 or dist[i] < min_dist or h[i] < water_y + 0.8:
			continue
		var slope: float = maxf(absf(h[i + 1] - h[i - 1]), absf(h[i + nx] - h[i - nx])) / (2.0 * step)
		if slope > 0.7:
			continue
		var p := Vector3(x0 + ix * step + rng.randf_range(-step, step) * 0.4, h[i] - 0.1, z0 + iz * step + rng.randf_range(-step, step) * 0.4)
		var nm: String = names[rng.randi() % names.size()]
		var prop: Node3D = Props.instance(nm)
		prop.position = p
		prop.rotation.y = rng.randf() * TAU
		prop.scale = Vector3.ONE * rng.randf_range(1.2, 2.4)
		for gi: Node in prop.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).visibility_range_end = 160.0
		holder.add_child(prop)
		placed += 1
