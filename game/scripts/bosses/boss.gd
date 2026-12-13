class_name Boss
extends Node3D
## Reusable multi-phase boss. Each boss = model + attack list + vulnerability
## mechanic. Loop per phase: attacks (telegraphed, readable) → vulnerable
## window → (hit?) → next. Damage comes from player actions (thrown objects
## into the weak point, ground slams, charges...), never from button mashing.

signal defeated()
signal phase_changed(phase: int)

## boss_id -> config
const BOSSES: Dictionary = {
	&"gardening_machine": {"model": "boss_gardening_machine", "name": "BOSS_W1", "hits": 6, "phases": 3, "vuln": "stall", "attacks": ["charge", "lob", "sweep"], "radius": 3.0, "speed": 9.0, "hint": "HINT_BOSS_W1", "scale": 0.8},
	&"chef_bonbon": {"model": "boss_chef_bonbon", "name": "BOSS_W2", "hits": 6, "phases": 3, "vuln": "dizzy", "attacks": ["stomp", "rain", "lob"], "radius": 2.6, "speed": 0.0, "hint": "HINT_BOSS_W2", "scale": 0.9},
	&"gravity_inspector": {"model": "boss_gravity_inspector", "name": "BOSS_W3", "hits": 6, "phases": 3, "vuln": "slam", "attacks": ["stomp", "lob", "sweep"], "radius": 2.4, "speed": 4.0, "hint": "HINT_BOSS_W3", "scale": 0.85},
	&"captain_carousel": {"model": "boss_captain_carousel", "name": "BOSS_W4", "hits": 6, "phases": 3, "vuln": "plates", "attacks": ["sweep", "lob", "rain"], "radius": 3.4, "speed": 0.0, "hint": "HINT_BOSS_W4", "scale": 1.0},
	&"factory_supervisor": {"model": "boss_factory_supervisor", "name": "BOSS_W5", "hits": 6, "phases": 3, "vuln": "slam_plate", "attacks": ["stomp", "charge", "rain"], "radius": 3.0, "speed": 6.0, "hint": "HINT_BOSS_W5", "scale": 0.85},
	&"director_zero": {"model": "boss_director_zero", "name": "BOSS_ZERO", "hits": 3, "phases": 1, "vuln": "external", "attacks": ["lob", "rain", "stomp"], "radius": 2.0, "speed": 3.0, "hint": "HINT_BOSS_ZERO", "scale": 1.2},
}

@export var boss_id: StringName = &"gardening_machine"
@export var arena_radius: float = 14.0
@export var arena_center: Vector3 = Vector3.ZERO

var cfg: Dictionary
var model: Node3D
var hits_left: int = 6
var phase: int = 1
var vulnerable: bool = false
var active: bool = false
var is_defeated: bool = false
var plates: Array[PressurePlate] = []  ## for "plates" vulnerability
var slam_plate: PressurePlate = null   ## for "slam_plate"
var _parts: Dictionary = {}
var _weak: Area3D
var _weak_glow: OmniLight3D
var _t: float = 0.0
var _danger_radius: float = 0.0
var _dizzy_stars: Label3D
var _home: Vector3
var _hit_cd: float = 0.0
var _vuln_consumed: bool = false


