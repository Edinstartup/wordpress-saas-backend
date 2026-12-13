extends CanvasLayer
## In-game HUD. Top-left: active portrait, hearts, companion status.
## Top-right: sparks + golden tickets. Bottom-centre: interaction prompt and
## tutorial hints. Bottom-right: switch indicator + contextual ability hint.
## Also the boss bar, breath meter, level title toast and switch-denied feedback.

var _root: Control
var _portrait: TextureRect
var _portrait_frame: PanelContainer
var _hearts: HBoxContainer
var _companion_label: Label
var _spark_label: Label
var _ticket_label: Label
var _prompt: PanelContainer
var _prompt_label: Label
var _hint: PanelContainer
var _hint_label: RichTextLabel
var _hint_t: float = 0.0
var _switch_panel: PanelContainer
var _switch_label: Label
var _switch_portrait: TextureRect
var _ability_label: Label
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_bar: ProgressBar
var _breath: ProgressBar
var _toast: Label
var _counter_pop: float = 0.0
var _level: Node
var _heart_tex_full: Texture2D
var _heart_tex_empty: Texture2D
var _portraits: Dictionary = {}
var _nav_arrow: Label


func _ready() -> void:
	layer = 20
	_level = get_parent()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.get_theme()
	add_child(_root)
	_heart_tex_full = _make_heart(Color("ff5a6e"))
	_heart_tex_empty = _make_heart(Color(0.25, 0.18, 0.3, 0.6))
	_build_top_left()
	_build_top_right()
	_build_bottom()
	_build_boss()
	_nav_arrow = Label.new()
	_nav_arrow.text = "➤"
	_nav_arrow.add_theme_font_size_override("font_size", 46)
	_nav_arrow.add_theme_color_override("font_color", Color("ffd35c"))
	_nav_arrow.add_theme_color_override("font_outline_color", UITheme.C_INK)
	_nav_arrow.add_theme_constant_override("outline_size", 10)
	_nav_arrow.anchor_left = 0.5
	_nav_arrow.anchor_right = 0.5
	_nav_arrow.offset_left = -24
	_nav_arrow.offset_top = 150
	_nav_arrow.size = Vector2(48, 56)
	_nav_arrow.pivot_offset = Vector2(24, 28)
	_nav_arrow.visible = false
	_root.add_child(_nav_arrow)
	EventBus.health_changed.connect(_on_health)
	EventBus.collectible_collected.connect(_on_collect)
	EventBus.active_character_changed.connect(_on_switch)
	EventBus.interaction_prompt.connect(_on_prompt)
	EventBus.tutorial_hint.connect(show_hint)
	EventBus.switch_denied.connect(_on_switch_denied)
	EventBus.companion_state_changed.connect(func(s: StringName) -> void: _companion_label.text = tr("COMPANION_" + String(s).to_upper()))
	EventBus.boss_started.connect(_on_boss_started)
	EventBus.boss_health_changed.connect(func(c: int, m: int) -> void:
		_boss_bar.max_value = m
		create_tween().tween_property(_boss_bar, "value", float(c), 0.3))
	EventBus.boss_defeated.connect(func(_b: StringName) -> void: _boss_panel.visible = false)
	EventBus.dialogue_started.connect(func() -> void:
		_switch_panel.visible = false
		_prompt.visible = false)
	EventBus.dialogue_finished.connect(func() -> void: _switch_panel.visible = true)
	EventBus.cinematic_started.connect(func() -> void: _root.visible = false)
	EventBus.cinematic_finished.connect(func() -> void: _root.visible = true)
	EventBus.team_knocked_out.connect(func() -> void: show_hint(tr("HINT_KNOCKED_OUT"), 2.0))
	_on_health(GameManager.health, GameManager.max_health)
	_refresh_counts()
	call_deferred("_late_init")


func _late_init() -> void:
	var party: Party = _level.get("party") as Party
	if party != null and party.active != null:
		_on_switch(party.active)
	_show_toast(tr(str(LevelCatalog.info(_level.get("level_id")).get("name", ""))))


