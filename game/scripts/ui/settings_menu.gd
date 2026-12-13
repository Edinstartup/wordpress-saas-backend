extends CanvasLayer
## Settings: Graphics, Audio, Gameplay, Accessibility and Controls (runtime
## rebinding with conflict handling). All values persist via SettingsManager
## and InputManager. Works from the main menu and the pause menu.

var _tabs: TabContainer
var _waiting_action: StringName = &""
var _waiting_pad: bool = false
var _waiting_button: Button = null
var _status: Label
var _rebind_rows: Dictionary = {}


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := MenuUtil.full_rect(self)
	MenuUtil.backdrop(root, Color(0.08, 0.05, 0.14, 0.86))
	var v := MenuUtil.center_panel(root, Vector2(1400, 900), tr("UI_SETTINGS"))
	_tabs = TabContainer.new()
	_tabs.custom_minimum_size = Vector2(1340, 680)
	v.add_child(_tabs)
	_build_graphics()
	_build_audio()
	_build_gameplay()
	_build_accessibility()
	_build_controls()
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	_status = MenuUtil.label(h, "", 24, Color("5a4a6a"))
	_status.custom_minimum_size = Vector2(600, 0)
	MenuUtil.button(h, tr("UI_RESET_TAB"), _reset_tab, 300)
	var back := MenuUtil.button(h, tr("UI_BACK"), _close, 260)
	back.grab_focus.call_deferred()
	_tabs.get_tab_bar().grab_focus.call_deferred()


func _close() -> void:
	SettingsManager.save_settings()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if _waiting_action != &"":
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play_ui("ui_back")
		_close()
	elif event.is_action_pressed(&"ui_page_left"):
		_tabs.current_tab = (_tabs.current_tab - 1 + _tabs.get_tab_count()) % _tabs.get_tab_count()
	elif event.is_action_pressed(&"ui_page_right"):
		_tabs.current_tab = (_tabs.current_tab + 1) % _tabs.get_tab_count()


func _page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	return v


func _row(parent: Control, label_key: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	parent.add_child(h)
	var l := MenuUtil.label(h, tr(label_key), 30)
	l.custom_minimum_size = Vector2(560, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


func _option(parent: Control, label_key: String, items: Array, section: String, key: String, values: Array) -> OptionButton:
	var h := _row(parent, label_key)
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(460, 56)
	for it: String in items:
		o.add_item(tr(it))
	var cur: Variant = SettingsManager.get_value(section, key)
	o.selected = maxi(values.find(cur), 0)
	o.item_selected.connect(func(i: int) -> void:
		SettingsManager.set_value(section, key, values[i])
		if section == "graphics" and key != "preset":
			SettingsManager.set_value("graphics", "preset", "custom", true)
		AudioManager.play_ui("ui_select"))
	h.add_child(o)
	return o


func _slider(parent: Control, label_key: String, section: String, key: String, mn: float, mx: float, step: float) -> HSlider:
	var h := _row(parent, label_key)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.custom_minimum_size = Vector2(400, 40)
	s.value = SettingsManager.get_float(section, key)
	var val := MenuUtil.label(h, "", 28)
	val.custom_minimum_size = Vector2(90, 0)
	var upd := func(x: float) -> void: val.text = ("%d%%" % int(x * 100.0)) if mx <= 1.01 else ("%.2f" % x)
	upd.call(s.value)
	s.value_changed.connect(func(x: float) -> void:
		SettingsManager.set_value(section, key, x)
		upd.call(x))
	h.add_child(s)
	h.move_child(val, h.get_child_count() - 1)
	return s


func _toggle(parent: Control, label_key: String, section: String, key: String) -> CheckButton:
	var h := _row(parent, label_key)
	var c := CheckButton.new()
	c.button_pressed = SettingsManager.get_bool(section, key)
	c.toggled.connect(func(on: bool) -> void:
		SettingsManager.set_value(section, key, on)
		AudioManager.play_ui("ui_select"))
	h.add_child(c)
	return c


func _build_graphics() -> void:
	var v := _page(tr("UI_TAB_GRAPHICS"))
	_option(v, "SET_PRESET", ["SET_LOW", "SET_MEDIUM", "SET_HIGH", "SET_ULTRA"], "graphics", "preset", ["low", "medium", "high", "ultra"]).item_selected.connect(func(i: int) -> void:
		SettingsManager.apply_preset(["low", "medium", "high", "ultra"][i])
		_rebuild())
	_option(v, "SET_WINDOW_MODE", ["SET_FULLSCREEN", "SET_BORDERLESS", "SET_WINDOWED"], "graphics", "window_mode", ["fullscreen", "borderless", "windowed"])
	var res_list: Array = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160), Vector2i(1280, 800), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(3440, 1440), Vector2i(1024, 768)]
	var res_names: Array = []
	for r: Vector2i in res_list:
		res_names.append("%d × %d" % [r.x, r.y])
	_option(v, "SET_RESOLUTION", res_names, "graphics", "resolution", res_list)
	_toggle(v, "SET_VSYNC", "graphics", "vsync")
	_option(v, "SET_FPS_LIMIT", ["SET_UNLIMITED", "30", "60", "120", "144"], "graphics", "fps_limit", [0, 30, 60, 120, 144])
	_option(v, "SET_SHADOWS", ["SET_OFF", "SET_LOW", "SET_MEDIUM", "SET_HIGH"], "graphics", "shadow_quality", [0, 1, 2, 3])
	_option(v, "SET_MSAA", ["SET_OFF", "2×", "4×"], "graphics", "msaa", [0, 1, 2])
	_toggle(v, "SET_RETRO", "graphics", "retro_style")
	_toggle(v, "SET_FXAA", "graphics", "fxaa")
	_slider(v, "SET_RENDER_SCALE", "graphics", "render_scale", 0.5, 1.0, 0.05)
	_toggle(v, "SET_SSAO", "graphics", "ssao")
	_option(v, "SET_PARTICLES", ["SET_LOW", "SET_MEDIUM", "SET_HIGH"], "graphics", "particle_quality", [0, 1, 2])


