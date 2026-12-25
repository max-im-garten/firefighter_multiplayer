extends Node3D
## The hose on the test bench, far away from everything else.
## Numbers, exit code 1 if something is wrong:  godot --headless --path . --fixed-fps 60 -- --script=hose_lab --level=hose
## Pictures in shots/hose/:  tools/pic.sh hose_lab 1280x720 --level=hose --pics=post,step   (or --pics=all)
var O := Vector3(300, 0, 300)
const PICS: Array[String] = ["curves", "post", "edge", "balloon", "wave", "snake", "cross", "held", "tight", "steps", "coil", "mine", "slalom"]
var main: Node
var w: World
var fails: int = 0
var solids: Array[Array] = [] ## boxes: middle and half size
var cam: Camera3D

func check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	fails += 0 if ok else 1

func _ready() -> void:
	Settings.volume = 0.0
	if not main.args.has("pics"):
		get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(1))
	run.call_deferred()

func box(size: Vector3, at: Vector3, color: Color = Color("c58d52")) -> void:
	if size.x < 50.0:
		Clay.add(self, Clay.slab(size, 0.03, 0.004), O + at, color)
	else:
		Clay.add(self, Clay.slab(size, 0.03, 0.0), O + at, color, Vector3.ZERO, false, {skin_size = 3.0})
	Geo.wall(self, size, O + at)
	solids.append([O + at, size * 0.5])

func build() -> void:
	box(Vector3(80, 1, 80), Vector3(0, -0.5, 0), Color("c9a05f"))
	box(Vector3(0.2, 2.0, 0.2), Vector3(3, 1.0, 0), Color("c8372b")) # thin post
	box(Vector3(0.2, 2.0, 0.2), Vector3(6, 1.0, 2.5), Color("c8372b"))
	for k in 4: # steps up to a platform
		box(Vector3(0.4, 0.25 * (k + 1), 2.0), Vector3(-4 - k * 0.4, 0.125 * (k + 1), -4), Color("9a8f86"))
	box(Vector3(3.0, 1.0, 2.0), Vector3(-6.9, 0.5, -4), Color("9a8f86"))
	box(Vector3(1.0, 0.8, 0.3), Vector3(5, 0.4, -5), Color("3a5684")) # narrow gap of 0.3 m
	box(Vector3(1.0, 0.8, 0.3), Vector3(5, 0.4, -5.6), Color("3a5684"))

func rope() -> Rope:
	var r := Rope.new()
	add_child(r)
	r.others.append(r)
	r.front = 1000.0
	return r

## Moves the loose end along these points. Returns the longest stretch
func walk(r: Rope, a: Vector3, out: Vector3, way: Array, speed: float = 4.0, held: bool = true) -> Dictionary:
	var end: Vector3 = way[0]
	var res: Dictionary = {stretch = 0.0, inside = 0.0, cross = 0, ms = 0.0, worst = 0.0, ticks = 0, over = 0.0, jump = 0.0}
	for k in range(1, way.size()):
		while end.distance_to(way[k]) > 0.001:
			var d: Vector3 = way[k] - end
			end = end.move_toward(way[k], speed / 60.0)
			var t: int = Time.get_ticks_usec()
			r.update(O + a, out, O + end, 1.0 / 60.0, Vector3(-d.x, -0.35, -d.z).normalized(), held)
			var ms: float = (Time.get_ticks_usec() - t) / 1000.0
			res.ms += ms
			res.worst = maxf(res.worst, ms)
			res.ticks += 1
			look_at_it(r, res)
			await get_tree().physics_frame
	res.ms /= maxf(res.ticks, 1.0)
	return res

func rest(r: Rope, sec: float, back: Vector3 = Vector3.DOWN, held: bool = true) -> void:
	for i in int(sec * 60.0):
		r.update(r.pts[0], (r.pts[1] - r.pts[0]).normalized(), r.pts[-1], 1.0 / 60.0, back, held)
		await get_tree().physics_frame

func inside(p: Vector3, more: float = 0.0) -> float:
	var deep: float = 0.0
	for s: Array in solids:
		var q: Vector3 = s[1] + Vector3.ONE * more - (p - s[0]).abs()
		deep = maxf(deep, minf(q.x, minf(q.y, q.z)))
	return deep

