class_name LevelKit
extends RefCounted
## Authoring toolkit used by level scripts to place geometry, props,
## collectibles, mechanisms, puzzles, enemies and triggers with short calls.
## Generates deterministic collectible ids (<level>:<kind>_<n>) and records
## the mandatory route for the campaign validator.

var root: Node3D
var theme: Dictionary
var level_id: StringName
var geometry_root: Node3D
var decor_root: Node3D
var gameplay_root: Node3D
var spark_count: int = 0
var ticket_count: int = 0
var core_count: int = 0
var checkpoint_count: int = 0
var exit_count: int = 0
## Mandatory route: [{pos, who}] validated against movement capabilities.
var route: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _decor_multimesh: Dictionary = {}


func _init(level_root: Node3D, t: Dictionary, id: StringName) -> void:
	root = level_root
	theme = t
	level_id = id
	_rng.seed = hash(String(id))
	decor_root = Node3D.new()
	decor_root.name = "Decor"
	root.add_child(decor_root)
	gameplay_root = Node3D.new()
	gameplay_root.name = "Gameplay"
	root.add_child(gameplay_root)


func _add(n: Node, parent: Node = null) -> Node:
	(parent if parent != null else gameplay_root).add_child(n)
	return n


func _geo_parent() -> Node3D:
	return geometry_root if geometry_root != null else root


# --- Geometry ----------------------------------------------------------------

## Solid rounded platform. opts: top, side, accent, stripes, alt, rot_y,
## cylinder, surface, wall_jump, slippery, unsafe, no_ledge, radius.
func platform(pos: Vector3, size: Vector3, opts: Dictionary = {}) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = GameCharacter.LAYER_WORLD
	var alt: bool = bool(opts.get("alt", false))
	var top: Color = opts.get("top", theme["alt_top"] if alt else theme["top"])
	var side: Color = opts.get("side", theme["alt_side"] if alt else theme["side"])
	var accent: Color = opts.get("accent", top.lerp(theme["accent"], 0.18).darkened(0.08))
	var mi := MeshInstance3D.new()
	var shape := CollisionShape3D.new()
	if bool(opts.get("cylinder", false)):
		mi.mesh = MeshFactory.rounded_cylinder(size.x * 0.5, size.y, float(opts.get("radius", 0.2)), 28)
		mi.position.y = -size.y * 0.5
		var cs := CylinderShape3D.new()
		cs.radius = size.x * 0.5
		cs.height = size.y
		shape.shape = cs
	else:
		mi.mesh = MeshFactory.rounded_box(size, float(opts.get("radius", 0.2)))
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
	var mat: Material = MaterialLibrary.world(top, side, accent, float(opts.get("stripes", theme.get("stripes", 0.3))))
	if bool(opts.get("wall_jump", false)):
		mat = MaterialLibrary.world(Color("ffd35c"), Color("ffd35c").darkened(0.1), Color("2b1d3a"), 1.0)
		body.add_to_group(&"wall_jump")
		body.add_to_group(&"no_ledge")
	mi.material_override = mat
	body.add_child(mi)
	body.add_child(shape)
	body.position = pos
	body.rotation.y = deg_to_rad(float(opts.get("rot_y", 0.0)))
	body.rotation.x = deg_to_rad(float(opts.get("rot_x", 0.0)))
	body.rotation.z = deg_to_rad(float(opts.get("rot_z", 0.0)))
	body.add_to_group(StringName("surface_" + str(opts.get("surface", theme.get("surface", "stone")))))
	for g: String in ["slippery", "unsafe", "no_ledge"]:
		if bool(opts.get(g, false)):
			body.add_to_group(StringName(g))
	_geo_parent().add_child(body)
	return body


## Platform defined by the centre of its TOP surface (easier level authoring).
func slab(top: Vector3, size_xz: Vector2, thickness: float = 1.0, opts: Dictionary = {}) -> StaticBody3D:
	return platform(top + Vector3.DOWN * thickness * 0.5, Vector3(size_xz.x, thickness, size_xz.y), opts)


