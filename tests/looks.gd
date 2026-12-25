extends "res://tests/shots.gd"
## Style round 1: six candidates for light, colours and surfaces. Nothing of this is in the game; it is laid over it from outside.
## --look=0..5 --out=folder --views=shed,crew,yard

const LOOKS: Array[Dictionary] = [
	{name = "A", mat = 0, sat = 1.0, val = 1.0, tone = Color.WHITE, pull = 0.0, # today's look
		angle = Vector3(-20, 126, 0), sun = Color("ffc58c"), energy = 1.25, amb = Color("8ea6c8"), amb_e = 0.62, fog = Color("a99a90"), blur = 1.6,
		low = Color(0.80, 0.62, 0.47), mid = Color(0.42, 0.52, 0.62), top = Color(0.16, 0.27, 0.42), cloud = Color(0.88, 0.68, 0.55), glow = Color(1.0, 0.62, 0.30)},
	{name = "B", mat = 1, sat = 0.80, val = 0.98, tone = Color(0.95, 0.72, 0.52), pull = 0.10,
		angle = Vector3(-26, 118, 0), sun = Color("ffcf9e"), energy = 1.25, amb = Color("9aa3bd"), amb_e = 0.66, fog = Color("b3a294"), blur = 2.4,
		low = Color(0.84, 0.68, 0.54), mid = Color(0.55, 0.60, 0.64), top = Color(0.28, 0.36, 0.47), cloud = Color(0.90, 0.75, 0.63), glow = Color(1.0, 0.66, 0.38)},
	{name = "C", mat = 2, sat = 1.12, val = 0.95, tone = Color(1.0, 0.6, 0.35), pull = 0.06,
		angle = Vector3(-11, 138, 0), sun = Color("ff9a52"), energy = 1.65, amb = Color("8a7fb4"), amb_e = 0.62, fog = Color("c07a5c"), blur = 1.6,
		low = Color(1.0, 0.52, 0.24), mid = Color(0.78, 0.42, 0.42), top = Color(0.24, 0.20, 0.42), cloud = Color(1.0, 0.62, 0.45), glow = Color(1.0, 0.55, 0.2), clouds = 0.75, disc = 1.0},
	{name = "D", mat = 5, sat = 0.95, val = 0.92, tone = Color(0.4, 0.55, 0.9), pull = 0.06,
		angle = Vector3(-34, 112, 0), sun = Color("9db8ff"), energy = 0.55, amb = Color("4a5f9c"), amb_e = 0.42, fog = Color("1c2747"), blur = 2.0,
		low = Color(0.13, 0.19, 0.34), mid = Color(0.055, 0.085, 0.20), top = Color(0.02, 0.03, 0.09), cloud = Color(0.12, 0.17, 0.30), glow = Color(0.18, 0.24, 0.4), disc = 1.0, stars = 1.0, night = true},
	{name = "E", mat = 3, sat = 0.68, val = 1.0, tone = Color(0.80, 0.82, 0.80), pull = 0.10,
		angle = Vector3(-52, 100, 0), sun = Color("eef0ee"), energy = 0.50, amb = Color("c3ccd2"), amb_e = 0.72, fog = Color("b4bcbf"), blur = 4.0,
		low = Color(0.76, 0.79, 0.79), mid = Color(0.62, 0.67, 0.70), top = Color(0.47, 0.53, 0.58), cloud = Color(0.68, 0.72, 0.74), glow = Color(0.1, 0.1, 0.1), cover = 0.75, fog_begin = 26.0, fog_end = 110.0},
	{name = "F", mat = 4, sat = 1.22, val = 1.04, tone = Color.WHITE, pull = 0.0,
		angle = Vector3(-50, 142, 0), sun = Color("fff4de"), energy = 1.25, amb = Color("a9c9ee"), amb_e = 0.60, fog = Color("bfe0f2"), blur = 1.0,
		low = Color(0.70, 0.89, 0.97), mid = Color(0.36, 0.69, 0.93), top = Color(0.10, 0.42, 0.80), cloud = Color.WHITE, glow = Color(0.25, 0.22, 0.12), clouds = 0.5},
]

func _ready() -> void:
	put_on(LOOKS[int(main.args.get("look", "0"))])
	super()

