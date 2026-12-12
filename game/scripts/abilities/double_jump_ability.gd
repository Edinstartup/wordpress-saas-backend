class_name DoubleJumpAbility
extends Ability
## Ćaki: a second jump in mid-air.


func try_air_jump() -> bool:
	if not is_unlocked() or character.is_on_floor() or character.air_jumps_used > 0:
		return false
	if character.held_object != null or character.crawling:
		return false
	character.air_jumps_used = 1
	character.perform_air_jump(character.config.air_jump_velocity, &"double_jump")
	AudioManager.play_sfx_3d("double_jump", character.global_position, -3.0)
	Effects.burst(character.global_position, Color(1.0, 0.85, 0.5, 0.9), 10, 2.5, 0.22, 0.4, 2.0, false, 70.0)
	EventBus.ability_used.emit(character.character_id, ability_id)
	return true
