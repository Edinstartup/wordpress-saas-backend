extends Node3D
## Title screen + main menu over a live 3D festival diorama with both heroes.
## Flow: title (press any button) → main menu → save slots (new/load),
## settings, credits, quit. Every button is functional.

const SETTINGS_SCENE: String = "res://scenes/ui/settings_menu.tscn"
const CREDITS_SCENE: String = "res://scenes/menus/credits.tscn"
const INTRO_SCENE: String = "res://scenes/cinematics/intro.tscn"

var _ui: Control
var _title_box: VBoxContainer
var _press: Label
var _menu: Control = null
var _cam: Camera3D
var _t: float = 0.0
var _state: String = "title"
var _models: Array[Node3D] = []


func _ready() -> void:
	GameManager.current_level = null
	get_tree().paused = false
	_build_diorama()
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = MenuUtil.full_rect(layer)
	_build_title()
	AudioManager.play_music("menu_theme")
	AudioManager.stop_ambience()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_diorama() -> void:
	var theme: Dictionary = WorldThemes.get_theme(&"hub")
	EnvironmentBuilder.build(self, theme)
	var ground := StaticBody3D.new()
	var gm := MeshInstance3D.new()
	gm.mesh = MeshFactory.rounded_cylinder(22.0, 2.0, 0.6, 48)
	gm.position.y = -2.0
	gm.material_override = MaterialLibrary.world(theme["top"], theme["side"], theme["accent"], 0.2)
	ground.add_child(gm)
	add_child(ground)
	var plaza := MeshInstance3D.new()
	plaza.mesh = MeshFactory.rounded_cylinder(9.0, 0.3, 0.12, 40)
	plaza.position.y = -0.25
	plaza.material_override = MaterialLibrary.world(Color("d8c7a8"), Color("9c8a74"), Color("c9b48f"), 0.0)
	add_child(plaza)
	var decor: Array = [["heart_machine", Vector3(0, 0, -6), 0.0, 1.0], ["house_a", Vector3(-11, 0, -4), 40.0, 1.0], ["house_b", Vector3(11, 0, -5), -35.0, 1.0],
		["fountain", Vector3(-4.5, 0, 2), 0.0, 0.8], ["market_stall", Vector3(6, 0, 1), -60.0, 1.0], ["tree_round", Vector3(-15, 0, 3), 0.0, 1.3],
		["tree_round", Vector3(15, 0, 2), 60.0, 1.2], ["street_lamp", Vector3(3, 0, 4), 0.0, 1.0], ["flag_pole", Vector3(-8, 0, -9), 0.0, 1.0],
		["museum_building", Vector3(0, 0, -17), 0.0, 1.0], ["tower_round", Vector3(-17, 0, -12), 0.0, 1.0], ["bench", Vector3(-2, 0, 4.5), 160.0, 1.0]]
	for d: Array in decor:
		var n: Node3D = Props.instance(d[0])
		n.position = d[1]
		n.rotation.y = deg_to_rad(d[2])
		n.scale = Vector3.ONE * float(d[3])
		add_child(n)
	var banner: Node3D = Props.instance("banner_string")
	banner.position = Vector3(-6, 4.2, -3)
	banner.scale = Vector3(2, 1, 1)
	add_child(banner)
	for spec: Array in [["res://assets/characters/caki/caki.glb", Vector3(-0.9, 0, 3.0), 18.0, "wave"], ["res://assets/characters/defko/defko.glb", Vector3(0.9, 0, 2.8), -14.0, "laugh"]]:
		if not ResourceLoader.exists(spec[0]):
			continue
		var m: Node3D = (load(spec[0]) as PackedScene).instantiate() as Node3D
		m.position = spec[1]
		m.rotation.y = deg_to_rad(spec[2])
		MaterialLibrary.toonify(m)
		add_child(m)
		_models.append(m)
		var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0] if not m.find_children("*", "AnimationPlayer", true, false).is_empty() else null
		if ap != null:
			_play_loop(ap, String(spec[3]))
	_cam = Camera3D.new()
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cam.fov = 50
	add_child(_cam)
	_cam.current = true