## Round pillar whose top is at `top`, reaching down to `base_y`.
func pillar(top: Vector3, radius: float, base_y: float, opts: Dictionary = {}) -> StaticBody3D:
	var o: Dictionary = opts.duplicate()
	o["cylinder"] = true
	var h: float = maxf(top.y - base_y, 0.3)
	return platform(Vector3(top.x, top.y - h * 0.5, top.z), Vector3(radius * 2.0, h, radius * 2.0), o)


func ground(pos: Vector3, size: Vector3, opts: Dictionary = {}) -> StaticBody3D:
	return platform(pos, size, opts)


func wall_jump_wall(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> StaticBody3D:
	return platform(pos, size, {"wall_jump": true, "rot_y": rot_y, "radius": 0.1})


## Sloped ramp between two points (centre-line on top surface).
func ramp(from: Vector3, to: Vector3, width: float, thickness: float = 0.6, opts: Dictionary = {}) -> StaticBody3D:
	var d: Vector3 = to - from
	var flat: float = Vector2(d.x, d.z).length()
	var length: float = d.length()
	var body := platform(Vector3.ZERO, Vector3(width, thickness, length), opts)
	var mid: Vector3 = (from + to) * 0.5 + Vector3.DOWN * thickness * 0.5
	body.global_position = mid
	var yaw: float = atan2(d.x, d.z)
	var pitch: float = -atan2(d.y, flat)
	body.rotation = Vector3(pitch, yaw, 0)
	return body


func stairs(start: Vector3, dir: Vector3, steps: int, step_h: float = 0.3, step_d: float = 0.6, width: float = 2.5, opts: Dictionary = {}) -> void:
	var f: Vector3 = Vector3(dir.x, 0, dir.z).normalized()
	var yaw: float = rad_to_deg(atan2(f.x, f.z))
	for i: int in steps:
		var h: float = step_h * (i + 1)
		var o: Dictionary = opts.duplicate()
		o["rot_y"] = yaw
		o["radius"] = 0.06
		platform(start + f * (step_d * (i + 0.5)) + Vector3.UP * (h * 0.5), Vector3(width, h, step_d), o)


## Low tunnel only Ćaki can crawl through (internal height 0.9 m).
func crawl_tunnel(pos: Vector3, length: float, rot_y: float = 0.0, width: float = 1.6) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y))
	var wall_h: float = 2.0
	var top_c: Color = theme["alt_top"]
	var side_c: Color = theme["alt_side"]
	for s: float in [-1.0, 1.0]:
		var p: Vector3 = pos + basis * Vector3(s * (width * 0.5 + 0.35), wall_h * 0.5, 0)
		platform(p, Vector3(0.7, wall_h, length), {"rot_y": rot_y, "top": top_c, "side": side_c, "no_ledge": true})
	platform(pos + Vector3.UP * (0.9 + 0.55), Vector3(width + 1.4, 1.1, length), {"rot_y": rot_y, "top": top_c, "side": side_c, "no_ledge": true})
	# Entrance marker so players learn the visual language.
	for e: float in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.55
		tor.outer_radius = 0.7
		m.mesh = tor
		m.material_override = MaterialLibrary.toon(Color("f6c945"), 0.6)
		m.position = pos + basis * Vector3(0, 0.5, e * (length * 0.5 + 0.02))
		m.rotation = Vector3(PI * 0.5, deg_to_rad(rot_y), 0)
		_add(m, decor_root)


# --- Decoration ----------------------------------------------------------------

