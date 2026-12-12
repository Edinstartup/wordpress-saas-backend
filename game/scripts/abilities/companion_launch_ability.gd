class_name CompanionLaunchAbility
extends Ability
## Defko: on a launch pad, tosses Ćaki toward the pad's target platform.
## Control switches to Ćaki mid-flight.

var _t: float = 0.0
var _pad: Node3D = null
var _launched: bool = false


func current_pad() -> Node3D:
	for n: Node in character.get_tree().get_nodes_in_group(&"launch_pad"):
		var p := n as Node3D
		if p != null and Vector2(p.global_position.x - character.global_position.x, p.global_position.z - character.global_position.z).length() < 1.3 and absf(p.global_position.y - character.global_position.y) < 0.8:
			return p
	return null


func partner() -> GameCharacter:
	var party: Node = character.get_tree().get_first_node_in_group(&"party")
	if party == null:
		return null
	return party.call("other", character) as GameCharacter


func available() -> bool:
	if not is_unlocked() or not character.is_on_floor() or character.held_object != null:
		return false
	var p: GameCharacter = partner()
	if p == null or p.state != GameCharacter.State.NORMAL or p.global_position.distance_to(character.global_position) > 4.5:
		return false
	return current_pad() != null


func try_trigger(intent: CharacterIntent) -> bool:
	if not intent.special_pressed or not available():
		return false
	_pad = current_pad()
	_t = 0.0
	_launched = false
	start()
	character.facing = (_pad.call("target_position") as Vector3 - character.global_position).normalized() * Vector3(1, 0, 1)
	character.facing = character.facing.normalized() if character.facing.length() > 0.1 else Vector3.FORWARD
	character.anim_event.emit(&"companion_launch")
	var p: GameCharacter = partner()
	p.teleport_to(character.global_position + character.facing * 0.6 + Vector3.UP * 0.2, character.facing)
	p.set_state(GameCharacter.State.CINEMATIC)
	return true


func physics_active(delta: float) -> bool:
	_t += delta
	character.velocity = Vector3(0, character.velocity.y - character.config.gravity * delta, 0)
	var p: GameCharacter = partner()
	if p == null:
		return false
	if not _launched:
		p.global_position = character.global_position + character.facing * 0.5 + Vector3.UP * (1.0 + _t * 2.0)
		if _t >= 0.35:
			_launched = true
			var target: Vector3 = _pad.call("target_position")
			var g: float = p.config.gravity
			var v: Vector3 = Effects.ballistic_velocity(p.global_position, target, g, 1.5, g * p.config.fall_gravity_multiplier)
			p.set_state(GameCharacter.State.NORMAL)
			p.launch(v)
			p.air_jumps_used = 0
			p.anim_event.emit(&"jump")
			AudioManager.play_sfx_3d("launch_companion", character.global_position)
			Effects.burst(p.global_position, Color(1, 0.9, 0.5), 18, 5.0, 0.2, 0.6, -4.0, true)
			var party: Node = character.get_tree().get_first_node_in_group(&"party")
			if party != null:
				party.call("switch_to", p, true)
	return _t < 0.6


func hud_hint() -> String:
	return tr("HINT_LAUNCH_HUD") % InputManager.prompt(&"special_ability") if available() else ""
