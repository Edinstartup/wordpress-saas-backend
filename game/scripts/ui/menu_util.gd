class_name MenuUtil
extends RefCounted
## Helpers for building consistent, controller-navigable menus in code.


static func full_rect(parent: Node) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.theme = UITheme.get_theme()
	parent.add_child(c)
	return c


static func backdrop(parent: Control, color: Color = Color(0.105, 0.078, 0.18, 0.78)) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(r)
	return r


## Centered panel with a vertical box inside; returns the VBox.
static func center_panel(parent: Control, min_size: Vector2, title: String = "") -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	panel.add_child(v)
	if title != "":
		var l := Label.new()
		l.text = title
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", UITheme.display_font(800))
		l.add_theme_font_size_override("font_size", 56)
		v.add_child(l)
	panel.pivot_offset = min_size * 0.5
	panel.scale = Vector2(0.9, 0.9)
	panel.modulate.a = 0.0
	var t: Tween = panel.create_tween().set_parallel(true)
	t.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(panel, "modulate:a", 1.0, 0.15)
	return v


static func button(parent: Control, text: String, cb: Callable, min_w: float = 420.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 68)
	b.pressed.connect(cb)
	UITheme.juice_button(b)
	parent.add_child(b)
	return b


static func label(parent: Control, text: String, size: int = 30, color: Color = UITheme.C_INK, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


## Links focus neighbours vertically (wrap-around) for controller navigation.
static func chain_focus(controls: Array) -> void:
	var list: Array[Control] = []
	for c: Variant in controls:
		if c is Control and (c as Control).focus_mode != Control.FOCUS_NONE and (c as Control).visible:
			list.append(c as Control)
	for i: int in list.size():
		var prev: Control = list[(i - 1 + list.size()) % list.size()]
		var next: Control = list[(i + 1) % list.size()]
		list[i].focus_neighbor_top = list[i].get_path_to(prev)
		list[i].focus_neighbor_bottom = list[i].get_path_to(next)
		list[i].focus_previous = list[i].get_path_to(prev)
		list[i].focus_next = list[i].get_path_to(next)


static func format_time(seconds: float) -> String:
	var s: int = int(seconds)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


## Yes/No confirmation dialog. Calls on_yes when confirmed.
static func confirm(parent: Node, text: String, on_yes: Callable) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(layer)
	var root := full_rect(layer)
	backdrop(root, Color(0, 0, 0, 0.6))
	var v := center_panel(root, Vector2(760, 320), tr_s("UI_CONFIRM"))
	label(v, text, 32, UITheme.C_INK, HORIZONTAL_ALIGNMENT_CENTER)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 30)
	v.add_child(h)
	var no := button(h, tr_s("UI_NO"), func() -> void:
		AudioManager.play_ui("ui_back")
		layer.queue_free(), 240)
	button(h, tr_s("UI_YES"), func() -> void:
		layer.queue_free()
		on_yes.call(), 240)
	no.grab_focus.call_deferred()
	var catcher := CancelCatcher.new()
	catcher.on_cancel = func() -> void: layer.queue_free()
	layer.add_child(catcher)


static func tr_s(key: String) -> String:
	return TranslationServer.translate(key)


## Small node that closes a menu on ui_cancel.
class CancelCatcher extends Node:
	var on_cancel: Callable

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"ui_cancel") and on_cancel.is_valid():
			get_viewport().set_input_as_handled()
			AudioManager.play_ui("ui_back")
			on_cancel.call()
