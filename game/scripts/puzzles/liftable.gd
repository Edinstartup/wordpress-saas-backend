class_name Liftable
extends RigidBody3D
## Carryable / throwable object. weight_class 0 (light: anyone) or 1 (heavy:
## Defko only). Contributes `weight` to pressure plates. Returns to its home
## position if lost (fell out of the level), so puzzles can't softlock.

@export var weight_class: int = 1
@export var weight: float = 2.0
@export var color: Color = Color(0, 0, 0, 0)
@export var tag: StringName = &""
@export var prop_name: String = "liftable_crate"
@export var box_size: Vector3 = Vector3(0.8, 0.8, 0.8)
@export var explosive: bool = false  ## boss ammo: breaks on impact

var is_held: bool = false
var holder: GameCharacter = null
var home: Transform3D
var _socket: Node = null
var _visual: Node3D
var _thrown_t: float = 0.0
var _respawn_y: float = -40.0


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_MOVABLES
	collision_mask = GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES
	mass = 4.0 if weight_class > 0 else 1.0
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	add_to_group(&"liftables")
	add_to_group(&"interactable")
	add_to_group(&"resettable")
	home = global_transform
	var lvl: Node = get_tree().get_first_node_in_group(&"level")
	if lvl != null:
		_respawn_y = float(lvl.get("kill_y")) + 2.0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box_size
	shape.shape = bs
	add_child(shape)
	if prop_name == "@top_hat":
		_visual = _top_hat()
	else:
		_visual = Props.instance(prop_name)
	_visual.position.y = -box_size.y * 0.5
	add_child(_visual)
	if color.a > 0.0:
		for mi: Node in _visual.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = MaterialLibrary.toon(color, 0.25)
	body_entered.connect(_on_hit)


func _top_hat() -> Node3D:
	var n := Node3D.new()
	var brim := MeshInstance3D.new()
	brim.mesh = MeshFactory.rounded_cylinder(0.42, 0.06, 0.03, 24)
	brim.material_override = MaterialLibrary.toon(Color("3a2a52"))
	n.add_child(brim)
	var crown := MeshInstance3D.new()
	crown.mesh = MeshFactory.rounded_cylinder(0.26, 0.45, 0.06, 24)
	crown.position.y = 0.05
	crown.material_override = MaterialLibrary.toon(Color("3a2a52"))
	n.add_child(crown)
	var band := MeshInstance3D.new()
	band.mesh = MeshFactory.rounded_cylinder(0.27, 0.08, 0.02, 24)
	band.position.y = 0.1
	band.material_override = MaterialLibrary.toon(Color("e2725b"))
	n.add_child(band)
	return n


func can_interact(c: GameCharacter) -> bool:
	if is_held or c.held_object != null:
		return false
	for a: Ability in c.abilities.values():
		if a is LiftThrowAbility and (a as LiftThrowAbility).can_lift(self):
			return true
	return false


func get_prompt(_c: GameCharacter) -> String:
	return tr("PROMPT_LIFT")


func interact(c: GameCharacter) -> void:
	for a: Ability in c.abilities.values():
		if a is LiftThrowAbility and (a as LiftThrowAbility).can_lift(self):
			_detach_socket()
			is_held = true
			holder = c
			freeze = true
			collision_layer = 0
			collision_mask = 0
			(a as LiftThrowAbility).lift(self)
			return


func _detach_socket() -> void:
	if _socket != null and is_instance_valid(_socket):
		_socket.call("release_object")
	_socket = null


func _physics_process(delta: float) -> void:
	if is_held and holder != null:
		global_position = global_position.lerp(holder.hold_socket.global_position, 1.0 - exp(-25.0 * delta))
		global_rotation = Vector3(0, holder.visual.get_node("Pivot").rotation.y if holder.visual != null else 0.0, 0)
		if holder.held_object != self:
			# Holder dropped us without calling released (e.g. got hit).
			released(holder, false)
		return
	_thrown_t = maxf(_thrown_t - delta, 0.0)
	if global_position.y < _respawn_y:
		return_home()


func released(by: GameCharacter, gentle: bool) -> void:
	is_held = false
	holder = null
	collision_layer = GameCharacter.LAYER_MOVABLES
	collision_mask = GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES
	freeze = false
	if gentle and by != null:
		global_position = by.global_position + by.facing * (by.config.radius + box_size.z * 0.5 + 0.25) + Vector3.UP * (box_size.y * 0.5 + 0.1)
		linear_velocity = Vector3.ZERO
		by.anim_event.emit(&"pick_up")
	else:
		linear_velocity = Vector3(randf_range(-1, 1), 3.0, randf_range(-1, 1))


func thrown(by: GameCharacter, v: Vector3) -> void:
	is_held = false
	holder = null
	global_position = by.hold_socket.global_position + by.facing * 0.3
	collision_layer = GameCharacter.LAYER_MOVABLES
	collision_mask = GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES
	freeze = false
	linear_velocity = v
	angular_velocity = Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-3, 3))
	_thrown_t = 2.0


func _on_hit(body: Node) -> void:
	if _thrown_t <= 0.0:
		return
	if body.has_method("on_projectile_hit"):
		body.call("on_projectile_hit", self)
	var n: Node = body
	while n != null and not (n is Window):
		if n.is_in_group(&"enemies") and n.has_method("on_attacked"):
			n.call("on_attacked", null, 2, linear_velocity.normalized())
			break
		n = n.get_parent()
	if explosive:
		Effects.burst(global_position, Color("ffd35c"), 20, 6.0, 0.3, 0.6, -8.0, true)
		AudioManager.play_sfx_3d("break_wood", global_position)
		return_home()


func snap_to_socket(socket: Node, pos: Vector3) -> void:
	_socket = socket
	freeze = true
	_thrown_t = 0.0
	var t: Tween = create_tween()
	t.tween_property(self, "global_position", pos, 0.2).set_trans(Tween.TRANS_BACK)


func return_home() -> void:
	_detach_socket()
	if holder != null:
		holder.held_object = null
	is_held = false
	holder = null
	freeze = false
	collision_layer = GameCharacter.LAYER_MOVABLES
	collision_mask = GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = home
	Effects.sparkle(global_position, Color(0.8, 0.9, 1.0), 10)


func reset_encounter() -> void:
	if not is_held:
		return_home()
