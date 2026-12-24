class_name Ui
## Shared look of menus and texts: big, rounded, readable on every background. The font follows the art style.

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = Style.font()
	t.default_font_size = 20
	for state: Array in [["normal", Pal.NAVY], ["hover", Pal.SLATE], ["pressed", Pal.RED], ["focus", Color(0, 0, 0, 0)], ["disabled", Pal.DARK]]:
		t.set_stylebox(state[0], "Button", panel(state[1], 10, 8, Pal.YELLOW if state[0] == "focus" else Pal.BLACK))
	t.set_color("font_color", "Button", Pal.WHITE)
	t.set_stylebox("panel", "PanelContainer", panel(Color(Pal.BLACK, 0.86), 22, 18))
	t.set_stylebox("normal", "LineEdit", panel(Pal.WHITE, 10, 6))
	t.set_stylebox("focus", "LineEdit", panel(Color(0, 0, 0, 0), 10, 6, Pal.YELLOW))
	t.set_color("font_color", "LineEdit", Pal.BLACK)
	t.set_color("caret_color", "LineEdit", Pal.BLACK)
	t.set_color("font_placeholder_color", "LineEdit", Pal.GREY)
	return t


static func panel(color: Color, x: float, y: float, border: Color = Pal.BLACK) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = border
	b.set_border_width_all(3)
	b.set_corner_radius_all(0 if Style.cur == Style.PIXEL or Style.cur == Style.COMIC else 10)
	b.content_margin_left = x
	b.content_margin_right = x
	b.content_margin_top = y
	b.content_margin_bottom = y
	if color.a == 0.0:
		b.draw_center = false
	return b


static func text(s: String, size: int = 20, color: Color = Pal.WHITE) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Pal.BLACK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 4))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(s: String, run: Callable, color: Color = Pal.NAVY) -> Button:
	var b := Button.new()
	b.text = s
	b.pressed.connect(func() -> void:
		Snd.play("click")
		run.call())
	if color != Pal.NAVY:
		b.add_theme_stylebox_override("normal", panel(color, 10, 8))
		b.add_theme_stylebox_override("hover", panel(color.lightened(0.2), 10, 8))
	return b


static func slider(low: float, high: float, value: float, run: Callable, width: float = 200.0) -> HSlider:
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = (high - low) / 200.0
	s.value = value
	s.custom_minimum_size = Vector2(width, 24)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(run)
	return s


static func row(items: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	for c: Control in items:
		h.add_child(c)
	return h
