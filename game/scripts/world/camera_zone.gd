class_name CameraZone
extends Area3D
## Region that adjusts camera framing (distance/pitch/yaw) or keeps a target
## (boss, puzzle overview) in frame while the active hero is inside.

@export var size: Vector3 = Vector3(10, 6, 10)
@export var distance: float = 7.0
@export var pitch_deg: float = NAN
@export var yaw_deg: float = NAN
var frame_node: Node3D = null


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	add_child(shape)
	body_entered.connect(func(b: Node) -> void:
		if b is GameCharacter and (b as GameCharacter).is_player_controlled:
			EventBus.camera_zone_entered.emit(self))
	body_exited.connect(func(b: Node) -> void:
		if b is GameCharacter and (b as GameCharacter).is_player_controlled:
			EventBus.camera_zone_exited.emit(self))
	EventBus.active_character_changed.connect(func(c: Node) -> void:
		if overlaps_body(c):
			EventBus.camera_zone_entered.emit(self)
		else:
			EventBus.camera_zone_exited.emit(self))
