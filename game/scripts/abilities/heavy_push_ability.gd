class_name HeavyPushAbility
extends Ability
## Defko: pushes heavy blocks (group "push_block") by walking into them.

@export var push_speed: float = 2.4


func tick(delta: float) -> void:
	super.tick(delta)
	character.pushing = false
	if not is_unlocked() or character.state != GameCharacter.State.NORMAL or not character.is_on_floor():
		return
	if character.held_object != null or character.intent.move.length() < 0.4:
		return
	for i: int in character.get_slide_collision_count():
		var col: KinematicCollision3D = character.get_slide_collision(i)
		var n: Node = col.get_collider() as Node
		if n == null or not n.is_in_group(&"push_block"):
			continue
		var into: Vector3 = -Vector3(col.get_normal().x, 0, col.get_normal().z).normalized()
		if into.dot(character.intent.move.normalized()) < 0.6:
			continue
		# Snap push direction to the block's dominant axis.
		var axis: Vector3 = Vector3(signf(into.x), 0, 0) if absf(into.x) > absf(into.z) else Vector3(0, 0, signf(into.z))
		if n.call("push", axis, push_speed, delta):
			character.pushing = true
			character.facing = axis
			character.velocity.x = axis.x * push_speed
			character.velocity.z = axis.z * push_speed
		return


func hud_hint() -> String:
	return tr("HINT_PUSH_HUD") if character.pushing else ""
