class_name GameCharacter
extends CharacterBody3D
## Production third-person platformer controller shared by Ćaki and Defko.
## Reads a CharacterIntent each physics tick (from the player or the companion
## AI), so control can switch instantly. Character-specific moves live in
## Ability child nodes; tuning lives in a MovementConfig resource.

signal jumped(air_jump: bool)
signal landed(impact_speed: float)
signal state_changed(new_state: int)
signal took_hit()
signal anim_event(anim: StringName)  ## one-shot animation requests for the visual

enum State { NORMAL, ABILITY, LEDGE_HANG, LEDGE_CLIMB, SWIM, STUN, KNOCKOUT, CINEMATIC }

const LAYER_WORLD: int = 1
const LAYER_CHARACTERS: int = 2
const LAYER_ENEMIES: int = 4
const LAYER_PICKUPS: int = 8
const LAYER_MOVABLES: int = 16
const LAYER_TRIGGERS: int = 32
const LAYER_HAZARDS: int = 64
const LAYER_SOLID_NO_CAMERA: int = 128  ## solid for heroes, ignored by the camera (bosses)

@export var character_id: StringName = &"caki"
@export var config: MovementConfig
@export var display_name_key: String = "NAME_CAKI"

var intent: CharacterIntent = CharacterIntent.new()
var is_player_controlled: bool = false
var state: State = State.NORMAL
var active_ability: Ability = null
var abilities: Dictionary = {}  # StringName -> Ability
var facing: Vector3 = Vector3.FORWARD
var visual: Node3D = null  # CharacterVisual
var hold_socket: Marker3D
var held_object: Node3D = null
var crawling: bool = false
var sprinting: bool = false
var pushing: bool = false
var air_jumps_used: int = 0
var last_safe_position: Vector3 = Vector3.ZERO
var last_safe_facing: Vector3 = Vector3.FORWARD
var time_in_air: float = 0.0
var peak_fall_speed: float = 0.0
var breath: float = 14.0
var underwater: bool = false
var ground_surface: StringName = &"stone"
var external_velocity: Vector3 = Vector3.ZERO  # wind, conveyors
var gravity_scale: float = 1.0
var hidden_by_cinematic: bool = false

var _coyote: float = 0.0
var _ballistic: bool = false
var _jump_buffer: float = 0.0
var _jump_cut: bool = false
var _was_on_floor: bool = true
var _stun_timer: float = 0.0
var _ledge_cooldown: float = 0.0
var _ledge_point: Vector3
var _ledge_normal: Vector3
var _climb_t: float = 0.0
var _climb_from: Vector3
var _water_areas: Array[Node] = []
var _safe_timer: float = 0.0
var _collision: CollisionShape3D
var _capsule: CapsuleShape3D
var _interact_area: Area3D
var _current_interactable: Node = null
var _footstep_timer: float = 0.0
var _idle_time: float = 0.0
var _conveyors: Array[Node] = []


func _ready() -> void:
	if config == null:
		config = MovementConfig.new()
	add_to_group(&"characters")
	collision_layer = LAYER_CHARACTERS
	collision_mask = LAYER_WORLD | LAYER_MOVABLES | LAYER_SOLID_NO_CAMERA
	floor_max_angle = deg_to_rad(config.max_floor_angle_deg)
	floor_snap_length = 0.35
	floor_constant_speed = true
	floor_block_on_wall = true
	platform_on_leave = CharacterBody3D.PLATFORM_ON_LEAVE_ADD_UPWARD_VELOCITY
	safe_margin = 0.02
	_collision = CollisionShape3D.new()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = config.radius
	_capsule.height = config.height
	_collision.shape = _capsule
	_collision.position.y = config.height * 0.5
	add_child(_collision)
	hold_socket = Marker3D.new()
	hold_socket.name = "HoldSocket"
	hold_socket.position = Vector3(0, config.height + 0.45, 0.15)
	add_child(hold_socket)
	_interact_area = Area3D.new()
	_interact_area.name = "InteractArea"
	_interact_area.collision_layer = 0
	_interact_area.collision_mask = LAYER_PICKUPS | LAYER_TRIGGERS | LAYER_MOVABLES
	_interact_area.monitorable = false
	var ishape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.5
	ishape.shape = sph
	ishape.position = Vector3(0, config.height * 0.5, 0.4)
	_interact_area.add_child(ishape)
	add_child(_interact_area)
	breath = config.breath_time
	last_safe_position = global_position
	for c: Node in get_children():
		if c is Ability:
			var a := c as Ability
			a.setup(self)
			abilities[a.ability_id] = a


