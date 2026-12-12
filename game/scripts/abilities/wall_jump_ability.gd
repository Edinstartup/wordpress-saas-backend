class_name WallJumpAbility
extends Ability
## Ćaki: slide down and kick off designated wall-jump surfaces (group "wall_jump").

@export var push_speed: float = 7.5
@export var jump_speed: float = 10.5
@export var slide_speed: float = 2.5

var _wall_normal: Vector3 = Vector3.ZERO
var _wall_time: float = 1.0


func tick(delta: float) -> void:
	super.tick(delta)
	_wall_time += delta
	if character.is_on_floor() or not is_unlocked():
		return
	for i: int in character.get_slide_collision_count():
		var col: KinematicCollision3D = character.get_slide_collision(i)
		var c: Object = col.get_collider()
		if c is Node and (c as Node).is_in_group(&"wall_jump") and absf(col.get_normal().y) < 0.4:
			_wall_normal = Vector3(col.get_normal().x, 0.0, col.get_normal().z).normalized()
			_wall_time = 0.0
	# Wall slide: slow descent while pressing into the wall.
	if _wall_time < 0.05 and character.velocity.y < -slide_speed and character.state == GameCharacter.State.NORMAL:
		character.velocity.y = -slide_speed
		character.facing = -_wall_normal


func touching_wall() -> bool:
	return _wall_time < 0.18


func try_air_jump() -> bool:
	if not is_unlocked() or not touching_wall() or character.held_object != null:
		return false
	character.velocity.x = _wall_normal.x * push_speed
	character.velocity.z = _wall_normal.z * push_speed
	character.facing = _wall_normal
	character.air_jumps_used = 0
	_wall_time = 1.0
	character.perform_air_jump(jump_speed, &"wall_jump")
	var dash: Ability = character.get_ability(&"air_dash")
	if dash != null:
		dash.call("reset_charge")
	AudioManager.play_sfx_3d("wall_jump", character.global_position)
	Effects.dust(character.global_position + Vector3.UP * 0.8 - _wall_normal * 0.3, 8)
	EventBus.ability_used.emit(character.character_id, ability_id)
	return true


func hud_hint() -> String:
	return tr("HINT_WALL_JUMP") if touching_wall() else ""
