class_name BouncePad
extends Area3D
## Springy surface (jelly, mushrooms, springs) that launches heroes upward.

@export var bounce_velocity: float = 17.0
@export var radius: float = 1.0
@export var color: Color = Color("ff7fb0")
@export var prop_name: String = "launch_pad"

var _visual: Node3D


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = 0.6
	shape.shape = cyl
	shape.position.y = 0.35
	add_child(shape)
	var body := StaticBody3D.new()
	body.collision_layer = GameCharacter.LAYER_WORLD
	var bshape := CollisionShape3D.new()
	var bcyl := CylinderShape3D.new()
	bcyl.radius = radius
	bcyl.height = 0.25
	bshape.shape = bcyl
	bshape.position.y = 0.125
	body.add_child(bshape)
	add_child(body)
	_visual = MeshInstance3D.new()
	(_visual as MeshInstance3D).mesh = MeshFactory.rounded_cylinder(radius, 0.3, 0.14)
	(_visual as MeshInstance3D).material_override = MaterialLibrary.collectible(color, color.lightened(0.3), 0.5)
	add_child(_visual)
	body_entered.connect(_on_body)


func _on_body(b: Node) -> void:
	var c := b as GameCharacter
	if c == null or c.velocity.y > 2.0:
		return
	c.bounce(bounce_velocity)
	AudioManager.play_sfx_3d("bounce_pad", global_position)
	_visual.scale = Vector3(1.3, 0.4, 1.3)
	create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC)
