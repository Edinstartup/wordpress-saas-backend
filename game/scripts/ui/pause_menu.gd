extends CanvasLayer
## Pause menu: resume, world map, settings, controls overview, save,
## return to the hub, quit to main menu (with confirmation).

var _box: VBoxContainer
var _root: Control


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_root = MenuUtil.full_rect(self)
	MenuUtil.backdrop(_root)
	_box = MenuUtil.center_panel(_root, Vector2(620, 760), tr("UI_PAUSED"))
	var lvl: StringName = GameManager.current_level_id
	MenuUtil.label(_box, tr(str(LevelCatalog.info(lvl).get("name", ""))), 28, Color("5a4a6a"), HORIZONTAL_ALIGNMENT_CENTER)
	var st: Dictionary = ProgressionManager.level_stats(lvl)
	if LevelCatalog.info(lvl).get("kind", "") == "main":
		MenuUtil.label(_box, tr("UI_PAUSE_STATS") % [int(st["sparks"]), int(st["tickets"])], 26, Color("5a4a6a"), HORIZONTAL_ALIGNMENT_CENTER)
	var buttons: Array = []
	buttons.append(MenuUtil.button(_box, tr("UI_RESUME"), _resume, 520))
	buttons.append(MenuUtil.button(_box, tr("UI_WORLD_MAP"), _open_map, 520))
	buttons.append(MenuUtil.button(_box, tr("UI_SETTINGS"), _open_settings, 520))
	var save_b := MenuUtil.button(_box, tr("UI_SAVE"), func() -> void:
		GameManager.autosave()
		AudioManager.play_ui("checkpoint")
		EventBus.tutorial_hint.emit(tr("UI_SAVED"), 1.5), 520)
	buttons.append(save_b)
	if lvl != &"hub":
		buttons.append(MenuUtil.button(_box, tr("UI_RETURN_HUB"), func() -> void:
			MenuUtil.confirm(self, tr("UI_CONFIRM_LEAVE_LEVEL"), func() -> void:
				queue_free()
				GameManager.return_to_hub("portal_" + str(LevelCatalog.info(lvl).get("world", "")))), 520))
	buttons.append(MenuUtil.button(_box, tr("UI_QUIT_MENU"), func() -> void:
		MenuUtil.confirm(self, tr("UI_CONFIRM_QUIT_MENU"), func() -> void:
			queue_free()
			GameManager.quit_to_menu()), 520))
	MenuUtil.chain_focus(buttons)
	(buttons[0] as Button).grab_focus()
	AudioManager.play_ui("ui_open")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_resume()


func _resume() -> void:
	AudioManager.play_ui("ui_close")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()


func _open_settings() -> void:
	var s: Node = (load("res://scenes/ui/settings_menu.tscn") as PackedScene).instantiate()
	add_child(s)


func _open_map() -> void:
	var m: Node = (load("res://scenes/ui/world_map.tscn") as PackedScene).instantiate()
	m.set("embedded", true)
	add_child(m)