func look_at_it(r: Rope, res: Dictionary) -> void:
	var n: int = r.pts.size()
	for i in range(2, n - 2): # the ends are led by the hand, they may go through things
		var p: Vector3 = r.pts[i]
		res.inside = maxf(res.inside, inside(p))
		for k in 3:
			if inside(p.lerp(r.pts[i + 1], 0.25 + k * 0.25)) > 0.03:
				res.cross += 1
				if res.cross < 4:
					print("    cuts: point %d of %d, %s to %s, touching %s %s mid %s" % [i, n, p - O, r.pts[i + 1] - O, r._n1[i], r._n2[i], r._nm[i]])
				break
		res.jump = maxf(res.jump, p.distance_to(r.old[i]) if i < r.old.size() else 0.0)
		var long: float = p.distance_to(r.pts[i + 1]) / Rope.SEG
		if long > 1.35 and long > res.stretch + 0.03:
			print("    stretched %.2f: point %d of %d (awake %d to %d) at %s, tick %d" % [long, i, n, r._lo, r._hi, p - O, res.ticks])
		res.stretch = maxf(res.stretch, long)
	res.over = maxf(res.over, r.over)
	res.long = r.length()

func motion(r: Rope, sec: float) -> float:
	var from: PackedVector3Array = r.pts.duplicate()
	await rest(r, sec)
	var far: float = 0.0
	for i in mini(from.size(), r.pts.size()):
		far = maxf(far, from[i].distance_to(r.pts[i]))
	if far / sec > 0.002:
		for i in from.size():
			if from[i].distance_to(r.pts[i]) > 0.002:
				print("    point %d of %d moves %s, %s" % [i, from.size(), from[i] - r.pts[i], from[i] - O])
	return far / sec

func say(what: String, res: Dictionary) -> void:
	print("  %-22s out %.1f m  stretch %.2f  inside %.3f m  cutting %d  fastest %.2f m  %.2f ms (worst %.2f)" % [what, res.long, res.stretch, res.inside, res.cross, res.jump, res.ms, res.worst])

func run() -> void:
	Net.solo()
	w = main.world
	w.player.bot = func(_p: Player, _dt: float) -> void: pass
	w.player.global_position = Vector3(0, 0.1, 30)
	if main.args.has("pics"):
		O = Vector3(20, 14, 20) # the drops are only drawn near the middle of the world
	if w.named != "stage":
		build()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if main.args.has("pics"):
		await pictures()
	else:
		await numbers()
		print("%d problems" % fails)
	get_tree().quit(mini(fails, 1))

