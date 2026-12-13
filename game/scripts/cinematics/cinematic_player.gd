class_name CinematicPlayer
extends Node
## Timeline-driven in-engine cinematics. A cinematic is an Array of step
## Dictionaries executed in order:
##   {"cut": [pos, look_at]}                 instant camera cut
##   {"cam": [pos, look_at], "t": 2.0}       smooth camera move (tween)
##   {"orbit": [center, radius, height, from_deg, to_deg], "t": 3}
##   {"say": &"conversation_id"}             dialogue (synchronized, awaits)
##   {"anim": [node, &"anim"]}               character/model animation event
##   {"move": [node, pos], "t": 1.0}         move an actor
##   {"face": [node, target_pos]}
##   {"wait": 1.0}
##   {"fade_out": 0.5} / {"fade_in": 0.5}
##   {"sfx": "name"} {"music": "name"} {"shake": [strength, dur]}
##   {"call": Callable}                      timeline event
##   {"apply": Callable}                     state change ALWAYS applied, even when skipped
## Skipping (cinematic_skip) jumps to the end and runs every "apply" step,
## so story/progression changes are never lost.

signal finished(skipped: bool)

var camera: Camera3D
var _steps: Array = []
var _skipped: bool = false
var _running: bool = false
var _letterbox: CanvasLayer
var _bars: Array[ColorRect] = []
var _skip_label: Label
var _prev_camera: Camera3D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera = Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = 55.0
	camera.far = 800.0
	add_child(camera)
	_letterbox = CanvasLayer.new()
	_letterbox.layer = 50
	add_child(_letterbox)
	for i: int in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.anchor_right = 1.0
		if i == 0:
			r.anchor_bottom = 0.0
			r.offset_bottom = 0.0
		else:
			r.anchor_top = 1.0
			r.anchor_bottom = 1.0
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_letterbox.add_child(r)
		_bars.append(r)
	_skip_label = Label.new()
	_skip_label.anchor_left = 1.0
	_skip_label.anchor_right = 1.0
	_skip_label.offset_left = -420
	_skip_label.offset_right = -30
	_skip_label.offset_top = 20
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	_skip_label.add_theme_font_size_override("font_size", 24)
	_letterbox.add_child(_skip_label)
	_letterbox.visible = false


func is_running() -> bool:
	return _running


func play(steps: Array) -> void:
	_steps = steps
	_skipped = false
	_running = true
	_prev_camera = get_viewport().get_camera_3d()
	camera.current = true
	_letterbox.visible = true
	_skip_label.text = tr("UI_SKIP_HINT") % InputManager.prompt(&"cinematic_skip")
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(_bars[0], "offset_bottom", 110.0, 0.4)
	t.tween_property(_bars[1], "offset_top", -110.0, 0.4)
	GameManager.in_cinematic = true
	EventBus.cinematic_started.emit()
	for s: Dictionary in _steps:
		if _skipped:
			break
		await _run_step(s)
	# Always apply persistent state changes (also when skipped).
	for s: Dictionary in _steps:
		if s.has("apply") and (_skipped or not s.has("_done")):
			(s["apply"] as Callable).call()
	if _skipped:
		DialogueManager.request_skip()
		await SceneManager.fade_out(0.25)
		await SceneManager.fade_in(0.25)
	_end()


func _end() -> void:
	var t: Tween = create_tween().set_parallel(true)
	t.tween_property(_bars[0], "offset_bottom", 0.0, 0.3)
	t.tween_property(_bars[1], "offset_top", 0.0, 0.3)
	_running = false
	GameManager.in_cinematic = false
	EventBus.cinematic_finished.emit()
	if _prev_camera != null and is_instance_valid(_prev_camera):
		_prev_camera.current = true
	_letterbox.visible = false
	finished.emit(_skipped)


func _unhandled_input(event: InputEvent) -> void:
	if _running and not DialogueManager.is_active() and event.is_action_pressed(&"cinematic_skip"):
		get_viewport().set_input_as_handled()
		skip()


func skip() -> void:
	_skipped = true


