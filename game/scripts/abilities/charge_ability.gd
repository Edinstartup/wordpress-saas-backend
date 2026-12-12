class_name ChargeAbility
extends Ability
## Defko: wind-up then a powerful forward rush that smashes barriers
## (method on_charge_hit) and bowls over enemies.

@export var charge_speed: float = 12.5
@export var duration: float = 0.75

enum Phase { PREP, RUSH, RECOVER }
var _phase: Phase = Phase.PREP
var _t: float = 0.0
var _dir: Vector3


func try_trigger(intent: CharacterIntent) -> bool:
	if not intent.secondary_pressed or not character.is_on_floor() or character.held_object != null or not ready_to_use():
		return false
	_dir = intent.move.normalized() if intent.move.length() > 0.2 else character.facing
	character.facing = _dir
	_phase = Phase.PREP
	_t = 0.0
	cooldown = 0.6
	start()
	character.anim_event.emit(&"charge_prep")
	AudioManager.play_sfx_3d("charge_start", character.global_position)
	return true


func physics_active(delta: float) -> bool:
	_t += delta
	match _phase:
		Phase.PREP:
			character.velocity = Vector3(0, character.velocity.y - character.config.gravity * delta, 0)
			if _t >= 0.22:
				_phase = Phase.RUSH
				_t = 0.0
				character.anim_event.emit(&"charge")
		Phase.RUSH:
			# Slight steering keeps the charge controllable.
			if character.intent.move.length() > 0.3:
				_dir = character._rotate_toward(_dir, character.intent.move.normalized(), 2.0 * delta)
				character.facing = _dir
			character.velocity.x = _dir.x * charge_speed
			character.velocity.z = _dir.z * charge_speed
			character.velocity.y -= character.config.gravity * delta
			if int(_t * 10.0) % 2 == 0:
				Effects.dust(character.global_position, 2)
			_hit_enemies()
			for i: int in character.get_slide_collision_count():
				var col: KinematicCollision3D = character.get_slide_collision(i)
				if absf(col.get_normal().y) > 0.5:
					continue
				var n: Node = col.get_collider() as Node
				while n != null and not n.has_method("on_charge_hit") and not (n is Window):
					n = n.get_parent()
				if n != null and not (n is Window) and n.has_method("on_charge_hit"):
					n.call("on_charge_hit", character)
					EventBus.camera_shake.emit(0.5, 0.3)
				else:
					_bonk(col.get_normal())
					return true
			if _t >= duration:
				_phase = Phase.RECOVER
				_t = 0.0
				character.anim_event.emit(&"charge_recovery")
		Phase.RECOVER:
			var hv: Vector3 = character.horizontal_velocity().move_toward(Vector3.ZERO, 30.0 * delta)
			character.velocity = Vector3(hv.x, character.velocity.y - character.config.gravity * delta, hv.z)
			if _t >= 0.28:
				return false
	return true


func _bonk(normal: Vector3) -> void:
	_phase = Phase.RECOVER
	_t = -0.15
	character.velocity = Vector3(normal.x, 0, normal.z) * 4.0 + Vector3.UP * 3.0
	character.anim_event.emit(&"charge_recovery")
	AudioManager.play_sfx_3d("charge_impact", character.global_position)
	EventBus.camera_shake.emit(0.35, 0.2)


func _hit_enemies() -> void:
	for e: Node in character.get_tree().get_nodes_in_group(&"enemies"):
		var n3 := e as Node3D
		if n3 != null and n3.global_position.distance_to(character.global_position + _dir * 0.8) < 1.6 and e.has_method("on_attacked"):
			e.call("on_attacked", character, 2, _dir)


func hud_hint() -> String:
	return tr("HINT_CHARGE_HUD") % InputManager.prompt(&"secondary_action") if character.is_on_floor() and character.held_object == null else ""
