extends Level
## Training yard: the hose. Three towers for the three strengths, then a shed with everything that burns. After that the yard is free to play with.

const SHED: int = 3
const SHEET: Vector3 = Vector3(-1.6, 0, 4.6)
const POOL: Vector3 = Vector3(9.5, 0, 9.0)
const HOME: Vector3 = Vector3(15.5, 0, -5.5) ## middle of the shed
const TOWERS: Array[Dictionary] = [
	{pos = Vector3(-7.5, 0, -8.5), h = 1.2, name = "Small tower", tip = "Soft water is enough here. {tool} turns the water on and off, {adjust} changes the strength."},
	{pos = Vector3(-0.5, 0, -13.0), h = 6.4, name = "Middle tower", tip = "Too high for soft water. Use {adjust} to switch to normal, and aim above the fire: water flies in a curve."},
	{pos = Vector3(7.0, 0, -16.5), h = 12.4, name = "Tall tower", tip = "Only full water gets up there, but it pushes you back! Hold {crouch}, or let a friend hold on to you with {use}."},
]

var _hits: Array[Array] = [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
var _ok: Array[bool] = [false, false, false]
var _calm: float = 0.0
var _embers_said: int = -1
var _gauge: Node3D
var _shed_seen: bool = false
var _knobs: Array[Dictionary] = []


func begin() -> void:
	for a in 3:
		world.sim.keep[a] = 0.35 # the towers are for practice: they never burn down
	light(0)


func _ready() -> void:
	title = "Training: the hose"
	_yard()
	for i in 3:
		_tower(i)
	_shed()
	_steps()


# ---------- what stands where ----------

func _yard() -> void:
	Geo.block(self, Vector3(300, 1, 300), Vector3(0, -0.5, 0), Color("58a94a"), true, "grass")
	Geo.block(self, Vector3(30, 0.04, 15), Vector3(1, 0.0, 6.5), Pal.SLATE, false, "road")
	for x in 5:
		Geo.block(self, Vector3(0.14, 0.02, 3.0), Vector3(-10.0 + x * 5.5, 0.025, 11.0), Pal.WHITE, false, "road")
	Scenery.station(self, Vector3(-1, 0, 17.5), PI)
	truck = Scenery.truck(self, Vector3(-6.5, 0, 6.5), PI)
	_gauge = truck.find_child("Gauge", true, false)
	Scenery.sheet(self, SHEET, 0.0)
	Scenery.pool(self, POOL)
	Scenery.bench(self, Vector3(6.5, 0, 12.0), PI)
	Scenery.hydrant(self, Vector3(12.5, 0, 3.0))
	Scenery.lamp(self, Vector3(-12.5, 0, 2.0))
	Scenery.lamp(self, Vector3(12.5, 0, 12.0))
	for p: Vector3 in [Vector3(-9.5, 0, -1.4), Vector3(-3.4, 0, -1.4), Vector3(3.5, 0, -1.4)]:
		Scenery.cone(self, p)
	Scenery.bunting(self, Vector3(-12.5, 3.9, 2.0), Vector3(-8.0, 4.6, 14.4))
	Scenery.bunting(self, Vector3(12.5, 3.9, 12.0), Vector3(6.0, 4.6, 14.4))
	Scenery.sign(self, Vector3(1.6, 0, 2.6), -0.15, "TRAINING YARD\nPlease only burn what is meant to burn")
	var a := Vector3(-17, 0, -23)
	var b := Vector3(24, 0, -23)
	var c := Vector3(24, 0, 20)
	var d := Vector3(-17, 0, 20)
	for f: Array in [[a, b], [b, c], [c, d], [d, a]]:
		Scenery.fence(self, f[0], f[1])
	for t: Array in [[-13, -19, 1.3], [-9, -20.5, 1.0], [14, -20, 1.2], [21, -17, 1.5], [21.5, 6, 1.2], [-14.5, 12, 1.1], [18, 16, 1.4], [-22, -10, 1.6], [-21, 4, 1.3], [30, -8, 1.7], [2, -29, 1.5], [-12, -31, 1.8], [18, -30, 1.4]]:
		Scenery.tree(self, Vector3(t[0], 0, t[1]), t[2])
	var walls: Array[Color] = [Pal.SAND, Pal.PINK, Pal.SKY, Pal.TAN, Pal.SILVER]
	for k in 5:
		Scenery.house(self, Vector3(-30 + k * 16.0, 0, -44 - (k % 2) * 5), 0.15 * (k - 2), walls[k], [Pal.RED, Pal.NAVY, Pal.RUST][k % 3])
	Scenery.house(self, Vector3(42, 0, -14), -1.4, Pal.SAND, Pal.RED)
	Scenery.house(self, Vector3(-38, 0, -8), 1.4, Pal.SILVER, Pal.RUST)
	Scenery.hills(self)
	for k in 7:
		var w: float = TAU * k / 7.0 + 0.3
		var cloud: Node3D = Scenery.cloud(self, Vector3(sin(w) * 62, 24 + (k * 7) % 11, -cos(w) * 62), 1.0 + (k % 3) * 0.4)
		cloud.rotation.y = -w
	add_npc("theo", Vector3(-3.4, 0, 2.6), PI, Pal.AMBER, Pal.SKIN2)
	add_npc("hilda", Vector3(3.2, 0, 11.5), 0.0, Pal.WHITE, Pal.SKIN)
	for k in 5:
		var pos := Vector3(3.4 + k * 1.5, 0, 3.4)
		var node: Node3D = Scenery.button(self, pos, 0.0, ["Small tower", "Middle tower", "Tall tower", "Shed", "All new"][k])
		_knobs.append({node = node, area = k})


func _tower(i: int) -> void:
	var t: Dictionary = TOWERS[i]
	var p: Vector3 = t.pos
	var color: Color = [Pal.SKY, Pal.AMBER, Pal.RED][i]
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.8, 0.8]:
			Geo.block(self, Vector3(0.18, t.h, 0.18), p + Vector3(x, t.h * 0.5, z), color, true)
	var y: float = 1.0
	while y < t.h - 0.4:
		Geo.block(self, Vector3(2.0, 0.12, 0.12), p + Vector3(0, y, 0.8), Pal.SILVER)
		Geo.block(self, Vector3(0.12, 0.12, 1.6), p + Vector3(1.0, y + 0.4, 0), Pal.SILVER)
		Geo.block(self, Vector3(0.12, 0.12, 1.6), p + Vector3(-1.0, y + 0.4, 0), Pal.SILVER)
		y += 1.5
	Geo.block(self, Vector3(2.7, 0.18, 2.1), p + Vector3(0, t.h, 0), color, true)
	for k in i + 1: # one, two or three drops: the strength for this tower
		Geo.block(self, Vector3(0.22, 0.36, 0.06), p + Vector3((k - i * 0.5) * 0.36, minf(t.h - 0.45, 2.2), 0.93), Pal.CYAN, false, "glow", Vector3(0, 0, PI / 4))
	var top: float = t.h + 0.09
	for c: Array in [[-0.5, 0.42, 0.1, 0.1], [0.48, 0.42, -0.05, -0.15], [0.0, 1.25, 0.05, 0.3]]:
		world.view.piece(self, Vector3.ONE * 0.82, p + Vector3(c[0], top + c[1], c[2]), Pal.BROWN if c[1] < 1.0 else Pal.TAN, "wood", i, Vector3(0, c[3], 0))