func prop(prop_name: String, pos: Vector3, rot_y: float = 0.0, scale: float = 1.0, solid: Vector3 = Vector3.ZERO) -> Node3D:
	var n: Node3D = Props.instance(prop_name)
	n.position = pos
	n.rotation.y = deg_to_rad(rot_y)
	n.scale = Vector3.ONE * scale
	# Distance culling for decoration (fewer draw calls); big landmarks stay visible.
	var vis_end: float = 90.0 if scale < 1.5 else 0.0
	if vis_end > 0.0:
		for gi: Node in n.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).visibility_range_end = vis_end
			(gi as GeometryInstance3D).visibility_range_end_margin = 8.0
			(gi as GeometryInstance3D).visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	if solid != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.collision_layer = GameCharacter.LAYER_WORLD
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = solid
		cs.shape = bs
		cs.position.y = solid.y * 0.5
		body.add_child(cs)
		body.position = pos
		body.rotation.y = deg_to_rad(rot_y)
		body.add_to_group(&"decor_solid")
		_geo_parent().add_child(body)
		n.set_meta(&"solid_body", body)
	_add(n, decor_root)
	return n


## Props that look solid get a collider when scattered (no walking through crates).
const SOLID_DECOR: Array[String] = ["crate", "barrel", "rock_a", "rock_b", "rock_flat", "factory_crate_stack", "generator", "piston",
	"ticket_booth", "cupcake_house", "carnival_tent", "smokestack", "city_block_building", "tree_round", "tree_pine", "lollipop_tree",
	"gear_large", "assembly_arm", "train_car", "buoy", "chocolate_bar", "cookie_platform_deco", "market_stall", "bench", "table"]


## Scatters decoration on top of existing geometry (ray-placed), seeded.
## Keeps clear of the spawn and the mandatory route; solid props get colliders.
func scatter(names: Array, center: Vector3, extents: Vector2, count: int, min_scale: float = 0.8, max_scale: float = 1.3) -> void:
	if names.is_empty():
		return
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	for i: int in count:
		var p: Vector3 = center + Vector3(_rng.randf_range(-extents.x, extents.x), 0, _rng.randf_range(-extents.y, extents.y))
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.DOWN * 40.0, GameCharacter.LAYER_WORLD)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.8:
			continue
		var hp: Vector3 = hit["position"]
		var nm: String = names[_rng.randi() % names.size()]
		var solid: bool = SOLID_DECOR.has(nm)
		var too_close: bool = false
		for r: Dictionary in route:
			if Vector2(hp.x - (r["pos"] as Vector3).x, hp.z - (r["pos"] as Vector3).z).length() < (3.0 if solid else 1.5):
				too_close = true
				break
		if too_close:
			continue
		var sc: float = _rng.randf_range(min_scale, max_scale)
		var n: Node3D = prop(nm, hp, _rng.randf_range(0, 360), sc)
		if solid:
			_add_bounds_collider(n, hp)


func _add_bounds_collider(n: Node3D, at: Vector3) -> void:
	var aabb := AABB()
	var first: bool = true
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var local: AABB = (n.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb() if n.is_inside_tree() else mi.get_aabb()
		aabb = local if first else aabb.merge(local)
		first = false
	if first:
		return
	var body := StaticBody3D.new()
	body.collision_layer = GameCharacter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (aabb.size * n.scale).clamp(Vector3(0.3, 0.3, 0.3), Vector3(20, 20, 20)) * Vector3(0.85, 1.0, 0.85)
	cs.shape = bs
	cs.position = (aabb.get_center()) * n.scale
	body.add_child(cs)
	body.position = at
	body.rotation = n.rotation
	body.add_to_group(&"no_ledge")
	body.add_to_group(&"decor_solid")
	_geo_parent().add_child(body)
	n.set_meta(&"solid_body", body)


## Grass/flower carpet using MultiMeshInstance3D (one draw call per type).
func grass_field(center: Vector3, extents: Vector2, count: int, color: Color = Color(0, 0, 0, 0)) -> void:
	var base: Color = color if color.a > 0.0 else (theme["top"] as Color).darkened(0.1)
	var blade := _grass_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	var xforms: Array[Transform3D] = []
	for i: int in count:
		var p: Vector3 = center + Vector3(_rng.randf_range(-extents.x, extents.x), 0, _rng.randf_range(-extents.y, extents.y))
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 20.0, p + Vector3.DOWN * 30.0, GameCharacter.LAYER_WORLD)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.85:
			continue
		var s: float = _rng.randf_range(0.6, 1.3)
		xforms.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.8, 1.4), s)), hit["position"]))
	mm.instance_count = xforms.size()
	for i: int in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = MaterialLibrary.foliage(base, base.lightened(0.35), 0.12, 0.5)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 45.0
	_add(mmi, decor_root)


