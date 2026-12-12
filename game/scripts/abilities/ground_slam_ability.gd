class_name GroundSlamAbility
extends Ability
## Defko: hovers briefly, plummets and slams. Breaks slam floors (method
## on_ground_slam), presses heavy switches and stuns nearby enemies.

@export var radius: float = 3.2
@export var descent_speed: float = 30.0

enum Phase { ANTICIPATE, DESCEND, IMPACT }
var _phase: Phase = Phase.ANTICIPATE
var _t: float = 0.0


func try_trigger(intent: CharacterIntent) -> bool:
	if not intent.secondary_pressed or character.is_on_floor() or character.held_object != null or not ready_to_use():
		return false
	if character.time_in_air < 0.08:
		return false
	_phase = Phase.ANTICIPATE
	_t = 0.0
	start()
	character.anim_event.emit(&"slam_anticipation")
	AudioManager.play_sfx_3d("charge_start", character.global_position, -4.0, 0.05, 1.4)
	return true


func physics_active(delta: float) -> bool:
	_t += delta
	match _phase:
		Phase.ANTICIPATE:
			character.velocity = Vector3(0, 1.2, 0)
			if _t >= 0.2:
				_phase = Phase.DESCEND
				_t = 0.0
				character.anim_event.emit(&"slam_descent")
		Phase.DESCEND:
			character.velocity = Vector3(0, -descent_speed, 0)
			if character.is_on_floor() or _t > 3.0:
				_phase = Phase.IMPACT
				_t = 0.0
				_impact()
		Phase.IMPACT:
			character.velocity = Vector3.ZERO
			if _t >= 0.32:
				return false
	return true


func _impact() -> void:
	var pos: Vector3 = character.global_position
	character.anim_event.emit(&"slam_impact")
	AudioManager.play_sfx_3d("ground_slam", pos, 2.0)
	EventBus.camera_shake.emit(0.6, 0.35)
	InputManager.vibrate(0.6, 1.0, 0.3)
	Effects.shockwave(pos, radius)
	Effects.dust(pos, 24)
	# Floor directly beneath.
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 0.8, GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES)
	q.exclude = [character.get_rid()]
	var hit: Dictionary = physics_space().intersect_ray(q)
	var handled: Array[Node] = []
	if not hit.is_empty():
		var n: Node = hit["collider"] as Node
		while n != null and not n.has_method("on_ground_slam"):
			n = n.get_parent()
			if n is Window:
				n = null
		if n != null:
			n.call("on_ground_slam", character, pos)
			handled.append(n)
	for r: Node in character.get_tree().get_nodes_in_group(&"slam_receiver"):
		if handled.has(r):
			continue
		var n3 := r as Node3D
		if n3 != null and n3.global_position.distance_to(pos) < radius and r.has_method("on_ground_slam"):
			r.call("on_ground_slam", character, pos)
	for e: Node in character.get_tree().get_nodes_in_group(&"enemies"):
		var n3 := e as Node3D
		if n3 != null and n3.global_position.distance_to(pos) < radius and e.has_method("on_attacked"):
			e.call("on_attacked", character, 2, (n3.global_position - pos).normalized())


func hud_hint() -> String:
	return tr("HINT_SLAM_HUD") % InputManager.prompt(&"secondary_action") if not character.is_on_floor() and character.held_object == null else ""