func has_ability_node(id: StringName) -> bool:
	return abilities.has(id) and (abilities[id] as Ability).is_unlocked()


func get_ability(id: StringName) -> Ability:
	return abilities.get(id) as Ability


func height() -> float:
	return config.crawl_height if crawling else config.height


func center() -> Vector3:
	return global_position + Vector3.UP * height() * 0.5


func horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func set_state(s: State) -> void:
	if s == state:
		return
	state = s
	state_changed.emit(s)


# --- Main loop --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_ledge_cooldown = maxf(_ledge_cooldown - delta, 0.0)
	for a: Ability in abilities.values():
		a.tick(delta)
	match state:
		State.CINEMATIC:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, config.ground_deceleration * delta)
			velocity.z = move_toward(velocity.z, 0.0, config.ground_deceleration * delta)
			_move(delta)
		State.KNOCKOUT:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
			_move(delta)
		State.STUN:
			_stun_timer -= delta
			_apply_gravity(delta)
			if is_on_floor():
				velocity.x = move_toward(velocity.x, 0.0, config.ground_deceleration * 0.5 * delta)
				velocity.z = move_toward(velocity.z, 0.0, config.ground_deceleration * 0.5 * delta)
			_move(delta)
			if _stun_timer <= 0.0:
				set_state(State.SWIM if _in_water_deep() else State.NORMAL)
		State.ABILITY:
			if active_ability == null or not active_ability.physics_active(delta):
				end_ability()
			_move(delta)
		State.LEDGE_HANG:
			_ledge_hang_process(delta)
		State.LEDGE_CLIMB:
			_ledge_climb_process(delta)
		State.SWIM:
			_swim_process(delta)
			_move(delta)
		_:
			_normal_process(delta)
			_move(delta)
	_post_move(delta)
	if is_player_controlled:
		_update_interactable()


func _move(delta: float) -> void:
	var ext: Vector3 = external_velocity
	if not _conveyors.is_empty() and is_on_floor():
		for c: Node in _conveyors:
			ext += c.call("conveyor_velocity") as Vector3
	velocity += ext
	var pre_y: float = velocity.y
	_try_step_up(delta)
	move_and_slide()
	velocity -= ext
	# Preserve upward velocity when hitting ceilings softly (cartoon feel).
	if is_on_ceiling() and pre_y > 0.0:
		velocity.y = minf(velocity.y, 0.0)
	external_velocity = Vector3.ZERO


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y <= 0.0:
		return
	var g: float = config.gravity * gravity_scale
	if velocity.y < 0.0:
		g *= config.fall_gravity_multiplier
	elif _jump_cut:
		g *= config.jump_cut_gravity_multiplier
	velocity.y = maxf(velocity.y - g * delta, -config.terminal_velocity)


