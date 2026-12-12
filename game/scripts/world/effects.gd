class_name Effects
extends RefCounted
## Lightweight one-shot visual effects (particle bursts, rings, flashes).
## All effects respect the particle-quality setting and free themselves.

static var _mat_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}


static func _scene_root() -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.current_scene if tree != null else null


static func _particle_material(color: Color, emissive: bool) -> StandardMaterial3D:
	var key: String = color.to_html() + str(emissive)
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissive:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.5
	_mat_cache[key] = m
	return m


static func _quad(size: float) -> QuadMesh:
	var key: float = snappedf(size, 0.01)
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	_mesh_cache[key] = q
	return q


## Generic radial burst (dust, sparkles, confetti).
static func burst(pos: Vector3, color: Color, amount: int = 16, speed: float = 4.0, size: float = 0.18, lifetime: float = 0.6, gravity: float = -6.0, emissive: bool = false, spread: float = 180.0) -> void:
	var root: Node = _scene_root()
	if root == null or DisplayServer.get_name() == "headless":
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(2, int(amount * SettingsManager.particle_scale()))
	p.lifetime = lifetime
	p.mesh = _quad(size)
	p.material_override = _particle_material(color, emissive)
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color, 0.0))
	p.color_ramp = grad
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.finished.connect(p.queue_free)


static func dust(pos: Vector3, amount: int = 10) -> void:
	burst(pos + Vector3.UP * 0.1, Color(0.92, 0.86, 0.74, 0.8), amount, 2.5, 0.35, 0.5, 1.0, false, 80.0)


static func sparkle(pos: Vector3, color: Color = Color(1.0, 0.9, 0.4), amount: int = 14) -> void:
	burst(pos, color, amount, 3.5, 0.14, 0.55, -2.0, true)


static func confetti(pos: Vector3, amount: int = 40) -> void:
	for c: Color in [Color("ff6b6b"), Color("f6c945"), Color("2fa4a9"), Color("8e6cff")]:
		burst(pos, c, amount / 4, 7.0, 0.2, 1.2, -9.0, false, 60.0)


static func shockwave(pos: Vector3, radius: float = 3.0, color: Color = Color(1, 0.95, 0.8, 0.8)) -> void:
	var root: Node = _scene_root()
	if root == null or DisplayServer.get_name() == "headless":
		return
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.0
	torus.rings = 32
	mi.mesh = torus
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.1
	mi.scale = Vector3(0.2, 0.3, 0.2)
	var t: Tween = mi.create_tween().set_parallel(true)
	t.tween_property(mi, "scale", Vector3(radius, 0.3, radius), 0.35).set_ease(Tween.EASE_OUT)
	t.tween_property(m, "albedo_color:a", 0.0, 0.35)
	t.chain().tween_callback(mi.queue_free)


## A ballistic launch velocity that reaches `to` from `from` with an apex
## `apex_height` above the higher point.
static func ballistic_velocity(from: Vector3, to: Vector3, gravity: float, apex_height: float, gravity_down: float = -1.0) -> Vector3:
	var gd: float = gravity if gravity_down <= 0.0 else gravity_down
	var top: float = maxf(from.y, to.y) + apex_height
	var vy: float = sqrt(2.0 * gravity * maxf(top - from.y, 0.1))
	var t_up: float = vy / gravity
	var t_down: float = sqrt(2.0 * maxf(top - to.y, 0.05) / gd)
	var t: float = t_up + t_down
	var h: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z) / t
	return Vector3(h.x, vy, h.z)
