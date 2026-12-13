class_name TestCase
extends Node
## Minimal async test framework. Methods named test_* are run in order;
## each may await. Use check()/near() for assertions.

var failures: Array[String] = []
var current: String = ""
var asserts: int = 0


func check(cond: bool, msg: String) -> void:
	asserts += 1
	if not cond:
		failures.append("%s: %s" % [current, msg])


func near(a: float, b: float, tol: float, msg: String) -> void:
	check(absf(a - b) <= tol, "%s (got %.3f, expected %.3f ± %.3f)" % [msg, a, b, tol])


func physics(n: int = 1) -> void:
	for i: int in n:
		await get_tree().physics_frame


func seconds(t: float) -> void:
	await physics(int(t * Engine.physics_ticks_per_second))


## Builds a TestLevel with a custom layout callable (k: LevelKit) -> void.
func make_level(layout: Callable, start_char: StringName = &"caki") -> LevelBase:
	GameManager.test_mode = true
	ProgressionManager.state = ProgressionManager.new_state()
	ProgressionManager.state["active_character"] = String(start_char)
	ProgressionManager.set_flag(&"intro_done")
	var lvl := TestLevel.new()
	lvl.layout = layout
	lvl.level_id = &"test_arena"
	lvl.theme_id = &"workshop"
	lvl.kill_y = -20.0
	get_tree().root.add_child(lvl)
	await physics(10)
	return lvl


func free_level(lvl: Node) -> void:
	if is_instance_valid(lvl):
		lvl.queue_free()
	await physics(3)


## Sets one-tick or continuous scripted input on the player brain.
func press(lvl: LevelBase, key: String, value: Variant = true) -> void:
	lvl.party.brain.scripted[key] = value


func release(lvl: LevelBase, key: String) -> void:
	lvl.party.brain.scripted.erase(key)


## Peak height reached above the start y while running `ticks` physics frames.
func track_peak(c: GameCharacter, ticks: int) -> float:
	var start: float = c.global_position.y
	var peak: float = start
	for i: int in ticks:
		await get_tree().physics_frame
		peak = maxf(peak, c.global_position.y)
	return peak - start
