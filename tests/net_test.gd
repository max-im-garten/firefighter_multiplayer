extends Node
## Real network test: --role=host, --role=a (guest who fights the fire), --role=b (guest who joins late, holds on, stands on the hose)
var main: Node
var w: World
var role: String
var bot: Bot
var fails: int = 0
var toasts: PackedStringArray = []

func check(ok: bool, what: String) -> void:
	print("  %s %s: %s" % ["ok  " if ok else "FAIL", role, what])
	if not ok:
		fails += 1

func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

## Waits until something is true, at most so many seconds
func until(test: Callable, sec: float) -> bool:
	var end: int = Time.get_ticks_msec() + int(sec * 1000.0)
	while not test.call():
		if Time.get_ticks_msec() > end:
			return false
		await get_tree().process_frame
	return true

func _ready() -> void:
	w = main.world
	role = main.args.role
	bot = Bot.new(w.player)
	Net.started.connect(func() -> void: # guests get the level of the host, and with it a new world
		if w != main.world:
			w = main.world
			bot = Bot.new(w.player)
			check(w.named == "hose", "plays the level of the host"))
	call(role)

func done() -> void:
	print("%s finished, %d problems" % [role, fails])
	get_tree().quit(mini(fails, 1))

func host() -> void:
	Net.me.name = "Hosty"
	check(Net.host() == OK, "hosting")
	check(await until(func() -> bool: return Net.crew.size() == 2, 15.0), "first guest is here")
	check(await until(func() -> bool: return w.hoses.list[0].on, 15.0), "guest has turned on the water")
	check(await until(func() -> bool: return w.level._ok[0], 25.0), "the guest's water puts out the small tower on the host")
	check(await until(func() -> bool: return Net.crew.size() == 3, 10.0), "second guest is here")
	var a: int = w.hoses.list[0].by
	check(await until(func() -> bool: return w.people.helpers(a) == 1, 12.0), "somebody holds on to the first guest")
	check(await until(func() -> bool: return w.hoses.list[0].blocked, 15.0), "somebody stands on the hose: no water")
	check(await until(func() -> bool: return not w.hoses.list[0].blocked, 10.0), "water comes again")
	check(await until(func() -> bool: return Net.crew.size() == 2, 20.0), "first guest has left")
	await wait(0.3)
	check(w.hoses.list[0].where == Hoses.GROUND and w.hoses.list[0].on, "their hose lies on the ground and still runs")
	await wait(1.5)
	Net.stop()
	done()

func a() -> void:
	Net.me.name = "Annie"
	await wait(1.0)
	Net.join("127.0.0.1")
	check(await until(func() -> bool: return Net.playing and Net.crew.size() == 2, 8.0), "joined")
	await wait(0.5)
	check(w.sim.count(0)[0] > 0, "sees the fire of the host: %s" % str(w.sim.count(0)))
	bot.go(w.level.sheet_place(0).origin + Vector3(0, 0, 0.9))
	bot.look_at = w.level.sheet_place(0).origin
	check(await until(func() -> bool: return bot.press("Take the hose") or w.hoses.held_by(Net.id()) >= 0, 8.0), "took the hose")
	await until(func() -> bool: return w.hoses.held_by(Net.id()) >= 0, 2.0)
	var mine: int = w.hoses.held_by(Net.id())
	check(mine == 0, "holds hose %d" % mine)
	bot.look_at = null
	bot.go(w.level.port(1).origin + Vector3(0.3, 0, -1.2))
	await until(func() -> bool: return bot.there(0.6), 6.0)
	bot.look_at = w.level.port(1).origin
	check(await until(func() -> bool: return bot.press("Connect") or w.hoses.list[0].port >= 0, 5.0), "connected")
	bot.look_at = null
	bot.go(Vector3(-7.5, 0, -4.4))
	await until(func() -> bool: return bot.there(0.8), 6.0)
	w.player.water(0, true)
	var t0: int = Time.get_ticks_msec()
	while w.level.now < 3 and Time.get_ticks_msec() - t0 < 25000:
		bot.fight(0, 0, get_process_delta_time())
		await get_tree().process_frame
	check(w.level.now >= 3, "step done, also on the guest's screen")
	check(w.sim.count(0)[0] == 0, "fire is out on the guest's screen, too")
	check(await until(func() -> bool: return Net.crew.size() == 3, 10.0), "sees the second guest")
	bot.look_at = Vector3(-7.5, 5, -20)
	await until(func() -> bool: return w.hoses.list[0].blocked, 25.0)
	await until(func() -> bool: return not w.hoses.list[0].blocked, 12.0)
	await wait(1.0)
	Net.stop()
	check(not Net.playing, "left")
	done()

func b() -> void:
	Net.me.name = "Bert"
	await until(func() -> bool: return Net.games.size() > 0, 6.0)
	print("  info b: games found in the local network: ", Net.games)
	await wait(9.0)
	Net.join("127.0.0.1")
	check(await until(func() -> bool: return Net.playing and Net.crew.size() == 3, 8.0), "joined late")
	await wait(0.5)
	var h: Hoses.Hose = w.hoses.list[0]
	check(h.port >= 0 and h.where == Hoses.HAND, "knows about the hose that is already in use")
	var a: int = h.by
	bot.go(w.people.foot(a) + Vector3(0.0, 0, 1.2))
	await until(func() -> bool: return bot.there(1.0) and w.level.now >= 3, 25.0)
	bot.look_at = w.people.foot(a) + Vector3.UP
	check(await until(func() -> bool: return bot.press("Hold on"), 6.0), "holds on to Annie")
	bot.walk = false
	await wait(1.5)
	check(w.player.brace == a, "still holds on")
	check(bot.press("Let go"), "lets go")
	var mid: Vector3 = h.rope.pts[h.rope.pts.size() / 2]
	bot.look_at = null
	bot.go(mid)
	await until(func() -> bool: return bot.there(0.5), 6.0)
	_step(h)
	check(await until(func() -> bool: return w.player.foot == 0, 12.0), "stands on the hose")
	await wait(2.0)
	bot.go(mid + Vector3(4, 0, 0))
	await until(func() -> bool: return Net.crew.size() == 2, 10.0)
	check(await until(func() -> bool: return not Net.playing, 10.0), "notices that the host has left")
	done()

## goes to the closest part of the hose
func _step(h: Hoses.Hose) -> void:
	var n: int = h.rope.pts.size()
	if n > 9:
		bot.go(h.rope.pts[n / 2])