func _build_audio() -> void:
	var v := _page(tr("UI_TAB_AUDIO"))
	for k: String in ["master", "music", "sfx", "dialogue", "ambience", "ui"]:
		_slider(v, "SET_VOL_" + k.to_upper(), "audio", k, 0.0, 1.0, 0.05)


func _build_gameplay() -> void:
	var v := _page(tr("UI_TAB_GAMEPLAY"))
	_option(v, "SET_LANGUAGE", ["Bosanski / Srpski / Hrvatski", "English"], "gameplay", "language", ["bs", "en"]).item_selected.connect(func(_i: int) -> void: _rebuild())
	_option(v, "SET_DIFFICULTY", ["SET_DIFF_RELAXED", "SET_DIFF_NORMAL", "SET_DIFF_HARD"], "gameplay", "difficulty", [0, 1, 2])
	_slider(v, "SET_CAM_SENS", "gameplay", "camera_sensitivity", 0.2, 3.0, 0.05)
	_toggle(v, "SET_INVERT_Y", "gameplay", "invert_y")
	_toggle(v, "SET_INVERT_X", "gameplay", "invert_x")
	_toggle(v, "SET_AUTO_RECENTER", "gameplay", "auto_recenter")
	_toggle(v, "SET_VIBRATION", "gameplay", "vibration")
	_toggle(v, "SET_TUTORIALS", "gameplay", "tutorial_hints")
	var outfit: CheckButton = _toggle(v, "SET_GOLDEN_OUTFIT", "gameplay", "golden_outfit")
	if ProgressionManager.total_tickets() < 30:
		outfit.disabled = true
		outfit.tooltip_text = tr("UI_TICKETS_NEEDED") % 30
	_slider(v, "SET_TEXT_SPEED", "gameplay", "text_speed", 0.5, 3.0, 0.1)


func _build_accessibility() -> void:
	var v := _page(tr("UI_TAB_ACCESS"))
	_option(v, "SET_SUB_SIZE", ["SET_SMALL", "SET_MEDIUM", "SET_LARGE"], "accessibility", "subtitle_size", [0, 1, 2])
	_toggle(v, "SET_HC_PROMPTS", "accessibility", "high_contrast_prompts")
	_slider(v, "SET_SHAKE", "accessibility", "camera_shake", 0.0, 1.0, 0.05)
	_toggle(v, "SET_REDUCED_FLASH", "accessibility", "reduced_flashing")
	_toggle(v, "SET_SPRINT_TOGGLE", "accessibility", "sprint_toggle")
	_toggle(v, "SET_EXT_TIMERS", "accessibility", "extended_timers")
	_toggle(v, "SET_JUMP_ASSIST", "accessibility", "jump_assist")
	_toggle(v, "SET_NAV_HINTS", "accessibility", "navigation_hints")