func _panel(bg: Color = Color(1, 0.96, 0.88, 0.92)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.panel_box(bg, UITheme.C_INK, 22, 4))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _build_top_left() -> void:
	var box := HBoxContainer.new()
	box.position = Vector2(36, 28)
	box.add_theme_constant_override("separation", 14)
	_root.add_child(box)
	_portrait_frame = _panel()
	_portrait_frame.custom_minimum_size = Vector2(120, 120)
	box.add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.custom_minimum_size = Vector2(96, 96)
	_portrait_frame.add_child(_portrait)
	var v := VBoxContainer.new()
	box.add_child(v)
	_hearts = HBoxContainer.new()
	_hearts.add_theme_constant_override("separation", 4)
	v.add_child(_hearts)
	_companion_label = Label.new()
	_companion_label.add_theme_font_size_override("font_size", 24)
	_companion_label.add_theme_color_override("font_color", Color.WHITE)
	_companion_label.add_theme_color_override("font_outline_color", UITheme.C_INK)
	_companion_label.add_theme_constant_override("outline_size", 8)
	v.add_child(_companion_label)
	_breath = ProgressBar.new()
	_breath.custom_minimum_size = Vector2(220, 16)
	_breath.show_percentage = false
	_breath.visible = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("6fd8ff")
	fill.set_corner_radius_all(8)
	_breath.add_theme_stylebox_override("fill", fill)
	v.add_child(_breath)


func _build_top_right() -> void:
	var p := _panel()
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.offset_left = -330
	p.offset_right = -36
	p.offset_top = 28
	_root.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	_spark_label = _counter_row(v, Color("ffcf40"), "✦")
	_ticket_label = _counter_row(v, Color("e2a13a"), "🎫")


func _counter_row(parent: Control, color: Color, icon: String) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	parent.add_child(h)
	var ic := Label.new()
	ic.text = icon
	ic.add_theme_font_size_override("font_size", 36)
	ic.add_theme_color_override("font_color", color)
	h.add_child(ic)
	var l := Label.new()
	l.add_theme_font_override("font", UITheme.display_font(800))
	l.add_theme_font_size_override("font_size", 38)
	h.add_child(l)
	return l


func _build_bottom() -> void:
	_prompt = _panel(Color(1, 0.96, 0.88, 0.95))
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -260
	_prompt.offset_right = 260
	_prompt.offset_top = -150
	_prompt.offset_bottom = -90
	_prompt.visible = false
	_root.add_child(_prompt)
	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_override("font", UITheme.display_font(700))
	_prompt_label.add_theme_font_size_override("font_size", 32)
	_prompt.add_child(_prompt_label)
	_hint = _panel(Color(0.17, 0.11, 0.23, 0.88))
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.5
	_hint.anchor_top = 1.0
	_hint.anchor_bottom = 1.0
	_hint.offset_left = -480
	_hint.offset_right = 480
	_hint.offset_top = -290
	_hint.offset_bottom = -170
	_hint.visible = false
	_root.add_child(_hint)
	_hint_label = RichTextLabel.new()
	_hint_label.bbcode_enabled = true
	_hint_label.fit_content = true
	_hint_label.scroll_active = false
	_hint_label.add_theme_color_override("default_color", Color.WHITE)
	_hint_label.add_theme_font_size_override("normal_font_size", 30)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_child(_hint_label)
	# Bottom-right switch indicator + ability hint.
	_switch_panel = _panel()
	_switch_panel.anchor_left = 1.0
	_switch_panel.anchor_right = 1.0
	_switch_panel.anchor_top = 1.0
	_switch_panel.anchor_bottom = 1.0
	_switch_panel.offset_left = -470
	_switch_panel.offset_right = -36
	_switch_panel.offset_top = -170
	_switch_panel.offset_bottom = -36
	_root.add_child(_switch_panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_switch_panel.add_child(h)
	_switch_portrait = TextureRect.new()
	_switch_portrait.custom_minimum_size = Vector2(72, 72)
	_switch_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_switch_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_switch_portrait)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_switch_label = Label.new()
	_switch_label.add_theme_font_override("font", UITheme.display_font(700))
	_switch_label.add_theme_font_size_override("font_size", 26)
	v.add_child(_switch_label)
	_ability_label = Label.new()
	_ability_label.add_theme_font_size_override("font_size", 22)
	_ability_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_ability_label)
	_toast = UITheme.title_label("", 64)
	_toast.anchor_left = 0.0
	_toast.anchor_right = 1.0
	_toast.offset_top = 200
	_toast.modulate.a = 0.0
	_root.add_child(_toast)


