class_name ActivationPoint
extends PuzzleInput
## Finale "imagination point": a pylon the heroes activate by touching it
## (or interacting). Once lit it stays lit (latch) and feeds a puzzle.

@export var color: Color = Color("3ef2ff")
var _crystal: Node3D
var _beam: MeshInstance3D


func _ready() -> void:
	add_to_group(&"activation_points")
	var base := MeshInstance3D.new()
	base.mesh = MeshFactory.rounded_cylinder(1.0, 0.8, 0.2)
	base.material_override = MaterialLibrary.toon(Color("5a3a9a"))
	add_child(base)
	_crystal = Props.instance("gravity_crystal")
	_crystal.position.y = 0.8
	add_child(_crystal)
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.2
	cyl.bottom_radius = 0.5
	cyl.height = 30.0
	_beam.mesh = cyl
	_beam.position.y = 15.8
	_beam.material_override = MaterialLibrary.energy(color, Color.WHITE, 2.0, 0.7)
	_beam.visible = false
	add_child(_beam)
	var area := Area3D.new()
	area.collision_layer = GameCharacter.LAYER_TRIGGERS
	area.collision_mask = GameCharacter.LAYER_CHARACTERS
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.6
	cs.shape = sph
	cs.position.y = 1.2
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(b: Node) -> void:
		if b is GameCharacter and not active:
			activate())


func activate() -> void:
	set_active(true)
	_beam.visible = true
	AudioManager.play_sfx_3d("puzzle_solved", global_position, 2.0)
	Effects.shockwave(global_position, 4.0, Color(color, 0.8))
	Effects.sparkle(global_position + Vector3.UP * 2.0, color, 30)
	for mi: Node in _crystal.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = MaterialLibrary.toon(color, 2.0)


func reset_input() -> void:
	pass  # activation points latch for the whole encounter


func _process(delta: float) -> void:
	_crystal.rotation.y += delta * (3.0 if active else 0.6)
