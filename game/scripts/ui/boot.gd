extends Control
## Startup: studio splash (skippable), then the title / main menu.

var _skipped: bool = false


func _ready() -> void:
	get_tree().root.theme = UITheme.get_theme()
	theme = UITheme.get_theme()
	var bg := ColorRect.new()
	bg.color = Color(0.105, 0.078, 0.18)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	var star := UITheme.title_label("✦", 140, Color("ffd35c"))
	v.add_child(star)
	var studio := UITheme.title_label("ISKRICA STUDIO", 72, Color.WHITE)
	v.add_child(studio)
	var sub := MenuUtil.label(v, tr("SPLASH_PRESENTS"), 30, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	sub.custom_minimum_size = Vector2(900, 0)
	v.modulate.a = 0.0
	star.pivot_offset = Vector2(70, 70)
	var t: Tween = create_tween()
	t.tween_property(v, "modulate:a", 1.0, 0.6)
	t.parallel().tween_property(star, "rotation", TAU, 1.2).set_trans(Tween.TRANS_BACK)
	t.tween_callback(func() -> void: AudioManager.play_sfx("spark_collect", -4.0))
	t.tween_interval(1.3)
	t.tween_property(v, "modulate:a", 0.0, 0.5)
	t.tween_callback(_go)


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed():
		_go()


func _go() -> void:
	if _skipped:
		return
	_skipped = true
	SceneManager.change_scene("res://scenes/menus/main_menu.tscn", false)
