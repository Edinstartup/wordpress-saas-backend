class_name Party
extends Node
## Owns both heroes: instant character switching, the player brain, the
## companion AI hand-over, companion commands and the breadcrumb trail the
## companion uses to follow across jumps.

signal switched(active: GameCharacter)

const CRUMB_INTERVAL: float = 0.2
const MAX_CRUMBS: int = 160
const LONG_PRESS: float = 0.45

var characters: Array[GameCharacter] = []
var active: GameCharacter = null
var brain: PlayerBrain
var camera_rig: Node3D = null
var switching_locked: bool = false
var lock_reason: StringName = &""
## Breadcrumbs: {pos, platform (Node3D or null), local, jump(bool), air(bool)}
var crumbs: Array[Dictionary] = []
var _crumb_t: float = 0.0
var _cmd_down_t: float = -1.0
var _cmd_long_fired: bool = false
var _last_switch_ms: int = 0


func _ready() -> void:
	add_to_group(&"party")
	brain = PlayerBrain.new()
	brain.name = "PlayerBrain"
	add_child(brain)
	process_physics_priority = -30


func setup(chars: Array[GameCharacter], rig: Node3D, start_id: StringName) -> void:
	characters = chars
	camera_rig = rig
	brain.camera_rig = rig
	for c: GameCharacter in characters:
		c.jumped.connect(_on_jumped.bind(c))
		var ai := CompanionAI.new()
		ai.name = "CompanionAI"
		c.add_child(ai)
		ai.setup(c, self)
	var start: GameCharacter = get_character(start_id)
	if start == null:
		start = characters[0]
	_set_active(start, false)


func get_character(id: StringName) -> GameCharacter:
	for c: GameCharacter in characters:
		if c.character_id == id:
			return c
	return null


func other(c: GameCharacter) -> GameCharacter:
	for o: GameCharacter in characters:
		if o != c:
			return o
	return null


func companion() -> GameCharacter:
	return other(active)


func companion_ai() -> CompanionAI:
	var c: GameCharacter = companion()
	return c.get_node_or_null("CompanionAI") as CompanionAI if c != null else null


func ai_of(c: GameCharacter) -> CompanionAI:
	return c.get_node_or_null("CompanionAI") as CompanionAI


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or DialogueManager.is_active():
		return
	if event.is_action_pressed(&"switch_character"):
		get_viewport().set_input_as_handled()
		request_switch()


func _physics_process(delta: float) -> void:
	if active == null:
		return
	_record_crumbs(delta)
	_handle_command_button(delta)


## Player-requested switch with validation and feedback.
func request_switch() -> bool:
	var reason: StringName = switch_block_reason()
	if reason != &"":
		EventBus.switch_denied.emit(reason)
		AudioManager.play_ui("ui_error", -4.0)
		return false
	return switch_to(other(active))


func switch_block_reason() -> StringName:
	if switching_locked:
		return lock_reason if lock_reason != &"" else &"locked"
	if GameManager.in_cinematic:
		return &"cinematic"
	var o: GameCharacter = other(active)
	if o == null:
		return &"no_partner"
	if o.state in [GameCharacter.State.KNOCKOUT, GameCharacter.State.CINEMATIC]:
		return &"partner_busy"
	if active.state == GameCharacter.State.KNOCKOUT:
		return &"knocked_out"
	if Time.get_ticks_msec() - _last_switch_ms < 250:
		return &"cooldown"
	return &""


func switch_to(target: GameCharacter, forced: bool = false) -> bool:
	if target == null or target == active:
		return false
	if not forced and switch_block_reason() != &"":
		return false
	_set_active(target, true)
	return true


func _set_active(target: GameCharacter, animate: bool) -> void:
	var previous: GameCharacter = active
	active = target
	_last_switch_ms = Time.get_ticks_msec()
	for c: GameCharacter in characters:
		var is_active: bool = c == target
		c.is_player_controlled = is_active
		var ai: CompanionAI = ai_of(c)
		if ai != null:
			ai.set_enabled(not is_active)
		if not is_active:
			c.clear_interactable()
	brain.character = target
	if previous != null and animate:
		var prev_ai: CompanionAI = ai_of(previous)
		if prev_ai != null:
			prev_ai.on_released_by_player()
		previous.anim_event.emit(&"switch_reaction")
		target.anim_event.emit(&"switch_reaction")
		AudioManager.play_sfx("switch_character", -2.0)
		Effects.sparkle(target.center(), Color(0.7, 0.9, 1.0), 12)
		ProgressionManager.add_stat("switches")
	crumbs.clear()
	if camera_rig != null:
		camera_rig.call("set_target", target, animate)
	ProgressionManager.state["active_character"] = String(target.character_id)
	EventBus.active_character_changed.emit(target)
	switched.emit(target)


