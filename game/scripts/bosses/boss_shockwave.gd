class_name BossShockwave
extends Node3D
## Expanding ground ring. Heroes must be airborne when it passes.

var _max: float = 14.0
var _speed: float = 7.0
var _r: float = 0.5
var _mesh: MeshInstance3D
var _hit: Array[Node] = []


func setup(max_radius: float, speed: float) -> void:
	_max = max_radius
	_speed = speed
	_mesh = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.92
	t.outer_radius = 1.0
	t.rings = 48
	_mesh.mesh = t
	_mesh.material_override = MaterialLibrary.energy(Color(1, 0.4, 0.2), Color(1, 0.9, 0.3), 3.0, 0.9)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	_r += _speed * delta
	_mesh.scale = Vector3(_r, 2.5, _r)
	for c: Node in get_tree().get_nodes_in_group(&"characters"):
		if _hit.has(c):
			continue
		var gc := c as GameCharacter
		var d: float = Vector2(gc.global_position.x - global_position.x, gc.global_position.z - global_position.z).length()
		if absf(d - _r) < 0.6 and gc.global_position.y < global_position.y + 0.7 and gc.is_on_floor():
			_hit.append(c)
			gc.take_hit(global_position, 1, 6.0)
	if _r > _max:
		queue_free()
