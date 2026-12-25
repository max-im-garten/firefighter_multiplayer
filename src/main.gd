extends Node
## Starts everything: world, menus, screen. Also reads what stands behind "--" on the command line (used by the tests, see tests/).

var world: World
var hud := Hud.new()
var menu := Menu.new()
var tuning := Tuning.new()
var args: Dictionary = {}
var _orbit: Camera3D
var _time: float = 0.0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	Settings.load_all()
	Settings.apply()
	if World.LEVELS.has(args.get("level", Settings.level)):
		World.choice = args.get("level", Settings.level)
	world = World.new()
	world.name = "World"
	add_child(world)
	_orbit = Camera3D.new()
	_orbit.fov = 60.0
	_orbit.far = 400.0
	add_child(_orbit)
	for n: CanvasLayer in [hud, menu, tuning]:
		n.set("world", world)
		add_child(n)
	Net.started.connect(func() -> void: world.player.cam.make_current())
	Net.want_level.connect(build)
	Net.stopped.connect(func(_why: String) -> void:
		_orbit.make_current()
		world.level.asked(0, "restart", []))
	_orbit.make_current()
	if args.has("script"): # a test takes over
		var code: GDScript = load("res://tests/%s.gd" % args.script)
		if not code or not code.can_instantiate():
			printerr("The test %s does not work" % args.script)
			get_tree().quit(1)
			return
		var t: Node = code.new()
		t.set("main", self)
		add_child(t)


## Builds another level. Only while nobody plays
func build(level: String) -> void:
	if not World.LEVELS.has(level) or world.named == level:
		return
	World.choice = level
	remove_child(world) # at once: the new one gets the same name, and with it the same messages
	world.free()
	world = World.new()
	world.name = "World"
	add_child(world)
	move_child(world, 0)
	for n: CanvasLayer in [hud, menu, tuning]:
		n.set("world", world)
	hud.rewire()


func _process(dt: float) -> void:
	_time += dt
	_orbit.position = Vector3(sin(_time * 0.05 - 0.55) * 15.0 + 2.0, 5.0, 12.0 - cos(_time * 0.05) * 2.0)
	_orbit.look_at(Vector3(4, 3, -7))
	var stop: bool = menu.open or tuning.open or not Net.playing
	world.player.frozen = stop
	if DisplayServer.get_name() != "headless" and not args.has("script"):
		var want: int = Input.MOUSE_MODE_VISIBLE if stop else Input.MOUSE_MODE_CAPTURED
		if Input.mouse_mode != want:
			Input.mouse_mode = want


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("tuning") and Net.playing:
		tuning.toggle()
	elif e.is_action_pressed("menu") and Net.playing:
		if tuning.open:
			tuning.toggle()
		else:
			menu.show_page("" if menu.open else "pause")