func _ready() -> void:
	cfg = BOSSES.get(boss_id, BOSSES[&"gardening_machine"])
	hits_left = int(cfg["hits"])
	_home = global_position
	add_to_group(&"bosses")
	add_to_group(&"slam_receiver")
	add_to_group(&"resettable")
	add_to_group(&"throw_target")
	model = Props.instance(str(cfg["model"]), 0.015)
	model.scale = Vector3.ONE * float(cfg.get("scale", 1.0))
	add_child(model)
	for n: Node in model.find_children("*", "Node3D", true, false):
		_parts[String(n.name)] = n
	var wp: Node3D = Props.part(model, "WeakPoint")
	_weak = Area3D.new()
	_weak.collision_layer = 0
	_weak.collision_mask = GameCharacter.LAYER_MOVABLES
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.6
	cs.shape = sph
	_weak.add_child(cs)
	(wp if wp != null else model).add_child(_weak)
	_weak.body_entered.connect(_on_weak_body)
	_weak_glow = OmniLight3D.new()
	_weak_glow.light_color = Color("ffd35c")
	_weak_glow.omni_range = 5.0
	_weak_glow.light_energy = 0.0
	_weak.add_child(_weak_glow)
	_dizzy_stars = Label3D.new()
	_dizzy_stars.text = "★ ✦ ★"
	_dizzy_stars.font_size = 110
	_dizzy_stars.pixel_size = 0.01
	_dizzy_stars.modulate = Color("ffd35c")
	_dizzy_stars.outline_size = 16
	_dizzy_stars.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dizzy_stars.position.y = 6.5
	_dizzy_stars.visible = false
	add_child(_dizzy_stars)
	# Solid body so heroes can't walk through the boss.
	var body := AnimatableBody3D.new()
	body.collision_layer = GameCharacter.LAYER_SOLID_NO_CAMERA
	var bcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = float(cfg["radius"]) * 0.75
	cyl.height = 3.5
	bcs.shape = cyl
	bcs.position.y = 1.75
	body.add_child(bcs)
	body.add_to_group(&"no_ledge")
	add_child(body)


func start() -> void:
	if active:
		return
	active = true
	EventBus.boss_started.emit(str(cfg["name"]), int(cfg["hits"]))
	EventBus.tutorial_hint.emit(tr(str(cfg["hint"])), 6.0)
	AudioManager.play_sfx("boss_roar")
	_brain()


func reset_encounter() -> void:
	# Health persists within a phase checkpoint; position and state reset.
	vulnerable = false
	_set_glow(false)
	_dizzy_stars.visible = false
	global_position = _home


# --- Brain ------------------------------------------------------------------

func _brain() -> void:
	while active and not is_defeated:
		var attacks: Array = cfg["attacks"]
		var count: int = 1 + phase
		for i: int in count:
			if not active or is_defeated:
				return
			await _do_attack(str(attacks[(i + phase) % attacks.size()]))
			await _sleep(maxf(0.9 - phase * 0.15, 0.35))
		if cfg["vuln"] == "external":
			continue
		await _vulnerable_window()
		await _sleep(0.6)


func _sleep(t: float) -> void:
	var left: float = t
	while left > 0.0 and is_inside_tree():
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()


func _target() -> GameCharacter:
	var lvl: Node = get_tree().get_first_node_in_group(&"level")
	if lvl != null:
		var p: Party = lvl.get("party") as Party
		if p != null:
			return p.active
	return null


func _face(p: Vector3, t: float = 0.3) -> void:
	var to: Vector3 = p - global_position
	var yaw: float = atan2(to.x, to.z)
	create_tween().tween_property(self, "rotation:y", rotation.y + wrapf(yaw - rotation.y, -PI, PI), t)


# --- Attacks (all telegraphed) -----------------------------------------------------

func _do_attack(kind: String) -> void:
	var tgt: GameCharacter = _target()
	if tgt == null:
		await _sleep(1.0)
		return
	match kind:
		"charge":
			await _attack_charge(tgt)
		"lob":
			await _attack_lob(tgt)
		"sweep":
			await _attack_sweep()
		"stomp":
			await _attack_stomp(tgt)
		"rain":
			await _attack_rain()


