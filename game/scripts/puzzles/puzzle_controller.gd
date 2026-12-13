class_name PuzzleController
extends Node3D
## Data-driven puzzle logic. Combines PuzzleInputs and drives outputs
## (anything with set_powered(bool)). Modes:
##  all       - every input active simultaneously (simultaneous activation)
##  any       - at least one input
##  sequence  - inputs activated in the listed order (sequential activation)
##  count     - `count_needed` inputs active
## Supports latching (stays solved), persistence across saves, reset (R key
## near the puzzle), hints and solved feedback.

signal solved_changed(on: bool)

@export var puzzle_id: String = ""
@export var mode: StringName = &"all"
@export var latch: bool = true
@export var persistent: bool = false
@export var count_needed: int = 1
@export var hint_key: String = ""
@export var reset_radius: float = 14.0
@export var celebrate: bool = true
## Drives scripted logic through solved_changed instead of outputs.
@export var signal_only: bool = false

var inputs: Array[PuzzleInput] = []
var outputs: Array[Node] = []
var solved: bool = false
var _sequence_pos: int = 0


func _ready() -> void:
	add_to_group(&"puzzles")
	if persistent and puzzle_id != "" and ProgressionManager.is_puzzle_solved(puzzle_id):
		call_deferred("_apply_solved", true, false)


func add_input(i: PuzzleInput) -> void:
	inputs.append(i)
	i.changed.connect(_on_input_changed.bind(i))


func add_output(n: Node) -> void:
	outputs.append(n)


func _on_input_changed(on: bool, which: PuzzleInput) -> void:
	if solved and latch:
		return
	if mode == &"sequence":
		if not on:
			return
		var expected: PuzzleInput = inputs[_sequence_pos] if _sequence_pos < inputs.size() else null
		if which == expected:
			_sequence_pos += 1
			AudioManager.play_sfx_3d("button_press", which.global_position, 0.0, 0.0, 1.0 + _sequence_pos * 0.12)
			if _sequence_pos >= inputs.size():
				_apply_solved(true, true)
		else:
			AudioManager.play_sfx_3d("puzzle_fail", which.global_position)
			_sequence_pos = 0
			for i: PuzzleInput in inputs:
				i.reset_input()
		return
	_evaluate()


func _evaluate() -> void:
	var n: int = 0
	for i: PuzzleInput in inputs:
		if i.is_active():
			n += 1
	var ok: bool = false
	match mode:
		&"any": ok = n > 0
		&"count": ok = n >= count_needed
		_: ok = n == inputs.size() and n > 0
	if ok != solved:
		if not ok and latch:
			return
		_apply_solved(ok, true)


func _apply_solved(on: bool, feedback: bool) -> void:
	solved = on
	for o: Node in outputs:
		if is_instance_valid(o) and o.has_method("set_powered"):
			o.call("set_powered", on)
	solved_changed.emit(on)
	if on:
		if persistent and puzzle_id != "":
			ProgressionManager.mark_puzzle_solved(puzzle_id)
		if feedback and celebrate:
			AudioManager.play_sfx("puzzle_solved")
			EventBus.puzzle_solved.emit(puzzle_id)
			for i: PuzzleInput in inputs:
				Effects.sparkle(i.global_position + Vector3.UP, Color(1, 0.9, 0.5), 10)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"reset_puzzle") or (solved and latch):
		return
	var lvl: Node = get_tree().get_first_node_in_group(&"level")
	if lvl == null:
		return
	var c: GameCharacter = lvl.call("active_character") as GameCharacter
	if c != null and c.global_position.distance_to(global_position) < reset_radius:
		reset()
		get_viewport().set_input_as_handled()


func reset() -> void:
	_sequence_pos = 0
	for i: PuzzleInput in inputs:
		i.reset_input()
	for n: Node in get_tree().get_nodes_in_group(&"liftables") + get_tree().get_nodes_in_group(&"push_block"):
		var n3 := n as Node3D
		if n3 != null and n3.global_position.distance_to(global_position) < reset_radius * 1.5 and n.has_method("return_home") and not bool(n.get("is_held") if n.get("is_held") != null else false):
			n.call("return_home")
	EventBus.puzzle_reset.emit(puzzle_id)
	AudioManager.play_sfx("puzzle_fail", -4.0)
	if hint_key != "":
		EventBus.tutorial_hint.emit(tr(hint_key), 4.0)


func is_solved() -> bool:
	return solved
