class_name Hoses
extends Node3D
## The hoses. Each one has two ends: one goes to a port of the truck, the other one is in somebody's hands or lies on the ground.
## A hose that lies on the ground keeps the water as it was: on stays on. With full water it whips around like a snake.
## Somebody who stands on a hose blocks it. The pressure rises, and when they step off, it bursts out.

enum { SHEET, HAND, GROUND }

const EYE: float = 1.52
const GRAB: float = 1.7
const TAIL: float = 0.46 ## from the tip of the nozzle to the beginning of the hose
const BLUE: Color = Color("2b77b8") ## under the big lamp it looks like 3f8fc4
const CREAM: Color = Color("f1e2c0")

class Hose:
	var where: int = SHEET
	var by: int = 0 ## who holds it
	var port: int = -1
	var on: bool = false
	var flow: int = 0
	var pos: Vector3 ## the loose end, when it lies on the ground
	var yaw: float = 0.0
	var pitch: float = 0.0
	var age: float = 0.0 ## seconds since it was connected: so far the water has run (see front)
	# not sent
	var rope: Rope
	var coil: Node3D
	var end: Node3D
	var sound: AudioStreamPlayer3D
	var shown: Array = [] ## what this computer has already seen and heard
	var there: float = -1.0 ## seconds since the water has reached the nozzle, -1: not yet
	var carry: float = 0.0
	var blocked: bool = false
	var foot: float = -9.0 ## metres from the truck to the foot that stands on it
	var pressure: float = 0.0
	var belly: float = 0.0 ## where the balloon is, metres from the truck
	var bulge: float = -9.0 ## where the bulge is that races to the nozzle, metres from the truck
	var fat: float = 0.0 ## size of the balloon or the bulge
	var boost: float = 0.0
	var jerk: float = 0.0 ## the nozzle jumps in the hands, 0 to 1
	var vel: Vector3 ## of the loose end (host)
	var spin: Vector2 ## how fast the loose nozzle turns: yaw, pitch (host)
	var time: float = 0.0
	var seen: Vector3 ## smooth position for guests
	var way: PackedVector3Array = [] ## how the hose lies on the host, for somebody who has just joined

	func pack() -> Array:
		return [where, by, port, on, flow, pos, yaw, pitch, age]

	func unpack(a: Array) -> void:
		where = a[0]
		by = a[1]
		port = a[2]
		on = a[3]
		flow = a[4]
		pos = a[5]
		yaw = a[6]
		pitch = a[7]

	## Is the hose full, and has it stopped coughing?
	func ready() -> bool:
		return port >= 0 and there >= HICCUP

const HICCUP: float = 0.85 ## seconds of coughing before the water comes
const COUGHS: Array[float] = [0.02, 0.27, 0.43, 0.70]
const RUSH: float = 17.0 ## metres per second of the bulge

var world: World
var list: Array[Hose] = []
var tank: float = 100.0
var used: float = 0.0 ## all water of this round
var _send: float = 0.0
var _crew: int = 0
var _beat: int = 0
var _rng := RandomNumberGenerator.new()


# ---------- things to look at, also for the hands of player.gd ----------

## The nozzle: its tip is at pos, it points to -Z, the hose begins TAIL behind the tip
static func make_nozzle(parent: Node3D, pos: Vector3 = Vector3.ZERO) -> Node3D:
	return Clay.model("nozzle", parent, pos)


## Moves the lever and the ring a little towards where they belong. Call it again and again (about 12 times a second is enough)
static func set_nozzle(n: Node3D, on: bool, flow: int) -> void:
	var lever: Node3D = n.find_child("Lever", true, false)
	var ring: Node3D = n.find_child("Ring", true, false)
	if lever:
		lever.rotation.x = lerpf(lever.rotation.x, -1.2 if on else 0.0, 0.55)
	if ring:
		ring.rotation.z = lerpf(ring.rotation.z, flow * -0.7, 0.45)


