class_name Lever
extends PuzzleInput
## Interactable lever/switch. `complex` levers need Ćaki's mechanism
## expertise. `timed` levers spring back after `duration` (timed switches).
## `pulse` levers fire once each pull (e.g. rotate a platform step).

signal pulled()

@export var complex: bool = false
@export var timed: bool = false
@export var duration: float = 6.0
@export var pulse: bool = false
@export var one_shot: bool = false

var assist_interacts: bool = true
var _handle: Node3D
var _timer: float = 0.0
var _tick: float = 0.0
var _used: bool = false
var _label: Label3D


func _ready() -> void:
	add_to_group(&"interactable")
	add_to_group(&"assist_point")
	var base: Node3D = Props.instance("switch_box" if complex else "lever_base")
	add_child(base)
	_handle = Props.instance("lever_handle")
	_handle.position.y = 0.55
	add_child(_handle)
	_set_handle(false)
	var area := Area3D.new()
	area.collision_layer = GameCharacter.LAYER_TRIGGERS
	area.collision_mask = 0
	var sh := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 2.0, 1.6)
	sh.shape = bs
	sh.position.y = 1.0
	area.add_child(sh)
	add_child(area)
	if complex:
		_label = Label3D.new()
		_label.text = "⚙"
		_label.font_size = 96
		_label.pixel_size = 0.006
		_label.position.y = 2.0
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.modulate = Color("f6c945")
		_label.outline_size = 12
		add_child(_label)


func _set_handle(on: bool) -> void:
	var t: Tween = create_tween()
	t.tween_property(_handle, "rotation_degrees:x", -40.0 if on else 40.0, 0.2).set_trans(Tween.TRANS_BACK)


func can_interact(c: GameCharacter) -> bool:
	if one_shot and _used:
		return false
	if complex and not c.has_ability_node(&"mechanism"):
		return false
	return c.held_object == null


func get_prompt(_c: GameCharacter) -> String:
	return tr("PROMPT_PULL")


func interact(c: GameCharacter) -> void:
	_used = true
	c.anim_event.emit(&"mechanism" if complex else &"interact")
	AudioManager.play_sfx_3d("lever_pull", global_position)
	pulled.emit()
	if pulse:
		_set_handle(true)
		get_tree().create_timer(0.4).timeout.connect(func() -> void: _set_handle(false))
		changed.emit(true)
		return
	if timed:
		set_active(true)
		_timer = duration * SettingsManager.timer_multiplier()
		_set_handle(true)
	else:
		set_active(not active)
		_set_handle(active)


func _process(delta: float) -> void:
	if timed and active:
		_timer -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.5 if _timer > 2.0 else 0.25
			AudioManager.play_sfx_3d("timer_tick", global_position, -6.0)
		if _timer <= 0.0:
			set_active(false)
			_set_handle(false)


func reset_input() -> void:
	super.reset_input()
	_used = false
	_timer = 0.0
	_set_handle(false)


func assist_position() -> Vector3:
	return global_position + global_basis.z * 1.0


func can_assist(c: GameCharacter) -> bool:
	return can_interact(c) and not active
