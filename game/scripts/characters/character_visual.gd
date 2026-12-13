class_name CharacterVisual
extends Node3D
## Presentation layer for a GameCharacter. Loads the character model (or a
## clearly-marked proxy), builds an AnimationTree state architecture
## (locomotion / carry / crawl / air / swim / push / hang + two crossfading
## action slots), and adds procedural squash & stretch, lean, turn tilt,
## head tracking, blinking, talking and damage flicker. Gameplay never
## depends on this node, so final art can be swapped freely.

@export var model_path: String = ""
@export var model_scale: float = 1.0
@export var body_color: Color = Color("e8742c")

const BASE_INPUTS: Array[String] = ["loco", "carry", "crawl", "air", "swim", "push", "hang", "act_a", "act_b"]
## Requested animation -> fallbacks (first existing one is used).
const FALLBACKS: Dictionary = {
	&"idle_a": [&"idle"], &"idle_b": [&"idle"], &"idle_c": [&"idle"], &"look_around": [&"idle"],
	&"double_jump": [&"jump"], &"wall_jump": [&"jump"], &"air_dash": [&"jump_apex"],
	&"grapple_start": [&"interact"], &"grapple_travel": [&"jump_apex"], &"grapple_release": [&"jump"],
	&"slam_anticipation": [&"jump_apex"], &"slam_descent": [&"fall"], &"slam_impact": [&"land_hard"],
	&"charge_prep": [&"jump_anticipation", &"idle"], &"charge": [&"sprint"], &"charge_recovery": [&"stunned", &"idle"],
	&"heavy_lift": [&"pick_up"], &"heavy_throw": [&"throw"], &"heavy_push": [&"push"],
	&"companion_launch": [&"throw"], &"mechanism": [&"interact"], &"attack": [&"interact"],
	&"switch_reaction": [&"wave", &"idle"], &"companion_call": [&"wave"], &"victory": [&"celebrate"],
	&"crawl": [&"walk"], &"carry_idle": [&"idle"], &"carry_walk": [&"walk"],
}
## One-shot actions and whether they should hold movement-blending.
const LOOPING_ACTIONS: Array[StringName] = [&"grapple_travel", &"slam_descent", &"charge", &"stunned", &"knockout"]
const IGNORED_EVENTS: Array[StringName] = [&"jump", &"crawl", &"swim_idle", &"ledge_grab"]

var character: GameCharacter
var model: Node3D
var anim_player: AnimationPlayer
var tree: AnimationTree
var face: ProceduralFaceModifier
var shadow: Decal
var is_proxy: bool = false

var _pivot: Node3D
var _squash: Vector3 = Vector3.ONE
var _squash_vel: Vector3 = Vector3.ZERO
var _lean: float = 0.0
var _tilt: float = 0.0
var _prev_hv: Vector3 = Vector3.ZERO
var _prev_yaw: float = 0.0
var _action_slot: int = 0
var _action_name: StringName = &""
var _action_left: float = 0.0
var _current_input: String = "loco"
var _flicker_t: float = 0.0
var _anims: PackedStringArray = []
var _proxy_parts: Dictionary = {}
var _walk_cycle: float = 0.0


func _ready() -> void:
	character = get_parent() as GameCharacter
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	_load_model()
	_make_shadow()
	if character != null:
		character.visual = self
		character.anim_event.connect(play_event)
		character.jumped.connect(func(_air: bool) -> void: kick_squash(Vector3(0.82, 1.22, 0.82)))
		character.landed.connect(func(impact: float) -> void:
			var k: float = clampf(impact / 18.0, 0.1, 0.45)
			kick_squash(Vector3(1.0 + k, 1.0 - k, 1.0 + k))
			if impact > 6.0:
				Effects.dust(character.global_position, int(4 + impact * 0.5)))
		_prev_yaw = atan2(character.facing.x, character.facing.z)
	DialogueManager.line_shown.connect(_on_line_shown)


func _on_line_shown(speaker: StringName, _key: String) -> void:
	if character != null and speaker == character.character_id and face != null:
		face.talk_time = 1.6


func _load_model() -> void:
	if model_path != "" and ResourceLoader.exists(model_path):
		var packed: PackedScene = load(model_path) as PackedScene
		model = packed.instantiate() as Node3D
		model.scale = Vector3.ONE * model_scale
		_pivot.add_child(model)
		MaterialLibrary.toonify(model)
		_apply_outfit()
		EventBus.settings_applied.connect(_apply_outfit)
		anim_player = _find_anim_player(model)
		if anim_player != null:
			_anims = anim_player.get_animation_list()
			_build_tree()
		var skel: Skeleton3D = _find_skeleton(model)
		if skel != null:
			face = ProceduralFaceModifier.new()
			skel.add_child(face)
			face.bind(skel)
	else:
		is_proxy = true
		_build_proxy()


