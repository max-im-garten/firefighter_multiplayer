extends Node
## The rules of fire, hoses and people, one by one
var main: Node
var w: World
var sim: FireSim
var fails: int = 0

func check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	fails += 0 if ok else 1

func _ready() -> void:
	Net.solo()
	run.call_deferred()

## A new small pile: 3 x 3 x 3 spots of wood
func pile(kind: String = "wood") -> FireSim:
	var s := FireSim.new()
	s.rng.seed = 5
	for x in 3:
		for y in 3:
			for z in 3:
				s.add(Vector3(x, y, z) * 0.5, kind)
	s.link()
	return s

func steps(s: FireSim, sec: float) -> void:
	for i in int(sec * 10.0):
		s.step(0.1)

func run() -> void:
	w = main.world
	w.set_physics_process(false)
	w.player.bot = func(_p: Player, _dt: float) -> void: pass
	var s: FireSim = pile()
	s.light(4)
	steps(s, 30.0)
	check(s.count()[0] > 12, "a flame spreads: %s" % str(s.count()))
	s = pile()
	s.light(4)
	for i in 27:
		s.wet[i] = 1.0 if i != 4 else 0.0
	steps(s, 8.0)
	check(s.count()[0] <= 2, "soaked things do not catch fire")
	s = pile("cloth")
	s.light(4)
	steps(s, 12.0)
	for i in 60:
		for k in 27:
			s.douse(s.pos[k], 0.5)
		s.step(0.1)
	check(s.count()[0] == 0 and s.count()[1] == 0, "cloth leaves no embers: %s" % str(s.count()))
	s = pile()
	s.light_at(Vector3(0.5, 0.5, 0.5), 1.0)
	steps(s, 8.0)
	while s.count()[0] > 0: # stop as soon as the flames are gone
		for k in 27:
			if s.burn[k] > 0.0:
				s._wet(k, 1.0)
		s.step(0.1)
	var embers: int = s.count()[1]
	check(embers > 3, "wood leaves embers: %d" % embers)
	steps(s, 40.0)
	check(s.count()[0] > 5, "embers without more water light the pile again: %s" % str(s.count()))
	var g: FireSim = pile()
	g.unpack(s.pack_changes(true))
	check(g.count()[0] == s.count()[0] and g.count()[1] == s.count()[1] and absf(g.count()[2] - s.count()[2]) < 0.04, "a guest sees the same fire")
	s.keep[0] = 0.35
	s.restore()
	s.light_at(Vector3(0.5, 0.5, 0.5), 1.0)
	steps(s, 300.0)
	check(s.count()[2] > 0.3 and s.count()[0] > 20, "practice fires never burn down: %s" % str(s.count()))
	# how far does the water get? Straight up, highest point above the ground
	for f in 3:
		var v: float = Tune.FLOW[f].speed
		var top: float = v * v / 19.6 + Hoses.EYE
		check((top > w.level.TOWERS[f].h + 1.0) and (f == 2 or top < w.level.TOWERS[f + 1].h), "%s water gets %.1f m high: enough for its own tower, not for the next one" % [Tune.FLOW[f].name, top])
	# one hose: only one owner, only with a port, tank
	var h: Hoses = w.hoses
	h.ask(1, "take", [0])
	h.ask(7, "take", [0])
	check(h.held_by(1) == 0 and h.held_by(7) == -1, "a hose has only one owner")
	h.ask(1, "water", [0, true])
	check(not h.list[0].on, "no water without a connection")
	h.ask(1, "connect", [0, 1])
	h.ask(1, "water", [0, true])
	h.ask(1, "flow", [0, 2])
	check(h.list[0].on and h.flow_of(h.list[0]).is_empty(), "connected, but the water still has to run through the hose")
	var wait: float = 0.0
	while h.flow_of(h.list[0]).is_empty() and wait < 6.0:
		wait += 1.0 / 60.0
		await get_tree().physics_frame
	check(h.flow_of(h.list[0]).get("name") == "Full", "full water after %.1f s" % wait)
	h.ask(1, "take", [1])
	check(h.held_by(1) == 0 and h.list[1].where == Hoses.SHEET, "nobody carries two hoses")
	w.player.global_position = Vector3(0, 0, -2)
	await get_tree().create_timer(2.5).timeout
	check(h.tank < 95.0, "the tank gets emptier: %.0f%%" % h.tank)
	check(w.player.global_position.z > -1.0, "full water pushes you back: %.1f m" % (w.player.global_position.z + 2.0))
	h.ask(1, "lay", [0, w.player.global_position + Vector3(0, 0, -1), 0.0, 0.1])
	check(h.list[0].on, "on the ground the water stays on")
	var from: Vector3 = h.list[0].pos
	var far: float = 0.0
	for i in 90:
		await get_tree().physics_frame
		far = maxf(far, h.list[0].pos.distance_to(from))
	check(far > 0.5 and far < 9.0, "a loose hose with full water goes wild: %.1f m" % far)
	h.ask(1, "take", [0])
	h.ask(1, "water", [0, false])
	h.tank = 0.0
	h.list[0].on = true
	check(h.flow_of(h.list[0]).name == "Empty", "empty tank: only a trickle")
	h.list[0].on = false
	# trousers on fire
	var p: Player = w.player
	w.sim.restore()
	w.sim.light_at(w.level.TOWERS[0].pos + Vector3(0, 1.8, 0), 1.2)
	for i in 100:
		w.sim.step(0.1)
	p.global_position = w.level.TOWERS[0].pos + Vector3(0, 1.4, 1.35)
	for i in 400:
		p._heat(0.05)
		if p.hot >= 1.0:
			break
	check(p.hot >= 1.0, "too close to the fire: trousers burn")
	p.global_position = w.level.POOL
	p._heat(0.05)
	check(p.hot < 1.0, "the paddling pool helps")
	for i in 60:
		p.splashed(Vector3(0, 0, 20), 1.25, 2)
	check(p.down > 0.0 and h.held_by(1) == -1, "full water knocks you over, and you drop the hose")
	print("%d problems" % fails)
	get_tree().quit(mini(fails, 1))
