class_name GrappleAbility
extends Ability
## Ćaki: fires a grapple at designated anchors (group "grapple_anchor"),
## zips toward them and releases with an upward arc.

@export var max_range: float = 14.0
@export var travel_speed: float = 19.0

enum Phase { FIRE, TRAVEL, RELEASE }
var _phase: Phase = Phase.FIRE
var _t: float = 0.0
var _anchor: Node3D = null
var _candidate: Node3D = null
var _rope: MeshInstance3D
var _scan_t: float = 0.0


func setup(c: GameCharacter) -> void:
	super.setup(c)
	_rope = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.035
	cyl.bottom_radius = 0.035
	cyl.height = 1.0
	cyl.radial_segments = 6
	_rope.mesh = cyl
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("c87533")
	m.emission_enabled = true
	m.emission = Color("ffb35c")
	m.emission_energy_multiplier = 0.6
	_rope.material_override = m
	_rope.top_level = true
	_rope.visible = false
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child.call_deferred(_rope)


func tick(delta: float) -> void:
	super.tick(delta)
	if not character.is_player_controlled or active or not is_unlocked():
		_set_candidate(null)
		return
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 0.1
		_set_candidate(find_anchor())


func _set_candidate(a: Node3D) -> void:
	if a == _candidate:
		return
	if _candidate != null and is_instance_valid(_candidate) and _candidate.has_method("set_highlight"):
		_candidate.call("set_highlight", false)
	_candidate = a
	if _candidate != null and _candidate.has_method("set_highlight"):
		_candidate.call("set_highlight", true)


func find_anchor() -> Node3D:
	var best: Node3D = null
	var best_score: float = INF
	var origin: Vector3 = character.center()
	var cam: Camera3D = character.get_viewport().get_camera_3d()
	var look: Vector3 = character.facing
	if cam != null:
		look = -cam.global_basis.z
		look.y = 0.0
		look = look.normalized()
	for n: Node in character.get_tree().get_nodes_in_group(&"grapple_anchor"):
		var a := n as Node3D
		var to: Vector3 = a.global_position - origin
		var d: float = to.length()
		if d > max_range or d < 1.5:
			continue
		var flat: Vector3 = Vector3(to.x, 0.0, to.z).normalized()
		var facing_dot: float = maxf(flat.dot(look), flat.dot(character.facing))
		if facing_dot < -0.1 and d > 4.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(origin, a.global_position, GameCharacter.LAYER_WORLD)
		q.exclude = [character.get_rid()]
		var hit: Dictionary = physics_space().intersect_ray(q)
		if not hit.is_empty() and (hit["position"] as Vector3).distance_to(a.global_position) > 0.8:
			continue
		var score: float = d * (1.5 - facing_dot)
		if score < best_score:
			best_score = score
			best = a
	return best


func try_trigger(intent: CharacterIntent) -> bool:
	if not intent.special_pressed or character.held_object != null or not ready_to_use():
		return false
	var a: Node3D = _candidate if _candidate != null else find_anchor()
	if a == null:
		return false
	_anchor = a
	_phase = Phase.FIRE
	_t = 0.0
	start()
	character.anim_event.emit(&"grapple_start")
	AudioManager.play_sfx_3d("grapple_fire", character.global_position)
	return true


func physics_active(delta: float) -> bool:
	if _anchor == null or not is_instance_valid(_anchor):
		_rope.visible = false
		return false
	_t += delta
	var hand: Vector3 = character.center() + Vector3.UP * 0.3
	var target: Vector3 = _anchor.global_position + Vector3.DOWN * 1.1
	match _phase:
		Phase.FIRE:
			character.velocity *= 0.85
			var reach: float = clampf(_t / 0.12, 0.0, 1.0)
			_update_rope(hand, hand.lerp(_anchor.global_position, reach))
			if _t >= 0.12:
				_phase = Phase.TRAVEL
				_t = 0.0
				character.anim_event.emit(&"grapple_travel")
				AudioManager.play_sfx_3d("grapple_attach", _anchor.global_position)
				if _anchor.has_method("on_grappled"):
					_anchor.call("on_grappled", character)
		Phase.TRAVEL:
			var to: Vector3 = target - character.global_position
			character.velocity = to.normalized() * travel_speed
			var flat: Vector3 = Vector3(to.x, 0.0, to.z)
			if flat.length() > 0.2:
				character.facing = flat.normalized()
			_update_rope(hand, _anchor.global_position)
			if to.length() < 0.9 or _t > 2.0 or (character.is_on_wall() and _t > 0.25):
				_phase = Phase.RELEASE
				_t = 0.0
		Phase.RELEASE:
			var fwd: Vector3 = character.facing
			character.launch(fwd * 6.5 + Vector3.UP * 9.0)
			character.air_jumps_used = 0
			_rope.visible = false
			character.anim_event.emit(&"grapple_release")
			AudioManager.play_sfx_3d("grapple_release", character.global_position)
			return false
	return true


func _update_rope(a: Vector3, b: Vector3) -> void:
	var d: float = a.distance_to(b)
	if d < 0.05:
		_rope.visible = false
		return
	_rope.visible = true
	var mid: Vector3 = (a + b) * 0.5
	var up: Vector3 = (b - a).normalized()
	var side: Vector3 = up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd: Vector3 = side.cross(up)
	_rope.global_transform = Transform3D(Basis(side, up * d, fwd), mid)


func on_end() -> void:
	super.on_end()
	_rope.visible = false


func cancel() -> void:
	super.cancel()
	_rope.visible = false


func hud_hint() -> String:
	return tr("HINT_GRAPPLE_HUD") % InputManager.prompt(&"special_ability") if _candidate != null else ""
