class_name Hoses
extends Node3D
## The hoses. Each one has two ends: one goes to a port of the truck, the other one is in somebody's hands or lies on the ground.
## A hose that lies on the ground keeps the water as it was: on stays on. With full water it whips around like a snake.
## Somebody who stands on a hose blocks it. The pressure rises, and when they step off, it bursts out.

enum { SHEET, HAND, GROUND }

const EYE: float = 1.52
const GRAB: float = 1.7

class Hose:
	var where: int = SHEET
	var by: int = 0 ## who holds it
	var port: int = -1
	var on: bool = false
	var flow: int = 0
	var pos: Vector3 ## the loose end, when it lies on the ground
	var yaw: float = 0.0
	var pitch: float = 0.0
	# not sent
	var rope: Rope
	var coil: Node3D
	var end: Node3D
	var sound: AudioStreamPlayer3D
	var carry: float = 0.0
	var blocked: bool = false
	var pressure: float = 0.0
	var boost: float = 0.0
	var drift: Vector3
	var time: float = 0.0
	var seen: Vector3 ## smooth position for guests

	func pack() -> Array:
		return [where, by, port, on, flow, pos, yaw, pitch]

	func unpack(a: Array) -> void:
		where = a[0]
		by = a[1]
		port = a[2]
		on = a[3]
		flow = a[4]
		pos = a[5]
		yaw = a[6]
		pitch = a[7]

var world: World
var list: Array[Hose] = []
var tank: float = 100.0
var used: float = 0.0 ## all water of this round
var _send: float = 0.0


func _ready() -> void:
	for i in Tune.HOSES:
		var h := Hose.new()
		h.rope = Rope.new()
		add_child(h.rope)
		h.coil = Scenery.coil(self, Vector3.ZERO)
		h.end = Scenery.nozzle(self, Vector3.ZERO)
		h.sound = Snd.loop("water", h.end)
		list.append(h)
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


func pack() -> Array:
	return list.map(func(h: Hose) -> Array: return h.pack())


func unpack(all: Array) -> void:
	for i in mini(all.size(), list.size()):
		var h: Hose = list[i]
		var was: Array = h.pack()
		h.unpack(all[i])
		if was[2] != h.port:
			h.rope.clear()
			var at: Vector3 = world.level.port(maxi(h.port, was[2])).origin
			Snd.at("connect" if h.port >= 0 else "disconnect", at)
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
	if not h.on or h.port < 0 or h.blocked:
		return {}
	return Tune.FLOW[h.flow] if tank > 0.0 else Tune.DRY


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
	h.drift = Vector3.ZERO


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
		var standing: bool = h.on and world.people.stands_on(i, h.by)
		if standing and not h.blocked:
			Snd.at("blocked", nozzle(h).origin)
		if h.blocked and not standing and h.pressure > 0.5:
			h.boost = minf(0.9, 0.35 + h.pressure * 0.2)
			Snd.at("burst", nozzle(h).origin)
		h.blocked = standing
		h.pressure = h.pressure + dt if standing else 0.0
		h.boost = maxf(0.0, h.boost - dt)
		h.time += dt
		var f: Dictionary = flow_of(h)
		if h.where == GROUND:
			if host:
				_snake(h, f, dt)
			h.seen = h.seen.lerp(h.pos, 1.0 if host else minf(1.0, dt * 14.0))
		var t: Transform3D = nozzle(h)
		if f:
			use += f.use
			h.carry += f.rate * dt * (1.7 if h.boost > 0.0 else 1.0)
			var n: int = int(h.carry)
			h.carry -= n
			world.water.jet(t.origin, -t.basis.z, f, n, dt, h.by, h.flow if tank > 0.0 else 0,
				(1.3 if h.boost > 0.0 else 1.0) * (1.0 + 0.1 * mini(3, world.people.helpers(h.by)))) # helping hands: the jet gets a little further
		if h.port >= 0:
			var port: Transform3D = world.level.port(h.port)
			h.rope.update(port.origin, port.basis.z, t.origin + t.basis.z * 0.42, dt)
		h.rope.full = h.on
		h.rope.blocked = clampf(h.pressure, 0.0, 1.0)
	if host and Net.playing:
		tank = clampf(tank + dt * (Tune.tank_fill - use * Tune.tank_use), 0.0, 100.0)
		used += use * Tune.tank_use * dt * 24.0 # the truck has 2400 litres
		_send -= dt
		if _send <= 0.0:
			_send = 0.05
			for i in list.size():
				if list[i].where == GROUND and list[i].on:
					Net.hint("snake", [i, list[i].pos, list[i].yaw, list[i].pitch])


## A running hose on the ground: soft water lies still, normal water wags, full water goes wild
func _snake(h: Hose, f: Dictionary, dt: float) -> void:
	var floor_y: float = world.floor_under(h.pos)
	if f.is_empty() or f.kick <= 0.0:
		h.pos.y = move_toward(h.pos.y, floor_y, dt * 4.0)
		h.pitch = move_toward(h.pitch, 0.12, dt)
		return
	var k: float = f.kick
	h.yaw += (sin(h.time * 5.3) * 2.2 + sin(h.time * 8.9 + 1.0) * 3.0) * k * dt + sin(h.time * 3.0) * 0.5 * dt
	h.pitch = 0.25 + k * (0.45 + 0.55 * sin(h.time * 6.7))
	if k > 0.5:
		var back: Vector3 = Basis.from_euler(Vector3(0, h.yaw, 0)).z
		h.drift = (h.drift + back * 26.0 * dt) * maxf(0.0, 1.0 - 3.2 * dt)
		var home: Vector3 = h.rope.pts[maxi(0, h.rope.pts.size() - 7)] if h.rope.pts.size() > 7 else h.pos
		var away: Vector3 = home - h.pos
		away.y = 0.0
		if away.length() > 2.2:
			h.drift += away * 9.0 * dt
		h.pos = world.slide(h.pos, h.drift * dt)
		h.pos.y = floor_y + 0.15 + 0.55 * absf(sin(h.time * 7.3))
		if fmod(h.time, 0.45) < dt:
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
		h.rope.visible = h.port >= 0
		h.end.visible = h.port >= 0 and not (h.where == HAND and h.by == Net.id())
		h.end.global_transform = t.translated_local(Vector3(0, 0, 0.3))
		var f: Dictionary = flow_of(h)
		h.sound.volume_db = lerpf(h.sound.volume_db, [-14.0, -8.0, -3.0][h.flow] if f and tank > 0.0 else -60.0, 0.25)
		h.sound.pitch_scale = [1.25, 1.0, 0.85][h.flow]
