class_name PlayerBrain
extends Node
## Converts device input into a camera-relative CharacterIntent for whichever
## character is currently player-controlled.

var character: GameCharacter = null
var camera_rig: Node3D = null
var enabled: bool = true
var _sprint_toggled: bool = false
## Scripted input injection for automated gameplay tests.
var scripted: Dictionary = {}


func _ready() -> void:
	process_physics_priority = -20


func _physics_process(_delta: float) -> void:
	if character == null:
		return
	var it: CharacterIntent = character.intent
	it.clear()
	if not enabled or get_tree().paused or DialogueManager.is_active():
		return
	var mv: Vector2 = InputManager.get_move_vector()
	if scripted.has("move"):
		mv = scripted["move"]
	var basis_y: float = 0.0
	if camera_rig != null:
		basis_y = float(camera_rig.get("yaw"))
	var fwd: Vector3 = Vector3(-sin(basis_y), 0.0, -cos(basis_y))
	var right: Vector3 = Vector3(cos(basis_y), 0.0, -sin(basis_y))
	var dir: Vector3 = right * mv.x - fwd * mv.y
	if dir.length() > 1.0:
		dir = dir.normalized()
	it.move = dir
	it.jump_pressed = Input.is_action_just_pressed(&"jump") or bool(scripted.get("jump_pressed", false))
	it.jump_held = Input.is_action_pressed(&"jump") or bool(scripted.get("jump_held", false))
	if SettingsManager.get_bool("accessibility", "sprint_toggle"):
		if Input.is_action_just_pressed(&"sprint"):
			_sprint_toggled = not _sprint_toggled
		if mv.length() < 0.1:
			_sprint_toggled = false
		it.sprint = _sprint_toggled
	else:
		it.sprint = Input.is_action_pressed(&"sprint") or bool(scripted.get("sprint", false))
	it.interact_pressed = Input.is_action_just_pressed(&"interact") or bool(scripted.get("interact", false))
	it.primary_pressed = Input.is_action_just_pressed(&"primary_action") or bool(scripted.get("primary", false))
	it.secondary_pressed = Input.is_action_just_pressed(&"secondary_action") or bool(scripted.get("secondary", false))
	it.secondary_held = Input.is_action_pressed(&"secondary_action") or bool(scripted.get("secondary_held", false))
	it.special_pressed = Input.is_action_just_pressed(&"special_ability") or bool(scripted.get("special", false))
	it.focus_held = Input.is_action_pressed(&"focus")
	# One-shot scripted presses are consumed after one tick.
	for k: String in ["jump_pressed", "interact", "primary", "secondary", "special"]:
		scripted.erase(k)