func _play_loop(ap: AnimationPlayer, first: String) -> void:
	if ap.has_animation(first):
		ap.play(first)
		ap.animation_finished.connect(func(_n: StringName) -> void:
			var choices: Array[String] = ["idle", "idle", "wave", "laugh", "celebrate", "idle_a", "look_around"]
			var nxt: String = choices.pick_random()
			if ap.has_animation(nxt):
				ap.get_animation(nxt).loop_mode = Animation.LOOP_NONE
				ap.play(nxt, 0.25))
		for n: String in ["idle", "wave", "laugh", "celebrate", "idle_a", "look_around"]:
			if ap.has_animation(n):
				ap.get_animation(n).loop_mode = Animation.LOOP_NONE


func _process(delta: float) -> void:
	_t += delta
	var a: float = sin(_t * 0.08) * 0.35
	_cam.position = Vector3(sin(a) * 7.5, 2.2 + sin(_t * 0.3) * 0.15, 3.0 + cos(a) * 7.5)
	_cam.look_at(Vector3(0, 1.6, 0), Vector3.UP)
	if _press != null:
		_press.modulate.a = 0.55 + 0.45 * sin(_t * 3.0)


func _build_title() -> void:
	_title_box = VBoxContainer.new()
	_title_box.anchor_left = 0.0
	_title_box.anchor_right = 1.0
	_title_box.offset_top = 70
	_title_box.add_theme_constant_override("separation", -10)
	_ui.add_child(_title_box)
	var t1 := UITheme.title_label("ĆAKI & DEFKO", 128, Color("ffd35c"))
	_title_box.add_child(t1)
	var t2 := UITheme.title_label(tr("GAME_SUBTITLE"), 56, Color.WHITE)
	_title_box.add_child(t2)
	t1.pivot_offset = Vector2(960, 70)
	var tw: Tween = create_tween().set_loops()
	tw.tween_property(t1, "rotation", 0.02, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(t1, "rotation", -0.02, 1.6).set_trans(Tween.TRANS_SINE)
	_press = UITheme.title_label(tr("UI_PRESS_ANY"), 40, Color.WHITE)
	_press.anchor_left = 0.0
	_press.anchor_right = 1.0
	_press.anchor_top = 1.0
	_press.anchor_bottom = 1.0
	_press.offset_top = -160
	_ui.add_child(_press)
	var ver := MenuUtil.label(_ui, "v%s  •  Godot %s" % [ProjectSettings.get_setting("application/config/version"), Engine.get_version_info()["string"]], 20, Color(1, 1, 1, 0.6))
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 20
	ver.offset_top = -40


func _unhandled_input(event: InputEvent) -> void:
	if _state == "title" and event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()
		AudioManager.play_ui("ui_select")
		_show_main()
	elif _state == "slots" and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play_ui("ui_back")
		_show_main()


func _clear_menu() -> void:
	if _menu != null:
		_menu.queue_free()
		_menu = null


func _show_main() -> void:
	_state = "main"
	if _press != null:
		_press.queue_free()
		_press = null
	_clear_menu()
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_menu)
	var v := VBoxContainer.new()
	v.anchor_left = 0.5
	v.anchor_right = 0.5
	v.anchor_top = 1.0
	v.anchor_bottom = 1.0
	v.offset_left = -230
	v.offset_right = 230
	v.offset_top = -560
	v.add_theme_constant_override("separation", 14)
	_menu.add_child(v)
	var buttons: Array = []
	var latest: int = _latest_slot()
	var cont := MenuUtil.button(v, tr("UI_CONTINUE"), func() -> void: _continue(latest), 460)
	cont.disabled = latest < 0
	buttons.append(cont)
	buttons.append(MenuUtil.button(v, tr("UI_NEW_GAME"), func() -> void: _show_slots("new"), 460))
	buttons.append(MenuUtil.button(v, tr("UI_LOAD_GAME"), func() -> void: _show_slots("load"), 460))
	buttons.append(MenuUtil.button(v, tr("UI_SETTINGS"), _open_settings, 460))
	buttons.append(MenuUtil.button(v, tr("UI_CREDITS"), func() -> void: SceneManager.change_scene(CREDITS_SCENE, false), 460))
	buttons.append(MenuUtil.button(v, tr("UI_QUIT"), func() -> void: MenuUtil.confirm(self, tr("UI_CONFIRM_QUIT"), func() -> void: get_tree().quit()), 460))
	MenuUtil.chain_focus(buttons)
	(buttons[0] if latest >= 0 else buttons[1] as Button).grab_focus()