## Golden Ticket reward: golden outfit variants (hoodie / cap+overalls).
func _apply_outfit() -> void:
	if model == null:
		return
	var golden: bool = SettingsManager.get_bool("gameplay", "golden_outfit") and ProgressionManager.total_tickets() >= 30
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for s: int in mi.mesh.get_surface_count():
			var base: Material = mi.mesh.surface_get_material(s)
			if base == null:
				continue
			var nm: String = base.resource_name
			if nm in ["M_HoodieOrange", "M_CapRed", "M_OverallsGreen"]:
				if golden:
					var gm: StandardMaterial3D = (mi.get_surface_override_material(s) as StandardMaterial3D).duplicate() if mi.get_surface_override_material(s) is StandardMaterial3D else MaterialLibrary.toon(Color.WHITE).duplicate()
					gm.albedo_color = Color("ffcf40") if nm != "M_OverallsGreen" else Color("8e6cff")
					gm.metallic = 0.3
					gm.emission_enabled = true
					gm.emission = gm.albedo_color * 0.15
					mi.set_surface_override_material(s, gm)
				else:
					mi.set_surface_override_material(s, MaterialLibrary._convert(base as StandardMaterial3D, 0.0))


func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for ch: Node in n.get_children():
		var r: AnimationPlayer = _find_anim_player(ch)
		if r != null:
			return r
	return null


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for ch: Node in n.get_children():
		var r: Skeleton3D = _find_skeleton(ch)
		if r != null:
			return r
	return null


func has_anim(n: StringName) -> bool:
	return _anims.has(String(n))


func resolve(n: StringName) -> StringName:
	if has_anim(n):
		return n
	for f: StringName in FALLBACKS.get(n, []):
		if has_anim(f):
			return f
	return &"idle" if has_anim(&"idle") else (StringName(_anims[0]) if not _anims.is_empty() else &"")


func _anim_node(n: StringName) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new()
	a.animation = resolve(n)
	return a


func _space(points: Array) -> AnimationNodeBlendSpace1D:
	var bs := AnimationNodeBlendSpace1D.new()
	bs.min_space = -20.0
	bs.max_space = 20.0
	bs.sync = true
	for p: Array in points:
		bs.add_blend_point(_anim_node(p[0]), float(p[1]), -1, StringName(str(p[0])))
	return bs


func _build_tree() -> void:
	var cfg: MovementConfig = character.config if character != null else MovementConfig.new()
	# Make locomotion clips loop.
	for n: String in ["idle", "walk", "run", "sprint", "carry_idle", "carry_walk", "crawl", "swim_idle", "swim_forward", "fall", "push", "heavy_push", "ledge_grab", "charge", "grapple_travel", "slam_descent", "stunned"]:
		if has_anim(StringName(n)):
			anim_player.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var bt := AnimationNodeBlendTree.new()
	bt.add_node("loco", _space([[&"idle", 0.0], [&"walk", cfg.walk_speed], [&"run", cfg.run_speed], [&"sprint", cfg.sprint_speed]]))
	bt.add_node("carry", _space([[&"carry_idle", 0.0], [&"carry_walk", cfg.walk_speed * 1.6]]))
	bt.add_node("crawl", _anim_node(&"crawl"))
	bt.add_node("air", _space([[&"fall", -12.0], [&"jump_apex", 0.0], [&"jump", 8.0]]))
	bt.add_node("swim", _space([[&"swim_idle", 0.0], [&"swim_forward", cfg.swim_speed]]))
	bt.add_node("push", _anim_node(&"heavy_push" if has_anim(&"heavy_push") else &"push"))
	bt.add_node("hang", _anim_node(&"ledge_grab"))
	bt.add_node("act_a", AnimationNodeAnimation.new())
	bt.add_node("act_b", AnimationNodeAnimation.new())
	var tr_node := AnimationNodeTransition.new()
	tr_node.xfade_time = 0.14
	for i: int in BASE_INPUTS.size():
		tr_node.add_input(BASE_INPUTS[i])
	bt.add_node("state", tr_node)
	for i: int in BASE_INPUTS.size():
		bt.connect_node("state", i, BASE_INPUTS[i])
	var ts := AnimationNodeTimeScale.new()
	bt.add_node("speed", ts)
	bt.connect_node("speed", 0, "state")
	bt.connect_node("output", 0, "speed")
	tree = AnimationTree.new()
	tree.tree_root = bt
	model.add_child(tree)
	tree.anim_player = tree.get_path_to(anim_player)
	tree.active = true
	tree.set("parameters/speed/scale", 1.0)


