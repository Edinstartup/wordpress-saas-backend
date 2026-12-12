class_name CameraRig
extends Node3D
## Third-person platformer camera: mouse/stick orbit, SpringArm3D collision,
## vertical smoothing that ignores small jumps, look-ahead, adaptive zoom,
## auto-recentering, camera zones (boss/puzzle framing), smooth target
## switching and settings-scaled shake.

@export var fov: float = 65.0
@export var distance: float = 5.5
@export var min_distance: float = 1.2
@export var max_distance: float = 9.0
@export var pivot_height: float = 1.35
@export var default_pitch_deg: float = -16.0
@export var mouse_sensitivity: float = 0.0024
@export var stick_speed: float = 2.8
@export var switch_transition_time: float = 0.3

var yaw: float = 0.0
var pitch: float = deg_to_rad(-16.0)
var target: GameCharacter = null
var spring: SpringArm3D
var camera: Camera3D
var input_enabled: bool = true
var frame_target: Node3D = null  ## boss/point to keep in frame

var _pos: Vector3
var _ground_y: float = 0.0
var _trans_t: float = 1.0
var _trans_from: Vector3
var _manual_t: float = 10.0
var _zones: Array[Node] = []
var _cur_distance: float = 5.5
var _trauma: float = 0.0
var _shake_t: float = 0.0
var _noise := FastNoiseLite.new()
var _recenter_tween_t: float = -1.0
var _recenter_from: float = 0.0
var _recenter_to: float = 0.0
var _look_ahead: Vector3 = Vector3.ZERO


func _ready() -> void:
	top_level = true
	process_priority = 50
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	spring = SpringArm3D.new()
	spring.collision_mask = GameCharacter.LAYER_WORLD
	var sph := SphereShape3D.new()
	sph.radius = 0.28
	spring.shape = sph
	spring.margin = 0.12
	add_child(spring)
	camera = Camera3D.new()
	camera.fov = fov
	camera.near = 0.08
	camera.far = 600.0
	spring.add_child(camera)
	camera.current = true
	_cur_distance = distance
	pitch = deg_to_rad(default_pitch_deg)
	_noise.frequency = 2.5
	EventBus.camera_shake.connect(shake)
	EventBus.camera_zone_entered.connect(func(z: Node) -> void:
		if not _zones.has(z):
			_zones.append(z))
	EventBus.camera_zone_exited.connect(func(z: Node) -> void: _zones.erase(z))
	EventBus.settings_applied.connect(_apply_settings)
	_apply_settings()


func _apply_settings() -> void:
	camera.fov = fov


func set_target(t: GameCharacter, animate: bool) -> void:
	if animate and target != null:
		_trans_from = _pos
		_trans_t = 0.0
	target = t
	if not animate:
		_pos = _target_point()
		_ground_y = t.global_position.y
		global_position = _pos
		reset_physics_interpolation()


func snap_behind(face: Vector3) -> void:
	yaw = atan2(-face.x, -face.z)
	_pos = _target_point()
	global_position = _pos


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := event as InputEventMouseMotion
		var sens: float = mouse_sensitivity * SettingsManager.get_float("gameplay", "camera_sensitivity")
		var inv_x: float = -1.0 if SettingsManager.get_bool("gameplay", "invert_x") else 1.0
		var inv_y: float = -1.0 if SettingsManager.get_bool("gameplay", "invert_y") else 1.0
		yaw -= m.relative.x * sens * inv_x
		pitch -= m.relative.y * sens * inv_y
		_clamp_pitch()
		_manual_t = 0.0
		_recenter_tween_t = -1.0
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _clamp_pitch() -> void:
	pitch = clampf(pitch, deg_to_rad(-70.0), deg_to_rad(40.0))


func _target_point() -> Vector3:
	if target == null:
		return global_position
	var p: Vector3 = target.get_global_transform_interpolated().origin
	return p + Vector3.UP * (pivot_height if not target.crawling else 0.8)


func _process(delta: float) -> void:
	if target == null:
		return
	var sens: float = SettingsManager.get_float("gameplay", "camera_sensitivity")
	if input_enabled and not get_tree().paused:
		var look: Vector2 = InputManager.get_look_vector()
		if look.length() > 0.01:
			var inv_x: float = -1.0 if SettingsManager.get_bool("gameplay", "invert_x") else 1.0
			var inv_y: float = -1.0 if SettingsManager.get_bool("gameplay", "invert_y") else 1.0
			yaw -= look.x * stick_speed * sens * delta * inv_x
			pitch -= look.y * stick_speed * 0.7 * sens * delta * inv_y
			_clamp_pitch()
			_manual_t = 0.0
			_recenter_tween_t = -1.0
		if Input.is_action_just_pressed(&"focus"):
			_start_recenter()
	_manual_t += delta
	_update_zone(delta)
	_auto_recenter(delta)
	_follow(delta)
	_apply_shake(delta)
	rotation = Vector3(pitch, yaw, 0.0)
	spring.spring_length = _cur_distance


