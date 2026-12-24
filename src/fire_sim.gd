class_name FireSim
extends RefCounted
## The rules of the fire, taken over from "Drop Everything!" and made three-dimensional.
## Everything that can burn is divided into spots of about half a metre. A burning spot uses up its fuel, heats its neighbours (more upwards),
## throws sparks and dries wet things nearby. Water shrinks the flame first and soaks the spot; when it is soaked, the flame is out,
## but often embers stay. Embers dry their spot and light it again, unless they get more water.
## Only the host calls step() and douse(). The others get the result with pack_changes() and unpack().

signal happened(what: int, spot: int)

enum { OUT, EMBER_OUT, FLARE, BURNT, LIT }

const SIZE: float = 0.5
const REACH: float = 0.98
## ign: heat needed to catch fire, fuel: seconds of burning, heat: how hot it burns, coal: leaves embers
const KIND: Dictionary = {
	wood = {ign = 230.0, fuel = 34.0, heat = 1.0, coal = true},
	beam = {ign = 290.0, fuel = 60.0, heat = 0.9, coal = true},
	hay = {ign = 120.0, fuel = 15.0, heat = 1.3, coal = true},
	cloth = {ign = 150.0, fuel = 12.0, heat = 1.15, coal = false},
	paper = {ign = 130.0, fuel = 10.0, heat = 1.2, coal = false},
}

var pos: PackedVector3Array = []
var area: PackedInt32Array = [] ## which fire of the level the spot belongs to
var ign: PackedFloat32Array = []
var fuel0: PackedFloat32Array = []
var fuel: PackedFloat32Array = []
var hot: PackedFloat32Array = []
var coal: PackedByteArray = []
var temp: PackedFloat32Array = []
var wet: PackedFloat32Array = []
var burn: PackedFloat32Array = []
var glow: PackedFloat32Array = []
var deep: PackedFloat32Array = []
var was: PackedByteArray = [] ## has burnt before
var hit: PackedFloat32Array = [] ## when water last came
var near: Array[PackedInt32Array] = []
var near_w: Array[PackedFloat32Array] = [] ## how much heat goes there
var time: float = 0.0
var keep: Dictionary = {} ## area -> share of the fuel that never burns (practice fires)
var wind: Vector3 = Vector3(0.3, 0.0, 0.1)
var rng := RandomNumberGenerator.new()

var _hash: Dictionary = {}
var _sent: PackedInt32Array = []
var _again: int = 0


func add(p: Vector3, kind: String, in_area: int = 0) -> int:
	var k: Dictionary = KIND[kind]
	pos.append(p)
	area.append(in_area)
	ign.append(k.ign)
	fuel0.append(k.fuel)
	fuel.append(k.fuel)
	hot.append(k.heat)
	coal.append(1 if k.coal else 0)
	temp.append(20.0)
	for a: PackedFloat32Array in [wet, burn, glow, deep]:
		a.append(0.0)
	was.append(0)
	hit.append(-99.0)
	_sent.append(-1)
	var i: int = pos.size() - 1
	var key: Vector3i = _cell(p)
	if not _hash.has(key):
		_hash[key] = PackedInt32Array()
	_hash[key].append(i)
	return i


func _cell(p: Vector3) -> Vector3i:
	return Vector3i((p / 1.0).floor())


## Spots within r metres
func around(p: Vector3, r: float) -> PackedInt32Array:
	var out: PackedInt32Array = []
	var a: Vector3i = _cell(p - Vector3.ONE * r)
	var b: Vector3i = _cell(p + Vector3.ONE * r)
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			for z in range(a.z, b.z + 1):
				var list: Variant = _hash.get(Vector3i(x, y, z))
				if list == null:
					continue
				for i: int in list:
					if pos[i].distance_squared_to(p) <= r * r:
						out.append(i)
	return out


## Call once after all spots are there: finds out who heats whom
func link() -> void:
	near.clear()
	near_w.clear()
	for i in pos.size():
		var ids: PackedInt32Array = []
		var ws: PackedFloat32Array = []
		for k: int in around(pos[i], REACH):
			if k == i:
				continue
			var d: Vector3 = pos[k] - pos[i]
			var l: float = d.length()
			var up: float = d.y / maxf(l, 0.01) # -1 below, 1 above
			ids.append(k)
			ws.append(clampf(1.25 - l, 0.15, 0.8) * (1.0 if absf(up) < 0.35 else (2.0 if up > 0.0 else 0.4)))
		near.append(ids)
		near_w.append(ws)


func light(i: int, strength: float = 0.3) -> void:
	if fuel[i] <= 0.0:
		return
	burn[i] = maxf(burn[i], strength)
	temp[i] = 450.0
	glow[i] = 0.0
	wet[i] = 0.0


