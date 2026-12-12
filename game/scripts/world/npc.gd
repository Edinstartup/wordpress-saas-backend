class_name NPC
extends Node3D
## Town citizen / character: idle bobbing, optional walking route, faces
## the hero when nearby, talks (conversation) or barks progress-aware lines.

@export var model_name: String = "npc_citizen_a"
@export var speaker: StringName = &"mayor"
@export var conversation: StringName = &""
@export var route_offsets: PackedVector3Array = PackedVector3Array()
@export var bark_keys: PackedStringArray = PackedStringArray()

var model: Node3D
var _parts: Dictionary = {}
var _home: Vector3
var _idx: int = 0
var _t: float = 0.0
var _talking: bool = false
var _wait: float = 0.0


func _ready() -> void:
	add_to_group(&"interactable")
	add_to_group(&"npcs")
	_home = global_position
	model = Props.instance(model_name, 0.01)
	add_child(model)
	for p: String in ["Body", "Head", "ArmL", "ArmR", "LegL", "LegR", "Hair", "Balloon"]:
		var n: Node3D = Props.part(model, p)
		if n != null:
			_parts[p] = n
	var area := Area3D.new()
	area.collision_layer = GameCharacter.LAYER_TRIGGERS
	area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.2
	cyl.height = 2.0
	cs.shape = cyl
	cs.position.y = 1.0
	area.add_child(cs)
	add_child(area)
	var body := StaticBody3D.new()
	body.collision_layer = GameCharacter.LAYER_WORLD
	var bcs := CollisionShape3D.new()
	var bcap := CapsuleShape3D.new()
	bcap.radius = 0.35
	bcap.height = 1.6
	bcs.shape = bcap
	bcs.position.y = 0.8
	body.add_child(bcs)
	add_child(body)
	_t = randf() * 10.0


func can_interact(_c: GameCharacter) -> bool:
	return not _talking and (conversation != &"" or not bark_keys.is_empty())


func get_prompt(_c: GameCharacter) -> String:
	return tr("PROMPT_TALK")


func interact(c: GameCharacter) -> void:
	_face(c.global_position)
	if conversation != &"" and not ProgressionManager.dialogue_seen(conversation):
		_talking = true
		await DialogueManager.play(conversation)
		_talking = false
	elif not bark_keys.is_empty():
		DialogueManager.bark(speaker, bark_keys[randi() % bark_keys.size()], 3.0)
	elif conversation != &"":
		_talking = true
		await DialogueManager.play(conversation)
		_talking = false


func _face(p: Vector3) -> void:
	var to: Vector3 = p - global_position
	model.rotation.y = atan2(to.x, to.z) - rotation.y


func _process(delta: float) -> void:
	_t += delta
	var moving: bool = false
	if not route_offsets.is_empty() and not _talking:
		if _wait > 0.0:
			_wait -= delta
		else:
			var wp: Vector3 = _home + route_offsets[_idx]
			var to: Vector3 = wp - global_position
			to.y = 0.0
			if to.length() < 0.2:
				_idx = (_idx + 1) % route_offsets.size()
				_wait = randf_range(1.0, 3.0)
			else:
				global_position += to.normalized() * minf(1.2 * delta, to.length())
				model.rotation.y = lerp_angle(model.rotation.y, atan2(to.x, to.z) - rotation.y, 1.0 - exp(-6.0 * delta))
				moving = true
	var s: float = sin(_t * (7.0 if moving else 2.0))
	if _parts.has("Body"):
		(_parts["Body"] as Node3D).position.y = absf(s) * (0.06 if moving else 0.02)
	if _parts.has("Head"):
		(_parts["Head"] as Node3D).rotation.z = sin(_t * 1.3) * 0.08
	for p: Array in [["LegL", 1.0], ["LegR", -1.0], ["ArmL", -1.0], ["ArmR", 1.0]]:
		if _parts.has(p[0]):
			(_parts[p[0]] as Node3D).rotation.x = s * float(p[1]) * (0.5 if moving else 0.05)
	if _talking and _parts.has("ArmR"):
		(_parts["ArmR"] as Node3D).rotation.x = -1.2 + sin(_t * 8.0) * 0.3
	if _parts.has("Balloon"):
		(_parts["Balloon"] as Node3D).rotation.z = sin(_t * 1.7) * 0.15
