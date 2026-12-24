class_name Menu
extends CanvasLayer
## Title screen and pause menu. The yard behind it is the real level, so that a new art style shows at once.

const ROOKIES: Array[String] = ["Soggy", "Sparky", "Splash", "Biscuit", "Puddle", "Smokey", "Drippy", "Toast", "Hosey", "Pancake"]

var world: World
var open: bool = true
var _root: Control
var _pages: Dictionary = {}
var _page: String = "title"
var _note: Label
var _games: VBoxContainer
var _name: LineEdit
var _address: LineEdit
var _figure: Button


func _ready() -> void:
	layer = 4
	if Net.me.name == "Rookie":
		Net.me = {name = ROOKIES.pick_random(), helmet = randi() % Pal.CREW.size(), skin = randi() % Pal.SKINS.size(), face = randi() % 1000}
	_build()
	Net.started.connect(func() -> void: show_page(""))
	Net.stopped.connect(func(why: String) -> void:
		show_page("title")
		_note.text = why)
	Net.found.connect(_list_games)
	Style.changed.connect(_build)


func _build() -> void:
	if _root:
		_root.queue_free()
	_pages.clear()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = Ui.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_title_page()
	_options_page()
	_pause_page()
	show_page(_page)


func _new_page(id: String, side: int = Control.PRESET_CENTER_LEFT) -> VBoxContainer:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 430
	c.add_child(p)
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.set_anchors_and_offsets_preset(side, Control.PRESET_MODE_MINSIZE)
	p.offset_left += 40
	p.offset_right += 40
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	_pages[id] = c
	return v


func _title_page() -> void:
	var v: VBoxContainer = _new_page("title")
	v.add_child(Ui.text("Hold the Hose!", 58, Pal.YELLOW))
	v.add_child(Ui.text("The Lindenbrook Volunteer Fire Brigade needs you. All of you.", 15, Pal.SILVER))
	_name = LineEdit.new()
	_name.text = Net.me.name
	_name.max_length = 16
	_name.custom_minimum_size.x = 170
	_name.text_changed.connect(func(s: String) -> void: Net.me.name = s)
	_figure = Ui.button("Helmet", func() -> void:
		Net.me.helmet = (Net.me.helmet + 1) % Pal.CREW.size()
		_paint_figure())
	var skin: Button = Ui.button("Face", func() -> void:
		Net.me.skin = (Net.me.skin + 1) % Pal.SKINS.size()
		Net.me.face = randi() % 1000)
	v.add_child(Ui.row([Ui.text("Name", 18), _name, _figure, skin]))
	_paint_figure()
	v.add_child(Ui.button("Play alone", _go.bind("solo"), Pal.RED))
	v.add_child(Ui.button("Host a game for friends", _go.bind("host"), Pal.RED))
	_address = LineEdit.new()
	_address.text = Settings.address
	_address.placeholder_text = "Address of the host"
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Ui.row([_address, Ui.button("Join", func() -> void: _join(_address.text.strip_edges()))]))
	_games = VBoxContainer.new()
	v.add_child(_games)
	_list_games(Net.games)
	_style_row(v)
	v.add_child(Ui.row([Ui.button("Options", func() -> void: show_page("options")), Ui.button("Quit", func() -> void:
		Settings.save()
		get_tree().quit())]))
	_note = Ui.text("", 16, Pal.PINK)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD
	_note.custom_minimum_size.x = 390
	v.add_child(_note)
	v.add_child(Ui.text("Version %s" % ProjectSettings.get_setting("application/config/version"), 13, Pal.GREY))


func _paint_figure() -> void:
	_figure.add_theme_stylebox_override("normal", Ui.panel(Pal.CREW[Net.me.helmet], 10, 8))
	_figure.add_theme_color_override("font_color", Pal.BLACK)


func _style_row(v: VBoxContainer) -> void:
	v.add_child(Ui.text("Art style: %s" % Style.ABOUT[Style.cur], 14, Pal.SILVER))
	var g := GridContainer.new()
	g.columns = 2
	for k in Style.NAMES.size():
		var b: Button = Ui.button(Style.NAMES[k], func() -> void:
			Style.use(k)
			Settings.save(), Pal.SKY if k == Style.cur else Pal.NAVY)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	if Style.cur != Style.REAL:
		var r: Button = Ui.button("Real fire here, too: %s" % ("on" if Style.extra else "off"), func() -> void:
			Style.extra = not Style.extra
			Style.use(Style.cur)
			Settings.save(), Pal.NAVY)
		g.add_child(r)
	v.add_child(g)


func _options_page() -> void:
	var v: VBoxContainer = _new_page("options")
	v.add_child(Ui.text("Options", 40, Pal.YELLOW))
	v.add_child(Ui.row([Ui.text("Mouse speed", 18), Ui.slider(0.2, 3.0, Settings.mouse, func(x: float) -> void: Settings.mouse = x)]))
	v.add_child(Ui.row([Ui.text("Volume", 18), Ui.slider(0.0, 1.0, Settings.volume, func(x: float) -> void:
		Settings.volume = x
		Snd.master = x)]))
	v.add_child(Ui.button("Full screen: %s" % ("on" if Settings.full else "off"), func() -> void:
		Settings.full = not Settings.full
		Settings.apply()
		_build()))
	_style_row(v)
	v.add_child(Ui.button("Back", func() -> void:
		Settings.save()
		show_page("pause" if Net.playing else "title"), Pal.RED))


func _pause_page() -> void:
	var v: VBoxContainer = _new_page("pause")
	v.add_child(Ui.text("Coffee break", 40, Pal.YELLOW))
	v.add_child(Ui.text("The fire does not take a break.", 15, Pal.SILVER))
	v.add_child(Ui.button("Keep going", func() -> void: show_page(""), Pal.RED))
	v.add_child(Ui.button("Options", func() -> void: show_page("options")))
	if Net.playing and Net.is_host() and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		var own: PackedStringArray = []
		for a: String in IP.get_local_addresses():
			if a.count(".") == 3 and not a.begins_with("127."):
				own.append(a)
		v.add_child(Ui.text("Friends join with: %s" % ", ".join(own), 16, Pal.CYAN))
	v.add_child(Ui.button("Leave the game", func() -> void: Net.stop()))


func _list_games(games: Dictionary) -> void:
	if not is_instance_valid(_games):
		return
	for c: Node in _games.get_children():
		c.queue_free()
	for a: String in games:
		_games.add_child(Ui.button("Join %s (%d playing)" % [games[a].name, games[a].players], _join.bind(a), Pal.GREEN))


func _go(how: String) -> void:
	Settings.save()
	Net.me = Net._clean(Net.me)
	if how == "solo":
		Net.solo()
	else:
		var err: Error = Net.host()
		if err != OK:
			_note.text = "Cannot host: port %d is in use. Is another game open?" % Net.PORT


func _join(address: String) -> void:
	if address == "":
		_note.text = "Type the address of the host, or wait until a game shows up in the list."
		return
	Settings.address = address
	Settings.save()
	Net.me = Net._clean(Net.me)
	_note.text = "Calling %s ..." % address
	if Net.join(address) != OK:
		_note.text = "That address does not work."


func show_page(id: String) -> void:
	if id == "pause" and _page != "pause": # the address line depends on the game
		_page = id
		_build()
		return
	_page = id
	open = id != ""
	for k: String in _pages:
		_pages[k].visible = k == id
	if open:
		var b: Array = _pages[id].find_children("*", "Button", true, false)
		if b.size() > 0 and Keys.pad:
			b[mini(2, b.size() - 1)].grab_focus()
