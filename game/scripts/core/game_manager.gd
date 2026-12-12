extends Node
## Session-level gameplay coordinator: level entry/exit, team health,
## difficulty rules, knockouts, autosave and pause.

const PAUSE_MENU: String = "res://scenes/ui/pause_menu.tscn"
const WORLD_MAP: String = "res://scenes/ui/world_map.tscn"
const MAIN_MENU: String = "res://scenes/menus/main_menu.tscn"
const INVULN_TIME: float = 1.4

## Difficulty table: max hearts, fall penalty, boss damage.
const DIFFICULTY: Array[Dictionary] = [
	{"hearts": 6, "fall_penalty": 0, "boss_damage": 1},
	{"hearts": 5, "fall_penalty": 1, "boss_damage": 1},
	{"hearts": 4, "fall_penalty": 1, "boss_damage": 2},
]

var current_level_id: StringName = &""
var current_level: Node = null  # LevelBase
var pending_checkpoint: String = ""
var health: int = 5
var max_health: int = 5
var _invuln_until: float = 0.0
var level_time: float = 0.0
var in_cinematic: bool = false
var _pause_menu: Node = null
var _knocking_out: bool = false
## When true, levels skip intro cinematics (used by automated tests).
var test_mode: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.pause_requested.connect(_on_pause_requested)
	EventBus.cinematic_started.connect(func() -> void: in_cinematic = true)
	EventBus.cinematic_finished.connect(func() -> void: in_cinematic = false)


func _process(delta: float) -> void:
	if current_level != null and not get_tree().paused and not in_cinematic:
		level_time += delta


func difficulty() -> Dictionary:
	return DIFFICULTY[clampi(SettingsManager.get_int("gameplay", "difficulty"), 0, 2)]


# --- Level flow -----------------------------------------------------------

func enter_level(level_id: StringName, checkpoint: String = "") -> void:
	var info: Dictionary = LevelCatalog.info(level_id)
	if info.is_empty():
		push_error("GameManager: unknown level %s" % level_id)
		return
	pending_checkpoint = checkpoint
	ProgressionManager.state["current_level"] = String(level_id)
	ProgressionManager.state["current_world"] = String(info.get("world", ""))
	if checkpoint == "" or String(level_id) != str(ProgressionManager.state.get("current_level", "")):
		ProgressionManager.state["current_checkpoint"] = checkpoint
	SceneManager.change_scene(info["scene"])


## Called by LevelBase when its scene is ready.
func register_level(level: Node, level_id: StringName) -> void:
	current_level = level
	current_level_id = level_id
	level_time = 0.0
	max_health = int(difficulty()["hearts"])
	health = clampi(int(ProgressionManager.state.get("health", max_health)), 1, max_health)
	if health <= 0:
		health = max_health
	_knocking_out = false
	for a: StringName in LevelCatalog.info(level_id).get("teaches", []):
		ProgressionManager.unlock_ability(a)
	EventBus.health_changed.emit(health, max_health)


func unregister_level(level: Node) -> void:
	if current_level == level:
		current_level = null


func complete_level() -> void:
	ProgressionManager.mark_level_complete(current_level_id, level_time)
	ProgressionManager.state["current_checkpoint"] = ""
	ProgressionManager.state["health"] = max_health
	ProgressionManager.save_game()


func return_to_hub(spawn_tag: String = "") -> void:
	ProgressionManager.state["current_checkpoint"] = spawn_tag
	ProgressionManager.save_game()
	enter_level(&"hub", spawn_tag)


func quit_to_menu() -> void:
	if ProgressionManager.has_game():
		ProgressionManager.save_game()
	current_level = null
	get_tree().paused = false
	SceneManager.change_scene(MAIN_MENU)


# --- Health ---------------------------------------------------------------

func is_invulnerable() -> bool:
	return Time.get_ticks_msec() / 1000.0 < _invuln_until or _knocking_out or in_cinematic


## Returns true if damage was applied.
func damage(amount: int, character: Node = null) -> bool:
	if is_invulnerable() or amount <= 0:
		return false
	health = maxi(health - amount, 0)
	_invuln_until = Time.get_ticks_msec() / 1000.0 + INVULN_TIME
	EventBus.health_changed.emit(health, max_health)
	if character != null:
		EventBus.character_damaged.emit(character, amount)
	InputManager.vibrate(0.4, 0.6, 0.25)
	if health <= 0:
		_knockout()
	return true


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)
	EventBus.health_changed.emit(health, max_health)


func fall_penalty(character: Node) -> void:
	var p: int = int(difficulty()["fall_penalty"])
	if p > 0:
		_invuln_until = 0.0
		damage(p, character)


func _knockout() -> void:
	if _knocking_out:
		return
	_knocking_out = true
	ProgressionManager.add_stat("deaths")
	EventBus.team_knocked_out.emit()
	await get_tree().create_timer(1.6).timeout
	health = max_health
	EventBus.health_changed.emit(health, max_health)
	if current_level != null and current_level.has_method("respawn_at_checkpoint"):
		current_level.call("respawn_at_checkpoint")
	_knocking_out = false
	_invuln_until = Time.get_ticks_msec() / 1000.0 + INVULN_TIME


func autosave() -> void:
	ProgressionManager.state["health"] = health
	ProgressionManager.save_game()


# --- Pause ----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and can_pause():
		get_viewport().set_input_as_handled()
		open_pause_menu()
	elif event.is_action_pressed(&"world_map") and can_pause():
		get_viewport().set_input_as_handled()
		open_overlay(WORLD_MAP)


func can_pause() -> bool:
	return current_level != null and not get_tree().paused and not in_cinematic and not SceneManager.is_busy() and _pause_menu == null and not DialogueManager.is_active()


func _on_pause_requested() -> void:
	if can_pause():
		open_pause_menu()


func open_pause_menu() -> void:
	open_overlay(PAUSE_MENU)


func open_overlay(path: String) -> void:
	if _pause_menu != null or not ResourceLoader.exists(path):
		return
	_pause_menu = (load(path) as PackedScene).instantiate()
	get_tree().root.add_child(_pause_menu)
	get_tree().paused = true
	AudioManager.set_paused_audio(true)
	_pause_menu.tree_exited.connect(_on_pause_closed)


func _on_pause_closed() -> void:
	_pause_menu = null
	if is_inside_tree():
		get_tree().paused = false
	AudioManager.set_paused_audio(false)
