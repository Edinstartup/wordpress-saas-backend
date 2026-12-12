class_name PoweredMover
extends AnimatableBody3D
## Generic puzzle output: moves/rotates/scales a solid piece between an "off"
## and "on" pose when powered (gates, bridges, elevators, rising platforms,
## growing roots). Can also fully appear/disappear.

@export var size: Vector3 = Vector3(3, 3, 0.6)
@export var on_offset: Vector3 = Vector3(0, 3.2, 0)
@export var on_rotation_deg: Vector3 = Vector3.ZERO
@export var duration: float = 0.9
@export var appear: bool = false  ## grows from nothing when powered
@export var top_color: Color = Color("c9a227")
@export var side_color: Color = Color("6e6a7c")
@export var prop_name: String = ""
@export var stripes: float = 0.6
@export var powered: bool = false

var _off: Transform3D
var _t: float = 0.0
var _shape: CollisionShape3D
var _visual: Node3D


func _ready() -> void:
	sync_to_physics = true
	collision_layer = GameCharacter.LAYER_WORLD
	add_to_group(&"powered_movers")
	_off = transform
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	_shape.shape = bs
	add_child(_shape)
	if prop_name != "":
		_visual = Props.instance(prop_name)
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = MeshFactory.rounded_box(size, 0.16)
		mi.material_override = MaterialLibrary.world(top_color, side_color, top_color.darkened(0.2), stripes)
		_visual = mi
	add_child(_visual)
	_t = 1.0 if powered else 0.0
	_apply()


func set_powered(on: bool) -> void:
	if on == powered:
		return
	powered = on
	AudioManager.play_sfx_3d("door_open" if on else "mechanism_whir", global_position, -2.0)


func _physics_process(delta: float) -> void:
	var target: float = 1.0 if powered else 0.0
	if is_equal_approx(_t, target):
		return
	_t = move_toward(_t, target, delta / maxf(duration, 0.05))
	_apply()


func _apply() -> void:
	var e: float = ease(_t, -2.0)
	var on_basis: Basis = _off.basis * Basis.from_euler(on_rotation_deg * (PI / 180.0))
	var b: Basis = _off.basis.slerp(on_basis, e)
	transform = Transform3D(b, _off.origin + _off.basis * (on_offset * e))
	if appear:
		var s: float = maxf(e, 0.01)
		_visual.scale = Vector3(s, s, s)
		_shape.disabled = e < 0.5
		_visual.visible = e > 0.01