func _start_recenter() -> void:
	_recenter_from = yaw
	var f: Vector3 = target.facing
	_recenter_to = yaw + wrapf(atan2(f.x, f.z) + PI - yaw, -PI, PI)
	_recenter_tween_t = 0.0


func _auto_recenter(delta: float) -> void:
	if _recenter_tween_t >= 0.0:
		_recenter_tween_t += delta / 0.25
		var t: float = clampf(_recenter_tween_t, 0.0, 1.0)
		yaw = lerp_angle(_recenter_from, _recenter_to, smoothstep(0.0, 1.0, t))
		pitch = lerpf(pitch, deg_to_rad(default_pitch_deg), t * 0.3)
		if t >= 1.0:
			_recenter_tween_t = -1.0
		return
	if frame_target != null and is_instance_valid(frame_target):
		var d: Vector3 = frame_target.global_position - target.global_position
		var want: float = atan2(-d.x, -d.z)
		yaw = lerp_angle(yaw, want, 1.0 - exp(-(1.2 if _manual_t > 1.0 else 0.2) * delta))
		return
	if not SettingsManager.get_bool("gameplay", "auto_recenter") or _manual_t < 1.6:
		return
	var v: Vector3 = target.horizontal_velocity()
	if v.length() < 2.5 or not target.is_on_floor():
		return
	var want_yaw: float = atan2(-v.x, -v.z)
	var diff: float = wrapf(want_yaw - yaw, -PI, PI)
	if absf(diff) > deg_to_rad(110.0):
		return  # running toward the camera: don't whip around
	yaw += clampf(diff, -1.0, 1.0) * minf(1.0, delta * 1.4) * 0.6


func _update_zone(delta: float) -> void:
	var want_dist: float = distance
	var zone: Node = _zones[_zones.size() - 1] if not _zones.is_empty() else null
	if zone != null and is_instance_valid(zone):
		want_dist = float(zone.get("distance"))
		var zp: float = float(zone.get("pitch_deg"))
		if not is_nan(zp) and _manual_t > 1.0:
			pitch = lerp_angle(pitch, deg_to_rad(zp), 1.0 - exp(-1.5 * delta))
		var zy: float = float(zone.get("yaw_deg"))
		if not is_nan(zy) and _manual_t > 1.0:
			yaw = lerp_angle(yaw, deg_to_rad(zy), 1.0 - exp(-1.2 * delta))
		var ft: Node3D = zone.get("frame_node") as Node3D
		frame_target = ft
	else:
		frame_target = null
	# Adaptive zoom with speed.
	var speed: float = target.horizontal_velocity().length()
	want_dist += clampf((speed - 6.0) * 0.18, 0.0, 1.2)
	want_dist = clampf(want_dist, min_distance, max_distance)
	_cur_distance = lerpf(_cur_distance, want_dist, 1.0 - exp(-2.5 * delta))


func _follow(delta: float) -> void:
	var raw: Vector3 = _target_point()
	var on_floor: bool = target.is_on_floor() or target.state in [GameCharacter.State.SWIM, GameCharacter.State.LEDGE_HANG]
	# Vertical: track the ground height, ignore normal jump arcs.
	var feet_y: float = raw.y - pivot_height
	if on_floor:
		_ground_y = lerpf(_ground_y, feet_y, 1.0 - exp(-10.0 * delta))
	elif feet_y < _ground_y - 0.3:
		_ground_y = lerpf(_ground_y, feet_y, 1.0 - exp(-14.0 * delta))
	elif feet_y > _ground_y + 2.6:
		_ground_y = lerpf(_ground_y, feet_y - 2.6, 1.0 - exp(-8.0 * delta))
	var desired: Vector3 = Vector3(raw.x, _ground_y + pivot_height, raw.z)
	# Look-ahead in the direction of travel.
	var hv: Vector3 = target.horizontal_velocity()
	_look_ahead = _look_ahead.lerp(hv * 0.12, 1.0 - exp(-2.0 * delta))
	desired += _look_ahead.limit_length(1.2)
	_pos = _pos.lerp(desired, 1.0 - exp(-14.0 * delta))
	if _trans_t < 1.0:
		_trans_t = minf(_trans_t + delta / switch_transition_time, 1.0)
		var s: float = smoothstep(0.0, 1.0, _trans_t)
		global_position = _trans_from.lerp(_pos, s)
	else:
		global_position = _pos


func shake(strength: float, duration: float) -> void:
	var mult: float = SettingsManager.get_float("accessibility", "camera_shake")
	_trauma = clampf(maxf(_trauma, strength * mult), 0.0, 1.0)
	_shake_t = maxf(_shake_t, duration)


func _apply_shake(delta: float) -> void:
	if _trauma <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	_shake_t -= delta
	if _shake_t <= 0.0:
		_trauma = maxf(_trauma - delta * 3.0, 0.0)
	var t: float = Time.get_ticks_msec() / 1000.0
	var a: float = _trauma * _trauma * 0.35
	camera.h_offset = _noise.get_noise_2d(t * 40.0, 0.0) * a
	camera.v_offset = _noise.get_noise_2d(0.0, t * 40.0) * a


func make_current() -> void:
	camera.current = true
