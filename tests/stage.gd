extends Node
## The clay test stage: it builds, every fire can be lit and put out, things react to water, the actor makes all moves,
## a bot gets up onto the platform. Exit code 1 if something does not work.
var main: Node
var w: World
var l: Level
var bot: Bot
var fails: int = 0
var errors := Errors.new()


class Errors extends Logger:
	var count: int = 0
	func _log_error(_f: String, _file: String, _line: int, _code: String, _why: String, _editor: bool, type: int, _trace: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT:
			count += 1


func _ready() -> void:
	seed(1)
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Triangles of everything solid on the stage that is there to be drawn
func triangles(n: Node) -> int:
	var sum: int = 0
	if n is Node3D and not n.visible:
		return 0
	var mesh: Mesh = null
	var times: int = 1
	if n is MeshInstance3D:
		mesh = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh:
		mesh = n.multimesh.mesh
		times = n.multimesh.instance_count
	if mesh is ArrayMesh:
		for s in mesh.get_surface_count():
			var i: int = mesh.surface_get_array_index_len(s)
			sum += (i if i > 0 else mesh.surface_get_array_len(s)) / 3 * times
	for c: Node in n.get_children():
		sum += triangles(c)
	return sum


## Sprays at a point for a while, from a little in front of it
func spray(at: Vector3, seconds: float, flow: int = 1) -> void:
	var from: Vector3 = at + Vector3(0, 0.1, 1.6)
	for i in int(seconds * 60):
		var d: Vector3 = at + Vector3(randf_range(-0.04, 0.04), 0.06 + randf_range(-0.04, 0.04), 0) - from
		w.water.drop(from, d.normalized() * Tune.FLOW[flow].speed, Tune.FLOW[flow].power, 0, flow)
		await get_tree().physics_frame
	await frames(30)


func walk(to: Vector3, seconds: float) -> bool:
	bot.go(to)
	for i in int(seconds * 60):
		await get_tree().physics_frame
		if bot.there(0.35):
			return true
	return false


func run() -> void:
	OS.add_logger(errors)
	main.build("hose")
	var before: int = Time.get_ticks_msec()
	main.build("stage")
	var took: int = Time.get_ticks_msec() - before
	Net.solo()
	main.menu.show_page("")
	w = main.world
	l = w.level
	w.sim.rng.seed = 1
	bot = Bot.new(w.player)
	await frames(10)
	check(took < 3000, "built in %d ms" % took)
	var tris: int = triangles(l) + triangles(w.view)
	var people: int = triangles(l.actor) + triangles(l.walker)
	print("     figures: %d triangles" % people)
	tris -= people # they have their own budget (docs/CLAY.md)
	check(tris < 235000, "%d triangles, %d pieces that burn, %d spots" % [tris, w.view.pieces.size(), w.sim.pos.size()])

	for a in 5:
		l.light(a)
		for i in 40:
			w.sim.step(0.1)
		var lit: int = w.sim.count(a)[0]
		var left: Array = []
		for i in 1500:
			for k in w.sim.pos.size():
				if w.sim.area[k] == a and (w.sim.burn[k] > 0.0 or w.sim.glow[k] > 0.0):
					w.sim.douse(w.sim.pos[k], 1.0)
			w.sim.step(0.1)
			left = w.sim.count(a)
			if left[0] + left[1] == 0:
				break
		check(lit > 0 and left[0] + left[1] == 0, "fire %d: %d flames, then out (%d%% left)" % [a, lit, left[2] * 100])
	# a piece that is burnt away crumbles and comes back
	var piece: FireView.Piece = w.view.pieces[-1]
	for i: int in piece.spots:
		w.sim.fuel[i] = 0.0
	await frames(90)
	check(piece.gone and not piece.mesh.visible, "a burnt piece crumbles")
	Net.ask("level", ["light", 5])
	await frames(30)
	check(not piece.gone and piece.mesh.visible and piece.mesh.scale.is_equal_approx(Vector3.ONE), "all new brings it back")

	await frames(60)
	var names: Array[String] = ["top can", "ball", "duck"]
	for k in 3:
		var p: Prop = l.props[[5, 6, 7][k]]
		var was: Vector3 = p.global_position
		await spray(was, 1.5, 2 if k != 0 else 1)
		check(p.global_position.distance_to(was) > 0.15, "%s flies when hit (%.2f m)" % [names[k], p.global_position.distance_to(was)])
	check(w.puddles.multimesh.visible_instance_count > 0, "water leaves puddles")
	Net.ask("level", ["props"])
	await frames(30)
	check(l.props.all(func(p: Prop) -> bool: return p.global_position.distance_to(p.home.origin) < 0.05), "everything is put back")
	await frames(120)
	check(l.props.all(func(p: Prop) -> bool: return p.global_position.distance_to(p.home.origin) < 0.06), "and it stays put")
	var bucket: Vector3 = l._bucket_at + Vector3(0, -0.15, 0)
	var tipped: bool = false
	for i in 12:
		await spray(bucket, 0.5)
		if l.bucket_tip > 0.0:
			tipped = true
			break
	check(tipped, "the bucket fills and tips over")
	await spray(Vector3(10.6, 1.5, -2.2), 0.5)
	check(l._swing > 0.0, "the bell rings")
	await spray(Vector3(10.0, 1.6, -6.0), 0.5)
	check(absf(l.wheel_spin) > 0.3, "the water wheel turns")

	var seen: int = errors.count
	for i in l.MOVES.size():
		if errors.count != seen:
			check(false, "move %d: %s" % [i, l.MOVES[i]])
		await frames(25)
		Net.ask("level", ["move", 1])
	await frames(5)
	check(errors.count == seen and l.move == 0, "all %d moves run" % l.MOVES.size())

	var foot: float = l.STEP_FOOT
	w.player.global_position = Vector3(l.PLATFORM_X, 0.05, foot + 1.2)
	w.player.velocity = Vector3.ZERO
	var up: bool = await walk(Vector3(l.PLATFORM_X, 0, foot - 4.4), 6.0)
	check(up and w.player.global_position.y > l.PLATFORM_HIGH - 0.1, "up onto the platform (y = %.2f)" % w.player.global_position.y)
	w.player.global_position = Vector3(-6.15, 0.05, -8.8)
	check(await walk(Vector3(-6.15, 0, -11.6), 4.0), "through the gap in the wall")
	for k in Tune.HOSES:
		var port: Transform3D = l.port(k)
		w.player.global_position = Vector3(port.origin.x, 0.05, port.origin.z) + port.basis.z * 2.2
		var near: bool = await walk(Vector3(port.origin.x, 0, port.origin.z) + port.basis.z * 0.9, 3.0)
		check(near, "outlet %d of the truck is reachable" % k)
	for i in l.STANDS.size():
		var b: Vector3 = l.STANDS[i] + Vector3(0.75, 0, 1.75)
		bot.walk = false
		w.player.global_position = b
		await frames(3)
		bot.look_at = l.STANDS[i] + Vector3(0.75, 0.85, 1.05)
		await frames(40)
		var pressed: bool = bot.press("Light the")
		check(pressed and w.sim.count(i)[0] > 0, "button of stand %d lights it" % i)
		bot.look_at = null

	check(errors.count == 0, "no script errors (%d)" % errors.count)
	print("FAIL: %d things" % fails if fails else "all fine")
	get_tree().quit(1 if fails else 0)
