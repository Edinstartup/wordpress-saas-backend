class_name Crusher
extends AnimatableBody3D
## Factory piston/crusher: rises and slams down on a cycle with a clear
## wind-up shake. Damages heroes caught underneath while descending; the top
## is a safe moving platform.

@export var size: Vector3 = Vector3(3, 1, 3)
@export var travel: float = 3.0
@export var period: float = 3.0
@export var phase_offset: float = 0.0
@export var powered: bool = true

var _base: Vector3
var _t: float = 0.0
var _mi: MeshInstance3D
var _zone: Area3D
var _last_y: float = 0.0


func _ready() -> void:
	sync_to_physics = true
	collision_layer = GameCharacter.LAYER_WORLD
	_base = global_position
	_t = phase_offset
	_mi = MeshInstance3D.new()
	_mi.mesh = MeshFactory.rounded_box(size, 0.15)
	_mi.material_override = MaterialLibrary.world(Color("f2c94c"), Color("6e6a7c"), Color("2a2230"), 1.0)
	add_child(_mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	add_child(cs)
	_zone = Area3D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = GameCharacter.LAYER_CHARACTERS
	var zs := CollisionShape3D.new()
	var zb := BoxShape3D.new()
	zb.size = Vector3(size.x - 0.2, 0.5, size.z - 0.2)
	zs.shape = zb
	zs.position.y = -size.y * 0.5 - 0.25
	_zone.add_child(zs)
	add_child(_zone)
	var shaft := MeshInstance3D.new()
	shaft.mesh = MeshFactory.rounded_cylinder(0.3, 12.0, 0.05, 12)
	shaft.material_override = MaterialLibrary.toon(Color("6e6a7c"))
	shaft.position.y = size.y * 0.5
	add_child(shaft)


func set_powered(on: bool) -> void:
	powered = on


func _physics_process(delta: float) -> void:
	if not powered:
		return
	_t += delta
	var k: float = fmod(_t, period) / period
	var y: float
	if k < 0.5:
		y = travel * smoothstep(0.0, 1.0, k / 0.5)
	elif k < 0.7:
		y = travel
		_mi.position.x = sin(_t * 60.0) * 0.04
	else:
		y = travel * (1.0 - pow((k - 0.7) / 0.3, 2.0))
		_mi.position.x = 0.0
	global_position = _base + Vector3.UP * y
	var falling: bool = y < _last_y - 0.01
	if falling and y < travel * 0.3:
		for b: Node3D in _zone.get_overlapping_bodies():
			if b is GameCharacter:
				(b as GameCharacter).take_hit(global_position + Vector3.UP, 1, 8.0)
	if _last_y > 0.05 and y <= 0.05:
		AudioManager.play_sfx_3d("charge_impact", global_position, -4.0, 0.1, 0.7)
		Effects.dust(global_position + Vector3.DOWN * size.y * 0.5, 6)
	_last_y = y
