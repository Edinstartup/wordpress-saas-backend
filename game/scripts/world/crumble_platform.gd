class_name CrumblePlatform
extends StaticBody3D
## Shakes after being stood on, falls away, then reforms.

@export var size: Vector3 = Vector3(2.5, 0.5, 2.5)
@export var delay: float = 0.7
@export var respawn_time: float = 3.5
@export var top_color: Color = Color("e8b96a")
@export var side_color: Color = Color("b07a3a")

var _mi: MeshInstance3D
var _shape: CollisionShape3D
var _timer: float = -1.0
var _down: float = 0.0
var _area: Area3D


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_WORLD
	add_to_group(&"unsafe")
	_mi = MeshInstance3D.new()
	_mi.mesh = MeshFactory.rounded_box(size, 0.2)
	_mi.material_override = MaterialLibrary.world(top_color, side_color, top_color.darkened(0.2), 0.0)
	add_child(_mi)
	_shape = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	_shape.shape = bs
	add_child(_shape)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = GameCharacter.LAYER_CHARACTERS
	var ash := CollisionShape3D.new()
	var abs := BoxShape3D.new()
	abs.size = Vector3(size.x, 0.4, size.z)
	ash.shape = abs
	ash.position.y = size.y * 0.5 + 0.2
	_area.add_child(ash)
	add_child(_area)
	_area.body_entered.connect(func(_b: Node) -> void:
		if _timer < 0.0 and _down <= 0.0:
			_timer = delay)
	add_to_group(&"resettable")


func reset_encounter() -> void:
	_timer = -1.0
	_down = 0.0
	_restore()


func _restore() -> void:
	_mi.visible = true
	_mi.position = Vector3.ZERO
	_mi.scale = Vector3.ONE
	_shape.set_deferred("disabled", false)


func _physics_process(delta: float) -> void:
	if _timer >= 0.0:
		_timer -= delta
		_mi.position = Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05))
		if _timer < 0.0:
			_shape.set_deferred("disabled", true)
			_down = respawn_time
			AudioManager.play_sfx_3d("crumble", global_position)
			Effects.dust(global_position, 14)
			var t: Tween = create_tween()
			t.tween_property(_mi, "position:y", -6.0, 0.8).set_ease(Tween.EASE_IN)
			t.tween_callback(func() -> void: _mi.visible = false)
	elif _down > 0.0:
		_down -= delta
		if _down <= 0.0:
			_restore()
			_mi.scale = Vector3(0.1, 0.1, 0.1)
			create_tween().tween_property(_mi, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK)
