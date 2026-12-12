extends Node
## Plays localized conversations (blocking) and barks (non-blocking subtitles).
## Conversation content lives in DialogueDB; all text is translation keys.

signal line_shown(speaker: StringName, key: String)
signal finished(conversation_id: StringName)

const BOX_SCENE: String = "res://scenes/ui/dialogue_box.tscn"

var _box: Node = null
var _active: bool = false
var _skip_requested: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_active() -> bool:
	return _active


func _ensure_box() -> Node:
	if _box == null or not is_instance_valid(_box):
		_box = (load(BOX_SCENE) as PackedScene).instantiate()
		get_tree().root.add_child(_box)
	return _box


## Plays a conversation by id. Await this to wait for completion.
## When `once` is true and it has been seen in this save, it is skipped.
func play(conversation_id: StringName, once: bool = false) -> void:
	if once and ProgressionManager.dialogue_seen(conversation_id):
		return
	var lines: Array = DialogueDB.get_lines(conversation_id)
	if lines.is_empty():
		push_warning("Dialogue: unknown conversation %s" % conversation_id)
		return
	await play_lines(lines)
	ProgressionManager.set_dialogue_seen(conversation_id)
	finished.emit(conversation_id)


func play_lines(lines: Array) -> void:
	while _active:
		await get_tree().process_frame
	_active = true
	_skip_requested = false
	EventBus.dialogue_started.emit()
	var box: Node = _ensure_box()
	box.call("open")
	for line: Dictionary in lines:
		if _skip_requested:
			break
		var speaker: StringName = StringName(line.get("speaker", "narrator"))
		var key: String = str(line.get("key", ""))
		line_shown.emit(speaker, key)
		box.call("show_line", speaker, key, str(line.get("emotion", "")))
		await box.line_done
		if bool(box.get("skip_all")):
			_skip_requested = true
	box.call("close")
	_active = false
	EventBus.dialogue_finished.emit()


func request_skip() -> void:
	_skip_requested = true


## Non-blocking subtitle bark (character reactions during gameplay).
func bark(speaker: StringName, key: String, duration: float = 2.4) -> void:
	if _active:
		return
	var box: Node = _ensure_box()
	box.call("show_bark", speaker, key, duration)