static var _grass: ArrayMesh = null


static func _grass_mesh() -> ArrayMesh:
	if _grass != null:
		return _grass
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in 3:
		var a: float = TAU * k / 3.0
		var dx: Vector3 = Vector3(cos(a), 0, sin(a)) * 0.07
		var n: Vector3 = Vector3(-sin(a), 0.3, cos(a)).normalized()
		var lean: Vector3 = Vector3(sin(a), 0, -cos(a)) * 0.05
		for v: Vector3 in [-dx, dx, lean + Vector3.UP * 0.45]:
			st.set_normal(n)
			st.add_vertex(v)
	_grass = st.commit()
	return _grass


# --- Collectibles ------------------------------------------------------------------

func _collectible(kind: StringName, id: String, pos: Vector3) -> Collectible:
	var c := Collectible.new()
	c.kind = kind
	c.collectible_id = id
	c.position = pos
	_add(c)
	return c


func spark(pos: Vector3) -> void:
	spark_count += 1
	_collectible(&"spark", "%s:spark_%03d" % [level_id, spark_count], pos + Vector3.UP * 0.6)


func sparks_line(a: Vector3, b: Vector3, n: int) -> void:
	for i: int in n:
		var t: float = float(i) / float(maxi(n - 1, 1))
		spark(a.lerp(b, t))


func sparks_arc(a: Vector3, b: Vector3, n: int, height: float = 2.5) -> void:
	for i: int in n:
		var t: float = float(i) / float(maxi(n - 1, 1))
		spark(a.lerp(b, t) + Vector3.UP * sin(t * PI) * height)


func sparks_ring(c: Vector3, r: float, n: int) -> void:
	for i: int in n:
		var a: float = TAU * float(i) / float(n)
		spark(c + Vector3(cos(a) * r, 0, sin(a) * r))


func sparks_column(base: Vector3, height: float, n: int) -> void:
	for i: int in n:
		spark(base + Vector3.UP * (height * float(i) / float(maxi(n - 1, 1))))


## Final designed bonus trail: places exactly the sparks still needed to
## reach `target` (100 per main level) evenly along a polyline.
func sparks_trail_to_total(points: Array, target: int = 100) -> void:
	var need: int = target - spark_count
	if need <= 0 or points.size() < 2:
		return
	# Sample the polyline and keep only samples with real floor below, so
	# bonus trails never float over voids or sit inside geometry.
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	var valid: Array[Vector3] = []
	var raw: Array[Vector3] = []
	for i: int in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var n: int = maxi(1, int(a.distance_to(b) / 0.4))
		for j: int in n:
			var p: Vector3 = a.lerp(b, float(j) / float(n))
			raw.append(p)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 4.0, GameCharacter.LAYER_WORLD)
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.7:
				valid.append(hit["position"])
	var pool: Array[Vector3] = valid if valid.size() >= need else raw
	for n: int in need:
		var idx: int = int((float(n) + 0.5) / float(need) * float(pool.size()))
		spark(pool[clampi(idx, 0, pool.size() - 1)])


func ticket(pos: Vector3) -> void:
	ticket_count += 1
	_collectible(&"ticket", "%s:ticket_%d" % [level_id, ticket_count], pos + Vector3.UP * 0.8)