func _shed() -> void:
	var v: FireView = world.view
	Geo.block(self, Vector3(6.6, 0.12, 5.6), HOME + Vector3(0, 0.06, 0), Pal.GREY, true)
	for x in 6: # back wall, away from the yard, and the two side walls. The front is open
		for y in 3:
			var c: Color = Pal.RUST if (x + y) % 2 else Pal.ORANGE
			if y < 1 or y > 1 or x < 2 or x > 3: # a window
				v.piece(self, Vector3(0.14, 0.99, 0.99), HOME + Vector3(3.0, 0.62 + y, -2.5 + x), c, "wood", SHED)
			for side: float in [-1.0, 1.0]:
				v.piece(self, Vector3(0.99, 0.99, 0.14), HOME + Vector3(-2.5 + x, 0.62 + y, 3.0 * side), c, "wood", SHED)
	for z: float in [-3.0, 0.0, 3.0]:
		v.piece(self, Vector3(0.2, 1.5, 0.2), HOME + Vector3(-3.05, 0.87, z), Pal.DBROWN, "beam", SHED)
		v.piece(self, Vector3(0.2, 1.5, 0.2), HOME + Vector3(-3.05, 2.37, z), Pal.DBROWN, "beam", SHED)
	for z in 7: # roof
		for x in 3:
			for side: float in [-1.0, 1.0]:
				v.piece(self, Vector3(1.24, 0.12, 0.99), HOME + Vector3(side * (0.56 + x * 1.1), 4.35 - x * 0.5, -3.0 + z), Pal.WINE if (x + z) % 2 else Pal.RED, "wood", SHED, Vector3(0, 0, -side * 0.427))
	# inside: a living room
	v.piece(self, Vector3(0.9, 0.42, 1.0), HOME + Vector3(2.2, 0.33, -0.9), Pal.BLUE, "cloth", SHED)
	v.piece(self, Vector3(0.9, 0.42, 1.0), HOME + Vector3(2.2, 0.33, 0.1), Pal.BLUE, "cloth", SHED)
	v.piece(self, Vector3(0.3, 0.6, 2.0), HOME + Vector3(2.62, 0.84, -0.4), Pal.BLUE, "cloth", SHED)
	v.piece(self, Vector3(1.0, 0.1, 1.4), HOME + Vector3(0.5, 0.65, -0.4), Pal.TAN, "wood", SHED)
	v.piece(self, Vector3(0.3, 0.45, 0.3), HOME + Vector3(0.5, 0.36, -0.4), Pal.BROWN, "wood", SHED)
	v.piece(self, Vector3(2.4, 0.04, 2.6), HOME + Vector3(0.4, 0.15, -0.4), Pal.MAUVE, "cloth", SHED)
	for y in 4:
		v.piece(self, Vector3(1.4, 0.07, 0.42), HOME + Vector3(-0.6, 0.45 + y * 0.6, 2.68), Pal.DBROWN, "wood", SHED)
		for b in 4:
			v.piece(self, Vector3(0.26, 0.4, 0.3), HOME + Vector3(-1.05 + b * 0.31, 0.7 + y * 0.6, 2.68), [Pal.LIME, Pal.SKY, Pal.YELLOW, Pal.PINK][(b + y) % 4], "paper", SHED)
	for z: float in [-1.0, 1.0]:
		v.piece(self, Vector3(0.08, 1.4, 0.4), HOME + Vector3(2.86, 1.7, z * 1.15), Pal.PINK, "cloth", SHED)
	v.piece(self, Vector3(0.5, 0.95, 0.5), HOME + Vector3(-1.6, 0.6, -2.4), Pal.YELLOW, "hay", SHED)
	# the lantern that is to blame for everything in this town
	Geo.part(self, Geo.ball(0.17, 10), HOME + Vector3(0.5, 0.9, -0.4), Pal.FLAME, "glow")


