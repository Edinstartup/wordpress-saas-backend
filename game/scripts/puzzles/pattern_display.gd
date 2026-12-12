class_name PatternDisplay
extends Node3D
## Pattern-memory puzzle: an interactable bell shows the order (flashing the
## plates one by one); the player must then step on them in that order
## (the PuzzleController runs in "sequence" mode).

var plates: Array = []
var controller: PuzzleController
var _playing: bool = false
var _lamps: Array[MeshInstance3D] = []


func setup(p: Array, c: PuzzleController) -> void:
	plates = p
	controller = c
	add_to_group(&"interactable")
	var model: Node3D = Props.instance("switch_box")
	add_child(model)
	var area := Area3D.new()
	area.collision_layer = GameCharacter.LAYER_TRIGGERS
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2, 2, 2)
	cs.shape = bs
	cs.position.y = 1
	area.add_child(cs)
	add_child(area)
	for pl: Node in plates:
		var lamp := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.35
		s.height = 0.7
		lamp.mesh = s
		lamp.material_override = MaterialLibrary.toon(Color("4a4458"))
		(pl as Node3D).add_child(lamp)
		lamp.position = Vector3(0, 2.2, 0)
		_lamps.append(lamp)


func can_interact(_c: GameCharacter) -> bool:
	return not _playing and not controller.is_solved()


func get_prompt(_c: GameCharacter) -> String:
	return tr("PROMPT_READ")


func interact(_c: GameCharacter) -> void:
	_playing = true
	EventBus.tutorial_hint.emit(tr("HINT_SEQUENCE"), 4.0)
	controller.reset()
	for i: int in _lamps.size():
		await get_tree().create_timer(0.7).timeout
		_lamps[i].material_override = MaterialLibrary.toon(Color("ffd35c"), 2.0)
		AudioManager.play_sfx_3d("button_press", (plates[i] as Node3D).global_position, 0.0, 0.0, 1.0 + i * 0.12)
		await get_tree().create_timer(0.5).timeout
		_lamps[i].material_override = MaterialLibrary.toon(Color("4a4458"))
	_playing = false


func _process(_delta: float) -> void:
	if controller == null:
		return
	for i: int in _lamps.size():
		if controller.is_solved():
			_lamps[i].material_override = MaterialLibrary.toon(Color("4be08a"), 1.5)
