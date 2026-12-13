class_name Enemy
extends CharacterBody3D
## Reusable cartoon enemy with a readable state machine:
## Idle → Patrol → Alert → Approach → Telegraph → Action → Recovery,
## plus Stunned / Retreat / Defeated. Families configure movement style,
## attack type and animation of named model parts.

enum S { IDLE, PATROL, ALERT, APPROACH, TELEGRAPH, ACTION, RECOVERY, STUNNED, RETREAT, DEFEATED }

## family -> config
const FAMILIES: Dictionary = {
	&"spring_bot": {"model": "spring_bot", "move": "hopper", "speed": 2.6, "detect": 8.0, "attack": "hop", "hp": 1, "radius": 0.5, "height": 1.3},
	&"clean_bot": {"model": "clean_bot", "move": "walker", "speed": 2.2, "detect": 9.0, "attack": "charge", "hp": 2, "radius": 0.55, "height": 1.4},
	&"flyer_bot": {"model": "flyer_bot", "move": "flyer", "speed": 2.4, "detect": 10.0, "attack": "dive", "hp": 1, "radius": 0.45, "height": 0.9, "hover": 2.4},
	&"roller_clock": {"model": "roller_clock", "move": "roller", "speed": 3.2, "detect": 9.0, "attack": "charge", "hp": 2, "radius": 0.6, "height": 1.3},
	&"candy_blob": {"model": "candy_blob", "move": "hopper", "speed": 1.8, "detect": 7.0, "attack": "hop", "hp": 1, "radius": 0.5, "height": 1.1},
	&"mech_plant": {"model": "mech_plant", "move": "walker", "speed": 1.2, "detect": 11.0, "attack": "spit", "hp": 2, "radius": 0.45, "height": 1.7},
	&"gravity_orb": {"model": "gravity_orb", "move": "flyer", "speed": 1.6, "detect": 9.0, "attack": "pulse", "hp": 2, "radius": 0.6, "height": 1.25, "hover": 1.2},
	&"carnival_puppet": {"model": "carnival_puppet", "move": "walker", "speed": 2.0, "detect": 8.0, "attack": "swing", "hp": 2, "radius": 0.4, "height": 1.6},
	&"mech_fish": {"model": "mech_fish", "move": "swimmer", "speed": 2.6, "detect": 9.0, "attack": "charge", "hp": 1, "radius": 0.45, "height": 0.9, "hover": 0.0},
	&"factory_inspector": {"model": "factory_inspector", "move": "walker", "speed": 2.4, "detect": 10.0, "attack": "spit", "hp": 3, "radius": 0.45, "height": 1.35},
}

@export var family: StringName = &"spring_bot"
@export var patrol_offsets: PackedVector3Array = PackedVector3Array()

var cfg: Dictionary
var state: S = S.PATROL
var hp: int = 1
var home: Vector3
var target: GameCharacter = null
var model: Node3D
var _t: float = 0.0
var _patrol_idx: int = 0
var _dir: Vector3 = Vector3.FORWARD
var _hurt_cd: float = 0.0
var _anim_t: float = 0.0
var _parts: Dictionary = {}
var _exclaim: Label3D
var _touch: Area3D
var _hover_base: float = 0.0
static var _last_enemy_bark: int = -100000


func _ready() -> void:
	cfg = FAMILIES.get(family, FAMILIES[&"spring_bot"])
	hp = int(cfg["hp"])
	home = global_position
	collision_layer = GameCharacter.LAYER_ENEMIES
	collision_mask = GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES
	add_to_group(&"enemies")
	add_to_group(&"resettable")
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = float(cfg["radius"])
	cap.height = maxf(float(cfg["height"]), cap.radius * 2.0 + 0.01)
	shape.shape = cap
	shape.position.y = cap.height * 0.5
	add_child(shape)
	model = Props.instance(str(cfg["model"]), 0.012)
	add_child(model)
	for p: String in ["Body", "Head", "Eye", "Spring", "Foot", "BrushL", "BrushR", "Wheel", "Propeller", "ClawL", "ClawR", "Face", "HandHour", "HandMinute", "EyeL", "EyeR", "LegL", "LegR", "Stem", "Jaw", "Core", "RingA", "RingB", "ArmL", "ArmR", "Control", "Tail", "FinL", "FinR", "Clipboard", "Pot", "Cherry"]:
		var n: Node3D = Props.part(model, p)
		if n != null:
			_parts[p] = n
	_touch = Area3D.new()
	_touch.collision_layer = 0
	_touch.collision_mask = GameCharacter.LAYER_CHARACTERS
	var ts := CollisionShape3D.new()
	var tsph := SphereShape3D.new()
	tsph.radius = float(cfg["radius"]) + 0.35
	ts.shape = tsph
	ts.position.y = float(cfg["height"]) * 0.5
	_touch.add_child(ts)
	add_child(_touch)
	_touch.body_entered.connect(_on_touch)
	_exclaim = Label3D.new()
	_exclaim.text = "!"
	_exclaim.font = UITheme.display_font(800)
	_exclaim.font_size = 120
	_exclaim.pixel_size = 0.006
	_exclaim.outline_size = 18
	_exclaim.modulate = Color("ff5a3c")
	_exclaim.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_exclaim.position.y = float(cfg["height"]) + 0.8
	_exclaim.visible = false
	add_child(_exclaim)
	_hover_base = float(cfg.get("hover", 0.0))
	_dir = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()


