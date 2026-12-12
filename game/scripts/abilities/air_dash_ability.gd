class_name AirDashAbility
extends Ability
## Ćaki: short directional burst in the air (once per airtime).

@export var dash_speed: float = 15.0
@export var duration: float = 0.2

var _used: bool = false
var _t: float = 0.0
var _dir: Vector3


func reset_charge() -> void:
	_used = false


func on_landed(_impact: float) -> void:
	_used = false


func try_trigger(intent: CharacterIntent) -> bool:
	if not intent.secondary_pressed or character.is_on_floor() or _used or character.held_object != null:
		return false
	if not ready_to_use():
		return false
	_used = true
	_t = 0.0
	_dir = intent.move.normalized() if intent.move.length() > 0.2 else character.facing
	character.facing = _dir
	start()
	character.anim_event.emit(&"air_dash")
	AudioManager.play_sfx_3d("air_dash", character.global_position)
	Effects.burst(character.center(), Color(0.6, 0.95, 1.0, 0.8), 12, 1.5, 0.25, 0.35, 0.0, true)
	return true


func physics_active(delta: float) -> bool:
	_t += delta
	character.velocity = _dir * dash_speed
	character.velocity.y = 0.6
	if _t >= duration or character.is_on_wall():
		character.velocity = _dir * character.config.run_speed
		return false
	return true


func hud_hint() -> String:
	return "" if character.is_on_floor() or _used else tr("HINT_AIR_DASH") % InputManager.prompt(&"secondary_action")
