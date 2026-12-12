class_name AirPocket
extends Area3D
## Underwater bubble column that refills a hero's breath.

@export var radius: float = 1.4


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = radius
	shape.shape = s
	add_child(shape)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	mi.mesh = sm
	mi.material_override = MaterialLibrary.toon(Color(0.8, 0.95, 1.0, 0.35), 0.3)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _physics_process(_delta: float) -> void:
	for b: Node3D in get_overlapping_bodies():
		if b is GameCharacter:
			(b as GameCharacter).refill_breath()
