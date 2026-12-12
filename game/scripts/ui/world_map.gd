extends CanvasLayer
## World map + level selection + collectible statistics. From the hub the
## player can travel directly to any unlocked level; elsewhere it is
## informational (travel returns through the hub portals).

var embedded: bool = false
var preselect: StringName = &""
var _root: Control
var _detail: VBoxContainer
var _selected: StringName = &""
var _travel_btn: Button


func _ready() -> void:
	layer = 75
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root = MenuUtil.full_rect(self)
	MenuUtil.backdrop(_root, Color(0.06, 0.04, 0.12, 0.92))
	var title := UITheme.title_label(tr("UI_WORLD_MAP"), 64)
	title.anchor_right = 1.0
	title.offset_top = 30
	_root.add_child(title)
	var totals := MenuUtil.label(_root, tr("UI_MAP_TOTALS") % [ProgressionManager.count_collected(&"spark"), LevelCatalog.total_sparks(), ProgressionManager.count_collected(&"ticket"), LevelCatalog.total_tickets(), ProgressionManager.core_count(), ProgressionManager.completion_percent()], 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	totals.anchor_right = 1.0
	totals.offset_top = 120
	var h := HBoxContainer.new()
	h.anchor_left = 0.03
	h.anchor_right = 0.97
	h.anchor_top = 0.2
	h.anchor_bottom = 0.9
	h.add_theme_constant_override("separation", 20)
	_root.add_child(h)
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12)
	h.add_child(cols)
	var all_buttons: Array[Button] = []
	for w: StringName in LevelCatalog.WORLDS:
		var p := PanelContainer.new()
		var wc: Color = LevelCatalog.WORLD_INFO[w]["color"]
		p.add_theme_stylebox_override("panel", UITheme.panel_box(wc.lerp(Color.WHITE, 0.55), UITheme.C_INK, 20, 4))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		p.add_child(v)
		var unlocked: bool = ProgressionManager.is_world_unlocked(w)
		var wl := MenuUtil.label(v, ("🔒 " if not unlocked else "") + tr(LevelCatalog.WORLD_INFO[w]["name"]), 28, UITheme.C_INK, HORIZONTAL_ALIGNMENT_CENTER)
		wl.add_theme_font_override("font", UITheme.display_font(800))
		MenuUtil.label(v, ("◆ " + tr("UI_CORE_RESTORED")) if ProgressionManager.has_core(w) else "◇", 22, Color("5a3a9a"), HORIZONTAL_ALIGNMENT_CENTER)
		for id: StringName in LevelCatalog.levels_in_world(w):
			var b := Button.new()
			var done: bool = ProgressionManager.is_level_complete(id)
			b.text = ("✔ " if done else "") + tr(LevelCatalog.info(id)["name"])
			b.add_theme_font_size_override("font_size", 22)
			b.custom_minimum_size = Vector2(0, 54)
			b.clip_text = true
			b.disabled = not ProgressionManager.is_level_unlocked(id)
			b.set_meta(&"level", id)
			b.pressed.connect(_travel_to.bind(id))
			b.focus_entered.connect(_select.bind(id))
			UITheme.juice_button(b)
			v.add_child(b)
			all_buttons.append(b)
	var finale := Button.new()
	finale.text = tr("LVL_FINALE")
	finale.disabled = not ProgressionManager.is_level_unlocked(&"finale")
	finale.pressed.connect(_select.bind(&"finale"))
	finale.focus_entered.connect(_select.bind(&"finale"))
	UITheme.juice_button(finale)
	var dp := PanelContainer.new()
	dp.custom_minimum_size = Vector2(440, 0)
	h.add_child(dp)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 12)
	dp.add_child(_detail)
	var bottom := HBoxContainer.new()
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = -520
	bottom.offset_top = -100
	bottom.add_theme_constant_override("separation", 20)
	_root.add_child(bottom)
	bottom.add_child(finale)
	finale.custom_minimum_size = Vector2(420, 64)
	_travel_btn = MenuUtil.button(bottom, tr("UI_TRAVEL"), _travel, 300)
	MenuUtil.button(bottom, tr("UI_BACK"), _close, 240)
	var focused: bool = false
	if preselect != &"":
		for b: Button in all_buttons:
			if b.has_meta(&"level") and b.get_meta(&"level") == preselect and not b.disabled:
				b.grab_focus()
				focused = true
				_select(preselect)
	if not focused:
		for b: Button in all_buttons:
			if not b.disabled:
				b.grab_focus()
				break
	_refresh_detail()


func _select(id: StringName) -> void:
	_selected = id
	_refresh_detail()


func _refresh_detail() -> void:
	for c: Node in _detail.get_children():
		c.queue_free()
	if _selected == &"":
		MenuUtil.label(_detail, tr("UI_MAP_SELECT"), 26)
		_travel_btn.disabled = true
		return
	var info: Dictionary = LevelCatalog.info(_selected)
	var t := MenuUtil.label(_detail, tr(info["name"]), 34)
	t.add_theme_font_override("font", UITheme.display_font(800))
	MenuUtil.label(_detail, tr("LVLDESC_" + String(_selected).to_upper()), 24, Color("5a4a6a"))
	var st: Dictionary = ProgressionManager.level_stats(_selected)
	if info["kind"] == "main":
		MenuUtil.label(_detail, tr("UI_STAT_SPARKS") % [int(st["sparks"]), LevelCatalog.SPARKS_PER_LEVEL], 26)
		MenuUtil.label(_detail, tr("UI_STAT_TICKETS") % [int(st["tickets"]), LevelCatalog.TICKETS_PER_LEVEL], 26)
	if bool(st["complete"]):
		MenuUtil.label(_detail, tr("UI_STAT_BEST") % MenuUtil.format_time(float(st["best_time"])), 26)
	if info["kind"] == "challenge" and not ProgressionManager.is_level_unlocked(_selected):
		MenuUtil.label(_detail, tr("UI_TICKETS_NEEDED") % int(info.get("tickets_needed", 0)), 26, Color("c0392b"))
	var can_travel: bool = GameManager.current_level_id == &"hub" and ProgressionManager.is_level_unlocked(_selected)
	_travel_btn.disabled = not can_travel
	_travel_btn.tooltip_text = "" if can_travel else tr("UI_TRAVEL_FROM_HUB")


func _travel_to(id: StringName) -> void:
	_select(id)
	if GameManager.current_level_id == &"hub":
		_travel()


func _travel() -> void:
	if _selected == &"" or not ProgressionManager.is_level_unlocked(_selected):
		return
	var owner_menu: Node = get_parent() if embedded else self
	owner_menu.queue_free()
	get_tree().paused = false
	GameManager.autosave()
	GameManager.enter_level(_selected)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"world_map"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	AudioManager.play_ui("ui_back")
	if not embedded and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()