func _latest_slot() -> int:
	var best: int = -1
	var best_t: String = ""
	for i: int in SaveManager.SLOT_COUNT:
		var s: Dictionary = SaveManager.slot_summary(i)
		if bool(s.get("exists", false)) and str(s.get("saved_at", "")) > best_t:
			best_t = str(s["saved_at"])
			best = i
	return best


func _show_slots(mode: String) -> void:
	_state = "slots"
	_clear_menu()
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_menu)
	var v := MenuUtil.center_panel(_menu, Vector2(1100, 640), tr("UI_NEW_GAME") if mode == "new" else tr("UI_LOAD_GAME"))
	var focusables: Array = []
	for i: int in SaveManager.SLOT_COUNT:
		var s: Dictionary = SaveManager.slot_summary(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		v.add_child(row)
		var text: String
		if bool(s.get("exists", false)):
			text = tr("UI_SLOT_INFO") % [i + 1, int(s["cores"]), float(s["completion"]), MenuUtil.format_time(float(s["playtime"]))]
			if bool(s.get("recovered", false)):
				text += "  ⚠"
		elif bool(s.get("corrupt", false)):
			text = tr("UI_SLOT_CORRUPT") % (i + 1)
		else:
			text = tr("UI_SLOT_EMPTY") % (i + 1)
		var slot_i: int = i
		var b := MenuUtil.button(row, text, func() -> void: _slot_chosen(slot_i, mode, bool(s.get("exists", false))), 820)
		b.disabled = mode == "load" and not bool(s.get("exists", false))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		focusables.append(b)
		if bool(s.get("exists", false)) or bool(s.get("corrupt", false)):
			var del := MenuUtil.button(row, tr("UI_DELETE"), func() -> void:
				MenuUtil.confirm(self, tr("UI_CONFIRM_DELETE") % (slot_i + 1), func() -> void:
					SaveManager.delete_slot(slot_i)
					_show_slots(mode)), 200)
			focusables.append(del)
	var back := MenuUtil.button(v, tr("UI_BACK"), _show_main, 300)
	focusables.append(back)
	MenuUtil.chain_focus(focusables)
	for f: Variant in focusables:
		if not (f as Button).disabled:
			(f as Button).grab_focus()
			break


func _slot_chosen(slot: int, mode: String, exists: bool) -> void:
	if mode == "new":
		if exists:
			MenuUtil.confirm(self, tr("UI_CONFIRM_OVERWRITE") % (slot + 1), func() -> void: _start_new(slot))
		else:
			_start_new(slot)
	else:
		_continue(slot)


func _start_new(slot: int) -> void:
	ProgressionManager.start_new_game(slot)
	if ResourceLoader.exists(INTRO_SCENE):
		SceneManager.change_scene(INTRO_SCENE)
	else:
		ProgressionManager.set_flag(&"intro_done")
		GameManager.enter_level(&"hub")


func _continue(slot: int) -> void:
	if slot < 0 or not ProgressionManager.load_game(slot):
		AudioManager.play_ui("ui_error")
		MenuUtil.confirm(self, tr("UI_LOAD_FAILED"), func() -> void: pass)
		return
	if not ProgressionManager.has_flag(&"intro_done") and ResourceLoader.exists(INTRO_SCENE):
		SceneManager.change_scene(INTRO_SCENE)
		return
	var lvl: StringName = StringName(str(ProgressionManager.state.get("current_level", "hub")))
	if LevelCatalog.info(lvl).is_empty():
		lvl = &"hub"
	GameManager.enter_level(lvl, str(ProgressionManager.state.get("current_checkpoint", "")))


func _open_settings() -> void:
	var s: Node = (load(SETTINGS_SCENE) as PackedScene).instantiate()
	add_child(s)
	s.tree_exited.connect(func() -> void:
		if is_inside_tree():
			_show_main())