func heart(pos: Vector3) -> void:
	_collectible(&"heart", "", pos + Vector3.UP * 0.6)


func core(pos: Vector3, world: StringName) -> Collectible:
	core_count += 1
	var c := _collectible(&"core", "%s:core" % level_id, pos + Vector3.UP * 1.2)
	c.core_world = world
	return c


# --- Flow -----------------------------------------------------------------------------

func spawn(pos: Vector3, facing: Vector3 = Vector3.FORWARD) -> void:
	root.call("set_spawn", pos, facing)
	route_point(pos)


func checkpoint(pos: Vector3, rot_y: float = 0.0) -> Checkpoint:
	checkpoint_count += 1
	var cp := Checkpoint.new()
	cp.checkpoint_id = "cp_%d" % checkpoint_count
	cp.position = pos
	cp.rotation.y = deg_to_rad(rot_y)
	_add(cp)
	return cp


func exit_portal(pos: Vector3, rot_y: float = 0.0, locked: bool = false, who: StringName = &"any") -> ExitPortal:
	exit_count += 1
	var e := ExitPortal.new()
	e.position = pos
	e.rotation.y = deg_to_rad(rot_y)
	e.locked = locked
	_add(e)
	route_point(pos, who)
	return e


func level_portal(pos: Vector3, target: StringName, rot_y: float = 0.0) -> LevelPortal:
	var p := LevelPortal.new()
	p.target_level = target
	p.position = pos
	p.rotation.y = deg_to_rad(rot_y)
	_add(p)
	return p


## Records a mandatory route node. who: both | caki | defko | any
func route_point(pos: Vector3, who: StringName = &"any", note: String = "") -> void:
	route.append({"pos": pos, "who": who, "note": note})


# --- Mechanisms -----------------------------------------------------------------------

func moving(pos: Vector3, size: Vector3, points: Array, speed: float = 2.5, opts: Dictionary = {}) -> MovingPlatform:
	var m := MovingPlatform.new()
	m.size = size
	m.points = PackedVector3Array(points)
	m.speed = speed
	m.wait_time = float(opts.get("wait", 0.8))
	m.loop = bool(opts.get("loop", false))
	m.powered = bool(opts.get("powered", true))
	m.cylinder = bool(opts.get("cylinder", false))
	m.top_color = opts.get("top", theme["alt_top"])
	m.side_color = opts.get("side", theme["alt_side"])
	m.position = pos
	_add(m)
	return m


func rotating(pos: Vector3, size: Vector3, dps: float, opts: Dictionary = {}) -> RotatingPlatform:
	var r := RotatingPlatform.new()
	r.size = size
	r.degrees_per_second = dps
	r.axis = opts.get("axis", Vector3.UP)
	r.disc = bool(opts.get("disc", false))
	r.stepwise = bool(opts.get("stepwise", false))
	r.step_degrees = float(opts.get("step", 90.0))
	r.top_color = opts.get("top", theme["alt_top"])
	r.side_color = opts.get("side", theme["alt_side"])
	r.powered = bool(opts.get("powered", true))
	r.position = pos
	r.rotation.y = deg_to_rad(float(opts.get("rot_y", 0.0)))
	_add(r)
	return r


func conveyor(pos: Vector3, size: Vector3, dir: Vector3, speed: float = 3.0, rot_y: float = 0.0) -> Conveyor:
	var c := Conveyor.new()
	c.size = size
	c.direction = dir
	c.speed = speed
	c.position = pos
	c.rotation.y = deg_to_rad(rot_y)
	_geo_parent().add_child(c)
	return c


func bounce(pos: Vector3, velocity: float = 17.0, radius: float = 1.0, color: Color = Color("ff7fb0")) -> BouncePad:
	var b := BouncePad.new()
	b.bounce_velocity = velocity
	b.radius = radius
	b.color = color
	b.position = pos
	_add(b)
	return b