func _flying() -> bool:
	return cfg["move"] in ["flyer", "swimmer"]


func _physics_process(delta: float) -> void:
	if state == S.DEFEATED:
		return
	_t += delta
	_hurt_cd = maxf(_hurt_cd - delta, 0.0)
	var v: Vector3 = Vector3.ZERO
	target = _find_target()
	match state:
		S.IDLE:
			if _t > 1.5:
				_set_state(S.PATROL)
			if target != null:
				_set_state(S.ALERT)
		S.PATROL:
			v = _patrol_velocity()
			if target != null:
				_set_state(S.ALERT)
		S.ALERT:
			_face(target)
			if _t > 0.5:
				_set_state(S.APPROACH)
		S.APPROACH:
			if target == null or target.global_position.distance_to(home) > float(cfg["detect"]) * 2.2:
				_set_state(S.RETREAT)
			else:
				var to: Vector3 = target.global_position - global_position
				to.y = 0.0
				_dir = to.normalized()
				var attack_range: float = 6.0 if cfg["attack"] in ["spit", "dive", "pulse"] else 3.2
				if to.length() < attack_range:
					_set_state(S.TELEGRAPH)
				else:
					v = _dir * float(cfg["speed"])
		S.TELEGRAPH:
			_face(target)
			if _t > 0.65:
				_set_state(S.ACTION)
				_begin_action()
		S.ACTION:
			v = _action_velocity(delta)
			if _t > 0.6:
				_set_state(S.RECOVERY)
		S.RECOVERY:
			if _t > 0.9:
				_set_state(S.APPROACH if target != null else S.PATROL)
		S.STUNNED:
			if _t > 2.2:
				_set_state(S.PATROL)
		S.RETREAT:
			var to_home: Vector3 = home - global_position
			to_home.y = 0.0
			if to_home.length() < 0.6:
				_set_state(S.PATROL)
			else:
				_dir = to_home.normalized()
				v = _dir * float(cfg["speed"])
	_move(v, delta)
	_animate(delta)


func _find_target() -> GameCharacter:
	var best: GameCharacter = null
	var best_d: float = float(cfg["detect"])
	for c: Node in get_tree().get_nodes_in_group(&"characters"):
		var gc := c as GameCharacter
		if gc.state == GameCharacter.State.KNOCKOUT or gc.state == GameCharacter.State.CINEMATIC:
			continue
		var d: float = gc.global_position.distance_to(global_position)
		if d < best_d and absf(gc.global_position.y - global_position.y) < 4.0:
			best_d = d
			best = gc
	return best


func _set_state(s: S) -> void:
	state = s
	_t = 0.0
	_exclaim.visible = s in [S.ALERT, S.TELEGRAPH]
	match s:
		S.ALERT:
			AudioManager.play_sfx_3d("enemy_alert", global_position, -4.0)
			var now: int = Time.get_ticks_msec()
			if now - _last_enemy_bark > 20000:
				_last_enemy_bark = now
				var lvl: Node = get_tree().get_first_node_in_group(&"level")
				var party: Party = lvl.get("party") as Party if lvl != null else null
				if party != null and party.companion() != null:
					var cid: String = String(party.companion().character_id).to_upper()
					DialogueManager.bark(party.companion().character_id, "BARK_ENEMY_" + cid, 1.8)
		S.TELEGRAPH:
			AudioManager.play_sfx_3d("enemy_telegraph", global_position, -2.0)
			_exclaim.modulate = Color("ffd35c")
		_:
			_exclaim.modulate = Color("ff5a3c")