# --- Events -----------------------------------------------------------------

func play_event(anim: StringName) -> void:
	if IGNORED_EVENTS.has(anim):
		return
	match anim:
		&"hurt", &"knockout":
			kick_squash(Vector3(1.2, 0.8, 1.2))
		&"double_jump", &"wall_jump", &"air_dash":
			kick_squash(Vector3(0.8, 1.25, 0.8))
		&"slam_impact", &"land_hard":
			kick_squash(Vector3(1.45, 0.6, 1.45))
	if tree == null:
		_action_name = anim
		_action_left = 0.5
		return
	var res: StringName = resolve(anim)
	if res == &"":
		return
	var length: float = anim_player.get_animation(res).length if anim_player.has_animation(res) else 0.5
	_action_slot = 1 - _action_slot
	var slot_name: String = "act_a" if _action_slot == 0 else "act_b"
	var node := (tree.tree_root as AnimationNodeBlendTree).get_node(slot_name) as AnimationNodeAnimation
	node.animation = res
	var anim_res: Animation = anim_player.get_animation(res)
	if LOOPING_ACTIONS.has(anim) and anim_res != null:
		anim_res.loop_mode = Animation.LOOP_LINEAR
	_action_name = anim
	_action_left = INF if LOOPING_ACTIONS.has(anim) else length
	_set_input(slot_name, true)


func _set_input(n: String, force: bool = false) -> void:
	if n == _current_input and not force:
		return
	_current_input = n
	tree.set("parameters/state/transition_request", n)


func kick_squash(s: Vector3) -> void:
	_squash = s
	_squash_vel = Vector3.ZERO


func snap_to_body() -> void:
	if character != null:
		_prev_yaw = atan2(character.facing.x, character.facing.z)
		_pivot.rotation.y = _prev_yaw


# --- Per-frame -----------------------------------------------------------------

func _process(delta: float) -> void:
	if character == null:
		return
	var hv: Vector3 = character.horizontal_velocity()
	var speed: float = hv.length()
	# Facing (smoothed in visual space too).
	var yaw: float = atan2(character.facing.x, character.facing.z)
	var cur: float = _pivot.rotation.y
	var new_yaw: float = lerp_angle(cur, yaw, 1.0 - exp(-18.0 * delta))
	var turn_rate: float = wrapf(new_yaw - cur, -PI, PI) / maxf(delta, 0.001)
	_pivot.rotation.y = new_yaw
	# Lean into acceleration and tilt into turns.
	var accel: Vector3 = (hv - _prev_hv) / maxf(delta, 0.001)
	_prev_hv = hv
	var fwd: Vector3 = character.facing
	var target_lean: float = clampf(fwd.dot(accel) * 0.006 + speed * 0.012, -0.18, 0.25) if character.is_on_floor() else 0.0
	_lean = lerpf(_lean, target_lean, 1.0 - exp(-8.0 * delta))
	_tilt = lerpf(_tilt, clampf(-turn_rate * speed * 0.004, -0.25, 0.25), 1.0 - exp(-8.0 * delta))
	if model != null:
		model.rotation = Vector3(_lean, 0.0, _tilt)
	# Squash & stretch spring.
	var k: float = 260.0
	var damp: float = 16.0
	var remaining: float = minf(delta, 0.25)
	while remaining > 0.0:
		var h: float = minf(remaining, 1.0 / 120.0)
		remaining -= h
		_squash_vel += (Vector3.ONE - _squash) * k * h - _squash_vel * damp * h
		_squash += _squash_vel * h
	_squash = _squash.clamp(Vector3(0.4, 0.4, 0.4), Vector3(1.8, 1.8, 1.8))
	var stretch: float = 1.0
	if not character.is_on_floor() and character.state == GameCharacter.State.NORMAL:
		stretch = 1.0 + clampf(absf(character.velocity.y) * 0.008, 0.0, 0.1)
	var s: Vector3 = Vector3(_squash.x / sqrt(stretch), _squash.y * stretch, _squash.z / sqrt(stretch))
	_pivot.scale = s
	# Animation state.
	_action_left -= delta
	if tree != null:
		_update_tree(speed)
	else:
		_update_proxy(delta, speed)
	# Face / head look.
	if face != null:
		var lt: Vector3 = character.intent.look_target
		if lt == Vector3.INF and character.is_player_controlled:
			var cam: Camera3D = get_viewport().get_camera_3d()
			if cam != null and speed < 1.0:
				lt = cam.global_position
		face.look_target = lt
		face.look_weight = 0.0 if lt == Vector3.INF else (1.0 if speed < 3.0 else 0.4)
	_update_shadow()
	_update_flicker(delta)


