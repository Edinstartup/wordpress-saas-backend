class_name BossProjectile
extends Node3D
## Lobbed boss projectile with a ground marker showing where it will land.

var _from: Vector3
var _to: Vector3
var _dur: float = 1.5
var _t: float = 0.0
var _marker: MeshInstance3D
var _ball: MeshInstance3D


func setup(from: Vector3, to: Vector3, dur: float) -> void:
	_from = from
	_to = to
	_dur = dur
	_ball = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.45
	s.height = 0.9
	_ball.mesh = s
	_ball.material_override = MaterialLibrary.toon(Color("ff7f3f"), 0.8)
	add_child(_ball)
	_marker = MeshInstance3D.new()
	_marker.mesh = MeshFactory.rounded_cylinder(1.3, 0.04, 0.02, 24)
	_marker.material_override = MaterialLibrary.energy(Color(1, 0.25, 0.1), Color(1, 0.8, 0.2), 4.0, 0.7)
	_marker.top_level = true
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marker)
	_marker.global_position = to + Vector3.UP * 0.05


func _physics_process(delta: float) -> void:
	_t += delta
	var k: float = clampf(_t / _dur, 0.0, 1.0)
	global_position = _from.lerp(_to, k) + Vector3.UP * sin(k * PI) * 5.0 * (1.0 if _from.y - _to.y < 6.0 else 0.0)
	if _marker != null:
		_marker.scale = Vector3.ONE * (0.5 + k * 0.5)
	if k >= 1.0:
		_impact()


func _impact() -> void:
	AudioManager.play_sfx_3d("break_stone", _to, 0.0, 0.1, 1.3)
	Effects.burst(_to, Color("ff7f3f"), 14, 5.0, 0.25, 0.5)
	for c: Node in get_tree().get_nodes_in_group(&"characters"):
		var gc := c as GameCharacter
		if gc.global_position.distance_to(_to) < 1.5:
			gc.take_hit(_to, 1)
	queue_free()
