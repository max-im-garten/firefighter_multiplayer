extends Node
## Takes pictures: --out=folder --looks=0,1,2,3 --views=shed,team,towers,first
## The other players are pretend ones.
var main: Node
var w: World
var cam: Camera3D

func _ready() -> void:
	Settings.volume = 0.0
	main.menu._note.text = ""
	run.call_deferred()

func wait(n: int) -> void:
	RenderingServer.render_loop_enabled = false # only the last pictures have to be drawn, that saves a lot of time
	for i in n:
		if i == n - 3:
			RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true

func mate(id: int, who: String, helmet: int, skin: int, pos: Vector3, look: Vector3, flags: int = 0, brace: int = 0, speed: float = 0.0) -> void:
	if not Net.crew.has(id):
		Net.crew[id] = {name = who, helmet = helmet, skin = skin, face = id * 7}
		Net.crew_changed.emit()
	var d: Vector3 = look - pos - Vector3.UP * 1.4
	w.people.got(id, PackedFloat32Array([pos.x, pos.y, pos.z, atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()), speed, flags, -1, 0, brace]))

func hose(i: int, by: int, flow: int, on: bool = true) -> void:
	var h: Hoses.Hose = w.hoses.list[i]
	h.where = Hoses.HAND
	h.by = by
	h.port = i
	h.flow = flow
	h.on = on
	h.rope.clear()

## Without texts
func bare() -> void:
	main.hud.set_process(false)
	main.hud.visible = false

func look(from: Vector3, to: Vector3) -> void:
	cam.position = from
	cam.look_at(to)
	cam.make_current()

func run() -> void:
	w = main.world
	var out: String = main.args.get("out", "shots")
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	var views: PackedStringArray = main.args.get("views", "title,shed,team,towers").split(",")
	var looks: PackedStringArray = main.args.get("looks", "0,1,2,3").split(",")
	if "title" in views:
		for s: String in looks:
			Style.use(int(s))
			await wait(8)
			save(out, "title", s)
	Net.solo()
	main.menu.show_page("")
	w.player.bot = func(_p: Player, _dt: float) -> void: pass
	await wait(3)
	w.level.now = 5
	for a in 4:
		w.level.light(a)
	for i in int(main.args.get("burn", "330")):
		w.sim.step(0.1)
	# you and Soggy fight the shed, Toast is on fire
	w.player.global_position = Vector3(6.2, 0.05, -3.4)
	w.player.yaw = -PI / 2 + 0.12
	w.player.pitch = 0.2
	hose(0, Net.id(), 1)
	mate(2, "Soggy", 1, 1, Vector3(9.6, 0, -8.2), Vector3(15.5, 2.8, -7.0))
	hose(1, 2, 1)
	mate(3, "Toast", 3, 0, Vector3(9.4, 0, -1.4), Vector3(4, 1.4, 6), People.BURNING, 0, 6.0)
	await wait(30)
	for v: String in views:
		if v == "title":
			continue
		if v == "team": # three people hold one hose with full water
			w.player.global_position = Vector3(-14, 0.05, 14)
			hose(0, 3, 2)
			mate(3, "Toast", 3, 0, Vector3(1.6, 0, -9.0), Vector3(7, 20.5, -16.5))
			mate(4, "Pancake", 4, 2, Vector3(1.05, 0, -8.45), Vector3(7, 20, -16.5), 0, 3)
			mate(5, "Drippy", 2, 3, Vector3(0.5, 0, -7.9), Vector3(7, 20, -16.5), 0, 4)
			look(Vector3(-3.6, 1.5, -5.6), Vector3(3.2, 3.6, -13.0))
			await wait(30)
		elif v == "towers":
			look(Vector3(-10, 4.5, 12.0), Vector3(2.5, 3.2, -8))
			bare()
		elif v == "fire": # close to the flames
			look(Vector3(10.0, 1.5, -4.6), Vector3(15.5, 2.0, -7.6))
			bare()
		elif v == "jet": # from the side: the whole way of the water
			mate(3, "Toast", 3, 0, Vector3(3, 0, 4), Vector3(4, 1.4, 6))
			look(Vector3(6.8, 1.9, -11.8), Vector3(11.6, 1.5, -5.2))
			bare()
		elif v == "puddle": # full water on the ground
			w.player.global_position = Vector3(0, 0.05, 2)
			w.player.yaw = 0.0
			w.player.pitch = -0.2
			hose(0, Net.id(), 2)
			w.player.cam.make_current()
			bare()
			await wait(120)
			print("puddles ", w.puddles._p.size(), " ", w.puddles._p.slice(0, 3), w.puddles._n.slice(0, 5))
		elif v == "shed":
			w.player.cam.make_current()
		for s: String in looks:
			Style.use(int(s))
			await wait(int(main.args.get("wait", "9")))
			save(out, v, s)
	get_tree().quit()

func save(out: String, v: String, s: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s/%s_%s%s.png" % [out, v, s, "r" if Style.extra else ""])
	print(v, " ", s)
