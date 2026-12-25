extends Node
## A bot plays the whole training level from start to end. Prints what it took. Exit code 1 if it does not get through.
var main: Node
var bot: Bot
var t: float = 0.0
var last: int = -1
var since: float = 0.0
var low: float = 100.0
var fails: int = 0

func _ready() -> void:
	seed(int(main.args.get("seed", "1")))
	Net.solo()
	main.world.sim.rng.seed = int(main.args.get("seed", "1"))
	bot = Bot.new(main.world.player)

func _physics_process(dt: float) -> void:
	t += dt
	var w: World = main.world
	var l: Level = w.level
	low = minf(low, w.hoses.tank)
	if l.now != last:
		if last >= 0:
			print("step %d %-28s %5.1f s   tank low %d%%" % [last, l.steps[last].text, t - since, low])
		last = l.now
		since = t
		low = 100.0
		if l.now >= l.steps.size():
			print("saved %d%%  shed %.0f s  water %.0f l  total %.0f s" % [w.sim.count(3)[2] * 100, l.clock, w.hoses.used, t])
			get_tree().quit(0)
			return
	if t - since > 150.0:
		print("STUCK in step %d: %s  %s  pos %s hot %.2f tank %.0f" % [l.now, l.steps[l.now].text, l.note, w.player.global_position, w.player.hot, w.hoses.tank])
		get_tree().quit(1)
		return
	var mine: int = w.hoses.held_by(Net.id())
	if mine < 0:
		var h: Hoses.Hose = w.hoses.list[0]
		var at: Vector3 = w.hoses.nozzle(h).origin
		bot.go(at + Vector3(0, 0, 1.0))
		if bot.there(1.4):
			bot.look_at = at
			bot.press("Take the hose")
			bot.press("Catch")
		return
	var h: Hoses.Hose = w.hoses.list[mine]
	if h.port < 0:
		var at: Vector3 = l.port(1).origin
		bot.go(at + Vector3(0.3, 0, -1.2))
		bot.look_at = null
		if bot.there(0.7):
			bot.look_at = at
			bot.press("Connect")
		return
	var area: int = clampi(l.now - 2, 0, 3)
	if h.flow != [0, 1, 2, 1][area]:
		Net.ask("hose", ["flow", mine, [0, 1, 2, 1][area]])
	var stand: Vector3 = [Vector3(-7.5, 0, -4.2), Vector3(-0.5, 0, -6.0), Vector3(5.5, 0, -8.0), Vector3(9.0, 0, -5.5)][area]
	if area < 3 and t - since > 14.0: # walk around the tower, the back burns, too
		var o: Vector3 = l.TOWERS[area].pos
		stand = o + (stand - o).rotated(Vector3.UP, [0.0, 0.6, -0.8, -1.4][int((t - since) / 14.0) % 4]) # there and back again: around in circles the hose would wind itself up
	bot.go(stand)
	var there: bool = bot.there(1.5)
	bot.walk = not there # stands still while aiming
	var fire: bool = there and bot.fight(area, h.flow, dt)
	w.player.low = there and area == 2
	if not there:
		bot.look_at = null
	if h.on != fire:
		w.player.water(mine, fire)
	if area == 3 and there and w.sim.count(3)[0] < 4: # embers inside: go closer
		bot.go(stand + Vector3(2.5, 0, 0))