func _face(t: Node3D) -> void:
	if t == null:
		return
	var to: Vector3 = t.global_position - global_position
	to.y = 0.0
	if to.length() > 0.1:
		_dir = to.normalized()


func _patrol_velocity() -> Vector3:
	if patrol_offsets.is_empty():
		# Wander around home.
		if global_position.distance_to(home) > 3.5 or is_on_wall():
			_dir = (home - global_position).normalized() * Vector3(1, 0, 1)
			_dir = _dir.normalized() if _dir.length() > 0.1 else Vector3.FORWARD
		return _dir * float(cfg["speed"]) * 0.5
	var wp: Vector3 = home + patrol_offsets[_patrol_idx]
	var to: Vector3 = wp - global_position
	to.y = 0.0
	if to.length() < 0.5:
		_patrol_idx = (_patrol_idx + 1) % patrol_offsets.size()
	_dir = to.normalized() if to.length() > 0.01 else _dir
	return _dir * float(cfg["speed"]) * 0.6


func _begin_action() -> void:
	AudioManager.play_sfx_3d("enemy_attack", global_position)
	match str(cfg["attack"]):
		"hop":
			velocity.y = 9.0
		"spit":
			_spawn_projectile()
		"pulse":
			Effects.shockwave(global_position, 3.0, Color(0.6, 0.4, 1.0, 0.8))
			for c: Node in get_tree().get_nodes_in_group(&"characters"):
				var gc := c as GameCharacter
				if gc.global_position.distance_to(global_position) < 3.0:
					gc.take_hit(global_position, 1)


func _action_velocity(_delta: float) -> Vector3:
	match str(cfg["attack"]):
		"charge":
			return _dir * float(cfg["speed"]) * 3.0
		"hop":
			return _dir * float(cfg["speed"]) * 2.0
		"dive":
			var tp: Vector3 = target.global_position if target != null else global_position
			return (tp - global_position).normalized() * 7.0
		"swing":
			return _dir * 2.0
	return Vector3.ZERO


func _spawn_projectile() -> void:
	if target == null:
		return
	var p := EnemyProjectile.new()
	get_parent().add_child(p)
	p.global_position = global_position + Vector3.UP * float(cfg["height"]) * 0.8 + _dir * 0.5
	p.velocity = Effects.ballistic_velocity(p.global_position, target.global_position + Vector3.UP * 0.6, 14.0, 1.0)


func _move(v: Vector3, delta: float) -> void:
	velocity.x = v.x
	velocity.z = v.z
	if _flying():
		var want_y: float = home.y + _hover_base + sin(Time.get_ticks_msec() / 600.0) * 0.3
		if state == S.ACTION and cfg["attack"] == "dive":
			velocity.y = v.y
		else:
			velocity.y = (want_y - global_position.y) * 3.0
	else:
		if not is_on_floor():
			velocity.y -= 26.0 * delta
		elif cfg["move"] == "hopper" and state in [S.PATROL, S.APPROACH, S.RETREAT] and v.length() > 0.1:
			velocity.y = 4.5
			AudioManager.play_sfx_3d("bounce_pad", global_position, -16.0, 0.2, 1.5)
		# Don't walk off ledges.
		if is_on_floor() and v.length() > 0.1 and not _ground_ahead():
			velocity.x = 0.0
			velocity.z = 0.0
			_dir = -_dir
	move_and_slide()
	if global_position.y < home.y - 30.0:
		reset_encounter()


