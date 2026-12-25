extends "res://tests/shots.gd"
## A short film of the clay stage as single pictures: --out=folder --part=moves|walk|hose|fire|water|snake --len=120. tools/film.sh does it all.
var out: String
var part: String
var n: int = 0
var b: Bot ## kept here, or it is thrown away while it still plays

func shot(frames: int, each: Callable = Callable()) -> void:
	for i in frames:
		if each:
			each.call(float(i) / frames)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [out, part, n], 0.94)
		n += 1

func run() -> void:
	w = main.world
	out = main.args.out
	part = main.args.part
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	Net.solo()
	main.menu.show_page("")
	bare()
	var p: Player = w.player
	p.bot = func(_p: Player, _dt: float) -> void: pass
	await wait(5)
	await call({hose = "hose_part"}.get(part, part))
	get_tree().quit()

func moves() -> void:
	var l: Level = w.level
	var at: Vector3 = l.actor.global_position
	for m: String in ["waves", "talks", "shrugs", "full water kicks", "trousers on fire", "falls over", "cheers"]:
		l.move = l.MOVES.find(m)
		await wait(4 if m in ["falls over"] else 12)
		var side: float = 1.0 if m != "full water kicks" else 0.75
		await shot(50 if m == "falls over" else 28, func(t: float) -> void:
			var d: Vector3 = Basis(Vector3.UP, l.actor.global_rotation.y + side * 0.5 + t * 0.1) * Vector3(0, 0, -2.5)
			look(at + d + Vector3.UP * 1.0, at + Vector3.UP * 0.75))

## A row of friends walks and runs past
func walk() -> void:
	for k in 4:
		mate(2 + k, "", k, k, Vector3(-6 - k * 1.3, 0, 3.2), Vector3(20, 1.4, 3.2))
	await wait(3)
	await shot(110, func(t: float) -> void:
		for k in 4:
			var x: float = -6.0 - k * 1.3 + (t * 110.0 / 24.0) * 3.6
			mate(2 + k, "", k, k, Vector3(x, 0, 3.2), Vector3(x + 9, 1.4, 3.2), 0, 0, 3.6)
		look(Vector3(-3.5 + t * 10.0, 1.2, 8.0), Vector3(-4.0 + t * 12.0, 0.8, 3.2)))

## Connect the hose, the water runs through, walk the slalom
func hose_part() -> void:
	b = Bot.new(w.player)
	w.player.global_position = Vector3(-4.6, 0.05, 1.6)
	w.player.view = 1
	hose(0, Net.id(), 1, false)
	w.player.global_position = Vector3(-5.6, 0.05, 1.6)
	b.go(Vector3(-4.7, 0, -1.6))
	await wait(3)
	var way: Array[Vector3] = [Vector3(-5.6, 0, -4.4), Vector3(-7.2, 0, -7.0), Vector3(-5.2, 0, -8.6), Vector3(-5.0, 0, -11.6)]
	await shot(170, func(_t: float) -> void:
		if b.there(0.7) and not way.is_empty():
			b.go(way.pop_front())
		var q: Vector3 = w.player.global_position
		look(Vector3(-0.8, 4.2, lerpf(4.5, q.z + 5.0, 0.7)), q.lerp(Vector3(-6, 0, -1), 0.35) + Vector3.UP * 0.4))

## Out of your own eyes: burning stands, then water
func fire() -> void:
	for a in [0, 1, 2]:
		w.level.light(a)
	for i in 160:
		w.sim.step(0.1)
	w.player.global_position = Vector3(-1.4, 0.05, 1.6)
	w.player.yaw = 0.35
	hose(0, Net.id(), 1, false)
	b = Bot.new(w.player)
	b.look_at = Vector3(-3.9, 1.0, -3.4)
	await wait(110)
	b.look_at = null
	await shot(150, func(t: float) -> void:
		w.hoses.list[0].on = t > 0.08
		if t > 0.06:
			b.fight(0 if w.sim.count(0)[0] > 1 else 1 if w.sim.count(1)[0] > 1 else 2, 1, 1.0 / 24.0))


## The shed burns, two friends fight it
func shed() -> void:
	w.level.light(4)
	for i in 330:
		w.sim.step(0.1)
	hose(0, 2, 1, false)
	hose(1, 3, 1, false)
	mate(2, "", 1, 1, Vector3(-1.9, 0, -7.4), Vector3(0.8, 2.2, -14))
	mate(3, "", 0, 0, Vector3(1.6, 0, -7.0), Vector3(0.6, 1.4, -14))
	await wait(100)
	await shot(130, func(t: float) -> void:
		for k in 2:
			w.hoses.list[k].on = t > 0.12
		mate(2, "", 1, 1, Vector3(-1.9, 0, -7.4), Vector3(0.8 + sin(t * 9.0) * 1.6, 2.4, -14))
		mate(3, "", 0, 0, Vector3(1.6, 0, -7.0), Vector3(0.6 + sin(t * 8.0 + 2.0) * 1.4, 1.3, -14))
		look(Vector3(0.9 - t * 1.2, 1.9, -2.6 - t * 1.2), Vector3(0.1, 1.5, -10.5)))

## The jet washes away cans, ball and duck
func water() -> void:
	w.player.global_position = Vector3(5.6, 0.05, -1.6)
	hose(0, Net.id(), 1, false)
	var aim: Array[Vector3] = [w.level.props[0].global_position, w.level.props[6].global_position, w.level.props[7].global_position]
	b = Bot.new(w.player)
	b.look_at = aim[0]
	await wait(90)
	await shot(130, func(t: float) -> void:
		w.hoses.list[0].on = t > 0.1
		b.look_at = aim[0 if t < 0.45 else 1 if t < 0.75 else 2] + Vector3(sin(t * 40.0) * 0.35, 0.55 if t < 0.75 else 0.35, 0))

## Somebody stands on the hose, then the loose hose goes wild
func snake() -> void:
	w.player.global_position = Vector3(0, 0.05, 20)
	hose(0, 2, 2)
	mate(2, "", 1, 2, Vector3(1.6, 0, 2.4), Vector3(9, 1.2, 3.4))
	mate(3, "", 0, 0, Vector3(-1.6, 0, 4.0), Vector3(-1.6, 1.4, 9.0))
	await wait(100)
	var h: Hoses.Hose = w.hoses.list[0]
	await shot(66, func(t: float) -> void:
		var on: Vector3 = h.rope.pts[int(h.rope.pts.size() * 0.6)]
		w.people.got(3, PackedFloat32Array([on.x, 0, on.z, PI, 0, 0.0, 0, 0 if t > 0.15 and t < 0.8 else -1, 0, 0]))
		look(Vector3(-0.6, 1.0, 6.4), Vector3(-0.8, 0.6, 2.4)))
	h.where = Hoses.GROUND
	h.by = 0
	h.pos = Vector3(1.6, 0.4, 2.0)
	mate(2, "", 1, 2, Vector3(4.4, 0, 0.6), Vector3(0, 0.4, 3), 0, 0, 5.0)
	await shot(80, func(t: float) -> void: look(Vector3(0.6, 2.2, 10.6), Vector3(-0.4, 0.7, 2.0)))
