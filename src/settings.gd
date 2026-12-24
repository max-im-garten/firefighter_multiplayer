class_name Settings
## What the player has chosen in the options. Saved on this computer.

const FILE: String = "user://settings.cfg"
static var mouse: float = 1.0
static var volume: float = 0.8
static var full: bool = false
static var address: String = ""


static func load_all() -> void:
	var c := ConfigFile.new()
	if c.load(FILE) != OK:
		return
	mouse = clampf(c.get_value("options", "mouse", 1.0), 0.2, 3.0)
	volume = clampf(c.get_value("options", "volume", 0.8), 0.0, 1.0)
	full = c.get_value("options", "full", false)
	address = c.get_value("options", "address", "")
	Net.me = Net._clean(c.get_value("me", "who", Net.me))
	Style.extra = c.get_value("options", "real", false)
	Style.use(c.get_value("options", "style", 0))


static func save() -> void:
	var c := ConfigFile.new()
	c.set_value("options", "mouse", mouse)
	c.set_value("options", "volume", volume)
	c.set_value("options", "full", full)
	c.set_value("options", "address", address)
	c.set_value("options", "style", Style.cur)
	c.set_value("options", "real", Style.extra)
	c.set_value("me", "who", Net.me)
	c.save(FILE)


static func apply() -> void:
	Snd.master = volume
	if DisplayServer.get_name() != "headless":
		var is_full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if is_full != full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
