class_name Checkpoint
extends Area3D
## Activates when a hero touches it: saves progress and becomes the respawn point.

@export var checkpoint_id: String = ""
var active: bool = false
var _model: Node3D
var _flag: Node3D
var _light: OmniLight3D


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	add_to_group(&"checkpoints")
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.6
	cyl.height = 3.0
	shape.shape = cyl
	shape.position.y = 1.5
	add_child(shape)
	_model = Props.instance("checkpoint_totem")
	add_child(_model)
	_flag = Props.part(_model, "Flag")
	if _flag == null:
		_flag = Props.part(_model, "Gem")
	_light = OmniLight3D.new()
	_light.position.y = 2.0
	_light.omni_range = 5.0
	_light.light_energy = 0.0
	_light.light_color = Color("7dffb0")
	add_child(_light)
	_tint(Color("9aa0b0"))
	var lvl: Node = get_tree().get_first_node_in_group(&"level")
	if lvl != null:
		lvl.call("register_checkpoint", checkpoint_id, self)
	if str(ProgressionManager.state.get("current_checkpoint", "")) == checkpoint_id:
		_set_active(false)
	body_entered.connect(_on_body)


func _tint(c: Color) -> void:
	if _flag == null:
		return
	for mi: Node in _flag.find_children("*", "MeshInstance3D", true, false) + ([_flag] if _flag is MeshInstance3D else []):
		(mi as MeshInstance3D).material_override = MaterialLibrary.toon(c, 0.6 if active else 0.0)


func _on_body(b: Node) -> void:
	if active or not (b is GameCharacter) or not (b as GameCharacter).is_player_controlled:
		return
	_set_active(true)


func _set_active(announce: bool) -> void:
	for cp: Node in get_tree().get_nodes_in_group(&"checkpoints"):
		if cp != self and cp is Checkpoint:
			(cp as Checkpoint).deactivate()
	active = true
	_tint(Color("4be08a"))
	_light.light_energy = 1.5
	if announce:
		EventBus.checkpoint_activated.emit(checkpoint_id)
		AudioManager.play_sfx_3d("checkpoint", global_position)
		Effects.sparkle(global_position + Vector3.UP * 2.0, Color("7dffb0"), 24)
		EventBus.tutorial_hint.emit(tr("HINT_CHECKPOINT"), 2.0)
		if _flag != null:
			_flag.scale = Vector3(0.4, 0.4, 0.4)
			create_tween().tween_property(_flag, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC)


func deactivate() -> void:
	if not active:
		return
	active = false
	_tint(Color("9aa0b0"))
	_light.light_energy = 0.0
