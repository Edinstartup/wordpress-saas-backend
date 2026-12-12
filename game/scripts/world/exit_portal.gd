class_name ExitPortal
extends Area3D
## Level goal. Completes the level when the active hero enters.

@export var return_spawn: String = ""
@export var locked: bool = false

var _ring: Node3D
var _swirl: MeshInstance3D


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	add_to_group(&"exits")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 3.0, 1.2)
	shape.shape = box
	shape.position.y = 1.6
	add_child(shape)
	_ring = Props.instance("portal_ring")
	add_child(_ring)
	_swirl = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.25
	disc.bottom_radius = 1.25
	disc.height = 0.05
	disc.radial_segments = 32
	_swirl.mesh = disc
	_swirl.rotation_degrees.x = 90
	_swirl.position.y = 1.55
	_swirl.material_override = MaterialLibrary.energy(Color("ffd35c"), Color("8e6cff"), 0.7, 0.85)
	add_child(_swirl)
	var light := OmniLight3D.new()
	light.position.y = 1.6
	light.light_color = Color("ffe08a")
	light.light_energy = 2.0
	light.omni_range = 7.0
	add_child(light)
	body_entered.connect(_on_body)
	set_locked(locked)


func set_locked(v: bool) -> void:
	locked = v
	_swirl.visible = not v


func set_powered(on: bool) -> void:
	set_locked(not on)


func _process(delta: float) -> void:
	_swirl.rotate_object_local(Vector3.UP, delta * 1.5)


func _on_body(b: Node) -> void:
	if locked or not (b is GameCharacter) or not (b as GameCharacter).is_player_controlled:
		return
	var lvl: Node = get_tree().get_first_node_in_group(&"level")
	if lvl != null:
		AudioManager.play_sfx("portal_enter")
		lvl.call("complete_level", return_spawn)
