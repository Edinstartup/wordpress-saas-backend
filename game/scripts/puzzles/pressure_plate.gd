class_name PressurePlate
extends PuzzleInput
## Weight-sensitive plate. required_weight 1 = anyone; 3 = heavy (Defko,
## a heavy block or several objects). Slam plates need a ground slam.
## Also an assist point: the companion can be ordered to stand on it.

@export var required_weight: float = 1.0
@export var latch: bool = false  ## stays down once pressed
@export var slam_only: bool = false
@export var radius: float = 0.8

var assist_interacts: bool = false
var _area: Area3D
var _top: MeshInstance3D
var _weight: float = 0.0


func _ready() -> void:
	add_to_group(&"assist_point")
	add_to_group(&"pressure_plates")
	if slam_only:
		add_to_group(&"slam_receiver")
	var base := MeshInstance3D.new()
	base.mesh = MeshFactory.rounded_cylinder(radius + 0.15, 0.12, 0.05)
	base.material_override = MaterialLibrary.toon(Color("4a4458"))
	add_child(base)
	_top = MeshInstance3D.new()
	_top.mesh = MeshFactory.rounded_cylinder(radius, 0.14, 0.06)
	_top.position.y = 0.06
	_top.material_override = _plate_mat(false)
	add_child(_top)
	var body := StaticBody3D.new()
	body.collision_layer = GameCharacter.LAYER_WORLD
	var bs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius + 0.15
	cyl.height = 0.14
	bs.shape = cyl
	bs.position.y = 0.07
	body.add_child(bs)
	add_child(body)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = GameCharacter.LAYER_CHARACTERS | GameCharacter.LAYER_MOVABLES
	var ash := CollisionShape3D.new()
	var acyl := CylinderShape3D.new()
	acyl.radius = radius
	acyl.height = 0.8
	ash.shape = acyl
	ash.position.y = 0.5
	_area.add_child(ash)
	add_child(_area)
	# Heavy plates get a visible weight icon (three dots).
	if required_weight > 1.5:
		for i: int in 3:
			var dot := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.09
			s.height = 0.12
			dot.mesh = s
			dot.material_override = MaterialLibrary.toon(Color("2b1d3a"))
			dot.position = Vector3((i - 1) * 0.28, 0.2, 0)
			_top.add_child(dot)


func _plate_mat(on: bool) -> Material:
	var base_c: Color = input_color if input_color.a > 0.0 else (Color("e2725b") if required_weight > 1.5 else Color("f6c945"))
	if slam_only:
		base_c = Color("c0392b")
	return MaterialLibrary.toon(base_c.lightened(0.25) if on else base_c, 0.8 if on else 0.0)


func _physics_process(_delta: float) -> void:
	if slam_only:
		return
	var w: float = 0.0
	for b: Node3D in _area.get_overlapping_bodies():
		if b is GameCharacter:
			if (b as GameCharacter).is_on_floor() or b.global_position.y < global_position.y + 0.5:
				w += (b as GameCharacter).config.weight
		elif b.get("weight") != null:
			w += float(b.get("weight"))
	_weight = w
	var on: bool = w >= required_weight - 0.01
	if latch and active:
		return
	if on != active:
		set_active(on)
		_top.position.y = 0.0 if on else 0.06
		_top.material_override = _plate_mat(on)
		AudioManager.play_sfx_3d("pressure_plate_down" if on else "pressure_plate_up", global_position, -3.0)


func on_ground_slam(_c: Node, _pos: Vector3) -> void:
	if not slam_only or active:
		return
	set_active(true)
	_top.position.y = 0.0
	_top.material_override = _plate_mat(true)
	AudioManager.play_sfx_3d("button_press", global_position)


func reset_input() -> void:
	super.reset_input()
	_top.position.y = 0.06
	_top.material_override = _plate_mat(false)


func current_weight() -> float:
	return _weight


func assist_position() -> Vector3:
	return global_position


func can_assist(c: GameCharacter) -> bool:
	return not active and not slam_only and c.config.weight >= required_weight - 0.01
