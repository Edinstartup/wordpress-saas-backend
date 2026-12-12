class_name RotatingPlatform
extends AnimatableBody3D
## Continuously rotating platform/obstacle, or stepwise (90° per activation).

@export var size: Vector3 = Vector3(6, 0.6, 1.5)
@export var axis: Vector3 = Vector3.UP
@export var degrees_per_second: float = 30.0
@export var stepwise: bool = false
@export var step_degrees: float = 90.0
@export var disc: bool = false
@export var top_color: Color = Color("c9a227")
@export var side_color: Color = Color("6e6a7c")
@export var powered: bool = true

var _target_angle: float = 0.0
var _angle: float = 0.0
var _base_basis: Basis


func _ready() -> void:
	sync_to_physics = true
	collision_layer = GameCharacter.LAYER_WORLD
	_base_basis = global_basis
	var mi := MeshInstance3D.new()
	var shape := CollisionShape3D.new()
	if disc:
		mi.mesh = MeshFactory.rounded_cylinder(size.x * 0.5, size.y, 0.15, 32)
		mi.position.y = -size.y * 0.5
		var cs := CylinderShape3D.new()
		cs.radius = size.x * 0.5
		cs.height = size.y
		shape.shape = cs
	else:
		mi.mesh = MeshFactory.rounded_box(size, 0.18)
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
	mi.material_override = MaterialLibrary.world(top_color, side_color, Color(0, 0, 0, 0), 0.4)
	add_child(mi)
	add_child(shape)


func set_powered(on: bool) -> void:
	if stepwise:
		if on:
			_target_angle += deg_to_rad(step_degrees)
			AudioManager.play_sfx_3d("mechanism_whir", global_position)
	else:
		powered = on


## Step activation from levers (pulse).
func activate() -> void:
	_target_angle += deg_to_rad(step_degrees)
	AudioManager.play_sfx_3d("mechanism_whir", global_position)


func _physics_process(delta: float) -> void:
	if stepwise:
		_angle = move_toward(_angle, _target_angle, deg_to_rad(120.0) * delta)
	elif powered:
		_angle += deg_to_rad(degrees_per_second) * delta
	global_basis = _base_basis * Basis(axis.normalized(), _angle)
