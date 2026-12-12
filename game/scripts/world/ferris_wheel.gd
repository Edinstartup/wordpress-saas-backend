class_name FerrisWheel
extends Node3D
## Giant rotating wheel whose cabins stay upright (rideable platforms).
## Rotation can be powered/stopped by puzzles (water pumps, weight).

@export var radius: float = 9.0
@export var cabin_count: int = 8
@export var degrees_per_second: float = 12.0
@export var powered: bool = true

var _angle: float = 0.0
var _cabins: Array[AnimatableBody3D] = []
var _rim: Node3D


func _ready() -> void:
	add_to_group(&"resettable")
	_rim = Node3D.new()
	add_child(_rim)
	var hub := MeshInstance3D.new()
	hub.mesh = MeshFactory.rounded_cylinder(1.2, 1.0, 0.2, 24)
	hub.rotation_degrees.x = 90
	hub.position.z = -0.5
	hub.material_override = MaterialLibrary.toon(Color("e63946"))
	_rim.add_child(hub)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = radius - 0.25
	tor.outer_radius = radius + 0.25
	tor.rings = 64
	ring.mesh = tor
	ring.rotation_degrees.x = 90
	ring.material_override = MaterialLibrary.toon(Color("ffe066"), 0.3)
	_rim.add_child(ring)
	for i: int in cabin_count:
		var spoke := MeshInstance3D.new()
		spoke.mesh = MeshFactory.rounded_box(Vector3(0.25, radius, 0.25), 0.05)
		spoke.position = Vector3(0, radius * 0.5, 0).rotated(Vector3.FORWARD, TAU * i / cabin_count)
		spoke.rotation.z = -TAU * i / cabin_count
		spoke.material_override = MaterialLibrary.toon(Color("f2f2f2"))
		_rim.add_child(spoke)
		var cab := AnimatableBody3D.new()
		cab.sync_to_physics = true
		cab.collision_layer = GameCharacter.LAYER_WORLD
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.6, 0.4, 2.2)
		cs.shape = bs
		cab.add_child(cs)
		var model: Node3D = Props.instance("ferris_cabin")
		model.position.y = -0.2
		cab.add_child(model)
		var floor_mi := MeshInstance3D.new()
		floor_mi.mesh = MeshFactory.rounded_box(Vector3(2.6, 0.4, 2.2), 0.1)
		floor_mi.material_override = MaterialLibrary.world(Color("ffffff"), Color("e63946"), Color("ffe066"), 0.8)
		cab.add_child(floor_mi)
		add_child(cab)
		_cabins.append(cab)
	_place()


func set_powered(on: bool) -> void:
	powered = on


func _place() -> void:
	_rim.rotation.z = _angle
	for i: int in _cabins.size():
		var a: float = _angle + TAU * i / _cabins.size()
		_cabins[i].position = Vector3(-sin(a) * radius, cos(a) * radius - 1.2, 0.6)


func _physics_process(delta: float) -> void:
	if powered:
		_angle += deg_to_rad(degrees_per_second) * delta
	_place()


func reset_encounter() -> void:
	pass
