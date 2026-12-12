class_name ObjectSocket
extends PuzzleInput
## Receives a Liftable (thrown or placed). With `accept_color` set, only an
## object of that colour activates it (colour matching / gear sockets).

@export var accept_color: Color = Color(0, 0, 0, 0)
@export var accept_tag: StringName = &""
var held: Node3D = null
var _area: Area3D
var _cup: Node3D


func _ready() -> void:
	add_to_group(&"throw_target")
	add_to_group(&"sockets")
	_cup = Props.instance("color_socket")
	add_child(_cup)
	if accept_color.a > 0.0:
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.55
		t.outer_radius = 0.72
		ring.mesh = t
		ring.position.y = 1.15
		ring.material_override = MaterialLibrary.toon(accept_color, 1.2)
		add_child(ring)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = GameCharacter.LAYER_MOVABLES
	var sh := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.1
	sh.shape = s
	sh.position.y = 1.4
	_area.add_child(sh)
	add_child(_area)
	_area.body_entered.connect(_on_body)


func throw_aim_point() -> Vector3:
	return global_position + Vector3.UP * 1.5


func accepts_throw(obj: Node) -> bool:
	return held == null and _matches(obj)


func _matches(obj: Node) -> bool:
	if obj == null or obj.get("weight_class") == null:
		return false
	if accept_tag != &"" and StringName(str(obj.get("tag"))) != accept_tag:
		return false
	if accept_color.a > 0.0:
		var c: Color = obj.get("color")
		return c.is_equal_approx(accept_color)
	return true


func _on_body(b: Node3D) -> void:
	if held != null or not _matches(b) or bool(b.get("is_held")):
		return
	held = b
	b.call("snap_to_socket", self, global_position + Vector3.UP * 1.45)
	AudioManager.play_sfx_3d("puzzle_solved", global_position, -6.0, 0.0, 1.4)
	Effects.sparkle(global_position + Vector3.UP * 1.4, accept_color if accept_color.a > 0 else Color(1, 0.9, 0.5), 16)
	set_active(true)


func release_object() -> void:
	held = null
	set_active(false)


func reset_input() -> void:
	if held != null and is_instance_valid(held):
		held.call("return_home")
	held = null
	super.reset_input()