func set_switch_lock(locked: bool, reason: StringName = &"") -> void:
	switching_locked = locked
	lock_reason = reason


# --- Companion command button --------------------------------------------------

func _handle_command_button(delta: float) -> void:
	if get_tree().paused or DialogueManager.is_active() or GameManager.in_cinematic:
		_cmd_down_t = -1.0
		return
	var ai: CompanionAI = companion_ai()
	if ai == null:
		return
	if Input.is_action_just_pressed(&"companion_command"):
		_cmd_down_t = 0.0
		_cmd_long_fired = false
	elif _cmd_down_t >= 0.0 and Input.is_action_pressed(&"companion_command"):
		_cmd_down_t += delta
		if not _cmd_long_fired and _cmd_down_t >= LONG_PRESS:
			_cmd_long_fired = true
			command_stay()
	elif _cmd_down_t >= 0.0:
		if not _cmd_long_fired:
			command_short()
		_cmd_down_t = -1.0


## Short press: assist a nearby puzzle element if there is one, otherwise follow.
func command_short() -> void:
	var ai: CompanionAI = companion_ai()
	var point: Node3D = ai.find_assist_point(active.global_position)
	if point != null and not ai.is_assisting(point):
		ai.command_assist(point)
		DialogueManager.bark(companion().character_id, "BARK_ASSIST_%s" % String(companion().character_id).to_upper(), 1.6)
	else:
		ai.command_follow()
		DialogueManager.bark(companion().character_id, "BARK_FOLLOW_%s" % String(companion().character_id).to_upper(), 1.4)
	active.anim_event.emit(&"companion_call")
	AudioManager.play_sfx("companion_follow", -4.0)


func command_stay() -> void:
	var ai: CompanionAI = companion_ai()
	ai.command_stay(companion().global_position)
	DialogueManager.bark(companion().character_id, "BARK_STAY_%s" % String(companion().character_id).to_upper(), 1.4)
	active.anim_event.emit(&"companion_call")
	AudioManager.play_sfx("companion_stay", -4.0)


# --- Breadcrumbs ---------------------------------------------------------------

func _record_crumbs(delta: float) -> void:
	_crumb_t -= delta
	if _crumb_t > 0.0:
		return
	_crumb_t = CRUMB_INTERVAL
	if active.state == GameCharacter.State.SWIM:
		_add_crumb(active, false, false)
		return
	if not active.is_on_floor() or active.state != GameCharacter.State.NORMAL:
		return
	_add_crumb(active, false, false)


func _on_jumped(air: bool, c: GameCharacter) -> void:
	if c != active:
		return
	# The take-off point of a jump; the companion jumps when it reaches it.
	_add_crumb(c, true, air)


func _add_crumb(c: GameCharacter, jump: bool, air: bool) -> void:
	var platform: Node3D = null
	var floor_body: Object = null
	if c.is_on_floor() and c.get_slide_collision_count() > 0:
		floor_body = c.get_last_slide_collision().get_collider()
	if floor_body is AnimatableBody3D:
		platform = floor_body as Node3D
	var crumb: Dictionary = {
		"pos": c.global_position,
		"platform": platform,
		"local": platform.to_local(c.global_position) if platform != null else Vector3.ZERO,
		"jump": jump,
		"air": air,
		"vel": c.horizontal_velocity(),
		"jump_v": c.velocity.y,
	}
	if not jump and not crumbs.is_empty():
		var last: Dictionary = crumbs[crumbs.size() - 1]
		if not bool(last["jump"]) and crumb_position(last).distance_to(c.global_position) < 0.6:
			return
	crumbs.append(crumb)
	if crumbs.size() > MAX_CRUMBS:
		crumbs.pop_front()


static func crumb_position(crumb: Dictionary) -> Vector3:
	var p: Node3D = crumb.get("platform") as Node3D
	if p != null and is_instance_valid(p):
		return p.to_global(crumb["local"])
	return crumb["pos"]
