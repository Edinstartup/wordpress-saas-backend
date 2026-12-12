class_name UITheme
extends RefCounted
## Builds the game's cartoon UI theme in code (fonts, rounded panels,
## animated-feel buttons) so every screen looks consistent.

const DISPLAY_FONT: String = "res://assets/fonts/Baloo2.ttf"
const BODY_FONT: String = "res://assets/fonts/Nunito.ttf"

const C_INK: Color = Color("2b1d3a")
const C_PANEL: Color = Color("fff4e0")
const C_PANEL_DARK: Color = Color("3a2a52")
const C_ACCENT: Color = Color("f6c945")
const C_ACCENT2: Color = Color("2fa4a9")
const C_CORAL: Color = Color("e2725b")
const C_WHITE: Color = Color("fffaf0")

static var _theme: Theme = null


static func display_font(weight: int = 800) -> Font:
	var base: FontFile = load(DISPLAY_FONT) as FontFile
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {"wght": weight}
	return v


static func body_font(weight: int = 700) -> Font:
	var base: FontFile = load(BODY_FONT) as FontFile
	var v := FontVariation.new()
	v.base_font = base
	v.variation_opentype = {"wght": weight}
	return v


static func panel_box(bg: Color, border: Color = C_INK, radius: int = 26, border_w: int = 5, shadow: bool = true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(18)
	sb.anti_aliasing = true
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 6)
	return sb


static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 30
	# Buttons
	var normal := panel_box(C_PANEL, C_INK, 22, 4)
	normal.content_margin_left = 30
	normal.content_margin_right = 30
	normal.content_margin_top = 10
	normal.content_margin_bottom = 12
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = C_ACCENT
	hover.shadow_offset = Vector2(0, 9)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("e8b23a")
	pressed.shadow_offset = Vector2(0, 2)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = C_ACCENT2
	focus.set_border_width_all(6)
	focus.set_corner_radius_all(26)
	focus.expand_margin_left = 6
	focus.expand_margin_right = 6
	focus.expand_margin_top = 6
	focus.expand_margin_bottom = 6
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("cfc6b8")
	for type_name: String in ["Button", "OptionButton", "CheckButton", "MenuButton"]:
		t.set_stylebox("normal", type_name, normal)
		t.set_stylebox("hover", type_name, hover)
		t.set_stylebox("pressed", type_name, pressed)
		t.set_stylebox("hover_pressed", type_name, pressed)
		t.set_stylebox("focus", type_name, focus)
		t.set_stylebox("disabled", type_name, disabled)
		t.set_color("font_color", type_name, C_INK)
		t.set_color("font_hover_color", type_name, C_INK)
		t.set_color("font_pressed_color", type_name, C_INK)
		t.set_color("font_focus_color", type_name, C_INK)
		t.set_color("font_hover_pressed_color", type_name, C_INK)
		t.set_color("font_disabled_color", type_name, Color("8a8070"))
		t.set_font("font", type_name, display_font(700))
		t.set_font_size("font_size", type_name, 34)
	# Panels
	t.set_stylebox("panel", "Panel", panel_box(C_PANEL))
	t.set_stylebox("panel", "PanelContainer", panel_box(C_PANEL))
	# Labels
	t.set_color("font_color", "Label", C_INK)
	t.set_font("font", "Label", body_font())
	t.set_color("default_color", "RichTextLabel", C_INK)
	t.set_font("normal_font", "RichTextLabel", body_font(700))
	t.set_font("bold_font", "RichTextLabel", display_font(800))
	t.set_font_size("normal_font_size", "RichTextLabel", 30)
	t.set_font_size("bold_font_size", "RichTextLabel", 32)
	# Sliders
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color("d9ccb6")
	slider_bg.set_corner_radius_all(10)
	slider_bg.content_margin_top = 8
	slider_bg.content_margin_bottom = 8
	var slider_fill := slider_bg.duplicate() as StyleBoxFlat
	slider_fill.bg_color = C_ACCENT2
	t.set_stylebox("slider", "HSlider", slider_bg)
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)
	t.set_icon("grabber", "HSlider", _circle_icon(30, C_CORAL))
	t.set_icon("grabber_highlight", "HSlider", _circle_icon(34, C_ACCENT))
	# Tabs
	var tab_sel := panel_box(C_ACCENT, C_INK, 18, 4, false)
	var tab_un := panel_box(Color("e9dcc3"), C_INK, 18, 4, false)
	t.set_stylebox("tab_selected", "TabBar", tab_sel)
	t.set_stylebox("tab_unselected", "TabBar", tab_un)
	t.set_stylebox("tab_hovered", "TabBar", tab_sel)
	t.set_stylebox("tab_focus", "TabBar", focus)
	t.set_font("font", "TabBar", display_font(700))
	t.set_font_size("font_size", "TabBar", 30)
	t.set_color("font_selected_color", "TabBar", C_INK)
	t.set_color("font_unselected_color", "TabBar", Color("5a4a6a"))
	t.set_color("font_hovered_color", "TabBar", C_INK)
	t.set_stylebox("panel", "TabContainer", panel_box(C_PANEL))
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_un)
	t.set_stylebox("tab_hovered", "TabContainer", tab_sel)
	t.set_stylebox("tab_focus", "TabContainer", focus)
	t.set_font("font", "TabContainer", display_font(700))
	t.set_font_size("font_size", "TabContainer", 30)
	t.set_color("font_selected_color", "TabContainer", C_INK)
	t.set_color("font_unselected_color", "TabContainer", Color("5a4a6a"))
	# Scroll
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color(0, 0, 0, 0.08)
	sc.set_corner_radius_all(8)
	var grab := StyleBoxFlat.new()
	grab.bg_color = C_ACCENT2
	grab.set_corner_radius_all(8)
	t.set_stylebox("scroll", "VScrollBar", sc)
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", grab)
	t.set_stylebox("grabber_pressed", "VScrollBar", grab)
	# Popup menu (OptionButton list)
	t.set_stylebox("panel", "PopupMenu", panel_box(C_PANEL, C_INK, 14, 3))
	t.set_stylebox("hover", "PopupMenu", panel_box(C_ACCENT, C_INK, 10, 0, false))
	t.set_color("font_color", "PopupMenu", C_INK)
	t.set_color("font_hover_color", "PopupMenu", C_INK)
	t.set_font_size("font_size", "PopupMenu", 28)
	# Check button icons
	t.set_icon("checked", "CheckButton", _toggle_icon(true))
	t.set_icon("unchecked", "CheckButton", _toggle_icon(false))
	_theme = t
	return t