func _build_controls() -> void:
	var v := _page(tr("UI_TAB_CONTROLS"))
	var head := HBoxContainer.new()
	v.add_child(head)
	var hl := MenuUtil.label(head, tr("SET_ACTION"), 26, Color("5a4a6a"))
	hl.custom_minimum_size = Vector2(520, 0)
	MenuUtil.label(head, tr("SET_KEYBOARD"), 26, Color("5a4a6a")).custom_minimum_size = Vector2(330, 0)
	MenuUtil.label(head, tr("SET_CONTROLLER"), 26, Color("5a4a6a"))
	for a: StringName in InputManager.REBINDABLE_ACTIONS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		v.add_child(h)
		var l := MenuUtil.label(h, tr("ACTION_" + String(a).to_upper()), 28)
		l.custom_minimum_size = Vector2(520, 0)
		var kb := Button.new()
		kb.custom_minimum_size = Vector2(320, 54)
		kb.add_theme_font_size_override("font_size", 26)
		kb.pressed.connect(_begin_rebind.bind(a, false, kb))
		UITheme.juice_button(kb)
		h.add_child(kb)
		var pb := Button.new()
		pb.custom_minimum_size = Vector2(320, 54)
		pb.add_theme_font_size_override("font_size", 26)
		pb.pressed.connect(_begin_rebind.bind(a, true, pb))
		UITheme.juice_button(pb)
		h.add_child(pb)
		_rebind_rows[a] = [kb, pb]
	MenuUtil.button(v, tr("SET_RESTORE_DEFAULTS"), func() -> void:
		MenuUtil.confirm(self, tr("UI_CONFIRM_RESTORE"), func() -> void:
			InputManager.restore_defaults()
			_refresh_bindings()), 420)
	_refresh_bindings()


func _refresh_bindings() -> void:
	for a: StringName in _rebind_rows:
		var kb: Button = _rebind_rows[a][0]
		var pb: Button = _rebind_rows[a][1]
		kb.text = "—"
		pb.text = "—"
		for ev: InputEvent in InputMap.action_get_events(a):
			var is_pad: bool = ev is InputEventJoypadButton or ev is InputEventJoypadMotion
			if is_pad and pb.text == "—":
				var prev: InputManager.Device = InputManager.current_device
				InputManager.current_device = InputManager.Device.XBOX if prev == InputManager.Device.KEYBOARD else prev
				pb.text = InputManager.event_label(ev)
				InputManager.current_device = prev
			elif not is_pad and kb.text == "—":
				kb.text = InputManager.event_label(ev)


func _begin_rebind(action: StringName, pad: bool, b: Button) -> void:
	_waiting_action = action
	_waiting_pad = pad
	_waiting_button = b
	b.text = tr("SET_PRESS_INPUT")
	_status.text = tr("SET_PRESS_HINT")


func _input(event: InputEvent) -> void:
	if _waiting_action == &"":
		return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).physical_keycode == KEY_ESCAPE and not _waiting_pad:
		get_viewport().set_input_as_handled()
		_waiting_action = &""
		_status.text = tr("SET_REBIND_CANCELLED")
		_refresh_bindings()
		return
	var ok: bool = false
	if not _waiting_pad and ((event is InputEventKey and event.pressed and not event.is_echo()) or (event is InputEventMouseButton and event.pressed)):
		ok = true
	elif _waiting_pad and ((event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.6)):
		ok = true
	if not ok:
		return
	get_viewport().set_input_as_handled()
	var clean: InputEvent = InputManager.deserialize_event(InputManager.serialize_event(event))
	var conflict: StringName = InputManager.rebind(_waiting_action, clean)
	_status.text = tr("SET_REBIND_SWAPPED") % tr("ACTION_" + String(conflict).to_upper()) if conflict != &"" else tr("SET_REBIND_DONE")
	_waiting_action = &""
	AudioManager.play_ui("ui_select")
	_refresh_bindings()
	_waiting_button.grab_focus()


func _reset_tab() -> void:
	var sections: Array[String] = ["graphics", "audio", "gameplay", "accessibility", ""]
	var s: String = sections[_tabs.current_tab]
	if s == "":
		InputManager.restore_defaults()
		_refresh_bindings()
		return
	SettingsManager.reset_section(s)
	_rebuild()


func _rebuild() -> void:
	var tab: int = _tabs.current_tab
	var parent: Node = get_parent()
	var fresh: Node = (load("res://scenes/ui/settings_menu.tscn") as PackedScene).instantiate()
	parent.add_child(fresh)
	(fresh.get("_tabs") as TabContainer).current_tab = tab
	# Transfer the close signal listeners by keeping this node until the new one closes.
	visible = false
	set_process_unhandled_input(false)
	fresh.tree_exited.connect(queue_free)
