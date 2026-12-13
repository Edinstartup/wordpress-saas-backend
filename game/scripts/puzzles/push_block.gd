class_name PushBlock
extends CharacterBody3D
## Heavy block that only Defko can push. Weighs 3 for pressure plates.
## Falls with gravity, and returns home if it leaves the level.

@export var block_size: float = 1.5
@export var weight: float = 3.0
@export var axis_lock: Vector3 = Vector3.ONE  ## zero an axis to forbid pushing along it

var home: Vector3
var _push_v: Vector3 = Vector3.ZERO
var _respawn_y: float = -40.0
var _sound_t: float = 0.0


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_MOVABLES | GameCharacter.LAYER_WORLD
	collision_mask = GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES
	add_to_group(&"push_block")
	add_to_group(&"resettable")
	home = global_position
	var lvl: Node = get_tree().get_first_node_in_group(&"level")
	if lvl != null:
		_respawn_y = float(lvl.get("kill_y")) + 2.0
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3.ONE * (block_size - 0.04)
	shape.shape = bs
	shape.position.y = block_size * 0.5
	add_child(shape)
	var v: Node3D = Props.instance("push_block")
	v.scale = Vector3.ONE * (block_size / 1.5)
	add_child(v)


## Called by Defko's HeavyPushAbility. Returns true if the block can move.
func push(axis: Vector3, speed: float, delta: float) -> bool:
	var a: Vector3 = axis * axis_lock
	if a.length() < 0.5:
		return false
	var motion: Vector3 = a.normalized() * speed * delta
	# Test slightly raised so resting floor contact doesn't count as an obstacle.
	if test_move(global_transform.translated(Vector3.UP * 0.12), motion * 3.0):
		return false
	_push_v = a.normalized() * speed
	_sound_t -= delta
	if _sound_t <= 0.0:
		_sound_t = 0.45
		AudioManager.play_sfx_3d("push_loop", global_position, -6.0)
	return true


func conveyor_push(v: Vector3, _delta: float) -> void:
	_push_v = v


func _physics_process(delta: float) -> void:
	velocity.x = _push_v.x
	velocity.z = _push_v.z
	if not is_on_floor():
		velocity.y -= 28.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	_push_v = Vector3.ZERO
	if global_position.y < _respawn_y:
		return_home()


func return_home() -> void:
	global_position = home
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	Effects.sparkle(global_position + Vector3.UP, Color(0.8, 0.9, 1.0), 12)


func reset_encounter() -> void:
	pass