static func _circle_icon(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r: float = size * 0.5
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var a: float = clampf(r - d, 0.0, 1.0)
			var border: bool = d > r - 4.0
			var c: Color = C_INK if border else color
			c.a = a
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _toggle_icon(on: bool) -> ImageTexture:
	var w: int = 72
	var h: int = 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg: Color = C_ACCENT2 if on else Color("b8ab95")
	for y: int in h:
		for x: int in w:
			var cx: float = clampf(float(x), h * 0.5, w - h * 0.5)
			var d: float = Vector2(x + 0.5 - cx, y + 0.5 - h * 0.5).length()
			var a: float = clampf(h * 0.5 - d, 0.0, 1.0)
			var c: Color = bg
			var knob_x: float = w - h * 0.5 if on else h * 0.5
			if Vector2(x + 0.5 - knob_x, y + 0.5 - h * 0.5).length() < h * 0.5 - 5.0:
				c = C_WHITE
			elif d > h * 0.5 - 3.0:
				c = C_INK
			c.a = a
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Adds bouncy hover/focus feedback and UI sounds to a button.
static func juice_button(b: BaseButton) -> void:
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.grab_focus())
	b.focus_entered.connect(func() -> void:
		AudioManager.play_ui("ui_move", -6.0)
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_BACK)
		tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.08))
	b.focus_exited.connect(func() -> void:
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.1))
	b.pressed.connect(func() -> void: AudioManager.play_ui("ui_select"))


static func title_label(text: String, size: int = 72, color: Color = C_WHITE, outline: Color = C_INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", display_font(800))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", maxi(6, size / 7))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("shadow_offset_y", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