func numbers() -> void:
	var h: float = 1.1 # the hand
	var a := Vector3(-3, 0.7, 3)
	var out := Vector3(1, 0, 0)
	# around the post, through the gap, back
	var r: Rope = rope()
	var res: Dictionary = await walk(r, a, out, [Vector3(-2, h, 3), Vector3(1.5, h, 1.5), Vector3(4, h, 0.8), Vector3(3.6, h, -1.5), Vector3(0, h, -2.0), Vector3(-1, h, 1)])
	say("around a post", res)
	var all: Array[Dictionary] = [res]
	await rest(r, 3.0)
	var crawl: float = await motion(r, 2.0)
	check(crawl < 0.002, "lies still after 3 s: %.4f m/s, asleep: %s" % [crawl, r.asleep()])
	# pull everything tight
	res = await walk(r, a, out, [r.pts[-1] - O, Vector3(-9, h, 9), Vector3(-20, h, 6), Vector3(-25, h, 0)])
	say("all out and tight", res)
	all.append(res)
	check(r.pull.length() > 0.05, "all 26 m out: it holds back, pull %.2f, missing %.2f m, length %.1f m" % [r.pull.length(), r.over, r.length()])
	r.queue_free()
	# tight around the post: the way is longer than the straight line
	r = rope()
	res = await walk(r, a, out, [Vector3(-2, h, 3), Vector3(6, h, 3), Vector3(6, h, -3), Vector3(-10, h, -1.5), Vector3(-19, h, -1.5)])
	say("tight around a post", res)
	all.append(res)
	var near: float = 99.0
	for p in r.pts:
		near = minf(near, Vector2(p.x - O.x - 3, p.z - O.z).length())
	print("  length out %.1f m, straight line %.1f m, gap to the post %.2f m, pull %.2f" % [r.length(), r.pts[0].distance_to(r.pts[-1]), near, r.pull.length()])
	r.queue_free()
	# over the platform and down again
	r = rope()
	res = await walk(r, a, out, [Vector3(-2, h, 3), Vector3(-2, h, -4), Vector3(-3.6, h, -4), Vector3(-5.6, h + 1, -4), Vector3(-8, h + 1, -4), Vector3(-8.8, h + 0.8, -4), Vector3(-9.2, h, -4), Vector3(-12, h, -4)])
	say("over the platform", res)
	all.append(res)
	await rest(r, 3.0)
	crawl = await motion(r, 2.0)
	var high: int = 0
	for p in r.pts:
		if p.y > 1.0 and p.x < O.x - 5.4 and p.x > O.x - 8.4:
			high += 1
	check(high > 6 and crawl < 0.003, "lies on the platform (%d points) and hangs down: %.4f m/s" % [high, crawl])
	r.queue_free()
	# through the gap
	r = rope()
	res = await walk(r, a, out, [Vector3(-2, h, 3), Vector3(2, h, -5.3), Vector3(8, h, -5.3), Vector3(8, h, 0)])
	say("through the gap", res)
	all.append(res)
	# back the same way: the hose goes back in
	var long: float = r.length()
	res = await walk(r, a, out, [Vector3(8, h, 0), Vector3(8, h, -5.3), Vector3(2, h, -5.3), Vector3(-1, h, 2)])
	say("back again", res)
	all.append(res)
	check(r.length() < long * 0.55, "reels in: from %.1f m to %.1f m" % [long, r.length()])
	r.queue_free()
	for x: Dictionary in all:
		check(x.inside < 0.02 and x.cross == 0 and x.stretch < 2.0 and x.jump < 0.7, "not inside things, does not cut corners, does not stretch: %.3f m, %d, %.2f" % [x.inside, x.cross, x.stretch])
	# three hoses, all out, all dragged at the same time
	var three: Array[Rope] = []
	for k in 3:
		r = rope()
		r.others.assign(three + [r])
		three.append(r)
	var ms: Array[float] = [0.0, 0.0, 0.0]
	var top: float = 0.0
	var awake: int = 0
	var ticks: int = 60 * 14
	for i in ticks:
		var t: float = i / 60.0
		for k in 3:
			var x: float = minf(t * 4.0, 23.0)
			var b := Vector3(x - 3.0, h, 12.0 + k * 1.0 + sin(t * 0.9 + k) * 5.0)
			var t0: int = Time.get_ticks_usec()
			three[k].update(O + Vector3(-3, 0.7, 12 + k * 0.6), out, O + b, 1.0 / 60.0, Vector3(-1, -0.4, 0).normalized())
			var d: float = (Time.get_ticks_usec() - t0) / 1000.0
			if t > 6.0:
				ms[k] += d / (ticks - 360)
				top = maxf(top, d)
				awake += maxi(0, three[k]._hi - three[k]._lo + 1)
		await get_tree().physics_frame
	print("  three hoses, all out (%.0f, %.0f, %.0f m), dragged: %.2f, %.2f, %.2f ms per tick, worst %.2f, %.0f points awake" % [three[0].length(), three[1].length(), three[2].length(), ms[0], ms[1], ms[2], top, awake / 3.0 / (ticks - 360)])
	check(maxf(ms[0], maxf(ms[1], ms[2])) < 1.0, "under 1 ms for each hose")
	for k in 3:
		await rest(three[k], 1.0)
	var t1: int = Time.get_ticks_usec()
	for i in 200:
		three[0].update(three[0].pts[0], out, three[0].pts[-1], 1.0 / 60.0)
	print("  asleep: %.3f ms" % ((Time.get_ticks_usec() - t1) / 200000.0))
	t1 = Time.get_ticks_usec()
	for i in 200:
		three[0]._dirty = true
		three[0].draw(three[0].pts[-1])
	var dms: float = (Time.get_ticks_usec() - t1) / 200000.0
	check(dms < 0.3, "drawing: %.3f ms of script" % dms)
	for x in three:
		x.queue_free()
	# the wave, in the real game
	var hs: Hoses = w.hoses
	hs.ask(1, "take", [0])
	hs.ask(1, "connect", [0, 1])
	hs.ask(1, "water", [0, true])
	var q: Hoses.Hose = hs.list[0]
	q.rope.start(w.level.port(1).origin, hs.nozzle(q).origin)
	var dry: bool = hs.flow_of(q).is_empty()
	var t2: float = 0.0
	var came: float = -1.0
	while hs.flow_of(q).is_empty() and t2 < 8.0:
		t2 += 1.0 / 60.0
		if came < 0.0 and q.there >= 0.0:
			came = t2
		await get_tree().physics_frame
	check(dry and absf(came - q.rope.length() / Tune.wave) < 0.4 and t2 < came + 1.2, "the water needs %.2f s for %.1f m, then the nozzle coughs, water after %.2f s" % [came, q.rope.length(), t2])