func _steps() -> void:
	steps = [
		Step.new("Take the hose", "It lies on the blue sheet next to the truck. Look at it and press {use}.",
			func() -> bool: return world.hoses.list.any(func(h: Hoses.Hose) -> bool: return h.where == Hoses.HAND or h.port >= 0)),
		Step.new("Connect it to the truck", "At the back of the truck there are three silver ports. Go there with the hose and press {use}.",
			func() -> bool: return world.hoses.list.any(func(h: Hoses.Hose) -> bool: return h.port >= 0)),
	]
	for i in 3:
		steps.append(Step.new(["Small tower: soft water", "Middle tower: normal water", "Tall tower: full water"][i], TOWERS[i].tip, func() -> bool: return _ok[i], func() -> void:
			if world.sim.count(i)[0] == 0:
				light(i)))
	steps.append(Step.new("Put out the shed", "The fire is out only when the embers are dark, too. Start where it can still spread. In a team: one takes the roof, one goes inside.",
		func() -> bool: return clock > 1.0 and _shed_seen and _calm > 1.5,
		func() -> void:
			light(SHED)
			clock = 0.0
			world.hoses.used = 0.0
			Net.tell("sound", ["bell"])
			Net.tell("npc", ["hilda", "The shed is on fire! No, that is not part of the training. Well. Now it is."])))


# ---------- playing ----------

func light(area: int) -> void:
	world.sim.restore(area)
	match area:
		SHED:
			_shed_seen = false
			_calm = 0.0
			world.sim.light_at(HOME + Vector3(0.5, 0.75, -0.4), 0.8)
		_:
			_ok[area] = false
			_hits[area] = [0, 0, 0]
			world.sim.light_at(TOWERS[area].pos + Vector3(0, TOWERS[area].h + 0.6, 0.2), 0.6)