## A rolled-up hose: a snail of clay that lies flat, with the coupling at its end
static func make_coil(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	var way: PackedVector3Array = []
	var turns: float = 2.6
	var steps: int = 34
	for i in steps + 1: # from the middle to the outside
		var t: float = float(i) / steps
		var a: float = t * turns * TAU
		var r: float = lerpf(0.045, 0.24, sqrt(t) * 0.35 + t * 0.65)
		way.append(Vector3(cos(a) * r, 0.05 + 0.006 * sin(a * 3.0 + 1.0), sin(a) * r))
	Clay.add(n, Clay.sausage(way, 0.047, 10, false, 0.006, 1, 3), Vector3.ZERO, BLUE)
	var hoop: PackedVector3Array = []
	for k in 8:
		hoop.append(Vector3(cos(k * TAU / 8) * 0.050, sin(k * TAU / 8) * 0.050, 0.0))
	var last: Vector3 = way[0]
	for i in range(1, steps - 1):
		if way[i].distance_to(last) > 0.17:
			last = way[i]
			var d: Vector3 = way[i + 1] - way[i - 1]
			Clay.add(n, Clay.sausage(hoop, 0.011, 6, true, 0.003, i % 4, 2), way[i], CREAM, Vector3(0.1 * sin(i), atan2(d.x, d.z), 0.0))
	var end: Vector3 = way[steps]
	var out: Vector3 = (end - way[steps - 1]).normalized()
	Clay.add(n, Clay.sausage([end - out * 0.02, end + out * 0.09], [0.058, 0.050], 10, false, 0.008, 2), Vector3.ZERO, Color("e0ab3a"), Vector3.ZERO, false, {rough = 0.5})
	return n


func _ready() -> void:
	for i in Tune.HOSES:
		var h := Hose.new()
		h.rope = Rope.new()
		for o in list:
			h.rope.others.append(o.rope)
		h.rope.others.append(h.rope)
		add_child(h.rope)
		h.coil = make_coil(self, Vector3.ZERO)
		h.end = make_nozzle(self)
		h.sound = Snd.loop("water", h.end)
		h.shown = h.pack()
		list.append(h)
	Net.crew_changed.connect(_newcomers)
	reset()


func reset() -> void:
	tank = 100.0
	used = 0.0
	for h in list:
		h.unpack([SHEET, 0, -1, false, 0, Vector3.ZERO, 0.0, 0.0])
		h.rope.clear()
	_share()


func _share() -> void:
	Net.tell("hoses", pack())


## Somebody has joined: they get to know how the hoses lie
func _newcomers() -> void:
	if Net.is_host() and Net.playing and Net.crew.size() > _crew and _crew > 0:
		Net.tell("hoses", list.map(func(h: Hose) -> Array: return h.pack() + [h.rope.pts if h.port >= 0 else PackedVector3Array()]))
	_crew = Net.crew.size()


func pack() -> Array:
	return list.map(func(h: Hose) -> Array: return h.pack())


func unpack(all: Array) -> void:
	for i in mini(all.size(), list.size()):
		var h: Hose = list[i]
		var was: Array = h.shown
		h.unpack(all[i])
		h.shown = h.pack()
		if was[2] != h.port:
			h.rope.clear()
			h.age = all[i][8]
			h.there = -1.0 if h.age < 2.5 else HICCUP
			h.bulge = -9.0
			h.fat = 0.0
			h.way = PackedVector3Array()
			var at: Vector3 = world.level.port(maxi(h.port, was[2])).origin
			Snd.at("connect" if h.port >= 0 else "disconnect", at)
		if all[i].size() > 9 and all[i][9].size() > 4 and not Net.is_host() and h.way.is_empty():
			h.way = all[i][9] # only the first time: later this computer has worked it out by itself
			if h.age >= 2.5 or h.rope.pts.is_empty():
				h.rope.clear()
		if was[3] != h.on and h.port >= 0:
			Snd.at("valve_on" if h.on else "valve_off", nozzle(h).origin)
		if was[4] != h.flow:
			Snd.at("adjust", nozzle(h).origin)
		if was[0] != h.where:
			Snd.at("pick" if h.where == HAND else "land", nozzle(h).origin, -6.0)
			h.seen = h.pos


## The hose somebody holds, or -1
func held_by(peer: int) -> int:
	for i in list.size():
		if list[i].where == HAND and list[i].by == peer:
			return i
	return -1


## What comes out right now. Empty: nothing
func flow_of(h: Hose) -> Dictionary:
	if not h.on or not h.ready() or h.blocked or h.bulge >= 0.0:
		return {}
	var f: Dictionary = Tune.FLOW[h.flow] if tank > 0.0 else Tune.DRY
	if h.boost > 0.0 and tank > 0.0: # the burst
		f = f.duplicate()
		f.kick = maxf(f.kick, 0.8 * Tune.gush)
		f.rate *= 1.0 + 1.3 * Tune.gush
		f.speed *= 1.0 + 0.32 * Tune.gush
		f.spread *= 1.8
	return f


## How much slower somebody walks with this hose: 1 not at all
func drag(i: int) -> float:
	var h: Hose = list[i]
	return 1.0 - Tune.weight * h.rope.length() / Tune.HOSE_LENGTH * (1.0 if h.there >= 0.0 else 0.25) if h.port >= 0 else 1.0


## Where the water comes out, and in which direction (-Z)
func nozzle(h: Hose) -> Transform3D:
	if h.where == HAND:
		return world.people.muzzle(h.by)
	if h.where == GROUND:
		return Transform3D(Basis.from_euler(Vector3(h.pitch, h.yaw, 0)), h.seen + Vector3.UP * 0.1)
	return world.level.sheet_place(list.find(h))


# ---------- what players ask for (host only) ----------

func ask(peer: int, what: String, a: Array) -> void:
	var h: Hose = list[clampi(int(a[0]), 0, list.size() - 1)]
	match what:
		"take":
			if h.where == HAND or held_by(peer) >= 0:
				return
			h.where = HAND
			h.by = peer
		"connect":
			var port: int = clampi(int(a[1]), 0, Tune.HOSES - 1)
			if h.by != peer or h.port >= 0 or list.any(func(o: Hose) -> bool: return o.port == port):
				return
			h.port = port
			h.age = 0.0
			h.there = -1.0
		"unhook":
			h.port = -1
			h.on = false
		"water":
			if h.by != peer or h.port < 0:
				return
			h.on = bool(a[1])
		"flow":
			if h.by != peer:
				return
			h.flow = clampi(int(a[1]), 0, Tune.FLOW.size() - 1)
		"lay":
			if h.by != peer or h.where != HAND:
				return
			_lay(h, a[1], a[2], a[3])
		"return":
			if h.by != peer or h.port >= 0:
				return
			h.where = SHEET
			h.by = 0
	_share()


func _lay(h: Hose, pos: Vector3, yaw: float, pitch: float) -> void:
	h.where = GROUND
	h.by = 0
	h.pos = pos
	h.yaw = yaw
	h.pitch = clampf(pitch, -0.1, 0.5)
	h.vel = Vector3.ZERO
	h.spin = Vector2.ZERO
	h.seen = pos


## Somebody has left the game: their hose falls down
func gone(peer: int) -> void:
	var i: int = held_by(peer)
	if i >= 0:
		_lay(list[i], world.people.foot(peer), 0.0, 0.1)
		_share()


# ---------- every moment ----------

func _physics_process(dt: float) -> void:
	if not world.level:
		return
	var host: bool = Net.is_host()
	var use: float = 0.0
	for i in list.size():
		var h: Hose = list[i]
		h.time += dt
		_step_on(i, h, dt)
		h.boost = maxf(0.0, h.boost - dt)
		h.jerk = maxf(0.0, h.jerk - dt * 5.0)
		var f: Dictionary = flow_of(h)
		if h.where == GROUND:
			if host:
				_snake(h, f, dt)
			h.seen = h.seen.lerp(h.pos, 1.0 if host else minf(1.0, dt * 14.0))
		var t: Transform3D = nozzle(h)
		if f:
			use += f.use
			h.carry += f.rate * dt
			var n: int = int(h.carry)
			h.carry -= n
			world.water.jet(t.origin, -t.basis.z, f, n, dt, h.by, h.flow if tank > 0.0 else 0,
				1.0 + 0.1 * mini(3, world.people.helpers(h.by))) # helping hands: the jet gets a little further
		if h.port >= 0:
			var port: Transform3D = world.level.port(h.port)
			var b: Vector3 = t.origin + t.basis.z * TAIL
			if h.rope.pts.size() > 4 and h.rope.pts[-1].distance_to(b) > 4.0: # somebody has been carried away
				h.rope.clear()
			if h.rope.pts.is_empty():
				h.rope.start(port.origin, b, h.way)
			h.rope.full = not f.is_empty()
			h.rope.blocked = clampf(h.pressure, 0.0, 1.0)
			h.rope.update(port.origin, port.basis.z, b, dt, t.basis.z, h.where != GROUND)
			_wave(h, t, dt)
			if host and h.where == GROUND and h.rope.over > 0.03: # the end is not longer than the hose
				var d: Vector3 = h.rope.pull.normalized() * (h.rope.over - 0.02)
				h.pos = world.slide(h.pos, d)
				h.vel = h.vel * 0.8 + d / dt * 0.35
	if host and Net.playing:
		tank = clampf(tank + dt * (Tune.tank_fill - use * Tune.tank_use), 0.0, 100.0)
		used += use * Tune.tank_use * dt * 24.0 # the truck has 2400 litres
		_send -= dt
		if _send <= 0.0:
			_send = 0.05
			for i in list.size():
				if list[i].where == GROUND and (list[i].on or list[i].vel != Vector3.ZERO):
					Net.hint("snake", [i, list[i].pos, list[i].yaw, list[i].pitch])


## The water runs through a new hose, and at the end the nozzle coughs. Everybody works it out alone, the host's result counts for the water
func _wave(h: Hose, t: Transform3D, dt: float) -> void:
	var was: float = h.age * Tune.wave
	h.age += dt
	var now: float = h.age * Tune.wave
	h.rope.front = now if h.there < 0.0 else 1000.0
	if h.there < 0.0:
		h.rope.shake(was - 0.2, now - 0.2, 0.013)
		h.rope.limp = 0.5
		if now > h.rope.length():
			h.there = 0.0
			Snd.at("blocked", t.origin, -4.0, 1.5)
	elif h.there < HICCUP:
		for c: float in COUGHS:
			if h.there <= c and h.there + dt > c:
				h.jerk = 1.0
				Snd.at("splash", t.origin, -2.0, 0.8 + c * 0.5)
				world.water.jet(t.origin, -t.basis.z, {speed = 3.0 + c * 7.0, spread = 0.16, power = 0.3}, 5 + int(c * 9.0), dt, h.by, 0)
				h.rope.shake(h.rope.length() - 2.0, h.rope.length() - 0.5, 0.02)
		h.there += dt


## Somebody stands on it: a balloon grows behind the foot. They step off: it races to the nozzle and bursts out
func _step_on(i: int, h: Hose, dt: float) -> void:
	h.foot = _foot_on(i, h) if h.on and h.ready() else -9.0
	var standing: bool = h.foot >= 0.0
	if standing and not h.blocked:
		Snd.at("blocked", nozzle(h).origin)
	if h.blocked and not standing:
		h.bulge = h.belly if h.on and h.pressure > 0.4 else -9.0
	h.blocked = standing
	if standing:
		h.pressure += dt
		h.fat = (Tune.balloon - 1.0) * (1.0 - exp(-h.pressure * 0.75))
		h.bulge = -9.0
		h.belly = maxf(0.0, h.foot - 0.20 - 0.10 * sqrt(h.fat))
	elif h.bulge >= 0.0:
		h.pressure = 0.0
		h.bulge += dt * RUSH
		if h.bulge > h.rope.length() - 0.1 or not h.on:
			if h.on:
				h.boost = 0.35 + 0.22 * h.fat
				h.jerk = 1.0
				Snd.at("burst", nozzle(h).origin)
			h.bulge = -9.0
			h.fat = 0.0
	else:
		h.pressure = 0.0
		h.fat = 0.0


## Where somebody stands on this hose (metres from the truck), or -9
func _foot_on(i: int, h: Hose) -> float:
	var best: float = 1000.0
	for id: int in Net.crew:
		if id == h.by:
			continue
		var on: int = world.player.foot if id == Net.id() else (world.people.mates[id].foot if world.people.mates.has(id) else -1)
		if on == i:
			var s: float = h.rope.at(world.people.foot(id), 0.6)
			best = minf(best, s if s >= 0.0 else h.rope.length() * 0.5)
	return best if best < 999.0 else -9.0


## A running hose on the ground. The water pushes the nozzle back, the stiff hose behind it buckles and swings it around:
## soft water lies still, normal water wags, full water goes wild. Only the host works this out, the others get the end
func _snake(h: Hose, f: Dictionary, dt: float) -> void:
	var floor_y: float = world.floor_under(h.pos)
	var air: float = h.pos.y - floor_y
	var k: float = f.kick * Tune.wild if f else 0.0
	if k <= 0.0:
		h.spin = Vector2.ZERO
		h.vel = Vector3(h.vel.x * 0.85, h.vel.y - 9.8 * dt, h.vel.z * 0.85)
		h.pos = world.slide(h.pos, Vector3(h.vel.x, 0, h.vel.z) * dt)
		h.pos.y = maxf(floor_y, h.pos.y + h.vel.y * dt)
		if h.pos.y <= floor_y:
			h.vel.y = 0.0
			if Vector2(h.vel.x, h.vel.z).length() < 0.05:
				h.vel = Vector3.ZERO
		h.pitch = move_toward(h.pitch, 0.06, dt)
		return
	var n: int = h.rope.pts.size()
	var along: Vector3 = h.rope.pts[n - 1] - h.rope.pts[n - 5] if n > 6 else Vector3.FORWARD
	var way: float = atan2(-along.x, -along.z)
	# the hose holds the nozzle straight, the water does not want that
	var twist: float = sin(h.time * 5.1) * 0.6 + sin(h.time * 8.3 + 1.0) * 0.8 + _rng.randfn(0.0, 1.6)
	h.spin.x += (angle_difference(h.yaw, way) * 34.0 + twist * 75.0 * sqrt(k)) * dt
	h.spin.y += ((0.05 - h.pitch) * 40.0 + (sin(h.time * 6.7) + _rng.randfn(0.0, 1.2)) * 45.0 * k) * dt
	h.spin *= maxf(0.0, 1.0 - 3.5 * dt)
	h.yaw = wrapf(h.yaw + h.spin.x * dt, -PI, PI)
	h.pitch = clampf(h.pitch + h.spin.y * dt, -0.75, 1.0)
	if air < 0.05 and h.pitch < -0.05: # it hits the ground with its nose and jumps
		h.spin.y = absf(h.spin.y) * 0.6
	var back: Vector3 = Basis.from_euler(Vector3(h.pitch, h.yaw, 0)).z
	var push: Vector3 = back * 42.0 * k
	if air < 0.03: # it rubs over the ground
		var side := Vector2(h.vel.x, h.vel.z)
		if side.length() < 0.3 and Vector2(push.x, push.z).length() < 8.0:
			push = Vector3.ZERO
			h.vel = Vector3(0, h.vel.y, 0)
		h.vel -= Vector3(h.vel.x, 0, h.vel.z) * minf(1.0, 3.0 * dt)
	h.vel += (push + Vector3(0, -9.8, 0)) * dt
	h.vel = (h.vel * maxf(0.0, 1.0 - 1.6 * dt)).limit_length(11.0)
	var to: Vector3 = world.slide(h.pos, Vector3(h.vel.x, 0, h.vel.z) * dt)
	if to == h.pos and k > 0.5: # a wall: back
		h.vel = Vector3(h.vel.x * -0.5, h.vel.y, h.vel.z * -0.5)
	h.pos = Vector3(to.x, h.pos.y + h.vel.y * dt, to.z)
	if h.pos.y < floor_y:
		h.pos.y = floor_y
		h.vel.y = absf(h.vel.y) * 0.35 if h.vel.y < -1.0 else 0.0
		if k > 0.5 and randf() < 0.3:
			Snd.at("whip", h.pos)
	if k > 0.5 and h.vel.length() > 6.0 and fmod(h.time, 0.5) < dt:
		Snd.at("whip", h.pos)


func _process(_dt: float) -> void:
	if not world.level:
		return
	for i in list.size():
		var h: Hose = list[i]
		var t: Transform3D = nozzle(h)
		h.coil.visible = h.port < 0 and h.where != HAND
		if h.coil.visible:
			h.coil.global_position = h.seen if h.where == GROUND else t.origin
		var f: Dictionary = flow_of(h)
		var eyes: bool = h.where == HAND and h.by == Net.id() and world.player.view == 0 # my hands draw the nozzle, see hands.gd
		h.rope.visible = h.port >= 0
		h.end.visible = h.port >= 0 and not eyes
		if h.port >= 0:
			var kick := Vector3(sin(h.time * 90.0), cos(h.time * 71.0), 2.0) * h.jerk * 0.02
			h.end.global_transform = t.translated_local(kick)
			if _beat != Clay.beat:
				set_nozzle(h.end, h.on, h.flow)
			var b: Vector3 = t * (kick + Vector3(0, 0, TAIL - 0.02))
			if eyes:
				# it hangs down at my right hip
				b = world.player.get_global_transform_interpolated() * Transform3D(Basis(Vector3.UP, world.player.yaw), Vector3.ZERO) * Vector3(0.36, 0.72 - 0.3 * world.player.crouch, 0.12)
			h.rope.say("front", h.rope.front)
			h.rope.say("flow", [0.45, 0.7, 1.0][h.flow] if f else 0.0)
			h.rope.say("foot", h.foot)
			h.rope.say("balloon", Vector2(h.belly, h.fat) if h.blocked else Vector2(h.bulge, h.fat if h.bulge >= 0.0 else 0.0))
			h.rope.draw(b)
		h.sound.volume_db = lerpf(h.sound.volume_db, [-14.0, -8.0, -3.0][h.flow] if f and tank > 0.0 else -60.0, 0.25)
		h.sound.pitch_scale = [1.25, 1.0, 0.85][h.flow]
	_beat = Clay.beat
