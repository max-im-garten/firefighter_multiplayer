extends Node
## Contact sheets of the clay volunteer. tools/pic.sh figure 1600x900 --sheet=walk --side=front --out=shots/figure/walk.png
## Sheets: walk, run, sneak, hose, hosedown, push, acts, moods, talk, idle, lie, up, burn, jump, crew, strafe. side: front, side, back, or degrees. --cost measures the time
var main: Node
var stage := Node3D.new()

func _ready() -> void:
	Settings.volume = 0.0
	run.call_deferred()


## A figure, n film pictures after the variables were set
func one(what: Dictionary, n: int = 24, v: Vector3 = Vector3.ZERO, before: Callable = Callable()) -> Figure:
	var f := Figure.new()
	f.face = what.get("face", int(main.args.get("face", "7")))
	stage.add_child(f)
	f.build(what.get("helmet", Pal.CREW[0]), what.get("skin", Pal.SKINS[0]), what.get("look", ""))
	f.set_process(false)
	if before.is_valid():
		before.call(f)
	for k: String in what:
		if k not in ["face", "helmet", "skin", "look"]:
			f.set(k, what[k])
	for i in n:
		f.animate(1.0 / 12.0, v)
	if f.holding:
		var t: Transform3D = People.aim(Vector3.ZERO, 0.0, f.pitch, f.crouch)
		var z: Node3D = Clay.model("nozzle", f)
		z.transform = t
		Clay.add(f, Clay.sausage([t * Vector3(0, 0, 0.44), t * Vector3(0, 0, 0.62), t * Vector3(0.05, 0, 0.8) * Vector3(1, 0.5, 1) + Vector3(0, 0.1, 0.1), Vector3(0.4, 0.06, 0.9), Vector3(0.5, 0.05, 1.8)], 0.05), Vector3.ZERO, Color("3f8fc4"))
	return f


func sheet(name_: String) -> Array[Figure]:
	var l: Array[Figure] = []
	var fwd := Vector3(0, 0, -1)
	match name_:
		"walk":
			for i in 8:
				l.append(one({speed = 4.4}, 24 + i, fwd * 4.4))
		"run":
			for i in 8:
				l.append(one({speed = 6.8}, 24 + i, fwd * 6.8))
		"sneak":
			for i in 8:
				l.append(one({speed = 1.9, crouch = 1.0}, 24 + i, fwd * 1.9))
		"strafe":
			for i in 8:
				l.append(one({speed = 4.4}, 24 + i, Vector3(4.4, 0, 0)))
		"hose":
			for p: float in [-60, -30, 0, 25, 50, 75]:
				l.append(one({holding = true, pitch = deg_to_rad(p)}))
		"hosedown":
			for p: float in [-60, -30, 0, 25, 50, 75]:
				l.append(one({holding = true, crouch = 1.0, pitch = deg_to_rad(p)}))
		"push":
			for i in 6:
				l.append(one({holding = true, push = [0.0, 0.5, 1.0, 1.0, 1.0, 1.0][i], speed = 0.0 if i < 4 else 1.8, pitch = 0.1}, 24 + i, fwd * (0.0 if i < 4 else 1.8)))
		"acts":
			for a: String in ["wave", "cheer", "point", "shrug", "thumb", "salute", "cough", "look", "scratch", "hitch"]:
				l.append(one({act = a}, 13))
		"moods":
			for a: String in ["", "happy", "scared", "angry", "sad", "smug"]:
				l.append(one({mood = a}))
		"talk":
			for i in 8:
				l.append(one({talk = 1.0, look = ["", "theo", "hilda"][i % 3]}, 20 + i))
		"mouths":
			for i in 10:
				var f: Figure = one({look = "theo" if i < 5 else "", helmet = Pal.CREW[1]})
				f._mouth[f._mouth_now].visible = false
				f._mouth[Figure.MOUTHS[i % 5]].visible = true
				l.append(f)
		"begin": # how a gesture starts: --act=wave
			for i in 8:
				var f: Figure = one({}, 10)
				f.act = main.args.get("act", "wave")
				for k in i:
					f.animate(1.0 / 12.0, Vector3.ZERO)
				l.append(f)
		"wet":
			for a: Dictionary in [{wet = 1.0}, {burning = 0.35, look = "theo"}, {burning = 0.35, look = "hilda"}, {wet = 1.0, holding = true}, {holding = true, talk = 1.0}, {holding = true, burning = 1.0}]:
				l.append(one(a))
		"stop":
			for i in 8:
				var f: Figure = one({speed = 6.8}, 24, fwd * 6.8)
				f.speed = 0.0
				for k in i:
					f.animate(1.0 / 12.0, Vector3.ZERO)
				l.append(f)
		"idle":
			for i in 8:
				l.append(one({}, 20 + i * 9))
		"lie":
			for i in 8:
				l.append(one({lying = 1.0}, [1, 2, 3, 4, 5, 7, 12, 15][i]))
		"up":
			for i in 8:
				l.append(one({lying = 0.0}, 1 + i + i / 4, Vector3.ZERO, func(f: Figure) -> void:
					f.lying = 1.0
					for k in 14:
						f.animate(1.0 / 12.0, Vector3.ZERO)))
		"burn":
			for i in 8:
				l.append(one({burning = 1.0, speed = 6.0}, 14 + i * 3, fwd * 6.0))
		"jump":
			for i in 8:
				var f: Figure = one({}, 0)
				for k in i + 1:
					f.animate(1.0 / 12.0, Vector3(0, [4.0, 3.0, 1.5, -1.5, -3.0, -4.0, 0.0, 0.0][k], 0))
				f.set_meta("y", [0.2, 0.45, 0.6, 0.5, 0.3, 0.0, 0.0, 0.0][i])
				l.append(f)
		"crew":
			for i in 8:
				l.append(one({face = i * 131 + int(main.args.get("face", "7")), helmet = Pal.CREW[i], skin = Pal.SKINS[i % 4]}))
			l.append(one({look = "theo", helmet = Pal.CREW[5]}))
			l.append(one({look = "hilda"}))
	return l


