class_name Tuning
extends CanvasLayer
## The tuning panel (F3): sliders for all numbers of fire and water, and buttons to try them out at once.
## The host changes them for everybody, guests can only look.

var world: World
var open: bool = false
var _box: PanelContainer
var _rows: Dictionary = {}
var _info: Label


func _ready() -> void:
	layer = 3
	visible = false
	_box = PanelContainer.new()
	_box.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_box.offset_left = -470
	add_child(_box)
	var v := VBoxContainer.new()
	_box.add_child(v)
	v.add_child(Ui.text("Fire and water", 26, Pal.YELLOW))
	_info = Ui.text("", 15, Pal.SILVER)
	v.add_child(_info)
	var light := HBoxContainer.new()
	light.add_child(Ui.text("Light:", 16))
	for k: Array in [["small", 0], ["middle", 1], ["tall", 2], ["shed", 3], ["all new", 4]]:
		light.add_child(_small(k[0], func() -> void: Net.ask("level", ["light", k[1]])))
	v.add_child(light)
	v.add_child(Ui.row([_small("Fill the tank", func() -> void: Net.ask("level", ["fill"])), _small("Skip a step", func() -> void: Net.ask("level", ["skip"])),
		_small("Start again", func() -> void: Net.ask("level", ["restart"]))]))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	scroll.add_child(list)
	var group: String = ""
	for row: Array in Tune.LIST:
		if row[1] != group:
			group = row[1]
			list.add_child(Ui.text(group, 20, Pal.AMBER))
		var name_: Label = Ui.text(row[2], 14)
		var value: Label = Ui.text("", 14, Pal.CYAN)
		value.custom_minimum_size.x = 60
		var s: HSlider = Ui.slider(row[3], row[4], Tune.get(row[0]), func(x: float) -> void:
			if Net.is_host() and not is_equal_approx(x, Tune.get(row[0])):
				var d: Dictionary = Tune.pack()
				d[row[0]] = x
				Net.tell("tune", [d]), 330)
		list.add_child(name_)
		list.add_child(Ui.row([s, value]))
		_rows[row[0]] = [s, value]
	v.add_child(Ui.row([_small("Back to the defaults", func() -> void:
		if Net.is_host():
			Tune.reset()
			Net.tell("tune", [Tune.pack()])), _small("Copy my changes", func() -> void:
		DisplayServer.clipboard_set(Tune.as_text())
		_info.text = "Copied. Paste it into the chat with Claude.")]))
	Tune.changed.connect(_show)
	Style.changed.connect(func() -> void: _box.theme = Ui.theme())
	_box.theme = Ui.theme()
	_show()


func _small(s: String, run: Callable) -> Button:
	var b: Button = Ui.button(s, run)
	b.add_theme_font_size_override("font_size", 15)
	return b


func _show() -> void:
	for key: String in _rows:
		var x: float = Tune.get(key)
		_rows[key][0].set_value_no_signal(x)
		_rows[key][0].editable = Net.is_host()
		_rows[key][1].text = "%.3f" % x if x < 1.0 else "%.1f" % x
		_rows[key][1].modulate = Color.WHITE if is_equal_approx(x, Tune.default_of(key)) else Pal.YELLOW


func toggle() -> void:
	open = not open
	visible = open
	if open:
		_info.text = "Changes count at once, for everybody." if Net.is_host() else "Only the host can change these."
		_show()