func crumble(pos: Vector3, size: Vector3 = Vector3(2.5, 0.5, 2.5)) -> CrumblePlatform:
	var c := CrumblePlatform.new()
	c.size = size
	c.top_color = theme["top"]
	c.side_color = (theme["side"] as Color).darkened(0.1)
	c.position = pos
	_add(c)
	return c


func force_zone(pos: Vector3, size: Vector3, push: Vector3, gravity_scale: float = 1.0, powered: bool = true) -> ForceZone:
	var f := ForceZone.new()
	f.size = size
	f.push = push
	f.gravity_scale = gravity_scale
	f.powered = powered
	f.position = pos
	_add(f)
	return f


func water(pos: Vector3, size: Vector3, opts: Dictionary = {}) -> WaterVolume:
	var w := WaterVolume.new()
	w.size = size
	w.shallow = opts.get("shallow", theme["water_shallow"])
	w.deep = opts.get("deep", theme["water_deep"])
	w.damaging = bool(opts.get("damaging", false))
	w.raised_height = float(opts.get("raised", -1.0))
	w.position = pos
	_add(w)
	return w


func hazard(pos: Vector3, size: Vector3, mode: StringName = &"respawn", color: Color = Color(0, 0, 0, 0)) -> HazardZone:
	var h := HazardZone.new()
	h.size = size
	h.mode = mode
	h.visual_color = color
	h.position = pos
	_add(h)
	return h


func anchor(pos: Vector3) -> GrappleAnchor:
	var a := GrappleAnchor.new()
	a.position = pos
	_add(a)
	return a


func launch_pad(pos: Vector3, target_rel: Vector3) -> LaunchPad:
	var l := LaunchPad.new()
	l.target = target_rel
	l.position = pos
	_add(l)
	return l


func breakable(pos: Vector3, size: Vector3, mode: StringName = &"slam", persist_id: String = "") -> Breakable:
	var b := Breakable.new()
	b.size = size
	b.mode = mode
	b.persist_id = persist_id
	b.prop_name = "breakable_floor_tile" if mode == &"slam" else ("breakable_barrier" if mode == &"charge" else "")
	b.color = Color("b7793f") if mode != &"charge" else Color("8a5a2b")
	b.position = pos
	_geo_parent().add_child(b)
	return b


func push_block(pos: Vector3, axis_lock: Vector3 = Vector3.ONE) -> PushBlock:
	var p := PushBlock.new()
	p.axis_lock = axis_lock
	p.position = pos
	_add(p)
	return p


func liftable(pos: Vector3, weight_class: int = 1, color: Color = Color(0, 0, 0, 0), tag: StringName = &"", prop_name: String = "liftable_crate") -> Liftable:
	var l := Liftable.new()
	l.weight_class = weight_class
	l.weight = 2.0 if weight_class > 0 else 1.0
	l.color = color
	l.tag = tag
	l.prop_name = prop_name
	l.position = pos + Vector3.UP * 0.45
	_add(l)
	return l


func plate(pos: Vector3, required_weight: float = 1.0, latch: bool = false, color: Color = Color(0, 0, 0, 0)) -> PressurePlate:
	var p := PressurePlate.new()
	p.required_weight = required_weight
	p.latch = latch
	p.input_color = color
	p.position = pos
	_add(p)
	return p


func slam_plate(pos: Vector3) -> PressurePlate:
	var p := PressurePlate.new()
	p.slam_only = true
	p.required_weight = 99.0
	p.position = pos
	_add(p)
	return p


func lever(pos: Vector3, rot_y: float = 0.0, opts: Dictionary = {}) -> Lever:
	var l := Lever.new()
	l.complex = bool(opts.get("complex", false))
	l.timed = bool(opts.get("timed", false))
	l.duration = float(opts.get("duration", 6.0))
	l.pulse = bool(opts.get("pulse", false))
	l.one_shot = bool(opts.get("one_shot", false))
	l.position = pos
	l.rotation.y = deg_to_rad(rot_y)
	_add(l)
	return l