func _ground_ahead() -> bool:
	var p: Vector3 = global_position + _dir * (float(cfg["radius"]) + 0.5) + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 2.0, GameCharacter.LAYER_WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _animate(delta: float) -> void:
	_anim_t += delta
	var yaw: float = atan2(_dir.x, _dir.z)
	model.rotation.y = lerp_angle(model.rotation.y, yaw, 1.0 - exp(-10.0 * delta))
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var tele: float = 1.0 if state == S.TELEGRAPH else 0.0
	# Telegraph: wind-up shake + squash so dangerous actions are readable.
	model.scale = Vector3.ONE * (1.0 + tele * 0.08 * sin(_anim_t * 40.0)) if state != S.STUNNED else Vector3(1.15, 0.8, 1.15)
	if state == S.STUNNED:
		model.rotation.z = sin(_anim_t * 10.0) * 0.2
	else:
		model.rotation.z = 0.0
	if _parts.has("Propeller"):
		(_parts["Propeller"] as Node3D).rotation.y += delta * 25.0
	for w: String in ["Wheel"]:
		if _parts.has(w):
			(_parts[w] as Node3D).rotation.x += delta * speed * 3.0
	if family == &"roller_clock" and _parts.has("Body"):
		(_parts["Body"] as Node3D).rotation.y += delta * speed * 2.5
	if _parts.has("HandMinute"):
		(_parts["HandMinute"] as Node3D).rotation.z -= delta * 4.0
	if _parts.has("HandHour"):
		(_parts["HandHour"] as Node3D).rotation.z -= delta * 0.6
	for b: String in ["BrushL", "BrushR"]:
		if _parts.has(b):
			(_parts[b] as Node3D).rotation.y += delta * (14.0 if b == "BrushL" else -14.0)
	for r: String in ["RingA", "RingB"]:
		if _parts.has(r):
			(_parts[r] as Node3D).rotate_object_local(Vector3.RIGHT if r == "RingA" else Vector3.FORWARD, delta * 2.0)
	var stride: float = sin(_anim_t * (4.0 + speed * 2.0))
	for lg: Array in [["LegL", 1.0], ["LegR", -1.0], ["ArmL", -1.0], ["ArmR", 1.0], ["FinL", 1.0], ["FinR", -1.0]]:
		if _parts.has(lg[0]):
			(_parts[lg[0]] as Node3D).rotation.x = stride * float(lg[1]) * clampf(speed * 0.25, 0.1, 0.7)
	if _parts.has("Tail"):
		(_parts["Tail"] as Node3D).rotation.y = sin(_anim_t * 8.0) * 0.5
	if _parts.has("Jaw"):
		(_parts["Jaw"] as Node3D).rotation.x = (0.5 if state in [S.TELEGRAPH, S.ACTION] else 0.1) * absf(sin(_anim_t * 6.0))
	if _parts.has("Spring"):
		(_parts["Spring"] as Node3D).scale.y = 1.0 + (0.3 if not is_on_floor() else -0.15)
	if _parts.has("Body") and cfg["move"] == "hopper" and family == &"candy_blob":
		var sq: float = 1.0 + sin(_anim_t * 8.0) * 0.08
		(_parts["Body"] as Node3D).scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))


func _on_touch(b: Node) -> void:
	var c := b as GameCharacter
	if c == null or state in [S.DEFEATED, S.STUNNED]:
		return
	# Stomp from above defeats small enemies.
	if c.velocity.y < -2.0 and c.global_position.y > global_position.y + float(cfg["height"]) * 0.6:
		c.bounce(9.0)
		on_attacked(c, 1, Vector3.DOWN)
		return
	if state in [S.ACTION, S.APPROACH, S.TELEGRAPH, S.PATROL]:
		c.take_hit(global_position, 1)


func on_attacked(_by: Node, power: int, dir: Vector3) -> void:
	if state == S.DEFEATED or _hurt_cd > 0.0:
		return
	_hurt_cd = 0.35
	hp -= power
	AudioManager.play_sfx_3d("enemy_hit", global_position)
	Effects.burst(global_position + Vector3.UP * 0.8, Color(1, 1, 1), 10, 4.0, 0.2, 0.4)
	if hp <= 0:
		_defeat(dir)
	else:
		velocity = dir * 6.0 + Vector3.UP * 4.0
		_set_state(S.STUNNED)


func _defeat(dir: Vector3) -> void:
	_set_state(S.DEFEATED)
	_exclaim.visible = false
	collision_layer = 0
	_touch.set_deferred("monitoring", false)
	AudioManager.play_sfx_3d("enemy_defeat", global_position)
	Effects.burst(global_position + Vector3.UP * 0.6, Color("ffd35c"), 22, 6.0, 0.25, 0.7, -10.0, true)
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(model, "position", dir * 1.5 + Vector3.UP * 1.5, 0.35)
	t.tween_property(model, "rotation:x", TAU, 0.35)
	t.tween_property(model, "scale", Vector3.ZERO, 0.4)
	t.chain().tween_callback(func() -> void: visible = false)


func reset_encounter() -> void:
	hp = int(cfg["hp"])
	global_position = home
	velocity = Vector3.ZERO
	collision_layer = GameCharacter.LAYER_ENEMIES
	_touch.set_deferred("monitoring", true)
	model.position = Vector3.ZERO
	model.rotation = Vector3.ZERO
	model.scale = Vector3.ONE
	visible = true
	reset_physics_interpolation()
	_set_state(S.PATROL)