func _build_boss() -> void:
	_boss_panel = _panel(Color(0.17, 0.11, 0.23, 0.9))
	_boss_panel.anchor_left = 0.3
	_boss_panel.anchor_right = 0.7
	_boss_panel.offset_top = 30
	_boss_panel.visible = false
	_root.add_child(_boss_panel)
	var v := VBoxContainer.new()
	_boss_panel.add_child(v)
	_boss_name = Label.new()
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_font_override("font", UITheme.display_font(800))
	_boss_name.add_theme_font_size_override("font_size", 32)
	_boss_name.add_theme_color_override("font_color", Color("ffd35c"))
	v.add_child(_boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(0, 26)
	_boss_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("ff5a6e")
	fill.set_corner_radius_all(12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.4)
	bg.set_corner_radius_all(12)
	_boss_bar.add_theme_stylebox_override("fill", fill)
	_boss_bar.add_theme_stylebox_override("background", bg)
	v.add_child(_boss_bar)


func _make_heart(c: Color) -> ImageTexture:
	var s: int = 48
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y: int in s:
		for x: int in s:
			var u: float = (x + 0.5) / s * 2.6 - 1.3
			var v: float = 1.25 - (y + 0.5) / s * 2.5
			var f: float = pow(u * u + v * v - 1.0, 3.0) - u * u * v * v * v
			if f <= 0.0:
				var edge: bool = f > -0.06
				img.set_pixel(x, y, UITheme.C_INK if edge else c)
	return ImageTexture.create_from_image(img)


func _on_health(cur: int, mx: int) -> void:
	for ch: Node in _hearts.get_children():
		ch.queue_free()
	for i: int in mx:
		var t := TextureRect.new()
		t.texture = _heart_tex_full if i < cur else _heart_tex_empty
		t.custom_minimum_size = Vector2(44, 44)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_hearts.add_child(t)
	if cur < mx:
		_hearts.pivot_offset = _hearts.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(_hearts, "scale", Vector2(1.2, 1.2), 0.08)
		tw.tween_property(_hearts, "scale", Vector2.ONE, 0.2)


func _refresh_counts() -> void:
	var lid: StringName = _level.get("level_id")
	var total: int = int(_level.get_meta(&"spark_count", 0))
	_spark_label.get_parent().get_parent().get_parent().visible = total > 0 or int(_level.get_meta(&"ticket_count", 0)) > 0
	_spark_label.text = "%d / %d" % [ProgressionManager.count_collected(&"spark", lid), total]
	_ticket_label.text = "%d / %d" % [ProgressionManager.count_collected(&"ticket", lid), int(_level.get_meta(&"ticket_count", 0))]


func _on_collect(kind: StringName, _id: String, _p: Vector3) -> void:
	_refresh_counts()
	var l: Label = _spark_label if kind == &"spark" else _ticket_label
	l.pivot_offset = l.size * 0.5
	var t: Tween = create_tween()
	t.tween_property(l, "scale", Vector2(1.3, 1.3), 0.06)
	t.tween_property(l, "scale", Vector2.ONE, 0.15)


func _portrait_for(id: StringName) -> Texture2D:
	if _portraits.has(id):
		return _portraits[id]
	var p: String = "res://assets/icons/portrait_%s.png" % id
	var tex: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
	_portraits[id] = tex
	return tex


func _on_switch(c: Node) -> void:
	var gc := c as GameCharacter
	if gc == null:
		return
	_portrait.texture = _portrait_for(gc.character_id)
	var other: StringName = &"defko" if gc.character_id == &"caki" else &"caki"
	_switch_portrait.texture = _portrait_for(other)
	_switch_label.text = tr("HUD_SWITCH") % [InputManager.prompt(&"switch_character"), tr("NAME_" + String(other).to_upper())]
	_portrait_frame.pivot_offset = _portrait_frame.size * 0.5
	_portrait_frame.scale = Vector2(0.7, 0.7)
	create_tween().tween_property(_portrait_frame, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	var col: Color = DialogueDB.speaker(gc.character_id)["color"]
	_portrait_frame.add_theme_stylebox_override("panel", UITheme.panel_box(col.lightened(0.55), UITheme.C_INK, 22, 4))


func _on_switch_denied(reason: StringName) -> void:
	show_hint(tr("SWITCH_DENIED_" + String(reason).to_upper()), 1.6)
	_switch_panel.pivot_offset = _switch_panel.size * 0.5
	var t: Tween = create_tween()
	for i: int in 3:
		t.tween_property(_switch_panel, "position:x", _switch_panel.position.x + 10, 0.04)
		t.tween_property(_switch_panel, "position:x", _switch_panel.position.x - 10, 0.04)
	t.tween_property(_switch_panel, "position:x", _switch_panel.position.x, 0.04)


func _on_prompt(text: String, vis: bool) -> void:
	_prompt.visible = vis and text != ""
	_prompt_label.text = text
	if SettingsManager.get_bool("accessibility", "high_contrast_prompts"):
		_prompt.add_theme_stylebox_override("panel", UITheme.panel_box(Color("ffe600"), Color.BLACK, 22, 6))
	else:
		_prompt.add_theme_stylebox_override("panel", UITheme.panel_box(Color(1, 0.96, 0.88, 0.95), UITheme.C_INK, 22, 4))


## Accessibility navigation hint: arrow toward the nearest exit portal.
func _update_nav_arrow(a: GameCharacter) -> void:
	var on: bool = SettingsManager.get_bool("accessibility", "navigation_hints") and not GameManager.in_cinematic
	var exits: Array[Node] = get_tree().get_nodes_in_group(&"exits")
	if not on or exits.is_empty():
		_nav_arrow.visible = false
		return
	var best: Node3D = null
	var bd: float = INF
	for e: Node in exits:
		var d: float = (e as Node3D).global_position.distance_to(a.global_position)
		if d < bd:
			bd = d
			best = e as Node3D
	var cam: Camera3D = get_viewport().get_camera_3d()
	if best == null or cam == null or bd < 6.0:
		_nav_arrow.visible = false
		return
	var to: Vector3 = best.global_position - a.global_position
	var fwd: Vector3 = -cam.global_basis.z
	var ang: float = atan2(to.x, to.z) - atan2(fwd.x, fwd.z)
	_nav_arrow.visible = true
	_nav_arrow.rotation = -ang - PI * 0.5


func show_hint(text: String, duration: float) -> void:
	_hint_label.text = "[center]%s[/center]" % TriggerZone._format_hint(text)
	_hint.visible = true
	_hint_t = duration


func _on_boss_started(name_key: String, max_hp: int) -> void:
	_boss_panel.visible = true
	_boss_name.text = tr(name_key)
	_boss_bar.max_value = max_hp
	_boss_bar.value = max_hp


func _show_toast(text: String) -> void:
	_toast.text = text
	var t: Tween = create_tween()
	t.tween_property(_toast, "modulate:a", 1.0, 0.4)
	t.tween_interval(2.0)
	t.tween_property(_toast, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
	if _hint_t > 0.0:
		_hint_t -= delta
		if _hint_t <= 0.0:
			_hint.visible = false
	var party: Party = _level.get("party") as Party
	if party == null or party.active == null:
		return
	var a: GameCharacter = party.active
	var hint: String = ""
	for ab: Ability in a.abilities.values():
		if ab.is_unlocked():
			var h: String = ab.hud_hint()
			if h != "":
				hint = h
				break
	_ability_label.text = hint
	_update_nav_arrow(a)
	_breath.visible = a.underwater
	_breath.max_value = a.config.breath_time
	_breath.value = a.breath
