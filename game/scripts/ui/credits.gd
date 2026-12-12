extends Control
## Scrolling credits (also used after the ending). Skippable.

@export var after_ending: bool = false
var _scroll: VBoxContainer
var _speed: float = 70.0
var _done: bool = false


func _ready() -> void:
	theme = UITheme.get_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.05, 0.15)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_scroll = VBoxContainer.new()
	_scroll.anchor_left = 0.15
	_scroll.anchor_right = 0.85
	_scroll.offset_top = 1100
	_scroll.add_theme_constant_override("separation", 18)
	add_child(_scroll)
	_scroll.add_child(UITheme.title_label("ĆAKI & DEFKO", 110, Color("ffd35c")))
	_scroll.add_child(UITheme.title_label(tr("GAME_SUBTITLE"), 50))
	for i: int in range(1, 15):
		var key: String = "CREDITS_%02d" % i
		var txt: String = tr(key)
		var is_head: bool = txt.begins_with("#")
		var l := MenuUtil.label(_scroll, txt.trim_prefix("#"), 44 if is_head else 32, Color("ffd35c") if is_head else Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		if is_head:
			l.add_theme_font_override("font", UITheme.display_font(800))
			_scroll.add_child(Control.new())
	_scroll.add_child(UITheme.title_label(tr("CREDITS_THANKS"), 54, Color.WHITE))
	var hint := MenuUtil.label(self, tr("UI_SKIP_HINT") % InputManager.prompt(&"cinematic_skip"), 22, Color(1, 1, 1, 0.6))
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -50
	hint.offset_left = 30
	AudioManager.play_music("credits_theme" if not after_ending else "ending_theme")


func _process(delta: float) -> void:
	var fast: bool = Input.is_action_pressed(&"ui_accept") or Input.is_action_pressed(&"jump")
	_scroll.position.y -= _speed * delta * (4.0 if fast else 1.0)
	if _scroll.position.y + _scroll.size.y < -50.0:
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cinematic_skip") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	if after_ending:
		ProgressionManager.save_game()
		GameManager.enter_level(&"hub", "postgame")
	else:
		SceneManager.change_scene("res://scenes/menus/main_menu.tscn", false)
