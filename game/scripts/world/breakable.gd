class_name Breakable
extends StaticBody3D
## Destructible environment piece. mode "slam": floors broken by Defko's
## ground slam. "charge": barriers broken by his charge. "attack": anything
## that hits it. Optionally persistent so it stays broken.

signal broken()

@export var size: Vector3 = Vector3(2, 0.4, 2)
@export var mode: StringName = &"slam"
@export var persist_id: String = ""
@export var color: Color = Color("b7793f")
@export var prop_name: String = ""

var _visual: Node3D
var is_broken: bool = false


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_WORLD
	add_to_group(&"breakables")
	add_to_group(&"unsafe")
	if mode == &"attack":
		add_to_group(&"attack_receiver")
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	shape.shape = bs
	add_child(shape)
	if prop_name != "" and Props.exists(prop_name):
		_visual = Props.instance(prop_name)
		var aabb_scale: Vector3 = size / Vector3(2.0, 0.4 if mode == &"slam" else 2.5, 2.0)
		_visual.scale = aabb_scale if mode == &"slam" else Vector3(size.x / 2.5, size.y / 2.5, size.z / 0.8)
		_visual.position.y = -size.y * 0.5
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = MeshFactory.rounded_box(size, 0.1)
		mi.material_override = MaterialLibrary.world(color.lightened(0.1), color.darkened(0.25), color, 0.8)
		_visual = mi
	add_child(_visual)
	# Cracks hint: a darker emissive-free stripe pattern via accent; plus label colour cue.
	if persist_id != "" and ProgressionManager.is_puzzle_solved(persist_id):
		queue_free()


func on_ground_slam(_c: Node, _pos: Vector3) -> void:
	if mode == &"slam":
		smash()


func on_charge_hit(_c: Node) -> void:
	if mode == &"charge":
		smash()


func on_attacked(_c: Node, power: int, _dir: Vector3) -> void:
	if mode == &"attack" or (mode == &"charge" and power >= 3):
		smash()


func smash() -> void:
	if is_broken:
		return
	is_broken = true
	if persist_id != "":
		ProgressionManager.mark_puzzle_solved(persist_id)
	AudioManager.play_sfx_3d("break_wood" if color.r > color.b else "break_stone", global_position, 2.0)
	EventBus.camera_shake.emit(0.4, 0.25)
	Effects.burst(global_position, color, 26, 7.0, 0.35, 0.9, -14.0, false, 70.0)
	Effects.dust(global_position, 16)
	broken.emit()
	queue_free()