func run() -> void:
	main.menu.show_page("")
	main.hud.visible = false
	main.world.visible = false
	main.world.player.bot = func(_p: Player, _dt: float) -> void: pass
	main.world.player.global_position = Vector3(0, 0, 60)
	main.hud.visible = false
	add_child(stage)
	stage.position = Vector3(-60, 0, 30)
	if main.args.has("cost"):
		cost()
		return
	RenderingServer.render_loop_enabled = false
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(60, 60)
	floor_.material_override = Clay.mat({col = Color("8f8a86"), corners = false})
	stage.add_child(floor_)
	for i in 3:
		await get_tree().process_frame
	var side: String = main.args.get("side", "front")
	var turn: float = deg_to_rad({front = 180.0, side = 90.0, back = 0.0}.get(side, float(side)))
	var l: Array[Figure] = sheet(main.args.get("sheet", "walk"))
	var pick: String = main.args.get("only", "")
	if pick != "":
		for i in range(l.size() - 1, -1, -1):
			if str(i) not in pick.split(","):
				l[i].free()
				l.remove_at(i)
	var cols: int = int(main.args.get("cols", str(mini(l.size(), 4 if l.size() > 6 else 3) if l.size() < 9 else 5)))
	var rows: int = ceili(float(l.size()) / cols)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var dx: float = float(main.args.get("dx", "1.75"))
	var tall: float = float(main.args.get("tall", "2.25"))
	var ratio: float = get_viewport().get_visible_rect().size.x / get_viewport().get_visible_rect().size.y
	cam.size = maxf(rows * tall, cols * dx / ratio)
	# rows stand behind each other and higher: every row has its own floor
	for i in l.size():
		var r: int = i / cols
		l[i].position = Vector3((i % cols - (cols - 1) * 0.5) * dx, (rows - 1 - r) * tall + l[i].get_meta("y", 0.0), -r * 0.0)
		l[i].rotation.y = turn
		if r < rows - 1:
			Clay.add(stage, Clay.slab(Vector3(dx * cols, 0.08, 1.6), 0.03, 0.0), Vector3(0, (rows - 1 - r) * tall - 0.04, 0), Color("8f8a86"))
	var mid := Vector3(0, rows * tall * 0.5 - 0.12, 0)
	cam.position = mid + Vector3(0, 1.6, 12)
	cam.look_at(stage.position + mid)
	if main.args.has("zoom"): # x,y,size in the plane of the figures
		var z: PackedStringArray = main.args.zoom.split(",")
		cam.position += Vector3(float(z[0]), float(z[1]) - mid.y, 0)
		cam.size = float(z[2])
	cam.make_current()
	main.hud.visible = false
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out: String = main.args.get("out", "shots/figure/%s_%s.png" % [main.args.get("sheet", "walk"), side])
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()


## How long one figure needs for one film picture, and how many triangles it shows
func cost() -> void:
	for dt: float in [0.004, 1.0 / 60, 1.0 / 12, 0.25]: # nothing flies away, whatever the speed of the pictures
		var f: Figure = one({}, 1)
		for i in 400:
			f.speed = [0.0, 4.4, 6.8, 0.0][i / 50 % 4]
			f.holding = i % 170 > 110
			f.push = 1.0
			f.pitch = sin(i * 0.05)
			f.lying = 1.0 if i % 210 > 190 else 0.0
			f.burning = 1.0 if i % 130 > 100 else 0.0
			f.act = ["", "wave", "cheer", "point", "shrug", "thumb", "salute", "cough", "look", "scratch", "hitch"][i / 23 % 11]
			f.animate(dt, Vector3(0, sin(i) * 3.0, -f.speed))
			for b in f._bones.get_bone_count():
				var p: Vector3 = f._bones.get_bone_pose_position(b)
				if not p.is_finite() or p.length() > 3.0:
					printerr("FAIL: bone %s at %v with dt %.3f, picture %d" % [f._bones.get_bone_name(b), p, dt, i])
					get_tree().quit(1)
					return
	for what: Dictionary in [{}, {speed = 4.4}, {holding = true, push = 1.0}, {burning = 1.0, speed = 6.0}, {lying = 1.0}]:
		var f: Figure = one(what, 10)
		var t: int = Time.get_ticks_usec()
		for i in 600:
			f.animate(1.0 / 12.0, Vector3(0, 0, -4))
		var us: float = (Time.get_ticks_usec() - t) / 600.0
		var tris: int = 0
		var parts: int = 0
		for m: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
			if m.is_visible_in_tree() or (m.visible and not f.is_visible_in_tree()):
				parts += m.mesh.get_surface_count()
				for s in m.mesh.get_surface_count():
					tris += m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
		print("%s: %.3f ms, %d triangles, %d surfaces" % [what, us / 1000.0, tris, parts])
	get_tree().quit()
