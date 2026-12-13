class_name Conveyor
extends StaticBody3D
## Conveyor belt: carries characters and objects along its direction.
## Direction can be reversed by puzzles (conveyor routing).

@export var size: Vector3 = Vector3(2, 0.5, 8)
@export var direction: Vector3 = Vector3.FORWARD  ## local
@export var speed: float = 3.0
@export var powered: bool = true
## Conveyor routing: when true, set_powered(on) flips the direction instead of stopping.
@export var reverse_on_power: bool = false
var _base_dir: Vector3

var _area: Area3D
var _mat: StandardMaterial3D
var _offset: float = 0.0
var _bodies: Array[Node3D] = []

static var _belt_tex: ImageTexture = null


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_WORLD
	add_to_group(&"surface_metal")
	_base_dir = direction
	var mi := MeshInstance3D.new()
	mi.mesh = MeshFactory.rounded_box(size, 0.12)
	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = _belt_texture()
	_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	_mat.uv1_triplanar = true
	_mat.uv1_world_triplanar = false
	_mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	mi.material_override = _mat
	add_child(mi)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	add_child(shape)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = GameCharacter.LAYER_CHARACTERS | GameCharacter.LAYER_MOVABLES
	var ash := CollisionShape3D.new()
	var abs := BoxShape3D.new()
	abs.size = Vector3(size.x - 0.1, 0.6, size.z - 0.1)
	ash.shape = abs
	ash.position.y = size.y * 0.5 + 0.3
	_area.add_child(ash)
	add_child(_area)
	_area.body_entered.connect(_on_enter)
	_area.body_exited.connect(_on_exit)


static func _belt_texture() -> ImageTexture:
	if _belt_tex != null:
		return _belt_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in 64:
		for x: int in 64:
			var chevron: bool = absf(float(x) - 32.0) * 0.6 + float((y) % 32) < 20.0 and absf(float(x) - 32.0) * 0.6 + float(y % 32) > 12.0
			img.set_pixel(x, y, Color("f2c94c") if chevron else Color("3a3346"))
	_belt_tex = ImageTexture.create_from_image(img)
	return _belt_tex


func conveyor_velocity() -> Vector3:
	return (global_basis * direction.normalized()) * speed if powered else Vector3.ZERO


func set_powered(on: bool) -> void:
	if reverse_on_power:
		direction = -_base_dir if on else _base_dir
		AudioManager.play_sfx_3d("mechanism_whir", global_position)
		return
	powered = on


func reverse() -> void:
	direction = -direction
	AudioManager.play_sfx_3d("mechanism_whir", global_position)


func _on_enter(b: Node3D) -> void:
	if b is GameCharacter:
		(b as GameCharacter).add_conveyor(self)
	elif not _bodies.has(b):
		_bodies.append(b)


func _on_exit(b: Node3D) -> void:
	if b is GameCharacter:
		(b as GameCharacter).remove_conveyor(self)
	_bodies.erase(b)


func _physics_process(delta: float) -> void:
	if not powered:
		return
	var v: Vector3 = conveyor_velocity()
	_offset += speed * delta * 0.5
	var local: Vector3 = direction.normalized()
	_mat.uv1_offset = Vector3(-local.x, 0, -local.z) * _offset
	for b: Node3D in _bodies:
		if not is_instance_valid(b):
			continue
		if b is RigidBody3D and not (b as RigidBody3D).freeze:
			var rb := b as RigidBody3D
			rb.linear_velocity.x = lerpf(rb.linear_velocity.x, v.x, 0.2)
			rb.linear_velocity.z = lerpf(rb.linear_velocity.z, v.z, 0.2)
		elif b.has_method("conveyor_push"):
			b.call("conveyor_push", v, delta)
