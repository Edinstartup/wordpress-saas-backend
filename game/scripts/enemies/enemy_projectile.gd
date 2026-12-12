class_name EnemyProjectile
extends Area3D
## Slow, readable seed/bolt projectile. Damages heroes, pops on world contact.

var velocity: Vector3 = Vector3.ZERO
var grav: float = 14.0
var life: float = 4.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = GameCharacter.LAYER_CHARACTERS | GameCharacter.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.25
	cs.shape = s
	add_child(cs)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	mi.mesh = sm
	mi.material_override = MaterialLibrary.toon(Color("9b5de5"), 1.0)
	add_child(mi)
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	velocity.y -= grav * delta
	global_position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body(b: Node) -> void:
	if b is GameCharacter:
		(b as GameCharacter).take_hit(global_position, 1, 5.0)
	Effects.burst(global_position, Color("9b5de5"), 8, 3.0, 0.15, 0.3)
	queue_free()
