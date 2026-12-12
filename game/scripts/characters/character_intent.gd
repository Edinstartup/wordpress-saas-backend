class_name CharacterIntent
extends RefCounted
## What a "brain" (player input or companion AI) wants a character to do this
## physics frame. Characters only read intents, so control can be swapped
## between the player and the AI instantly.

var move: Vector3 = Vector3.ZERO  ## world-space horizontal direction, length 0..1
var jump_pressed: bool = false
var jump_held: bool = false
var sprint: bool = false
var interact_pressed: bool = false
var primary_pressed: bool = false
var secondary_pressed: bool = false
var secondary_held: bool = false
var special_pressed: bool = false
var focus_held: bool = false
var look_target: Vector3 = Vector3.INF


func clear() -> void:
	move = Vector3.ZERO
	jump_pressed = false
	jump_held = false
	sprint = false
	interact_pressed = false
	primary_pressed = false
	secondary_pressed = false
	secondary_held = false
	special_pressed = false
	focus_held = false
	look_target = Vector3.INF