func _update_tree(speed: float) -> void:
	var st: GameCharacter.State = character.state
	var in_action: bool = _action_left > 0.0 and _action_name != &""
	var locked_states: Array = [GameCharacter.State.ABILITY, GameCharacter.State.STUN, GameCharacter.State.KNOCKOUT, GameCharacter.State.LEDGE_CLIMB]
	tree.set("parameters/speed/scale", 1.0)
	if in_action and (locked_states.has(st) or (speed < 2.0 and character.is_on_floor()) or LOOPING_ACTIONS.has(_action_name) or not character.is_on_floor()):
		if st == GameCharacter.State.NORMAL and LOOPING_ACTIONS.has(_action_name):
			_action_left = 0.0
		else:
			return
	if locked_states.has(st) and _action_name != &"" and _action_left > -0.05:
		return
	_action_name = &""
	match st:
		GameCharacter.State.LEDGE_HANG:
			_set_input("hang")
		GameCharacter.State.SWIM:
			tree.set("parameters/swim/blend_position", speed)
			_set_input("swim")
		_:
			if character.crawling:
				tree.set("parameters/speed/scale", clampf(speed / 2.0, 0.2, 1.5))
				_set_input("crawl")
			elif character.pushing:
				_set_input("push")
			elif not character.is_on_floor():
				tree.set("parameters/air/blend_position", clampf(character.velocity.y, -12.0, 8.0))
				_set_input("air")
			elif character.held_object != null:
				tree.set("parameters/carry/blend_position", speed)
				_set_input("carry")
			else:
				tree.set("parameters/loco/blend_position", speed)
				_set_input("loco")


# --- Proxy fallback ---------------------------------------------------------------

func _build_proxy() -> void:
	# Clearly-identified temporary proxy built from rounded primitives.
	var h: float = character.config.height if character != null else 1.2
	var mat := MaterialLibrary.toon(body_color)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = h * 0.28
	cap.height = h * 0.75
	body.mesh = cap
	body.material_override = mat
	body.position.y = h * 0.42
	_pivot.add_child(body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = h * 0.24
	sph.height = h * 0.48
	head.mesh = sph
	head.material_override = MaterialLibrary.toon(Color("f2c9a0"))
	head.position.y = h * 0.92
	_pivot.add_child(head)
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = h * 0.05
		es.height = h * 0.1
		eye.mesh = es
		eye.material_override = MaterialLibrary.toon(Color.WHITE)
		eye.position = Vector3(side * h * 0.09, h * 0.95, h * 0.2)
		_pivot.add_child(eye)
	_proxy_parts = {"body": body, "head": head}


func _update_proxy(delta: float, speed: float) -> void:
	_walk_cycle += delta * speed * 2.2
	var bob: float = absf(sin(_walk_cycle)) * 0.06 * clampf(speed / 4.0, 0.0, 1.0)
	if _proxy_parts.has("body"):
		(_proxy_parts["body"] as Node3D).position.y = character.config.height * 0.42 + bob


# --- Shadow / flicker -------------------------------------------------------------

func _make_shadow() -> void:
	shadow = Decal.new()
	shadow.size = Vector3(1.0, 40.0, 1.0)
	shadow.position = Vector3(0, 0.0, 0)
	shadow.texture_albedo = MaterialLibrary.blob_shadow_texture()
	shadow.modulate = Color(0.1, 0.05, 0.15, 0.55)
	shadow.cull_mask = 1
	shadow.upper_fade = 0.01
	shadow.lower_fade = 0.3
	shadow.normal_fade = 0.5
	shadow.top_level = true
	add_child(shadow)


func _update_shadow() -> void:
	var p: Vector3 = character.get_global_transform_interpolated().origin
	shadow.global_position = Vector3(p.x, p.y - 19.5, p.z)
	var r: float = character.config.radius * 2.6
	shadow.size = Vector3(r, 40.0, r)
	shadow.visible = visible


func _update_flicker(delta: float) -> void:
	if character.is_player_controlled or character.get_tree().get_first_node_in_group(&"party") != null:
		if GameManager.is_invulnerable() and not GameManager.in_cinematic and GameManager.health > 0:
			_flicker_t += delta
			var period: float = 0.16 if not SettingsManager.get_bool("accessibility", "reduced_flashing") else 0.4
			_pivot.visible = fmod(_flicker_t, period) < period * 0.6
			return
	_flicker_t = 0.0
	_pivot.visible = not character.hidden_by_cinematic
