class_name TriggerZone
extends Area3D
## One-shot (or repeating) trigger for tutorials, dialogue, barks and
## scripted callbacks when the active hero enters.

signal triggered(character: GameCharacter)

@export var size: Vector3 = Vector3(4, 3, 4)
@export var hint_key: String = ""
@export var hint_duration: float = 5.0
@export var conversation: StringName = &""
@export var bark_key: String = ""
@export var bark_speaker: StringName = &""
@export var once: bool = true
@export var require_character: StringName = &""

var _done: bool = false


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	add_child(shape)
	body_entered.connect(_on_body)


func _on_body(b: Node) -> void:
	var c := b as GameCharacter
	if c == null or not c.is_player_controlled or (_done and once):
		return
	if require_character != &"" and c.character_id != require_character:
		return
	_done = true
	if hint_key != "" and SettingsManager.get_bool("gameplay", "tutorial_hints"):
		EventBus.tutorial_hint.emit(_format_hint(tr(hint_key)), hint_duration)
	if bark_key != "":
		DialogueManager.bark(bark_speaker if bark_speaker != &"" else c.character_id, bark_key, 2.6)
	if conversation != &"" and not GameManager.test_mode:
		DialogueManager.play(conversation, true)
	triggered.emit(c)


## Replaces {action} tokens with the current device's button labels.
static func _format_hint(text: String) -> String:
	var out: String = text
	for a: StringName in InputManager.REBINDABLE_ACTIONS:
		out = out.replace("{%s}" % a, "[%s]" % InputManager.prompt(a))
	return out