func _attack_charge(tgt: GameCharacter) -> void:
	var dest: Vector3 = tgt.global_position
	dest.y = global_position.y
	var dir: Vector3 = (dest - global_position).normalized()
	var end: Vector3 = arena_center + (global_position - arena_center).limit_length(1.0) * 0.0
	# Charge through the target to the far arena edge.
	end = global_position + dir * (arena_radius * 1.6)
	var from_c: Vector3 = end - arena_center
	from_c.y = 0.0
	end = arena_center + from_c.limit_length(arena_radius - 2.0)
	end.y = global_position.y
	_face(end, 0.4)
	var line := _telegraph_line(global_position, end, float(cfg["radius"]) * 1.4)
	AudioManager.play_sfx_3d("enemy_telegraph", global_position, 4.0)
	await _shake_model(0.9 - phase * 0.1)
	line.queue_free()
	var speed: float = float(cfg["speed"]) * (1.0 + phase * 0.2)
	_danger_radius = float(cfg["radius"])
	var dist: float = global_position.distance_to(end)
	var t: Tween = create_tween()
	t.tween_property(self, "global_position", end, dist / maxf(speed, 1.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	_danger_radius = 0.0
	EventBus.camera_shake.emit(0.6, 0.4)
	AudioManager.play_sfx_3d("charge_impact", global_position, 4.0)
	Effects.dust(global_position, 30)
	if cfg["vuln"] == "stall":
		_stalled = true


var _stalled: bool = false


func _attack_lob(tgt: GameCharacter) -> void:
	_face(tgt.global_position)
	await _shake_model(0.5)
	var n: int = 3 + phase
	for i: int in n:
		var p := BossProjectile.new()
		get_parent().add_child(p)
		var origin: Vector3 = global_position + Vector3.UP * 4.0
		p.global_position = origin
		var aim: Vector3 = tgt.global_position + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)) * (1.0 if i > 0 else 0.3)
		p.setup(origin, aim, 1.6 + i * 0.12)
		AudioManager.play_sfx_3d("throw", origin, 0.0, 0.1, 0.7)
		await _sleep(0.25)
	await _sleep(1.2)


func _attack_sweep() -> void:
	# Expanding shockwave ring: jump over it.
	await _shake_model(0.7)
	AudioManager.play_sfx_3d("ground_slam", global_position, 4.0)
	var ring := BossShockwave.new()
	get_parent().add_child(ring)
	ring.global_position = Vector3(global_position.x, arena_center.y, global_position.z)
	ring.setup(arena_radius + 2.0, 7.0 + phase * 1.5)
	var t: Tween = create_tween()
	t.tween_property(model, "rotation:y", model.rotation.y + TAU, 1.0)
	await _sleep(2.2)


func _attack_stomp(tgt: GameCharacter) -> void:
	var pos: Vector3 = tgt.global_position
	var circle := _telegraph_circle(pos, 3.0)
	_face(pos)
	await _sleep(1.1 - phase * 0.15)
	AudioManager.play_sfx_3d("ground_slam", pos, 4.0)
	EventBus.camera_shake.emit(0.5, 0.3)
	Effects.shockwave(pos, 3.2, Color(1, 0.6, 0.3, 0.8))
	Effects.dust(pos, 20)
	for c: Node in get_tree().get_nodes_in_group(&"characters"):
		var gc := c as GameCharacter
		if gc.global_position.distance_to(pos) < 3.0 and gc.global_position.y < pos.y + 1.2:
			gc.take_hit(pos, int(GameManager.difficulty()["boss_damage"]))
	circle.queue_free()
	await _sleep(0.6)


func _attack_rain() -> void:
	await _shake_model(0.6)
	var n: int = 5 + phase * 2
	for i: int in n:
		var a: float = randf() * TAU
		var r: float = randf_range(2.0, arena_radius - 1.0)
		var p: Vector3 = arena_center + Vector3(cos(a) * r, 0, sin(a) * r)
		var tgt: GameCharacter = _target()
		if i % 3 == 0 and tgt != null:
			p = tgt.global_position
		var proj := BossProjectile.new()
		get_parent().add_child(proj)
		proj.global_position = p + Vector3.UP * 18.0
		proj.setup(p + Vector3.UP * 18.0, p, 1.4)
		await _sleep(0.18)
	await _sleep(1.5)


func _shake_model(t: float) -> void:
	var tw: Tween = create_tween()
	var steps: int = maxi(2, int(t / 0.06))
	for i: int in steps:
		tw.tween_property(model, "position:x", 0.12 if i % 2 == 0 else -0.12, 0.06)
	tw.tween_property(model, "position:x", 0.0, 0.05)
	await tw.finished


