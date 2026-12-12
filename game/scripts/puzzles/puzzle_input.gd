class_name PuzzleInput
extends Node3D
## Base for puzzle input devices (plates, levers, sockets...). Emits
## `changed` and answers `is_active()`. A PuzzleController combines inputs.

signal changed(on: bool)

@export var input_color: Color = Color(0, 0, 0, 0)  ## optional colour coding
var active: bool = false


func is_active() -> bool:
	return active


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	changed.emit(on)


## Called by PuzzleController.reset().
func reset_input() -> void:
	set_active(false)
