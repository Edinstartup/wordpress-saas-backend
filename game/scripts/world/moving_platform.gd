class_name MovingPlatform
extends AnimatableBody3D
## Platform travelling between waypoints (ping-pong or loop). Characters on
## top inherit its motion automatically (sync_to_physics). Can be switched on
## by puzzles via set_powered().

@export var size: Vector3 = Vector3(3, 0.6, 3)
@export var points: PackedVector3Array = PackedVector3Array()  ## offsets relative to start
@export var speed: float = 2.5
@export var wait_time: float = 0.8
@export var loop: bool = false
@export var powered: bool = true
@export var top_color: Color = Color("c87533")
@export var side_color: Color = Color("8a5a2b")
@export var cylinder: bool = false

var _origin: Vector3
var _idx: int = 0
var _dir: int = 1
var _wait: float = 0.0
var mesh_instance: MeshInstance3D


func _ready() -> void:
	sync_to_physics = true
	collision_layer = GameCharacter.LAYER_WORLD
	collision_mask = 0
	add_to_group(&"moving_platforms")
	_origin = global_position
	mesh_instance = MeshInstance3D.new()
	var shape := CollisionShape3D.new()
	if cylinder:
		mesh_instance.mesh = MeshFactory.rounded_cylinder(size.x * 0.5, size.y, 0.15)
		mesh_instance.position.y = -size.y * 0.5
		var cs := CylinderShape3D.new()
		cs.radius = size.x * 0.5
		cs.height = size.y
		shape.shape = cs
	else:
		mesh_instance.mesh = MeshFactory.rounded_box(size, 0.18)
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
	mesh_instance.material_override = MaterialLibrary.world(top_color, side_color, Color(0, 0, 0, 0), 0.5)
	add_child(mesh_instance)
	add_child(shape)
	if points.is_empty() or points[0] != Vector3.ZERO:
		points.insert(0, Vector3.ZERO)


func set_powered(on: bool) -> void:
	powered = on


func _physics_process(delta: float) -> void:
	if not powered or points.size() < 2:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var target: Vector3 = _origin + points[_idx]
	var to: Vector3 = target - global_position
	var step: float = speed * delta
	if to.length() <= step:
		global_position = target
		_wait = wait_time
		if loop:
			_idx = (_idx + 1) % points.size()
		else:
			if _idx + _dir >= points.size() or _idx + _dir < 0:
				_dir = -_dir
			_idx += _dir
	else:
		global_position += to.normalized() * step