func _wait(t: float) -> void:
	var left: float = t
	while left > 0.0 and not _skipped:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _run_step(s: Dictionary) -> void:
	var dur: float = float(s.get("t", 0.0))
	if s.has("cut"):
		var c: Array = s["cut"]
		camera.global_position = c[0]
		camera.look_at(c[1], Vector3.UP)
	elif s.has("cam"):
		var c: Array = s["cam"]
		var from_pos: Vector3 = camera.global_position
		var from_q: Quaternion = camera.global_basis.get_rotation_quaternion()
		var to_t := Transform3D(Basis(), c[0]).looking_at(c[1], Vector3.UP)
		var to_q: Quaternion = to_t.basis.get_rotation_quaternion()
		var tt: float = 0.0
		while tt < dur and not _skipped:
			await get_tree().process_frame
			tt += get_process_delta_time()
			var k: float = smoothstep(0.0, 1.0, clampf(tt / dur, 0.0, 1.0))
			camera.global_position = from_pos.lerp(c[0], k)
			camera.global_basis = Basis(from_q.slerp(to_q, k))
	elif s.has("orbit"):
		var o: Array = s["orbit"]
		var tt: float = 0.0
		while tt < dur and not _skipped:
			await get_tree().process_frame
			tt += get_process_delta_time()
			var k: float = clampf(tt / dur, 0.0, 1.0)
			var a: float = deg_to_rad(lerpf(float(o[3]), float(o[4]), smoothstep(0.0, 1.0, k)))
			var center: Vector3 = o[0]
			camera.global_position = center + Vector3(sin(a) * float(o[1]), float(o[2]), cos(a) * float(o[1]))
			camera.look_at(center, Vector3.UP)
	elif s.has("say"):
		if not _skipped:
			await DialogueManager.play(StringName(s["say"]))
	elif s.has("anim"):
		var a: Array = s["anim"]
		_animate(a[0], StringName(a[1]))
	elif s.has("move"):
		var m: Array = s["move"]
		var n: Node3D = m[0]
		if n != null:
			var tw: Tween = create_tween()
			tw.tween_property(n, "global_position", m[1] as Vector3, maxf(dur, 0.01)).set_trans(Tween.TRANS_SINE)
			if bool(s.get("await", false)):
				await _wait(dur)
	elif s.has("face"):
		var f: Array = s["face"]
		var n: Node3D = f[0]
		if n != null:
			var to: Vector3 = (f[1] as Vector3) - n.global_position
			if n is GameCharacter:
				(n as GameCharacter).facing = Vector3(to.x, 0, to.z).normalized()
			else:
				n.rotation.y = atan2(to.x, to.z)
	elif s.has("wait"):
		await _wait(float(s["wait"]))
	elif s.has("fade_out"):
		await SceneManager.fade_out(float(s["fade_out"]))
	elif s.has("fade_in"):
		await SceneManager.fade_in(float(s["fade_in"]))
	elif s.has("sfx"):
		AudioManager.play_sfx(str(s["sfx"]))
	elif s.has("music"):
		AudioManager.play_music(str(s["music"]))
	elif s.has("shake"):
		var sh: Array = s["shake"]
		_shake(float(sh[0]), float(sh[1]))
	elif s.has("call"):
		(s["call"] as Callable).call()
	elif s.has("apply"):
		(s["apply"] as Callable).call()
		s["_done"] = true


func _animate(n: Node, anim: StringName) -> void:
	if n == null:
		return
	if n is GameCharacter:
		(n as GameCharacter).anim_event.emit(anim)
		return
	var aps: Array[Node] = n.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap := aps[0] as AnimationPlayer
		if ap.has_animation(anim):
			ap.play(anim, 0.2)


func _shake(strength: float, dur: float) -> void:
	var mult: float = SettingsManager.get_float("accessibility", "camera_shake")
	var tt: float = 0.0
	while tt < dur:
		await get_tree().process_frame
		tt += get_process_delta_time()
		var a: float = strength * mult * (1.0 - tt / dur) * 0.3
		camera.h_offset = randf_range(-a, a)
		camera.v_offset = randf_range(-a, a)
	camera.h_offset = 0.0
	camera.v_offset = 0.0
