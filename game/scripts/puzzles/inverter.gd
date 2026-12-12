class_name Inverter
extends Node
## Puzzle output adapter: forwards the opposite power state to its targets
## (e.g. route switching — one lever turns train A off and train B on).

var targets: Array[Node] = []
var initial_state_applied: bool = false


func _ready() -> void:
	call_deferred("set_powered", false)


func set_powered(on: bool) -> void:
	for t: Node in targets:
		if is_instance_valid(t) and t.has_method("set_powered"):
			t.call("set_powered", not on)