# ---------- pictures ----------

func see(name_: String, from: Vector3, to: Vector3, fov: float = 45.0) -> void:
	cam.position = O + from
	cam.look_at(O + to)
	cam.fov = fov
	cam.make_current()
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("shots/hose/%s.png" % name_)
	print(name_)
	RenderingServer.render_loop_enabled = false

func shown(r: Rope, what: Dictionary = {}) -> void:
	for k: String in what:
		r.say(k, what[k])
	r.draw(r.pts[-1])

func pictures() -> void:
	DirAccess.make_dir_recursive_absolute("shots/hose")
	cam = Camera3D.new()
	add_child(cam)
	main.menu.show_page("")
	main.hud.visible = false
	main.hud.set_process(false)
	w.hoses.set_process(false)
	RenderingServer.render_loop_enabled = false
	var want: PackedStringArray = main.args.pics.split(",")
	var h: float = 1.1
	var a := Vector3(-3, 0.7, 3)
	var out := Vector3(1, 0, 0)
	for v: String in PICS:
		if not (v in want or "all" in want):
			continue
		var r: Rope = rope()
		var nozzle: Node3D
		var bot: Bot
		match v:
			"curves":
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(2, h, 4), Vector3(3, h, 7), Vector3(-1, h, 7.5), Vector3(-2, h, 9.5), Vector3(3, h, 10)])
				await rest(r, 1.0)
				shown(r)
				await see("curves_side", Vector3(1.5, 1.8, 13.5), Vector3(0.5, 0.2, 7.5))
				await see("curves_top", Vector3(0.5, 10, 6.6), Vector3(0.5, 0, 6.5))
				await see("curves_near", Vector3(2.6, 0.7, 6.9), Vector3(1.2, 0.05, 7.6))
			"post":
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(1.5, h, 1.5), Vector3(4, h, 0.8), Vector3(3.6, h, -1.5), Vector3(-1, h, -2.0)])
				await rest(r, 1.0)
				shown(r)
				await see("post_side", Vector3(4.6, 1.2, 2.4), Vector3(2.4, 0.2, 0.2))
				await see("post_top", Vector3(1.5, 9, 0.3), Vector3(1.5, 0, 0.2))
			"tight":
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(6, h, 3), Vector3(6, h, -3), Vector3(-10, h, -1.5), Vector3(-19, h, -1.5)])
				shown(r)
				await see("tight_side", Vector3(5.0, 1.3, 1.6), Vector3(2.6, 0.3, 0))
				await see("tight_top", Vector3(-1, 14, 0.6), Vector3(-1, 0, 0.5))
			"edge", "steps":
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(-2, h, -4), Vector3(-3.6, h, -4), Vector3(-5.6, h + 1, -4), Vector3(-8, h + 1, -4), Vector3(-8.8, h + 0.8, -4), Vector3(-9.2, h, -4), Vector3(-12, h, -2.5), Vector3(-13, h, 1)])
				await rest(r, 1.0)
				shown(r)
				if v == "edge":
					await see("edge_side", Vector3(-11.2, 1.9, -1.2), Vector3(-8.8, 0.4, -4))
				else:
					await see("steps_side", Vector3(-3.0, 1.9, -0.8), Vector3(-4.8, 0.5, -4))
			"balloon":
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(2, h, 4), Vector3(4, h, 7), Vector3(9, h, 8)])
				await rest(r, 1.0)
				for k: Array in [["balloon_small", 1.0], ["balloon_big", 3.0]]:
					var s: float = 7.0
					shown(r, {foot = s, balloon = Vector2(s - 0.20 - 0.1 * sqrt(k[1]), k[1]), flow = 0.0})
					var p: Vector3 = r.pts[int(s / Rope.SEG)] - O
					await see(k[0], p + Vector3(1.9, 0.9, -0.6), p + Vector3(-0.1, 0.15, -0.1))
				shown(r, {foot = -9.0, balloon = Vector2(6.0, 3.0), flow = 1.0})
				await see("bulge_flow", Vector3(4.5, 1.5, 9.0), Vector3(2.6, 0.1, 5.6))
			"wave":
				r.front = 0.0
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(2, h, 4), Vector3(3, h, 7), Vector3(-1, h, 7.5), Vector3(-2, h, 9.5), Vector3(3, h, 10)])
				await rest(r, 0.5)
				shown(r, {front = 0.0})
				await see("wave_0", Vector3(1.5, 1.8, 13.5), Vector3(0.5, 0.2, 7.5))
				await see("wave_flat", Vector3(2.6, 0.7, 6.9), Vector3(1.2, 0.05, 7.6))
				for i in 48:
					r.shake(r.front - 0.2, r.front + 0.03, 0.013)
					r.limp = 0.5
					r.front += Tune.wave / 60.0
					await rest(r, 0.0167)
				shown(r, {front = r.front})
				var q: Vector3 = r.pts[int(r.front / Rope.SEG)] - O
				await see("wave_1", q + Vector3(1.2, 1.3, 2.4), q)
				await see("wave_top", Vector3(0.5, 10, 6.6), Vector3(0.5, 0, 6.5))
			"cross":
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(2, h, 7), Vector3(6, h, 7)])
				await rest(r, 0.6)
				shown(r)
				var r2: Rope = rope()
				r2.others.assign([r, r2])
				await walk(r2, a + Vector3(0, 0, 3.5), out, [Vector3(-2, h, 6.5), Vector3(2, h, 4), Vector3(4, h, 8), Vector3(1, h, 8.6), Vector3(0, h, 5), Vector3(3, h, 3)])
				await rest(r2, 1.0)
				shown(r2)
				await see("cross_top", Vector3(1.5, 8, 6.1), Vector3(1.5, 0, 6))
				await see("cross_side", Vector3(1.2, 0.8, 8.0), Vector3(1.0, 0.0, 5.8))
				r2.queue_free()
			"held":
				await walk(r, a, out, [Vector3(-2, h, 3), Vector3(2, h, 4), Vector3(4, h, 7)])
				await rest(r, 1.0, Vector3(-0.55, -0.2, -0.8).normalized())
				shown(r, {flow = 1.0})
				nozzle = Hoses.make_nozzle(self)
				nozzle.look_at_from_position(r.pts[-1], r.pts[-1] + Vector3(0.55, 0.2, 0.8))
				nozzle.translate_object_local(Vector3(0, 0, -Hoses.TAIL + 0.02))
				for k in 9:
					Hoses.set_nozzle(nozzle, true, 2)
				await see("held", Vector3(6.6, 1.4, 5.4), Vector3(3.4, 0.55, 6.4))
				await see("held_near", Vector3(4.9, 1.6, 6.4), Vector3(4.05, 1.1, 7.0))
			"snake":
				w.hoses.set_process(true)
				var hs: Hoses = w.hoses
				w.player.global_position = O + Vector3(0, 0, 14)
				hs.ask(1, "take", [0])
				hs.ask(1, "connect", [0, 1])
				var q: Hoses.Hose = hs.list[0]
				w.level.truck.global_position = O + Vector3(-9, 0, 20)
				q.rope.start(w.level.port(1).origin, hs.nozzle(q).origin)
				hs.ask(1, "flow", [0, 2])
				hs.ask(1, "water", [0, true])
				w.player.set_physics_process(false)
				for i in 200:
					w.player.global_position = w.player.global_position.move_toward(O + Vector3(-4, 0, 10), 0.06)
					await get_tree().physics_frame
				hs.ask(1, "lay", [0, O + Vector3(-4, 0, 9), 0.0, 0.1])
				w.player.global_position = O + Vector3(0, 0, 30)
				for k in 6:
					for i in 25:
						await get_tree().physics_frame
					await see("snake_%d" % k, Vector3(0.5, 2.6, 5.5), Vector3(-4.0, 0.6, 11.0), 60.0)
			"mine": # in the real game: my own hose, and somebody who stands on it
				w.hoses.set_process(true)
				w.level.truck.global_position = O + Vector3(-9, 0, 20)
				var hs: Hoses = w.hoses
				var q: Hoses.Hose = hs.list[0]
				hs.reset()
				var p: Player = w.player
				p.set_physics_process(true)
				p.global_position = O + Vector3(-7.5, 0.1, 13.5)
				p.yaw = PI / 2
				hs.ask(1, "take", [0])
				hs.ask(1, "connect", [0, 1])
				hs.ask(1, "flow", [0, 1])
				bot = Bot.new(p)
				for t: Vector3 in [Vector3(-4, 0, 11), Vector3(0, 0, 11), Vector3(3, 0, 8), Vector3(2, 0, 5)]:
					bot.go(O + t)
					for i in 200:
						if bot.there(0.3):
							break
						await get_tree().physics_frame
				bot.walk = false
				hs.ask(1, "water", [0, true])
				for i in 60:
					await get_tree().physics_frame
				p.view = 1
				await see("mine_behind", Vector3(5.5, 2.0, 7.5), Vector3(2.2, 0.8, 5.4), 50.0)
				Net.crew[7] = {name = "Soggy", helmet = 1, skin = 1, face = 3}
				Net.crew_changed.emit()
				var on: int = q.rope.pts.size() - 22
				var at: Vector3 = q.rope.pts[on]
				at.y = O.y
				for i in 110:
					w.people.got(7, PackedFloat32Array([at.x, at.y, at.z, 0.4, 0.0, 0.0, 0, 0, 0, 0]))
					await get_tree().physics_frame
				print("  balloon %.2f at %.1f m, blocked %s" % [q.fat, q.belly, q.blocked])
				await see("mine_foot", at - O + Vector3(1.6, 1.3, 2.6), at - O + Vector3(0, 0.5, 0), 50.0)
				w.people.got(7, PackedFloat32Array([at.x + 1.5, at.y, at.z, 0.4, 0.0, 0.0, 0, -1, 0, 0]))
				for i in 8:
					await get_tree().physics_frame
				print("  bulge at %.1f m of %.1f m" % [q.bulge, q.rope.length()])
				while q.bulge >= 0.0:
					await get_tree().physics_frame
				for i in 12:
					await get_tree().physics_frame
				await see("mine_burst", Vector3(6.5, 2.0, 7.0), Vector3(1.5, 1.2, 3.5), 60.0)
				p.view = 0
				for k: Array in [["eyes_ahead", 0.0], ["eyes_down", -0.75]]:
					p.pitch = k[1]
					for i in 30:
						await get_tree().physics_frame
					cam.current = false
					p.cam.make_current()
					RenderingServer.render_loop_enabled = true
					for i in 3:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("shots/hose/%s.png" % k[0])
					RenderingServer.render_loop_enabled = false
			"slalom": # only with --level=stage: between the posts and up to the platform
				if w.named != "stage":
					continue
				O = Vector3.ZERO
				w.hoses.set_process(true)
				var hs: Hoses = w.hoses
				hs.ask(1, "take", [0])
				w.player.global_position = w.level.port(0).origin * Vector3(1, 0, 1) + Vector3(1.0, 0.1, 0.6)
				w.player.view = 1
				hs.ask(1, "connect", [0, 0])
				bot = Bot.new(w.player)
				var k: int = 0
				for t: Vector3 in [Vector3(-5.9, 0, -2.2), Vector3(-5.3, 0, -4.2), Vector3(-6.0, 0, -5.8), Vector3(-5.2, 0, -7.4), Vector3(-6.1, 0, -8.9), Vector3(-6.15, 0, -11.5), Vector3(-9.6, 0, -12.0), Vector3(-9.8, 0, -8.5)]:
					bot.go(t)
					for i in 260:
						if bot.there(0.35):
							break
						await get_tree().physics_frame
					k += 1
				bot.walk = false
				for i in 40:
					await get_tree().physics_frame
				print("  end at %s, %.1f m out, over %.2f" % [w.player.global_position, hs.list[0].rope.length(), hs.list[0].rope.over])
				await see("slalom_high", Vector3(-1.5, 6.5, -3.5), Vector3(-6.2, 0, -7.0), 60.0)
				await see("slalom_low", Vector3(-4.6, 1.5, -13.6), Vector3(-6.8, 0.3, -9.8), 60.0)
				await see("slalom_far", Vector3(-8.0, 1.6, -7.6), Vector3(-5.6, 0.2, -5.0), 60.0)
			"coil":
				var c: Node3D = Hoses.make_coil(self, O + Vector3(0, 0, 8))
				nozzle = Hoses.make_nozzle(self, O + Vector3(0.7, 0.1, 8.2))
				await see("coil", Vector3(0.5, 1.1, 9.4), Vector3(0.3, 0.05, 8.1))
				c.queue_free()
		if bot:
			w.player.bot = func(_p: Player, _dt: float) -> void: pass
		if nozzle:
			nozzle.queue_free()
		r.queue_free()
