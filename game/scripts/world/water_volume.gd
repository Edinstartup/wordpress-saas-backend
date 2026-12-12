class_name WaterVolume
extends Area3D
## Swimmable water (or chocolate, goo...). Surface height can be animated by
## puzzles (water-level adjustment). Loose objects float.

@export var size: Vector3 = Vector3(20, 4, 20)
@export var shallow: Color = Color(0.37, 0.78, 0.9, 0.7)
@export var deep: Color = Color(0.12, 0.45, 0.7, 0.9)
@export var damaging: bool = false
## Water-level puzzles: height when powered (negative = unused).
@export var raised_height: float = -1.0
@export var raise_time: float = 2.5
var _base_height: float = 0.0

var surface_y: float = 0.0
var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _box: BoxShape3D
var _floaters: Array[RigidBody3D] = []
var _base_y: float


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS | GameCharacter.LAYER_MOVABLES
	add_to_group(&"water")
	_base_y = global_position.y
	_shape = CollisionShape3D.new()
	_box = BoxShape3D.new()
	add_child(_shape)
	_shape.shape = _box
	_mesh = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size.x, size.z)
	plane.subdivide_width = int(clampf(size.x / 1.5, 2, 64))
	plane.subdivide_depth = int(clampf(size.z / 1.5, 2, 64))
	_mesh.mesh = plane
	_mesh.material_override = MaterialLibrary.water(shallow, deep)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	set_height(size.y)
	_base_height = size.y
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


## Sets water depth (top surface = node y + height).
func set_height(h: float) -> void:
	size.y = maxf(h, 0.05)
	_box.size = size
	_shape.position.y = size.y * 0.5
	_mesh.position.y = size.y
	surface_y = global_position.y + size.y


func set_powered(on: bool) -> void:
	if raised_height < 0.0:
		return
	tween_height(raised_height if on else _base_height, raise_time)


func tween_height(h: float, time: float) -> void:
	AudioManager.play_sfx_3d("water_level_change", global_position + Vector3.UP * size.y)
	var t: Tween = create_tween()
	t.tween_method(set_height, size.y, h, time).set_trans(Tween.TRANS_SINE)


func _on_enter(b: Node3D) -> void:
	if b is GameCharacter:
		(b as GameCharacter).enter_water(self)
		if damaging:
			var lvl: Node = get_tree().get_first_node_in_group(&"level")
			if lvl != null:
				lvl.call("hazard_respawn", b, false)
	elif b is RigidBody3D:
		_floaters.append(b as RigidBody3D)
		AudioManager.play_sfx_3d("splash_enter", b.global_position, -6.0)


func _on_exit(b: Node3D) -> void:
	if b is GameCharacter:
		(b as GameCharacter).exit_water(self)
	elif b is RigidBody3D:
		_floaters.erase(b as RigidBody3D)


func _physics_process(_delta: float) -> void:
	for rb: RigidBody3D in _floaters:
		if not is_instance_valid(rb) or rb.freeze:
			continue
		var depth: float = surface_y - rb.global_position.y
		if depth > -0.1:
			rb.apply_central_force(Vector3.UP * rb.mass * 9.8 * clampf(1.0 + depth * 2.0, 0.0, 3.0))
			rb.linear_velocity *= 0.97
