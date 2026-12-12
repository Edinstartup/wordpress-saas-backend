extends Node
## Scene transitions with fades and background (threaded) loading.

signal scene_changed(path: String)

const FADE_TIME: float = 0.35

var _layer: CanvasLayer
var _fade: ColorRect
var _loading_label: Label
var _busy: bool = false
var current_path: String = ""
var last_load_ms: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.105, 0.078, 0.18, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	_layer.add_child(_fade)
	_loading_label = Label.new()
	_loading_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_loading_label.position = Vector2(-360, -110)
	_loading_label.size = Vector2(320, 60)
	_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_loading_label.add_theme_font_size_override("font_size", 34)
	_loading_label.modulate.a = 0.0
	_fade.add_child(_loading_label)


func is_busy() -> bool:
	return _busy


func fade_out(time: float = FADE_TIME) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t: Tween = create_tween()
	t.tween_property(_fade, "modulate:a", 1.0, time)
	await t.finished


func fade_in(time: float = FADE_TIME) -> void:
	var t: Tween = create_tween()
	t.tween_property(_fade, "modulate:a", 0.0, time)
	await t.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Loads `path` in the background behind a fade and swaps the current scene.
func change_scene(path: String, show_loading: bool = true) -> void:
	if _busy:
		return
	if not ResourceLoader.exists(path):
		push_error("SceneManager: missing scene %s" % path)
		return
	_busy = true
	get_tree().paused = false
	await fade_out()
	var start: int = Time.get_ticks_msec()
	if show_loading:
		_loading_label.text = tr("UI_LOADING")
		_loading_label.modulate.a = 1.0
	var packed: PackedScene = null
	if ResourceLoader.load_threaded_request(path) == OK:
		while true:
			var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				packed = ResourceLoader.load_threaded_get(path) as PackedScene
				break
			if status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				break
			await get_tree().process_frame
	if packed == null:
		packed = load(path) as PackedScene
	if packed == null:
		push_error("SceneManager: failed to load %s" % path)
		_busy = false
		await fade_in()
		return
	get_tree().change_scene_to_packed(packed)
	current_path = path
	# Wait for the new scene to build itself.
	await get_tree().process_frame
	await get_tree().process_frame
	last_load_ms = float(Time.get_ticks_msec() - start)
	_loading_label.modulate.a = 0.0
	scene_changed.emit(path)
	_busy = false
	await fade_in()