func socket(pos: Vector3, color: Color = Color(0, 0, 0, 0), tag: StringName = &"") -> ObjectSocket:
	var s := ObjectSocket.new()
	s.accept_color = color
	s.accept_tag = tag
	s.position = pos
	_add(s)
	return s


## Powered solid piece (gate, bridge, elevator, rising platform).
func mover(pos: Vector3, size: Vector3, on_offset: Vector3, opts: Dictionary = {}) -> PoweredMover:
	var m := PoweredMover.new()
	m.size = size
	m.on_offset = on_offset
	m.on_rotation_deg = opts.get("on_rot", Vector3.ZERO)
	m.duration = float(opts.get("duration", 0.9))
	m.appear = bool(opts.get("appear", false))
	m.top_color = opts.get("top", theme["alt_top"])
	m.side_color = opts.get("side", theme["alt_side"])
	m.stripes = float(opts.get("stripes", 0.6))
	m.prop_name = str(opts.get("prop", ""))
	m.powered = bool(opts.get("powered", false))
	m.position = pos
	m.rotation.y = deg_to_rad(float(opts.get("rot_y", 0.0)))
	_geo_parent().add_child(m)
	return m


func gate(pos: Vector3, width: float = 3.0, height: float = 3.2, rot_y: float = 0.0) -> PoweredMover:
	return mover(pos + Vector3.UP * height * 0.5, Vector3(width, height, 0.5), Vector3(0, height + 0.2, 0), {"rot_y": rot_y, "top": Color("c9a227"), "side": Color("5a3a78"), "stripes": 0.9})