func light_at(p: Vector3, r: float) -> void:
	for i: int in around(p, r):
		light(i)


## Everything new again in this area (-1: everywhere)
func restore(which: int = -1) -> void:
	for i in pos.size():
		if which >= 0 and area[i] != which:
			continue
		fuel[i] = fuel0[i]
		temp[i] = 20.0
		wet[i] = 0.0
		burn[i] = 0.0
		glow[i] = 0.0
		deep[i] = 0.0
		was[i] = 0
		hit[i] = -99.0


## [flames, embers, share that is left 0..1]
func count(which: int = -1) -> Array:
	var flames: int = 0
	var embers: int = 0
	var left: float = 0.0
	var all: float = 0.0
	for i in pos.size():
		if which >= 0 and area[i] != which:
			continue
		if burn[i] > 0.0:
			flames += 1
		elif glow[i] > 0.0:
			embers += 1
		left += fuel[i] / fuel0[i]
		all += 1.0
	return [flames, embers, left / maxf(all, 1.0)]


func step(dt: float) -> void:
	time += dt
	var grow: float = Tune.grow
	var heat: float = Tune.heat
	var rise: float = Tune.rise * 0.5
	var use: float = dt / maxf(Tune.last, 0.05)
	for i in pos.size():
		var b: float = burn[i]
		if b > 0.0:
			if wet[i] > 0.45: # soaked: the flame is out
				burn[i] = 0.0
				was[i] = 1
				wet[i] = 0.9
				temp[i] = 90.0
				if coal[i] and rng.randf() < Tune.ember_chance:
					glow[i] = rng.randf_range(0.6, 1.0)
					deep[i] = Tune.ember_deep_time if rng.randf() < Tune.ember_deep else 0.0
				happened.emit(OUT, i)
				continue
			b = minf(1.0, b + dt * grow)
			burn[i] = b
			temp[i] = 420.0 + 200.0 * b
			fuel[i] = maxf(fuel[i] - use * (0.35 + 0.65 * b), keep.get(area[i], 0.0) * fuel0[i])
			wet[i] = maxf(0.0, wet[i] - dt * Tune.dry)
			var h: float = heat * hot[i] * b * dt
			var ids: PackedInt32Array = near[i]
			var ws: PackedFloat32Array = near_w[i]
			for n in ids.size():
				var k: int = ids[n]
				if burn[k] > 0.0 or fuel[k] <= 0.0:
					continue
				var back: bool = was[k] == 1 and time - hit[k] > 2.0 # burnt before and no water lately: catches again easily
				if wet[k] > 0.0:
					wet[k] = maxf(0.0, wet[k] - dt * (Tune.flare + (0.12 if back else 0.0)) * b * ws[n])
				if back and wet[k] < 0.2 and rng.randf() < dt * Tune.relight * b * ws[n]:
					light(k, 0.2)
					happened.emit(FLARE, k)
				else:
					temp[k] += h * ws[n] * (rise if ws[n] > 0.9 else 1.0) * (1.0 - minf(1.0, wet[k] * 2.0))
			if rng.randf() < dt * Tune.sparks * b:
				_spark(i)
			if fuel[i] <= 0.0:
				fuel[i] = 0.0
				burn[i] = 0.0
				happened.emit(BURNT, i)
			continue
		var g: float = glow[i]
		if g > 0.0:
			if deep[i] > 0.0: # a stubborn one: only seconds of water count
				g = maxf(g, 0.9)
				if time - hit[i] < 0.2:
					deep[i] -= dt
			else:
				g -= dt * 0.006
			glow[i] = g
			if g <= 0.02:
				glow[i] = 0.0
				happened.emit(EMBER_OUT, i)
			else:
				wet[i] = maxf(0.0, wet[i] - dt * Tune.ember_dry * (0.4 + g))
				if wet[i] < 0.15 and rng.randf() < dt * Tune.ember_light * g:
					light(i, 0.3)
					for k: int in near[i]:
						if burn[k] <= 0.0:
							wet[k] = minf(wet[k], 0.1)
					happened.emit(FLARE, i)
					continue
		var t: float = temp[i]
		if t > 21.0:
			t -= (t - 20.0) * dt * 0.16
			if wet[i] > 0.0 and t > 60.0: # water boils away and takes heat with it
				var e: float = minf(wet[i], dt * 0.35)
				wet[i] -= e
				t = maxf(20.0, t - e * 520.0)
			temp[i] = t
			if t > ign[i] and wet[i] < 0.12 and fuel[i] > 0.0:
				burn[i] = 0.12
				happened.emit(LIT, i)
		elif wet[i] > 0.0:
			wet[i] = maxf(0.0, wet[i] - dt * 0.012)


