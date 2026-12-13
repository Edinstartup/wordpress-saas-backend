class_name LiftThrowAbility
extends Ability
## Carry and throw objects (Liftable). Defko lifts heavy objects; Ćaki only
## light ones. Throws auto-aim at nearby throw targets (group "throw_target").

@export var max_weight_class: int = 1  ## 0 light, 1 heavy
@export var aim_range: float = 15.0


func can_lift(obj: Node) -> bool:
	return is_unlocked() and character.held_object == null and int(obj.get("weight_class")) <= max_weight_class


func lift(obj: Node3D) -> void:
	character.pick_up(obj)
	character.anim_event.emit(&"heavy_lift" if max_weight_class > 0 else &"pick_up")


func try_trigger(intent: CharacterIntent) -> bool:
	if character.held_object == null:
		return false
	if intent.primary_pressed:
		_throw()
		return false
	return false


func _throw() -> void:
	var obj: Node3D = character.held_object
	var origin: Vector3 = character.hold_socket.global_position
	var target: Node3D = find_target()
	var v: Vector3
	if target != null:
		var tpos: Vector3 = target.global_position
		if target.has_method("throw_aim_point"):
			tpos = target.call("throw_aim_point") as Vector3
		var g: float = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
		v = Effects.ballistic_velocity(origin, tpos, g, 1.2)
		var flat: Vector3 = Vector3(v.x, 0, v.z)
		if flat.length() > 0.1:
			character.facing = flat.normalized()
	else:
		v = character.facing * 9.5 + Vector3.UP * 5.0
	character.held_object = null
	if obj.has_method("thrown"):
		obj.call("thrown", character, v)
	character.anim_event.emit(&"heavy_throw" if max_weight_class > 0 else &"throw")
	AudioManager.play_sfx_3d("throw", origin)
	EventBus.ability_used.emit(character.character_id, ability_id)


func find_target() -> Node3D:
	var best: Node3D = null
	var best_score: float = INF
	var origin: Vector3 = character.global_position
	for n: Node in character.get_tree().get_nodes_in_group(&"throw_target"):
		var t := n as Node3D
		if t == null or (t.has_method("accepts_throw") and not bool(t.call("accepts_throw", character.held_object))):
			continue
		var to: Vector3 = t.global_position - origin
		var flat: Vector3 = Vector3(to.x, 0, to.z)
		var d: float = flat.length()
		if d > aim_range or d < 0.5:
			continue
		var dot: float = flat.normalized().dot(character.facing)
		if dot < 0.6:
			continue
		var score: float = d * (2.0 - dot)
		if score < best_score:
			best_score = score
			best = t
	return best


func hud_hint() -> String:
	if character.held_object == null:
		return ""
	return tr("HINT_THROW") % [InputManager.prompt(&"primary_action"), InputManager.prompt(&"interact")]