func bridge(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> PoweredMover:
	return mover(pos, size, Vector3.ZERO, {"appear": true, "rot_y": rot_y})


func inverter(targets: Array) -> Inverter:
	var inv := Inverter.new()
	for t: Node in targets:
		inv.targets.append(t)
	_add(inv)
	return inv


func puzzle(id: String, mode: StringName, inputs: Array, outputs: Array, opts: Dictionary = {}) -> PuzzleController:
	var p := PuzzleController.new()
	p.puzzle_id = "%s:%s" % [level_id, id]
	p.mode = mode
	p.latch = bool(opts.get("latch", true))
	p.persistent = bool(opts.get("persistent", false))
	p.count_needed = int(opts.get("count", 1))
	p.hint_key = str(opts.get("hint", ""))
	p.signal_only = bool(opts.get("signal_only", false))
	var center := Vector3.ZERO
	for i: Node in inputs:
		center += (i as Node3D).position
	p.position = center / float(maxi(inputs.size(), 1))
	_add(p)
	for i: Node in inputs:
		p.add_input(i as PuzzleInput)
	for o: Node in outputs:
		p.add_output(o)
	return p


# --- Triggers / camera ---------------------------------------------------------------------

func hint(pos: Vector3, size: Vector3, key: String, duration: float = 5.0) -> TriggerZone:
	var t := TriggerZone.new()
	t.size = size
	t.hint_key = key
	t.hint_duration = duration
	t.position = pos
	_add(t)
	return t


func talk(pos: Vector3, size: Vector3, conversation: StringName) -> TriggerZone:
	var t := TriggerZone.new()
	t.size = size
	t.conversation = conversation
	t.position = pos
	_add(t)
	return t


func bark_zone(pos: Vector3, size: Vector3, speaker: StringName, key: String) -> TriggerZone:
	var t := TriggerZone.new()
	t.size = size
	t.bark_speaker = speaker
	t.bark_key = key
	t.position = pos
	_add(t)
	return t


func camera_zone(pos: Vector3, size: Vector3, distance: float, pitch: float = NAN, yaw: float = NAN, frame: Node3D = null) -> CameraZone:
	var z := CameraZone.new()
	z.size = size
	z.distance = distance
	z.pitch_deg = pitch
	z.yaw_deg = yaw
	z.frame_node = frame
	z.position = pos
	_add(z)
	return z


func crusher(pos: Vector3, size: Vector3, travel: float, period: float = 3.0, offset: float = 0.0) -> Crusher:
	var c := Crusher.new()
	c.size = size
	c.travel = travel
	c.period = period
	c.phase_offset = offset
	c.position = pos
	_add(c)
	return c


func ferris_wheel(center: Vector3, radius: float, cabins: int, dps: float, rot_y: float = 0.0, powered: bool = true) -> FerrisWheel:
	var f := FerrisWheel.new()
	f.radius = radius
	f.cabin_count = cabins
	f.degrees_per_second = dps
	f.powered = powered
	f.position = center
	f.rotation.y = deg_to_rad(rot_y)
	_add(f)
	return f


func pattern_display(pos: Vector3, plates: Array, controller: PuzzleController) -> PatternDisplay:
	var p := PatternDisplay.new()
	p.position = pos
	_add(p)
	p.setup(plates, controller)
	return p


func air_pocket(pos: Vector3, radius: float = 1.4) -> AirPocket:
	var a := AirPocket.new()
	a.radius = radius
	a.position = pos
	_add(a)
	return a


# --- Actors -----------------------------------------------------------------------------------

func enemy(family: StringName, pos: Vector3, patrol: Array = []) -> Node3D:
	var e := Enemy.new()
	e.family = family
	e.patrol_offsets = PackedVector3Array(patrol)
	e.position = pos
	_add(e)
	return e


func npc(model: String, pos: Vector3, rot_y: float, speaker: StringName, conversation: StringName, route_offsets: Array = [], bark_keys: Array = []) -> Node3D:
	var n := NPC.new()
	n.model_name = model
	n.speaker = speaker
	n.conversation = conversation
	n.route_offsets = PackedVector3Array(route_offsets)
	n.bark_keys = PackedStringArray(bark_keys)
	n.position = pos
	n.rotation.y = deg_to_rad(rot_y)
	_add(n)
	return n


# --- Finish ---------------------------------------------------------------------------------------

func finish() -> void:
	root.set_meta(&"spark_count", spark_count)
	root.set_meta(&"ticket_count", ticket_count)
	root.set_meta(&"core_count", core_count)
	root.set_meta(&"checkpoint_count", checkpoint_count)
	root.set_meta(&"exit_count", exit_count)
	root.set_meta(&"route", route)
	_ambient_particles()


func _ambient_particles() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var kind: String = str(theme.get("particles", ""))
	if kind == "":
		return
	var p := CPUParticles3D.new()
	p.amount = int(80 * SettingsManager.particle_scale())
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(40, 8, 40)
	p.gravity = Vector3.ZERO
	p.direction = Vector3(0.3, 0.2, 0.1)
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.7
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	p.mesh = q
	var colors: Dictionary = {"fireflies": Color(1.0, 0.95, 0.5), "petals": Color(1.0, 0.75, 0.85), "sugar": Color(1, 1, 1), "neon": Color(0.4, 1.0, 1.0), "bubbles": Color(0.85, 1.0, 1.0, 0.7), "embers": Color(1.0, 0.6, 0.2)}
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = colors.get(kind, Color.WHITE)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = kind in ["fireflies", "neon", "embers"]
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 2.0
	p.material_override = m
	if kind == "bubbles":
		p.gravity = Vector3(0, 0.6, 0)
	elif kind == "embers":
		p.gravity = Vector3(0, 0.4, 0)
	var holder := Node3D.new()
	holder.name = "AmbientParticles"
	holder.add_child(p)
	root.add_child(holder)
	holder.set_script(load("res://scripts/world/follow_camera.gd"))