## A spark flies with the wind and lights something that burns easily
func _spark(from: int) -> void:
	var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.3, 1), rng.randf_range(-1, 1)) + wind
	var hits: PackedInt32Array = around(pos[from] + dir * rng.randf_range(1.0, 2.6), 0.6)
	if hits.is_empty():
		return
	var k: int = hits[rng.randi() % hits.size()]
	if burn[k] <= 0.0 and fuel[k] > 0.0 and wet[k] < 0.12 and ign[k] < 280.0:
		light(k, 0.15)
		happened.emit(LIT, k)


## A drop of water lands at p. power: what this drop is worth. Returns true if it hit something hot
func douse(p: Vector3, power: float) -> bool:
	var sizzle: bool = false
	var r: float = Tune.wide
	for i: int in around(p, r):
		var f: float = power * (1.0 - 0.6 * pos[i].distance_to(p) / r)
		sizzle = _wet(i, f) or sizzle
		if Tune.runoff > 0.0: # it runs down
			for k: int in near[i]: # most of it down, a little around the corner
				_wet(k, f * Tune.runoff * (0.35 if pos[k].y < pos[i].y - 0.2 else 0.1))
	return sizzle


func _wet(i: int, f: float) -> bool:
	hit[i] = time
	if glow[i] > 0.0:
		if deep[i] <= 0.0:
			glow[i] = maxf(0.001, glow[i] - Tune.ember_cool * f)
		wet[i] = minf(1.0, wet[i] + 0.08 * f)
		return true
	if burn[i] > 0.0: # a flame shrinks first and needs a steady jet
		burn[i] = maxf(0.08, burn[i] - Tune.shrink * f)
		wet[i] = minf(1.0, wet[i] + Tune.soak * f)
		return true
	var was_hot: bool = temp[i] > 110.0
	temp[i] = maxf(20.0, temp[i] - 60.0 * f)
	wet[i] = minf(1.0, wet[i] + 0.12 * f)
	return was_hot


## How hot it is at p, 0 = nice, 1 = your trousers will catch fire soon
func heat_at(p: Vector3) -> float:
	var sum: float = 0.0
	for i: int in around(p, 1.5):
		if burn[i] > 0.0:
			sum += burn[i] * (1.0 - pos[i].distance_to(p) / 1.6)
	return sum


## Four small numbers per spot, 5 bits each: flame, embers, burnt, wet
func _state(i: int) -> int:
	var b: int = ceili(clampf(burn[i], 0.0, 1.0) * 31.0)
	var g: int = ceili(clampf(glow[i], 0.0, 1.0) * 31.0)
	var c: int = ceili((1.0 - fuel[i] / fuel0[i]) * 31.0)
	var w: int = ceili(clampf(wet[i], 0.0, 1.0) * 31.0)
	return b | g << 5 | c << 10 | w << 15


## What changed since the last call: 2 bytes number, 3 bytes state. all = true for somebody who just joined
func pack_changes(all: bool = false) -> PackedByteArray:
	var out: PackedByteArray = []
	if not all: # a few spots are always sent again, so that everybody ends up with the same picture
		for n in mini(8, pos.size()):
			_again = (_again + 1) % pos.size()
			_sent[_again] = -1
	for i in pos.size():
		var s: int = _state(i)
		if s == _sent[i] and not all:
			continue
		if not all:
			_sent[i] = s
		out.append(i & 255)
		out.append(i >> 8)
		out.append(s & 255)
		out.append(s >> 8 & 255)
		out.append(s >> 16)
	return out


## Takes over what the host sent. Tells what happened, so that sounds and steam come here, too
func unpack(data: PackedByteArray) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for o in range(0, data.size() - 4, 5):
		var i: int = data[o] | data[o + 1] << 8
		if i >= pos.size():
			continue
		var s: int = data[o + 2] | data[o + 3] << 8 | data[o + 4] << 16
		var b: float = (s & 31) / 31.0
		var g: float = (s >> 5 & 31) / 31.0
		var burnt: bool = (s >> 10 & 31) == 31
		if burn[i] > 0.0 and b <= 0.0:
			happened.emit(BURNT if burnt else OUT, i)
		elif burn[i] <= 0.0 and b > 0.0:
			happened.emit(FLARE if glow[i] > 0.0 or was[i] == 1 else LIT, i)
		elif glow[i] > 0.0 and g <= 0.0:
			happened.emit(EMBER_OUT, i)
		was[i] = 1 if (was[i] == 1 or burn[i] > 0.0) and (s >> 10 & 31) > 0 else 0
		burn[i] = b
		glow[i] = g
		fuel[i] = fuel0[i] * (1.0 - (s >> 10 & 31) / 31.0)
		wet[i] = (s >> 15 & 31) / 31.0
		ids.append(i)
	return ids
