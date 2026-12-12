class_name HazardZone
extends Area3D
## Hazards: bottomless pits/goo (return to last safe ground with a penalty)
## or damaging surfaces (spikes, thorns) that hurt and bounce heroes away.

@export var size: Vector3 = Vector3(4, 1, 4)
@export var mode: StringName = &"respawn"  # respawn | damage
@export var visual_color: Color = Color(0, 0, 0, 0)
@export var powered: bool = true


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_HAZARDS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	monitorable = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	add_child(shape)
	if visual_color.a > 0.0:
		var mi := MeshInstance3D.new()
		mi.mesh = MeshFactory.rounded_box(Vector3(size.x, 0.2, size.z), 0.08)
		mi.position.y = size.y - 0.1
		mi.material_override = MaterialLibrary.energy(visual_color, visual_color.lightened(0.4), 0.4, 0.9)
		add_child(mi)
	body_entered.connect(_on_body)


func set_powered(on: bool) -> void:
	powered = on
	visible = on
	set_deferred("monitoring", on)


func _on_body(b: Node) -> void:
	var c := b as GameCharacter
	if c == null or not powered:
		return
	if mode == &"damage":
		c.take_hit(global_position + Vector3.DOWN * 2.0, 1, 4.0)
		c.velocity.y = 9.0
	else:
		var lvl: Node = get_tree().get_first_node_in_group(&"level")
		if lvl != null:
			lvl.call_deferred("hazard_respawn", c, false)
