extends "res://tests/shots.gd"
## Takes a short film as single pictures: --out=folder --part=shed|side|team --looks=4 --len=100

func run() -> void:
	w = main.world
	var out: String = main.args.out
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	Net.solo()
	main.menu.show_page("")
	w.player.bot = func(_p: Player, _dt: float) -> void: pass
	Style.use(int(main.args.get("looks", "4")))
	await wait(5)
	w.level.now = 5
	for a in 4:
		w.level.light(a)
	for i in 300:
		w.sim.step(0.1)
	bare()
	var part: String = main.args.part
	w.player.global_position = Vector3(6.6, 0.05, -4.6)
	hose(0, Net.id(), 1, part != "shed")
	mate(2, "Soggy", 1, 1, Vector3(9.8, 0, -7.6), Vector3(16.0, 2.6, -7.4))
	hose(1, 2, 1, part != "shed")
	if part == "team":
		w.player.global_position = Vector3(-14, 0.05, 14)
		hose(0, 3, 2)
		for k in 3:
			mate(3 + k, ["Toast", "Pancake", "Drippy"][k], 3 + k, k, Vector3(1.6 - k * 0.55, 0, -9.0 + k * 0.55), Vector3(7, 20.5, -16.5), 0, 0 if k == 0 else 2 + k)
	w.player.cam.make_current()
	w.player.yaw = -1.40
	w.player.pitch = 0.16
	await wait(170)
	var n: int = int(main.args.get("len", "100"))
	for i in n:
		var t: float = float(i) / n
		if part == "shed": # water on after a moment, then sweep over the flames
			if i == 14:
				w.hoses.list[0].on = true
				w.hoses.list[1].on = true
			w.player.yaw = -1.44 - 0.17 * sin(maxf(0.0, t - 0.15) * 9.0)
			w.player.pitch = 0.17 + 0.09 * sin(maxf(0.0, t - 0.15) * 14.0)
		elif part == "side":
			look(Vector3(6.6 + t * 1.6, 2.0, -10.6 + t * 0.8), Vector3(13.0, 2.3, -6.6))
		else:
			look(Vector3(-4.4 + t * 1.5, 1.4, -5.2), Vector3(3.4, 4.6, -13.0))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [out, part, i], 0.95)
	get_tree().quit()