func step(dt: float) -> void:
	note = ""
	for i in 3:
		_watch_tower(i)
	var c: Array = world.sim.count(SHED)
	if c[0] > 0:
		_shed_seen = true
	_calm = _calm + dt if c[0] + c[1] == 0 else 0.0
	if now == 5:
		note = "%d flames, %d embers, %d%% saved" % [c[0], c[1], roundi(c[2] * 100.0)] if c[0] > 0 else "%d embers" % c[1]
	super(dt)


func _watch_tower(i: int) -> void:
	if _ok[i] or now < 2:
		return
	var c: Array = world.sim.count(i)
	if now == i + 2:
		note = "%d flames" % c[0] if c[0] > 0 else "%d embers" % c[1]
	if c[0] > 0:
		return
	if c[1] > 0:
		if _embers_said < i and i == 0:
			_embers_said = i
			Net.tell("npc", ["theo", "The flames are gone, but it still glows! Cool the embers until they are dark, or the fire comes back."])
		return
	var all: int = _hits[i][0] + _hits[i][1] + _hits[i][2]
	if all == 0:
		return
	if _hits[i][i] > all * 0.5:
		_ok[i] = true
	else:
		light(i)
		Net.tell("npc", ["theo", "Out! But this one is for the %s jet, so I light it again. I like lighting things." % Tune.FLOW[i].name.to_lower()])


func watered(p: Vector3, flow: int) -> void:
	for i in 3:
		var t: Dictionary = TOWERS[i]
		if absf(p.x - t.pos.x) < 1.6 and absf(p.z - t.pos.z) < 1.4 and p.y > t.h - 0.1:
			_hits[i][flow] += 1


func finished() -> void:
	var saved: int = roundi(world.sim.count(SHED)[2] * 100.0)
	Net.tell("sound", ["fanfare"])
	Net.tell("toast", ["Training done! %d%% of the shed saved, %d seconds, %d litres of water." % [saved, roundi(clock), roundi(world.hoses.used)]])
	Net.tell("npc", ["hilda", "Not bad. Not dry, either. The red buttons light everything again."])


func fires() -> Array[Array]:
	return [["small", 0], ["middle", 1], ["tall", 2], ["shed", 3], ["all new", 4]]


func free_tip() -> String:
	return ["The red buttons light the towers and the shed again. For science.", "Try full water and jump. Do not tell Hilda.", "If somebody stands on your hose, no water comes. Until they step off.", "Lay down a hose with full water. Then run."][randi() % 4]


func asked(_peer: int, what: String, a: Array) -> void:
	match what:
		"light":
			if int(a[0]) <= SHED:
				light(int(a[0]))
			else:
				for k in 4:
					world.sim.restore(k)
			Net.tell("sound", ["ignite" if int(a[0]) <= SHED else "ok"])
		"skip":
			if now < steps.size():
				now = mini(now + 1, steps.size())
				if now < steps.size():
					_start()
		"restart":
			world.hoses.reset()
			for k in 4:
				world.sim.restore(k)
			now = 0
			clock = 0.0
			_ok = [false, false, false]
			light(0)
		"fill":
			world.hoses.tank = 100.0


func acts(p: Player) -> Array[Player.Act]:
	var out: Array[Player.Act] = super(p)
	for k: Dictionary in _knobs:
		var area: int = k.area
		var names: Array[String] = ["Light the small tower", "Light the middle tower", "Light the tall tower", "Light the shed", "Make everything new"]
		out.append(Player.Act.new(names[area], k.node.global_position + Vector3.UP * 1.0, func() -> void:
			Net.ask("level", ["light", area])
			Snd.play("click")))
	out.append(Player.Act.new("Squeak", POOL + Vector3.UP * 0.6, func() -> void: Snd.at("duck", POOL)))
	return out


func _process(dt: float) -> void:
	super(dt)
	if _gauge:
		_gauge.scale.y = maxf(0.02, world.hoses.tank / 100.0)


func in_pool(p: Vector3) -> bool:
	return Vector2(p.x - POOL.x, p.z - POOL.z).length() < 1.4 and p.y < 0.5


func spawn(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-2.5 + maxi(i, 0) * 1.1, 0.05, 9.0))


func sheet_place(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, SHEET + Vector3(-0.9 + i * 0.9, 0.05, 0.0))
