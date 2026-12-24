extends Node
## Two measurements. Without --late: how the shed burns if nobody helps.
## With --late=20 --crew=1: that many seconds of head start for the fire, then so many bots with normal water. How much is saved?
var main: Node
func _ready() -> void:
	set_physics_process(false)
	Net.solo()
	run.call_deferred()

func run() -> void:
	var w: World = main.world
	w.set_physics_process(false)
	var sim: FireSim = w.sim
	sim.rng.seed = int(main.args.get("seed", "1"))
	sim.restore()
	w.level.light(3)
	var late: float = float(main.args.get("late", "-1"))
	var crew: int = int(main.args.get("crew", "1"))
	var line: String = ""
	var out: float = -1.0
	for i in 2400:
		sim.step(0.1)
		var t: float = i * 0.1
		var c: Array = sim.count(3)
		if i % 150 == 0:
			line += "%d s: %d fl %d em %d%% | " % [t, c[0], c[1], c[2] * 100]
		if late >= 0.0 and t > late: # a jet like in the game: 60 drops a second, most of them hit
			for k in crew:
				var spot: int = _worst(sim, k)
				if spot < 0:
					continue
				var n: int = 4 if i % 10 < 8 else 0
				for d in n:
					sim.douse(sim.pos[spot] + Vector3(randfn(0, 0.25), randfn(0, 0.25), randfn(0, 0.25)), 1.0)
			if c[0] + c[1] == 0:
				out = t
				break
	print("late %.0f crew %d: out after %.0f s, saved %d%%   %s" % [late, crew, out - late, sim.count(3)[2] * 100, line])
	get_tree().quit()

var _hold: Dictionary = {}
func _worst(sim: FireSim, k: int) -> int:
	var h: Array = _hold.get(k, [-1, 0])
	if h[0] >= 0 and h[1] > 0 and (sim.burn[h[0]] > 0.0 or sim.glow[h[0]] > 0.0):
		_hold[k] = [h[0], h[1] - 1]
		return h[0]
	var best: int = -1
	var low: float = 1e9
	var from: Vector3 = Vector3(9.5, 1.3, -9.0 + k * 3.5)
	for i in sim.pos.size():
		if sim.area[i] == 3 and (sim.burn[i] > 0.0 or sim.glow[i] > 0.0):
			var s: float = sim.pos[i].distance_to(from) + randf() * 2.0
			if s < low:
				low = s
				best = i
	_hold[k] = [best, 10]
	return best
