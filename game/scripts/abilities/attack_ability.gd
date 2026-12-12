class_name AttackAbility
extends Ability
## Primary action on the ground: Ćaki's spin kick / Defko's belly bump.
## Stuns or defeats small enemies and knocks loose objects.

@export var radius: float = 1.5
@export var duration: float = 0.38
@export var hit_time: float = 0.12
@export var anim_name: StringName = &"attack"
@export var power: int = 1

var _t: float = 0.0
var _hit_done: bool = false


func try_trigger(intent: CharacterIntent) -> bool:
	if not intent.primary_pressed or character.held_object != null or not ready_to_use():
		return false
	if character.crawling:
		return false
	_t = 0.0
	_hit_done = false
	cooldown = 0.15
	start()
	character.anim_event.emit(anim_name)
	AudioManager.play_sfx_3d("air_dash", character.global_position, -6.0, 0.1, 1.3)
	return true


func physics_active(delta: float) -> bool:
	_t += delta
	var hv: Vector3 = character.horizontal_velocity().move_toward(Vector3.ZERO, 20.0 * delta)
	character.velocity.x = hv.x
	character.velocity.z = hv.z
	if not character.is_on_floor():
		character.velocity.y -= character.config.gravity * delta
	if not _hit_done and _t >= hit_time:
		_hit_done = true
		_do_hit()
	return _t < duration


func _do_hit() -> void:
	var center: Vector3 = character.center() + character.facing * 0.5
	for e: Node in character.get_tree().get_nodes_in_group(&"enemies"):
		var n3 := e as Node3D
		if n3 != null and n3.global_position.distance_to(center) < radius + 0.6:
			if e.has_method("on_attacked"):
				e.call("on_attacked", character, power, (n3.global_position - character.global_position).normalized())
	for b: Node in character.get_tree().get_nodes_in_group(&"attack_receiver"):
		var n3 := b as Node3D
		if n3 != null and n3.global_position.distance_to(center) < radius + 0.8 and b.has_method("on_attacked"):
			b.call("on_attacked", character, power, (n3.global_position - character.global_position).normalized())