func put_on(l: Dictionary) -> void:
	var s := Shader.new()
	s.code = FileAccess.get_file_as_string("res://tests/looks/surface.gdshader.txt").replace("/*MODE*/", "diffuse_lambert_wrap" if l.mat in [1, 3] else "diffuse_burley")
	for n: Node in main.world.find_children("*", "GeometryInstance3D", true, false):
		var m: ShaderMaterial = n.material_override as ShaderMaterial
		if m and (m.shader == Style._surface):
			_change(m, s, l)
	for m: ShaderMaterial in Style._cache.values():
		_change(m, s, l)
	Style._surface = s
	get_tree().node_added.connect(func(n: Node) -> void: # people who come later
		if n is GeometryInstance3D:
			(func() -> void:
				if is_instance_valid(n) and n.material_override is ShaderMaterial and n.material_override.shader == s:
					_change(n.material_override, s, l)).call_deferred())
	Style.sun.rotation_degrees = l.angle
	Style.sun.light_color = l.sun
	Style.sun.light_energy = l.energy
	Style.sun.shadow_blur = l.blur
	Style.env.ambient_light_color = l.amb
	Style.env.ambient_light_energy = l.amb_e
	Style.env.fog_light_color = l.fog
	Style.env.fog_depth_begin = l.get("fog_begin", 45.0)
	Style.env.fog_depth_end = l.get("fog_end", 170.0)
	var sky := ShaderMaterial.new()
	sky.shader = load("res://tests/looks/sky.gdshader")
	for k: String in ["low", "mid", "top", "cloud", "glow"]:
		var c: Color = l[k]
		sky.set_shader_parameter(k, Vector3(c.r, c.g, c.b))
	for k: String in ["clouds", "cover", "disc", "stars"]:
		if l.has(k):
			sky.set_shader_parameter(k, l[k])
	sky.set_shader_parameter("sun_dir", Style.sun.basis.z)
	Style.env.sky.sky_material = sky
	for what: String in Style.ORDER:
		var ms: Array = [Style.fx(what)]
		if what == "haze":
			continue
		for m: ShaderMaterial in ms:
			var dim: float = 0.45 if l.has("night") else 1.0
			m.set_shader_parameter("sun_dir", Style.sun.basis.z)
			m.set_shader_parameter("sun_color", l.sun * (0.85 if what == "water" else dim))
			m.set_shader_parameter("sky_color", l.amb.lerp(l.fog, 0.4) * (1.0 if what == "water" else dim))
	if l.has("cover"): # a grey sky has no single toy clouds
		for c: Node3D in main.world.level.get_children():
			if c.position.y > 20.0:
				c.visible = false
	if l.has("night"):
		for p: Vector3 in [Vector3(-12.5, 3.0, 2.0), Vector3(12.5, 3.0, 12.0)]:
			var lamp := OmniLight3D.new()
			lamp.position = p
			lamp.light_color = Color("ffd08a")
			lamp.light_energy = 2.2
			lamp.omni_range = 13.0
			main.world.add_child(lamp)
		for f: OmniLight3D in main.world.view._lights:
			f.omni_range = 17.0

func _change(m: ShaderMaterial, s: Shader, l: Dictionary) -> void:
	m.shader = s
	for k: String in ["mat", "sat", "val", "pull"]:
		m.set_shader_parameter(k, l[k])
	m.set_shader_parameter("tone", Vector3(l.tone.r, l.tone.g, l.tone.b))
	m.set_shader_parameter("windows", 1.5 if l.has("night") else 0.0)

func no_names() -> void:
	for l: Node in main.world.find_children("*", "Label3D", true, false):
		if l.get_parent() is Figure or l.text == "!" or l.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			l.modulate.a = 0.0
			l.outline_modulate.a = 0.0

func run() -> void:
	seed(11)
	w = main.world
	var out: String = main.args.get("out", "shots/round1")
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	add_child(cam)
	Net.solo()
	main.menu.show_page("")
	w.player.bot = func(_p: Player, _dt: float) -> void: pass
	await wait(5)
	w.level.now = 5
	w.sim.rng.seed = 11
	for a in 4:
		w.level.light(a)
	for i in 330:
		w.sim.step(0.1)
	bare()
	var who: String = LOOKS[int(main.args.get("look", "0"))].name
	for v: String in main.args.get("views", "shed,crew,yard").split(","):
		w.player.yaw = -PI / 2 + 0.12
		w.player.pitch = 0.2
		w.player.global_position = Vector3(6.2, 0.05, -3.4)
		hose(0, Net.id(), 1)
		mate(2, "Soggy", 1, 1, Vector3(9.6, 0, -8.2), Vector3(15.5, 2.8, -7.0))
		hose(1, 2, 1)
		if v == "shed":
			w.player.cam.make_current()
		elif v == "crew": # two firefighters close up, the fire behind them
			w.player.global_position = Vector3(-14, 0.05, 14)
			hose(0, 3, 1)
			mate(3, "Toast", 3, 0, Vector3(8.7, 0, -8.7), Vector3(7.6, 1.6, -11.6))
			w.hoses.list[0].where = Hoses.SHEET
			w.hoses.list[0].on = false
			mate(2, "Soggy", 1, 1, Vector3(9.95, 0, -9.0), Vector3(7.4, 1.4, -11.6))
			w.hoses.list[1].where = Hoses.SHEET
			w.hoses.list[1].on = false
			cam.fov = 46.0
			look(Vector3(7.2, 1.5, -11.5), Vector3(10.0, 1.35, -8.0))
		elif v == "yard":
			w.player.global_position = Vector3(3.4, 0.05, -8.4)
			w.player.yaw = -0.45
			w.player.pitch = 0.9
			hose(0, 3, 2)
			mate(3, "Toast", 3, 0, Vector3(1.6, 0, -8.4), Vector3(7, 20.5, -16.5))
			cam.fov = 62.0
			look(Vector3(-11, 4.6, 12.5), Vector3(2.2, 2.7, -7))
		await wait(110)
		no_names()
		await wait(4)
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, v, who])
	get_tree().quit()