func _normal_process(delta: float) -> void:
	var on_floor: bool = is_on_floor()
	var assist: bool = SettingsManager.get_bool("accessibility", "jump_assist")
	if on_floor:
		_coyote = config.coyote_time * (1.8 if assist else 1.0)
		air_jumps_used = 0
		_jump_cut = false
	else:
		_coyote -= delta
	if intent.jump_pressed:
		_jump_buffer = config.jump_buffer * (1.5 if assist else 1.0)
	else:
		_jump_buffer -= delta
	# Abilities first (dash, slam, grapple, charge, interactions...).
	for a: Ability in abilities.values():
		if a.is_unlocked() and a.try_trigger(intent):
			if state == State.ABILITY:
				return
	# Horizontal movement.
	var input_dir: Vector3 = intent.move
	var mag: float = clampf(input_dir.length(), 0.0, 1.0)
	var target_speed: float = 0.0
	sprinting = intent.sprint and mag > 0.3 and not crawling
	if mag > 0.01:
		if mag < 0.55:
			target_speed = lerpf(0.0, config.walk_speed, mag / 0.55)
		else:
			target_speed = lerpf(config.walk_speed, config.run_speed, (mag - 0.55) / 0.45)
		if sprinting:
			target_speed = config.sprint_speed
		if held_object != null:
			target_speed *= config.carry_speed_multiplier
		if crawling:
			target_speed = minf(target_speed, config.walk_speed * 0.8)
	var desired: Vector3 = input_dir.normalized() * target_speed if mag > 0.01 else Vector3.ZERO
	var hv: Vector3 = horizontal_velocity()
	var accel: float = config.ground_acceleration if desired.length() > hv.length() * 0.9 else config.ground_deceleration
	if not on_floor:
		accel *= config.air_control
		# No input in the air: keep momentum (light drag) instead of braking.
		if mag < 0.05:
			accel *= 0.08
		# Precision air brake while holding focus (Ćaki precision jump).
		if intent.focus_held and abilities.has(&"precision"):
			accel *= 1.6
			desired *= 0.6
	elif _on_slippery():
		accel *= 0.18
	# Sharp reversal: cancel momentum quickly for responsive input.
	if on_floor and mag > 0.3 and hv.length() > 1.0 and hv.normalized().dot(input_dir.normalized()) < -0.5:
		accel *= 1.8
	hv = hv.move_toward(desired, accel * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	# Facing / turning.
	if mag > 0.05 and not pushing:
		var target_face: Vector3 = input_dir.normalized()
		var turn: float = config.turn_speed * (0.45 if not on_floor else 1.0) * delta
		facing = _rotate_toward(facing, target_face, turn)
	# Jumping.
	if _jump_buffer > 0.0:
		if on_floor or _coyote > 0.0:
			_do_jump(config.jump_velocity, false)
		elif air_jumps_used == 0 or not on_floor:
			# Air jump abilities (wall jump has priority inside the abilities).
			for a: Ability in abilities.values():
				if a.is_unlocked() and a.try_air_jump():
					_jump_buffer = 0.0
					break
	if velocity.y <= 0.0:
		_ballistic = false
	if not intent.jump_held and velocity.y > 0.0 and not _ballistic:
		_jump_cut = true
	_apply_gravity(delta)
	# Ledge grab when falling next to a ledge.
	if not on_floor and velocity.y < 0.0 and held_object == null and _ledge_cooldown <= 0.0 and not crawling:
		_try_grab_ledge()
	_update_footsteps(delta, on_floor)
	if mag < 0.05 and on_floor:
		_idle_time += delta
	else:
		_idle_time = 0.0


func idle_time() -> float:
	return _idle_time


func _do_jump(v: float, air: bool) -> void:
	velocity.y = v
	_jump_buffer = 0.0
	_coyote = 0.0
	_jump_cut = false
	floor_snap_length = 0.0
	jumped.emit(air)
	ProgressionManager.add_stat("jumps")
	AudioManager.play_sfx_3d("jump_" + String(character_id), global_position, -4.0)
	if not air:
		anim_event.emit(&"jump")


## Public jump used by abilities (double jump, wall jump, bounce pads).
func perform_air_jump(v: float, anim: StringName) -> void:
	velocity.y = v
	_jump_cut = false
	_jump_buffer = 0.0
	floor_snap_length = 0.0
	jumped.emit(true)
	anim_event.emit(anim)


## Sets a launch velocity that is not shortened by releasing jump.
func launch(v: Vector3) -> void:
	velocity = v
	_jump_cut = false
	_ballistic = true
	floor_snap_length = 0.0
	_coyote = 0.0


func bounce(v: float) -> void:
	velocity.y = v
	_ballistic = true
	_jump_cut = false
	floor_snap_length = 0.0
	air_jumps_used = 0
	if state == State.ABILITY:
		end_ability()
	anim_event.emit(&"jump")


func _rotate_toward(from: Vector3, to: Vector3, max_angle: float) -> Vector3:
	var a: float = atan2(from.x, from.z)
	var b: float = atan2(to.x, to.z)
	var d: float = wrapf(b - a, -PI, PI)
	a += clampf(d, -max_angle, max_angle)
	return Vector3(sin(a), 0.0, cos(a))


func _on_slippery() -> bool:
	var c: Object = get_last_slide_collision().get_collider() if get_slide_collision_count() > 0 else null
	return c is Node and (c as Node).is_in_group(&"slippery")


func _try_step_up(delta: float) -> void:
	if not is_on_floor() or state != State.NORMAL:
		return
	# Probe along the input direction: after being blocked by a step the slid
	# velocity is ~0, so velocity alone can't detect the step.
	if intent.move.length() < 0.2:
		return
	var motion: Vector3 = intent.move.normalized() * maxf(horizontal_velocity().length(), 3.0) * delta
	var from: Transform3D = global_transform
	if not test_move(from, motion):
		return
	var up: Vector3 = Vector3.UP * config.step_height
	if test_move(from, up):
		return
	var raised: Transform3D = from.translated(up)
	# Advance far enough that the capsule's bottom is over the step.
	var fwd: Vector3 = intent.move.normalized() * (config.radius + 0.12)
	if test_move(raised, fwd):
		return
	var stepped: Transform3D = raised.translated(fwd)
	var col := KinematicCollision3D.new()
	if test_move(stepped, -up * 1.05, col) and col.get_normal().y > 0.7:
		var drop: float = col.get_travel().length()
		if drop < config.step_height - 0.03:
			# Land on the step (it is higher than where we stand).
			global_position = stepped.origin + Vector3.DOWN * (drop - 0.02)


func _post_move(delta: float) -> void:
	var on_floor: bool = is_on_floor()
	if on_floor and not _was_on_floor:
		var impact: float = peak_fall_speed
		landed.emit(impact)
		_on_landed(impact)
	if not on_floor:
		time_in_air += delta
		peak_fall_speed = maxf(peak_fall_speed, -velocity.y)
	else:
		time_in_air = 0.0
		peak_fall_speed = 0.0
		floor_snap_length = 0.35
	_was_on_floor = on_floor
	# Track last safe ground for hazard respawns.
	if on_floor and state == State.NORMAL:
		_safe_timer += delta
		if _safe_timer > 0.3:
			_safe_timer = 0.0
			var c: Object = get_last_slide_collision().get_collider() if get_slide_collision_count() > 0 else null
			if c is StaticBody3D and not (c as Node).is_in_group(&"unsafe") and get_floor_normal().y > 0.85:
				last_safe_position = global_position
				last_safe_facing = facing
				_detect_surface(c as Node)
	# Underwater breath.
	if underwater:
		breath -= delta
		if breath <= 0.0:
			breath = config.breath_time * 0.5
			take_hit(global_position + Vector3.DOWN, 1)
	else:
		breath = minf(breath + delta * 6.0, config.breath_time)


func _detect_surface(n: Node) -> void:
	for s: StringName in [&"grass", &"wood", &"metal", &"candy", &"stone"]:
		if n.is_in_group(StringName("surface_" + String(s))):
			ground_surface = s
			return
	ground_surface = &"stone"


func _on_landed(impact: float) -> void:
	for a: Ability in abilities.values():
		a.on_landed(impact)
	if state != State.NORMAL:
		return
	if impact > config.hard_landing_speed:
		anim_event.emit(&"land_hard")
		_stun_timer = 0.28
		set_state(State.STUN)
		velocity.x *= 0.2
		velocity.z *= 0.2
		AudioManager.play_sfx_3d("land_hard", global_position)
		EventBus.character_landed_hard.emit(self)
		EventBus.camera_shake.emit(0.25, 0.2)
	elif impact > 4.0:
		anim_event.emit(&"land_soft")
		AudioManager.play_sfx_3d("land_soft", global_position, -6.0)


func _update_footsteps(delta: float, on_floor: bool) -> void:
	var speed: float = horizontal_velocity().length()
	if not on_floor or speed < 1.0:
		_footstep_timer = 0.0
		return
	_footstep_timer -= delta
	if _footstep_timer <= 0.0:
		_footstep_timer = clampf(2.2 / speed, 0.22, 0.55)
		var surf: String = String(ground_surface)
		if _in_water_shallow():
			surf = "water"
		AudioManager.play_sfx_3d("footstep_" + surf, global_position, -12.0 if is_player_controlled else -16.0, 0.12)


# --- Abilities ---------------------------------------------------------------

func begin_ability(a: Ability) -> void:
	if active_ability != null and active_ability != a:
		active_ability.cancel()
	active_ability = a
	set_state(State.ABILITY)


func end_ability() -> void:
	var a: Ability = active_ability
	active_ability = null
	if state == State.ABILITY:
		set_state(State.SWIM if _in_water_deep() else State.NORMAL)
	if a != null:
		a.on_end()


func cancel_actions() -> void:
	if active_ability != null:
		active_ability.cancel()
		active_ability = null
	if state in [State.ABILITY, State.LEDGE_HANG, State.LEDGE_CLIMB]:
		set_state(State.NORMAL)


# --- Ledges ------------------------------------------------------------------

func _try_grab_ledge() -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var h: float = config.height
	var dir: Vector3 = facing
	var hv: Vector3 = horizontal_velocity()
	if hv.length() > 0.5:
		dir = hv.normalized()
	var chest: Vector3 = global_position + Vector3.UP * h * 0.8
	var q := PhysicsRayQueryParameters3D.create(chest, chest + dir * (config.radius + 0.5), LAYER_WORLD)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return false
	var n: Vector3 = hit["normal"]
	if absf(n.y) > 0.3 or (hit["collider"] as Node).is_in_group(&"no_ledge") or not hit["collider"] is StaticBody3D:
		return false
	var wall_pt: Vector3 = hit["position"]
	var probe_from: Vector3 = wall_pt - n * 0.25 + Vector3.UP * (h * 0.6)
	var q2 := PhysicsRayQueryParameters3D.create(probe_from, probe_from + Vector3.DOWN * (h * 0.9), LAYER_WORLD)
	q2.exclude = [get_rid()]
	var top: Dictionary = space.intersect_ray(q2)
	if top.is_empty() or (top["normal"] as Vector3).y < 0.75:
		return false
	var ledge_y: float = (top["position"] as Vector3).y
	var rel: float = ledge_y - global_position.y
	if rel < h * 0.6 or rel > h * 1.35:
		return false
	# Headroom above the ledge so the character can stand there.
	var q3 := PhysicsRayQueryParameters3D.create(Vector3(probe_from.x, ledge_y + 0.05, probe_from.z), Vector3(probe_from.x, ledge_y + h, probe_from.z), LAYER_WORLD)
	if not space.intersect_ray(q3).is_empty():
		return false
	_ledge_point = Vector3(wall_pt.x, ledge_y, wall_pt.z)
	_ledge_normal = Vector3(n.x, 0.0, n.z).normalized()
	facing = -_ledge_normal
	velocity = Vector3.ZERO
	global_position = _ledge_point + _ledge_normal * (config.radius + 0.06) + Vector3.DOWN * (h * 0.92)
	set_state(State.LEDGE_HANG)
	anim_event.emit(&"ledge_grab")
	AudioManager.play_sfx_3d("grapple_attach", global_position, -10.0, 0.1, 0.8)
	return true


func _ledge_hang_process(_delta: float) -> void:
	velocity = Vector3.ZERO
	var toward_wall: float = intent.move.dot(-_ledge_normal) if intent.move.length() > 0.3 else 0.0
	if intent.jump_pressed or toward_wall > 0.5:
		_climb_from = global_position
		_climb_t = 0.0
		set_state(State.LEDGE_CLIMB)
		anim_event.emit(&"ledge_climb")
	elif intent.secondary_pressed or toward_wall < -0.5:
		_ledge_cooldown = 0.45
		global_position += _ledge_normal * 0.15
		set_state(State.NORMAL)


func _ledge_climb_process(delta: float) -> void:
	_climb_t += delta / 0.38
	var t: float = clampf(_climb_t, 0.0, 1.0)
	var top: Vector3 = _ledge_point - _ledge_normal * (config.radius + 0.25) + Vector3.UP * 0.04
	var mid: Vector3 = Vector3(_climb_from.x, top.y + 0.05, _climb_from.z)
	if t < 0.6:
		global_position = _climb_from.lerp(mid, ease(t / 0.6, 0.6))
	else:
		global_position = mid.lerp(top, (t - 0.6) / 0.4)
	velocity = Vector3.ZERO
	if t >= 1.0:
		set_state(State.NORMAL)
		_was_on_floor = true
		apply_floor_snap()


# --- Swimming ------------------------------------------------------------------

func enter_water(area: Node) -> void:
	if not _water_areas.has(area):
		_water_areas.append(area)
	if _in_water_deep() and state == State.NORMAL:
		set_state(State.SWIM)
		AudioManager.play_sfx_3d("splash_enter", global_position)
		anim_event.emit(&"swim_idle")


func exit_water(area: Node) -> void:
	_water_areas.erase(area)
	if _water_areas.is_empty() and state == State.SWIM:
		set_state(State.NORMAL)
		underwater = false


func water_surface() -> float:
	var y: float = -INF
	for a: Node in _water_areas:
		y = maxf(y, float(a.get("surface_y")))
	return y


func _in_water_deep() -> bool:
	if _water_areas.is_empty():
		return false
	return water_surface() - global_position.y > config.height * 0.62


func _in_water_shallow() -> bool:
	return not _water_areas.is_empty() and water_surface() > global_position.y


func _swim_process(delta: float) -> void:
	var surface: float = water_surface()
	if _water_areas.is_empty() or (surface - global_position.y < config.height * 0.45 and is_on_floor()):
		set_state(State.NORMAL)
		underwater = false
		return
	var float_y: float = surface - config.height * 0.72
	var depth: float = float_y - global_position.y
	underwater = surface - (global_position.y + config.height * 0.9) > 0.05
	var dir: Vector3 = intent.move
	var desired: Vector3 = dir * config.swim_speed * (1.35 if intent.sprint else 1.0)
	var hv: Vector3 = horizontal_velocity().move_toward(desired, config.swim_accel * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	if dir.length() > 0.05:
		facing = _rotate_toward(facing, dir.normalized(), config.turn_speed * 0.6 * delta)
	var vy: float = velocity.y
	if intent.secondary_held:
		vy = move_toward(vy, -config.swim_speed * 0.8, config.swim_accel * delta)
	elif intent.jump_held and depth > 0.25:
		vy = move_toward(vy, config.swim_speed * 0.9, config.swim_accel * delta)
	else:
		# Buoyancy toward the floating height.
		vy = move_toward(vy, clampf(depth * 4.0, -3.0, 3.0), config.swim_accel * 0.6 * delta)
	velocity.y = vy
	if intent.jump_pressed and absf(depth) < 0.35:
		velocity.y = config.jump_velocity * 0.85
		set_state(State.NORMAL)
		anim_event.emit(&"jump")
		AudioManager.play_sfx_3d("splash_enter", global_position, -6.0, 0.1, 1.3)
	_footstep_timer -= delta
	if dir.length() > 0.3 and _footstep_timer <= 0.0:
		_footstep_timer = 0.6
		AudioManager.play_sfx_3d("swim_stroke", global_position, -10.0)


func refill_breath() -> void:
	breath = config.breath_time


# --- Damage / respawn ------------------------------------------------------------

func take_hit(from_pos: Vector3, amount: int = 1, knockback: float = 7.0) -> bool:
	if state in [State.KNOCKOUT, State.CINEMATIC]:
		return false
	if not GameManager.damage(amount, self):
		return false
	cancel_actions()
	drop_held(false)
	var away: Vector3 = global_position - from_pos
	away.y = 0.0
	if away.length() < 0.01:
		away = -facing
	velocity = away.normalized() * knockback + Vector3.UP * 5.5
	floor_snap_length = 0.0
	_stun_timer = 0.5
	set_state(State.STUN)
	anim_event.emit(&"hurt")
	took_hit.emit()
	AudioManager.play_sfx_3d("damage_" + String(character_id), global_position)
	EventBus.camera_shake.emit(0.35, 0.25)
	return true


func stun(duration: float) -> void:
	cancel_actions()
	_stun_timer = duration
	set_state(State.STUN)
	anim_event.emit(&"stunned")


func knockout() -> void:
	cancel_actions()
	drop_held(false)
	set_state(State.KNOCKOUT)
	anim_event.emit(&"knockout")


func teleport_to(pos: Vector3, face: Vector3 = Vector3.ZERO) -> void:
	cancel_actions()
	global_position = pos
	velocity = Vector3.ZERO
	if face.length() > 0.1:
		facing = Vector3(face.x, 0.0, face.z).normalized()
	reset_physics_interpolation()
	_was_on_floor = false
	peak_fall_speed = 0.0
	if visual != null:
		visual.call("snap_to_body")


func revive() -> void:
	set_state(State.NORMAL)
	anim_event.emit(&"respawn")


func set_cinematic(on: bool) -> void:
	if on:
		cancel_actions()
		set_state(State.CINEMATIC)
	elif state == State.CINEMATIC:
		set_state(State.NORMAL)


# --- Carrying ---------------------------------------------------------------

func pick_up(obj: Node3D) -> void:
	held_object = obj
	anim_event.emit(&"pick_up")
	AudioManager.play_sfx_3d("pickup", global_position)


func drop_held(gentle: bool = true) -> void:
	if held_object == null:
		return
	var obj: Node3D = held_object
	held_object = null
	if obj.has_method("released"):
		obj.call("released", self, gentle)


# --- Conveyors / external forces ------------------------------------------------

func add_conveyor(c: Node) -> void:
	if not _conveyors.has(c):
		_conveyors.append(c)


func remove_conveyor(c: Node) -> void:
	_conveyors.erase(c)


# --- Interaction ----------------------------------------------------------------

func _update_interactable() -> void:
	var best: Node = null
	var best_d: float = INF
	for n: Node in _interact_area.get_overlapping_areas() + _interact_area.get_overlapping_bodies():
		var target: Node = n
		if not target.has_method("can_interact"):
			target = n.get_parent()
			if target == null or not target.has_method("can_interact"):
				continue
		if not bool(target.call("can_interact", self)):
			continue
		var d: float = (target as Node3D).global_position.distance_squared_to(global_position) if target is Node3D else 0.0
		if d < best_d:
			best_d = d
			best = target
	if best != _current_interactable:
		_current_interactable = best
		if best != null:
			EventBus.interaction_prompt.emit("%s  %s" % [InputManager.prompt(&"interact"), str(best.call("get_prompt", self))], true)
		else:
			EventBus.interaction_prompt.emit("", false)
	if best != null and intent.interact_pressed and state == State.NORMAL:
		best.call("interact", self)
		_current_interactable = null
		EventBus.interaction_prompt.emit("", false)


func clear_interactable() -> void:
	if _current_interactable != null:
		_current_interactable = null
		EventBus.interaction_prompt.emit("", false)


func current_interactable() -> Node:
	return _current_interactable


func set_crawling(on: bool) -> bool:
	if on == crawling:
		return true
	if not on:
		# Only stand up when there is room.
		var params := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = config.radius * 0.95
		cap.height = config.height
		params.shape = cap
		params.transform = Transform3D(Basis(), global_position + Vector3.UP * (config.height * 0.5 + 0.02))
		params.collision_mask = LAYER_WORLD
		params.exclude = [get_rid()]
		if not get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty():
			return false
	crawling = on
	_capsule.height = maxf(height(), config.radius * 2.0 + 0.01)
	_collision.position.y = height() * 0.5
	return true
