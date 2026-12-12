extends CanvasLayer
## Dialogue presentation: portrait, speaker name, typewriter text with voice
## blips, adjustable speed, instant completion, skip, and gameplay barks.

signal line_done()

var skip_all: bool = false
var _panel: PanelContainer
var _portrait: TextureRect
var _name_label: Label
var _text: RichTextLabel
var _hint: Label
var _bark_panel: PanelContainer
var _bark_label: RichTextLabel
var _bark_timer: float = 0.0
var _typing: bool = false
var _chars_per_sec: float = 45.0
var _blip_timer: float = 0.0
var _speaker: StringName = &""
var _waiting: bool = false
var _open: bool = false
var _portrait_cache: Dictionary = {}


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.get_theme()
	add_child(root)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.C_PANEL, UITheme.C_INK, 30, 6))
	_panel.anchor_left = 0.12
	_panel.anchor_right = 0.88
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_top = -300
	_panel.offset_bottom = -40
	root.add_child(_panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	_panel.add_child(h)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(200, 200)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_portrait)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_name_label = Label.new()
	_name_label.add_theme_font_override("font", UITheme.display_font(800))
	_name_label.add_theme_font_size_override("font_size", 40)
	v.add_child(_name_label)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 22)
	_hint.add_theme_color_override("font_color", Color("7a6a8a"))
	v.add_child(_hint)
	_panel.visible = false
	# Bark (subtitle) panel, top-centre-ish, non-blocking.
	_bark_panel = PanelContainer.new()
	_bark_panel.add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.12, 0.08, 0.2, 0.82), Color(1, 1, 1, 0.0), 20, 0, false))
	_bark_panel.anchor_left = 0.25
	_bark_panel.anchor_right = 0.75
	_bark_panel.anchor_top = 1.0
	_bark_panel.anchor_bottom = 1.0
	_bark_panel.offset_top = -250
	_bark_panel.offset_bottom = -170
	_bark_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_bark_panel)
	_bark_label = RichTextLabel.new()
	_bark_label.bbcode_enabled = true
	_bark_label.fit_content = true
	_bark_label.scroll_active = false
	_bark_label.add_theme_color_override("default_color", Color.WHITE)
	_bark_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bark_panel.add_child(_bark_label)
	_bark_panel.visible = false
	EventBus.settings_applied.connect(_apply_size)
	_apply_size()


func _apply_size() -> void:
	var sizes: Array[int] = [26, 32, 40]
	var s: int = sizes[clampi(SettingsManager.get_int("accessibility", "subtitle_size"), 0, 2)]
	_text.add_theme_font_size_override("normal_font_size", s)
	_bark_label.add_theme_font_size_override("normal_font_size", s - 2)
	_chars_per_sec = 45.0 * clampf(SettingsManager.get_float("gameplay", "text_speed"), 0.3, 4.0)


func open() -> void:
	skip_all = false
	_open = true
	_bark_panel.visible = false
	_panel.visible = true
	_panel.scale = Vector2(1, 0.2)
	_panel.pivot_offset = Vector2(_panel.size.x * 0.5, _panel.size.y)
	var t: Tween = create_tween()
	t.tween_property(_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_ui("ui_open", -6.0)


func close() -> void:
	_open = false
	var t: Tween = create_tween()
	t.tween_property(_panel, "scale", Vector2(1, 0.0), 0.12)
	t.tween_callback(func() -> void: _panel.visible = false)


func show_line(speaker: StringName, key: String, emotion: String) -> void:
	_speaker = speaker
	var sp: Dictionary = DialogueDB.speaker(speaker)
	_name_label.text = tr(str(sp.get("name", "")))
	_name_label.add_theme_color_override("font_color", sp.get("color", UITheme.C_INK))
	_portrait.texture = _get_portrait(speaker, emotion)
	_text.text = tr(key)
	_text.visible_characters = 0
	_typing = true
	_waiting = false
	_hint.text = tr("UI_DIALOGUE_HINT") % [InputManager.prompt(&"dialogue_advance"), InputManager.prompt(&"cinematic_skip")]
	# Little pop on the portrait for expressiveness.
	_portrait.pivot_offset = _portrait.size * 0.5
	_portrait.scale = Vector2(0.9, 1.1)
	create_tween().tween_property(_portrait, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC)


func _get_portrait(speaker: StringName, emotion: String) -> Texture2D:
	var key: String = "%s_%s" % [speaker, emotion]
	if _portrait_cache.has(key):
		return _portrait_cache[key]
	var tex: Texture2D = null
	for p: String in ["res://assets/icons/portrait_%s_%s.png" % [speaker, emotion], "res://assets/icons/portrait_%s.png" % speaker]:
		if ResourceLoader.exists(p):
			tex = load(p) as Texture2D
			break
	_portrait_cache[key] = tex
	return tex


func show_bark(speaker: StringName, key: String, duration: float) -> void:
	var sp: Dictionary = DialogueDB.speaker(speaker)
	var col: Color = sp.get("color", Color.WHITE)
	_bark_label.text = "[color=#%s][b]%s:[/b][/color] %s" % [col.lightened(0.35).to_html(false), tr(str(sp.get("name", ""))), tr(key)]
	_bark_panel.visible = true
	_bark_timer = duration
	AudioManager.play_voice(str(sp.get("blip", "dialogue_blip_npc")), -4.0)


func _process(delta: float) -> void:
	if _bark_timer > 0.0:
		_bark_timer -= delta
		if _bark_timer <= 0.0:
			_bark_panel.visible = false
	if not _open:
		return
	if _typing:
		var total: int = _text.get_total_character_count()
		var before: int = _text.visible_characters
		_text.visible_characters = mini(total, before + maxi(1, int(_chars_per_sec * delta + randf())))
		_blip_timer -= delta
		if _blip_timer <= 0.0 and _text.visible_characters > before:
			_blip_timer = 0.075
			var sp: Dictionary = DialogueDB.speaker(_speaker)
			AudioManager.play_sfx(str(sp.get("blip", "dialogue_blip_npc")), -10.0, 0.12)
		if _text.visible_characters >= total:
			_typing = false
			_waiting = true


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed(&"cinematic_skip"):
		get_viewport().set_input_as_handled()
		skip_all = true
		_typing = false
		_waiting = false
		line_done.emit()
		return
	if event.is_action_pressed(&"dialogue_advance"):
		get_viewport().set_input_as_handled()
		if _typing:
			_text.visible_characters = -1
			_typing = false
			_waiting = true
		elif _waiting:
			_waiting = false
			AudioManager.play_ui("ui_select", -8.0)
			line_done.emit()


## Used by automated tests to advance without input events.
func force_advance() -> void:
	_typing = false
	_waiting = false
	line_done.emit()