func _telegraph_circle(pos: Vector3, r: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = MeshFactory.rounded_cylinder(r, 0.05, 0.02, 32)
	m.material_override = MaterialLibrary.energy(Color(1, 0.2, 0.15), Color(1, 0.7, 0.2), 3.0, 0.7)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(m)
	m.global_position = pos + Vector3.UP * 0.06
	m.scale = Vector3(0.2, 1, 0.2)
	create_tween().tween_property(m, "scale", Vector3.ONE, 0.5)
	return m


func _telegraph_line(a: Vector3, b: Vector3, width: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var len: float = a.distance_to(b)
	m.mesh = MeshFactory.rounded_box(Vector3(width, 0.05, len), 0.02)
	m.material_override = MaterialLibrary.energy(Color(1, 0.2, 0.15), Color(1, 0.7, 0.2), 3.0, 0.6)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(m)
	m.global_position = (a + b) * 0.5 + Vector3.UP * 0.06
	m.global_position.y = arena_center.y + 0.06
	m.rotation.y = atan2(b.x - a.x, b.z - a.z)
	return m


# --- Vulnerability --------------------------------------------------------------------

func _vulnerable_window() -> void:
	var opened: bool = false
	match str(cfg["vuln"]):
		"stall":
			if _stalled:
				opened = true
		"dizzy", "slam_rings":
			opened = true
		"slam":
			# Needs Defko's slam nearby; give the player a short window to do it.
			_dizzy_stars.visible = false
			var t: float = 0.0
			_slam_received = false
			var ring := _telegraph_circle(global_position, 4.5)
			ring.material_override = MaterialLibrary.energy(Color(0.3, 0.9, 1.0), Color(1, 1, 1), 2.0, 0.5)
			while t < 4.0 and not _slam_received:
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
			ring.queue_free()
			opened = _slam_received
		"plates":
			var t: float = 0.0
			while t < 6.0:
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
				var all_on: bool = not plates.is_empty()
				for p: PressurePlate in plates:
					all_on = all_on and p.is_active()
				if all_on:
					opened = true
					break
		"slam_plate":
			if slam_plate != null:
				slam_plate.reset_input()
				var t: float = 0.0
				while t < 6.0 and not slam_plate.is_active():
					await get_tree().physics_frame
					t += get_physics_process_delta_time()
				opened = slam_plate.is_active()
	_stalled = false
	if not opened:
		return
	vulnerable = true
	_vuln_consumed = false
	_set_glow(true)
	_dizzy_stars.visible = true
	AudioManager.play_sfx_3d("enemy_alert", global_position, 4.0, 0.0, 0.7)
	var window: float = (5.5 - phase * 0.5) * SettingsManager.timer_multiplier()
	var t2: float = 0.0
	while t2 < window and vulnerable and not _vuln_consumed:
		await get_tree().physics_frame
		t2 += get_physics_process_delta_time()
	vulnerable = false
	_set_glow(false)
	_dizzy_stars.visible = false


var _slam_received: bool = false


func on_ground_slam(_c: Node, pos: Vector3) -> void:
	if pos.distance_to(global_position) < 5.5:
		_slam_received = true
		if vulnerable:
			take_hit()


func on_charge_hit(_c: Node) -> void:
	if vulnerable:
		take_hit()


func _set_glow(on: bool) -> void:
	_weak_glow.light_energy = 3.0 if on else 0.0
	var wp: Node3D = Props.part(model, "WeakPoint")
	if wp != null:
		var s: float = 1.4 if on else 1.0
		create_tween().tween_property(wp, "scale", Vector3(s, s, s), 0.2).set_trans(Tween.TRANS_BACK)


func _on_weak_body(b: Node3D) -> void:
	if not vulnerable or not (b is Liftable):
		return
	var l := b as Liftable
	if l.is_held:
		return
	take_hit()
	Effects.burst(l.global_position, Color("ffd35c"), 24, 6.0, 0.3, 0.6, -8.0, true)
	l.call_deferred("return_home")


func throw_aim_point() -> Vector3:
	return _weak.global_position


func accepts_throw(_obj: Node) -> bool:
	return vulnerable


## External vulnerability window (finale imagination nodes).
func open_window(seconds: float) -> void:
	vulnerable = true
	_vuln_consumed = false
	_set_glow(true)
	_dizzy_stars.visible = true
	AudioManager.play_sfx_3d("enemy_alert", global_position, 4.0, 0.0, 0.7)
	await _sleep(seconds * SettingsManager.timer_multiplier())
	vulnerable = false
	_set_glow(false)
	_dizzy_stars.visible = false


## External hit (finale points, scripted).
func take_hit() -> void:
	if is_defeated or _hit_cd > 0.0:
		return
	_hit_cd = 0.8
	_vuln_consumed = true
	hits_left -= 1
	AudioManager.play_sfx_3d("boss_hit", global_position, 4.0)
	EventBus.camera_shake.emit(0.7, 0.4)
	EventBus.boss_health_changed.emit(hits_left, int(cfg["hits"]))
	var tw: Tween = create_tween()
	tw.tween_property(model, "scale", model.scale * Vector3(1.2, 0.8, 1.2), 0.08)
	tw.tween_property(model, "scale", Vector3.ONE * float(cfg.get("scale", 1.0)), 0.3).set_trans(Tween.TRANS_ELASTIC)
	if hits_left <= 0:
		_defeat()
		return
	var per_phase: int = maxi(1, int(cfg["hits"]) / int(cfg["phases"]))
	var new_phase: int = clampi(1 + (int(cfg["hits"]) - hits_left) / per_phase, 1, int(cfg["phases"]))
	if new_phase != phase:
		phase = new_phase
		phase_changed.emit(phase)
		EventBus.boss_phase_changed.emit(phase)
		AudioManager.play_sfx("boss_roar")


func _process(delta: float) -> void:
	_t += delta
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	if model == null:
		return
	# Idle "alive" motion of named parts.
	for p: String in ["ArmL", "ArmR"]:
		if _parts.has(p):
			(_parts[p] as Node3D).rotation.x = sin(_t * 2.0 + (0.0 if p == "ArmL" else PI)) * 0.25
	for p: String in ["RingA", "RingB", "Halo"]:
		if _parts.has(p):
			(_parts[p] as Node3D).rotation.y += delta * (1.5 if p != "RingB" else -1.2)
	if _parts.has("Base") and boss_id == &"captain_carousel":
		var spinning: bool = not vulnerable
		(_parts["Base"] as Node3D).rotation.y += delta * (1.2 if spinning else 0.0)
	for w: String in ["WheelFL", "WheelFR", "WheelBL", "WheelBR"]:
		if _parts.has(w) and _danger_radius > 0.0:
			(_parts[w] as Node3D).rotation.x += delta * 10.0
	if _parts.has("Head"):
		(_parts["Head"] as Node3D).rotation.z = sin(_t * 1.3) * 0.06
	model.position.y = sin(_t * 1.6) * 0.08 if not vulnerable else 0.0
	# Contact damage during dangerous movement.
	if _danger_radius > 0.0:
		for c: Node in get_tree().get_nodes_in_group(&"characters"):
			var gc := c as GameCharacter
			if gc.global_position.distance_to(global_position) < _danger_radius + gc.config.radius:
				gc.take_hit(global_position, int(GameManager.difficulty()["boss_damage"]), 11.0)


func _defeat() -> void:
	is_defeated = true
	active = false
	vulnerable = false
	_set_glow(false)
	_dizzy_stars.visible = true
	AudioManager.play_sfx_3d("boss_defeat_explosion", global_position, 6.0)
	EventBus.camera_shake.emit(1.0, 1.2)
	for i: int in 6:
		Effects.burst(global_position + Vector3(randf_range(-2, 2), randf_range(1, 5), randf_range(-2, 2)), Color("ffd35c"), 30, 8.0, 0.35, 0.8, -6.0, true)
		await _sleep(0.2)
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(model, "rotation:z", 0.4, 1.0)
	t.tween_property(model, "position:y", -1.0, 1.2)
	await t.finished
	EventBus.boss_defeated.emit(boss_id)
	defeated.emit()
