class_name Rope
extends MeshInstance3D
## One hose between a port of the truck and its loose end. It lies where you walked, goes around posts, hangs over edges, gets pulled tight.
## The points are moved here (update, 60 times a second), the round clay sausage is put on them by shaders/hose.gdshader.
## Only the part that moves is worked out: a hose that lies still costs next to nothing.
## Only the two ends are the same on all computers, everything between them is worked out by each one alone.

const SEG: float = 0.26 ## metres from point to point
const MAX: int = int(Tune.HOSE_LENGTH / SEG) ## pieces when all of it is out
const ROOM: int = 112 ## points in the shader
const WIDTH: float = 0.055 ## half as thick as the hose
const NEAR: float = 0.055 ## things closer than this are looked at
const TURNS: int = 3

var pts: PackedVector3Array = []
var old: PackedVector3Array = []
var tail: float = SEG ## length of the last piece: here the hose comes out of the hand and goes back in
var full: bool = false ## water runs
var blocked: float = 0.0
var pull: Vector3 = Vector3.ZERO ## how the hose pulls at the one who holds it, when all of it is out
var over: float = 0.0 ## metres that are missing
var front: float = 0.0 ## so far the water has come, metres from the truck
var limp: float = 0.0 ## seconds in which it slips easily (it has just been shaken)
var others: Array[Rope] = [] ## hoses below this one

# What each point (n1, n2) and each piece (nm, tm: where on the piece) touches: planes
var _n1: PackedVector3Array = []
var _d1: PackedFloat32Array = []
var _n2: PackedVector3Array = []
var _d2: PackedFloat32Array = []
var _nm: PackedVector3Array = []
var _dm: PackedFloat32Array = []
var _tm: PackedFloat32Array = []
var _qa: PackedVector3Array = [] ## where the piece was when it was last looked at
var _qb: PackedVector3Array = []
var _lies: PackedFloat32Array = []
var _lo: int = 0 ## the points from here ...
var _hi: int = -1 ## ... to here are awake
var _calm: int = 0
var _still: float = 0.0 ## seconds since something from outside has moved it
var _round: int = 0
var _cells: Dictionary = {} ## where this hose lies, for the ones above it
var _cells_old: int = 0
var _dirty: bool = true
var _way: PackedVector4Array = []
var _ups: PackedVector4Array = []
var _up_at: PackedVector3Array = []
var _mat: ShaderMaterial
var _said: Dictionary = {}
var _shape := CapsuleShape3D.new()
var _dot := SphereShape3D.new()
var _ball := SphereShape3D.new()
var _ball_at := Transform3D.IDENTITY
var _near := PhysicsShapeQueryParameters3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _spot := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()

static var _tubes: Array[ArrayMesh] = []


func _ready() -> void:
	top_level = true
	_shape.radius = WIDTH + NEAR
	_shape.height = SEG + _shape.radius * 2.0
	_query.shape = _shape
	_query.collision_mask = 3
	_ball.radius = WIDTH + NEAR
	_near.shape = _ball
	_near.collision_mask = 3
	_dot.radius = 0.012
	_spot.shape = _dot
	_spot.collision_mask = 3
	_ray.collision_mask = 3
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/hose.gdshader")
	_mat.set_shader_parameter("skin_tex", Clay.skin)
	_mat.set_shader_parameter("skin_size", 0.5)
	_mat.set_shader_parameter("bump", 1.5)
	_mat.set_shader_parameter("seg", SEG)
	_mat.set_shader_parameter("blue", Hoses.BLUE)
	_mat.set_shader_parameter("cream", Hoses.CREAM)
	material_override = _mat
	for a: PackedVector3Array in [_n1, _n2, _nm, _qa, _qb, _up_at]:
		a.resize(ROOM)
	for a: PackedFloat32Array in [_d1, _d2, _dm, _tm, _lies]:
		a.resize(ROOM)
	_way.resize(ROOM)
	_ups.resize(ROOM)
	if _tubes.is_empty():
		for k in 4:
			_tubes.append(tube(Tune.HOSE_LENGTH * (k + 1) / 4.0 + 0.3))
	mesh = _tubes[0]


func clear() -> void:
	pts.clear()
	old.clear()
	_cells.clear()
	pull = Vector3.ZERO
	over = 0.0
	_hi = -1
	_lo = 0


## Metres of hose that are out
func length() -> float:
	return maxf(0.0, (pts.size() - 2) * SEG + tail)


## a: the port, b: the loose end. way: the points another computer has sent, if there are any
func start(a: Vector3, b: Vector3, way: PackedVector3Array = PackedVector3Array()) -> void:
	clear()
	if way.size() > 4 and way.size() <= MAX + 2:
		pts = way.duplicate()
	else:
		var long: float = a.distance_to(b)
		var n: int = clampi(roundi(long / SEG), 4, MAX)
		for i in n + 1:
			var p: Vector3 = a.lerp(b, float(i) / n)
			p.y -= sin(PI * i / n) * minf(0.5, long * 0.2)
			p.y = maxf(p.y, minf(minf(a.y, b.y), WIDTH + 0.01))
			pts.append(p)
	tail = SEG
	old = pts.duplicate()
	for i in ROOM:
		_forget(i)
	wake(0, pts.size())


func wake(from: int, to: int) -> void:
	_lo = mini(_lo, from) if _hi >= _lo else from
	_hi = maxi(_hi, to) if _hi >= _lo else to
	_lo = maxi(_lo, 2)
	_calm = 0
	_still = 0.0


func asleep() -> bool:
	return _hi < _lo


func _forget(i: int) -> void:
	_qa[i] = Vector3(0, -999, 0)
	_n1[i] = Vector3.ZERO
	_n2[i] = Vector3.ZERO
	_nm[i] = Vector3.ZERO
	_lies[i] = 0.0


## a: the port, out: away from the truck, b: the loose end, back: the way the hose leaves the nozzle, held: somebody holds it, so more can come out
func update(a: Vector3, out: Vector3, b: Vector3, dt: float, back: Vector3 = Vector3.ZERO, held: bool = true) -> void:
	if pts.size() < 5:
		start(a, b)
	var n: int = pts.size()
	if held:
		n = _reel(b, dt)
	if not pts[0].is_equal_approx(a):
		wake(2, 8)
	if pts[n - 1].distance_squared_to(b) > 0.000001:
		wake(n - 6, n)
	pts[0] = a
	pts[1] = a + out * SEG
	pts[n - 1] = b
	_cells_old += 1
	if _cells_old > 8 and _hi >= _lo:
		_remember(n)
	_patrol(n)
	limp = maxf(0.0, limp - dt)
	_still += dt
	over = 0.0
	pull = Vector3.ZERO
	if _hi < _lo:
		return
	_dirty = true
	_move(n, dt)
	_look(n)
	_solve(n, back)
	_settle(n)
	# too short: it pulls at whoever holds the end
	var d: Vector3 = pts[n - 2] - b
	over = maxf(0.0, d.length() - tail)
	if over > 0.004:
		var way: Vector3 = pts[maxi(1, n - 4)] - b
		pull = way.normalized() * minf((over - 0.004) * 3.0, 0.9) if length() > MAX * SEG - 0.02 or not held else Vector3.ZERO


## Hose comes out of the hand when it gets tight, and goes back in when there is too much of it
func _reel(b: Vector3, dt: float) -> int:
	var n: int = pts.size()
	var k: int = mini(9, n - 2)
	var long: float = (k - 1) * SEG + tail
	var far: float = b.distance_to(pts[n - 1 - k])
	var tight: float = far / long
	var more: float = maxf((tight - 0.91) * long * 0.5, b.distance_to(pts[n - 2]) - tail - (0.05 if tight > 0.8 else 0.15))
	if more > 0.0:
		tail += minf(more, 11.0 * dt)
	elif tight < 0.70 and n > 6:
		tail -= minf((0.70 - tight) * long * 0.4, 7.0 * dt)
	tail = minf(tail, MAX * SEG - (n - 2) * SEG)
	if tail > SEG * 1.6 and n <= MAX:
		var d: Vector3 = b - pts[n - 2]
		var at: Vector3 = pts[n - 2] + d * (SEG / tail)
		tail -= SEG
		pts.insert(n - 1, at)
		old.insert(n - 1, at - (pts[n - 2] - old[n - 2]))
		_forget(n - 1)
		_forget(n)
		n += 1
		wake(n - 6, n)
	elif tail < SEG * 0.5 and n > 6:
		tail += SEG
		pts.remove_at(n - 2)
		old.remove_at(n - 2)
		_forget(n - 3)
		_forget(n - 2)
		n -= 1
		wake(n - 6, n)
	return n


func _move(n: int, dt: float) -> void:
	var fall := Vector3(0, -9.0 * dt * dt, 0)
	for i in range(_lo, mini(_hi, n - 2) + 1):
		var p: Vector3 = pts[i]
		var v: Vector3 = (p - old[i]).limit_length(0.12) * (0.55 if _lies[i] > 0.5 else 0.975)
		old[i] = p
		pts[i] = p + v + fall


## What is near? Each piece remembers it until it has moved a few centimetres
func _look(n: int) -> void:
	for i in range(_lo - 1, mini(_hi, n - 2) + 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		if a.distance_squared_to(_qa[i]) + b.distance_squared_to(_qb[i]) > 0.0009:
			_touch(i, n, a, b)


func _touch(i: int, n: int, a: Vector3, b: Vector3) -> void:
	_qa[i] = a
	_qb[i] = b
	var n1 := Vector3.ZERO
	var n2 := Vector3.ZERO
	var nm := Vector3.ZERO
	var d1: float = 0.0
	var d2: float = 0.0
	var dm: float = 0.0
	var d: Vector3 = b - a
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# the point
	_ball_at.origin = a
	_near.transform = _ball_at
	var hits: Array[Vector3] = space.collide_shape(_near, 6)
	for k in range(0, hits.size(), 2):
		var on: Vector3 = hits[k + 1]
		var w: Vector3 = on - hits[k]
		var deep: float = w.length()
		if deep < 0.0001:
			continue
		w /= deep
		if w.y < 0.3 and (w.y < -0.6 or not _real(space, on, w)):
			continue
		var dist: float = w.dot(on) + WIDTH
		if n1 == Vector3.ZERO:
			n1 = w
			d1 = dist
		elif w.dot(n1) > 0.97:
			d1 = maxf(d1, dist)
		elif n2 == Vector3.ZERO or dist - w.dot(a) > d2 - n2.dot(a):
			n2 = w
			d2 = dist
	# the piece behind it: an edge or a post between two points
	var l: float = maxf(d.length(), 0.001)
	var y: Vector3 = d / l
	var x: Vector3 = y.cross(Vector3.RIGHT if absf(y.x) < 0.8 else Vector3.UP).normalized()
	_query.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	var gap: float = 1e9
	hits = space.collide_shape(_query, 6)
	for k in range(0, hits.size(), 2):
		var on: Vector3 = hits[k + 1]
		var w: Vector3 = on - hits[k]
		var deep: float = w.length()
		if deep < 0.0001:
			continue
		w /= deep
		var t: float = (hits[k] - a).dot(y) / l
		var end: bool = t < 0.08 or t > 0.92
		if w.y < -0.6 or (end and w.y < 0.6 and deep > NEAR): # deep in a post: back to where it came from
			_ray.from = (old[i] + old[i + 1]) * 0.5
			_ray.to = (a + b) * 0.5
			var hit: Dictionary = space.intersect_ray(_ray)
			if not hit or hit.normal.y > 0.6:
				_spot.transform.origin = (a + b) * 0.5 + Vector3.UP * 0.35 # higher up the way out is to the side
				var up: Array[Vector3] = space.collide_shape(_spot, 1)
				if up.is_empty() or up[0].is_equal_approx(up[1]) or absf((up[1] - up[0]).normalized().y) > 0.5:
					continue
				hit = {position = up[1], normal = (up[1] - up[0]).normalized()}
				if _nm[i] != Vector3.ZERO and _nm[i].dot(hit.normal) < 0.0: # not out at the other side
					nm = _nm[i]
					dm = _dm[i]
					gap = -1.0
					continue
			on = hit.position
			w = hit.normal
			t = 0.5
		elif end or (w.y < 0.3 and not _real(space, on, w)):
			continue
		var free: float = w.dot(a.lerp(b, t)) - w.dot(on) - WIDTH
		if free < gap:
			gap = free
			nm = w
			dm = w.dot(on) + WIDTH
			_tm[i] = t
	# hoses below: this one lies on top of them
	var mid: Vector3 = (a + b) * 0.5
	for o: Rope in others:
		var j: int = o._below(mid, 1 << 30 if o != self else i - 9)
		if j < 0:
			continue
		var c: Vector3 = o.pts[j]
		var e: Vector3 = o.pts[j + 1] - c
		var bent: float = d.x * e.z - d.z * e.x
		if absf(bent) < 0.004:
			continue
		var t: float = ((c.x - a.x) * e.z - (c.z - a.z) * e.x) / bent
		var u: float = ((c.x - a.x) * d.z - (c.z - a.z) * d.x) / bent
		if t < -0.1 or t > 1.1 or u < -0.1 or u > 1.1:
			continue
		var top: float = c.y + e.y * u + WIDTH * 2.0
		if a.y + d.y * t > top - WIDTH * 2.6 and nm == Vector3.ZERO:
			nm = Vector3.UP
			dm = top
			_tm[i] = clampf(t, 0.05, 0.95)
	_n1[i] = n1
	_d1[i] = d1
	_n2[i] = n2
	_d2[i] = d2
	_nm[i] = nm
	_dm[i] = dm


## Two slabs next to each other are not a wall: is there really something behind this place?
func _real(space: PhysicsDirectSpaceState3D, on: Vector3, w: Vector3) -> bool:
	_spot.transform.origin = on - w * 0.014
	return not space.collide_shape(_spot, 1).is_empty()


## Remembers where it lies, for the hoses on top of it
func _remember(n: int) -> void:
	_cells_old = 0
	_cells.clear()
	for i in range(1, n - 1):
		var p: Vector3 = (pts[i] + pts[i + 1]) * 0.5
		var c := Vector2i(floori(p.x * 3.4), floori(p.z * 3.4))
		if not _cells.has(c):
			_cells[c] = i


## The piece that lies below this place, or -1. Only pieces with a number up to most
func _below(p: Vector3, most: int) -> int:
	if _cells.is_empty() or not visible:
		return -1
	var x: float = p.x * 3.4 - 0.5
	var z: float = p.z * 3.4 - 0.5
	var c := Vector2i(floori(x), floori(z))
	var best: int = -1
	var low: float = 0.1
	for k in 4:
		var i: int = _cells.get(Vector2i(c.x + (k & 1), c.y + (k >> 1)), -1)
		if i < 0 or i > most or i + 1 >= pts.size():
			continue
		for j in range(maxi(1, i - 1), mini(i + 2, pts.size() - 1)):
			var q: Vector3 = (pts[j] + pts[j + 1]) * 0.5 - p
			var far: float = q.x * q.x + q.z * q.z
			if far < low and absf(q.y) < 0.5:
				low = far
				best = j
	return best


## Looks at two pieces after the other, also when it sleeps: something may have burnt down below it
func _patrol(n: int) -> void:
	for k in 2:
		_round = (_round + 1) % (n - 1)
		var i: int = _round
		if i < 1:
			continue
		var was: Vector3 = _n1[i]
		var had: float = _d1[i]
		var mid: Vector3 = _nm[i]
		var low: float = _dm[i]
		_touch(i, n, pts[i], pts[i + 1])
		if not was.is_equal_approx(_n1[i]) or absf(had - _d1[i]) > 0.002 or not mid.is_equal_approx(_nm[i]) or absf(low - _dm[i]) > 0.002:
			var long: float = 0.0 if _hi < _lo else _still
			wake(i - 4, i + 4)
			_still = long


## Keeps the length, bends it back, keeps it out of things. From the loose end to the truck and back again
func _solve(n: int, back: Vector3) -> void:
	var lo: int = _lo
	var hi: int = mini(_hi, n - 2)
	if hi < lo:
		return
	var wet: int = int(front / SEG) # up to this point it is full of water
	var hard: float = lerpf(0.02, 0.5, Tune.stiff)
	var free_wet: float = SEG * SEG * 0.5 / lerpf(0.25, 1.1, Tune.stiff) # how far a point may be from the middle of its neighbours
	var free_dry: float = SEG * SEG * 0.5 / 0.2
	var p: Vector3
	var a: Vector3
	var c: Vector3
	var d: Vector3
	var w: Vector3
	var l: float
	var f: float
	for turn in TURNS:
		for way: int in [-1, 1]:
			var i: int = hi if way < 0 else lo
			var end: int = lo - 1 if way < 0 else hi + 1
			if way < 0 and hi == n - 2 and back != Vector3.ZERO: # it leaves the nozzle straight
				pts[hi] = pts[hi].lerp(pts[n - 1] + back * tail, 0.22)
			p = pts[i]
			a = pts[i - 1]
			c = pts[i + 1]
			while i != end:
				# length: the one who is pulled moves
				if way < 0:
					d = c - p
					l = d.length() + 0.00001
					f = (l - (SEG if i < n - 2 else tail)) / l
					d *= f if f > 0.0 else f * 0.3 # it can be pushed together a little
					if i < hi:
						p += d * 0.8
						c -= d * 0.2
					else:
						p += d
				else:
					d = a - p
					l = d.length() + 0.00001
					f = (l - SEG) / l
					d *= f if f > 0.0 else f * 0.3
					if i > lo:
						p += d * 0.8
						a -= d * 0.2
					else:
						p += d
				# stiffness
				d = (a + c) * 0.5 - p
				l = d.length()
				if i < wet:
					f = hard * 0.22 + (maxf(0.0, l - free_wet) / (l + 0.0001)) * 0.8
				else:
					f = 0.004 + (maxf(0.0, l - free_dry) / (l + 0.0001)) * 0.8
				d *= f
				p += d * 0.6
				if i > lo:
					a -= d * 0.3
				if i < hi:
					c -= d * 0.3
				# things in the way
				w = _nm[i]
				if w != Vector3.ZERO:
					f = _tm[i]
					l = w.dot(p) * (1.0 - f) + w.dot(c) * f - _dm[i]
					if l < 0.0:
						l /= (1.0 - f) * (1.0 - f) + f * f
						p -= w * (l * (1.0 - f))
						if i < hi:
							c -= w * (l * f)
				w = _n1[i]
				if w != Vector3.ZERO:
					l = w.dot(p) - _d1[i]
					if l < 0.0:
						p -= w * l
					w = _n2[i]
					if w != Vector3.ZERO:
						l = w.dot(p) - _d2[i]
						if l < 0.0:
							p -= w * l
				pts[i] = p
				if way < 0:
					if i < hi:
						pts[i + 1] = c
					c = p
					p = a
					i -= 1
					a = pts[i - 1] if i > 0 else p
				else:
					if i > lo:
						pts[i - 1] = a
					a = p
					p = c
					i += 1
					c = pts[i + 1] if i < n - 1 else p


## Friction. What hardly moves stays exactly where it was: nothing crawls
func _settle(n: int) -> void:
	var first: int = 9999
	var final: int = -1
	var fast: PackedInt32Array = []
	var hold: float = 0.0026 * Tune.grip * (0.15 if limp > 0.0 else 1.0)
	var glue: float = 0.0008 * minf(Tune.grip, 1.0) + clampf((_still - 1.2) * 0.0015, 0.0, 0.003) # clay does not tremble, and after a while it stops moving
	glue *= glue
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i in range(_lo, mini(_hi, n - 2) + 1):
		var p: Vector3 = pts[i]
		var was: Vector3 = old[i]
		var w: Vector3 = _n1[i]
		var lies: float = 0.0
		if w != Vector3.ZERO:
			var gap: float = w.dot(p) - _d1[i]
			if gap < 0.0:
				p -= w * gap
			if gap < 0.004:
				lies = 1.0 if w.y > 0.5 else 0.6
				var d: Vector3 = p - was
				var side: Vector3 = d - w * w.dot(d)
				var l: float = side.length()
				p -= side if l < hold else side * (hold / l)
			w = _n2[i]
			if w != Vector3.ZERO:
				gap = w.dot(p) - _d2[i]
				if gap < 0.0:
					p -= w * gap
		if lies == 0.0 and _nm[i] != Vector3.ZERO and _nm[i].dot(pts[i].lerp(pts[i + 1], _tm[i])) - _dm[i] < 0.01:
			lies = 0.5
			p = p.lerp(was, 0.3)
		_lies[i] = lies
		var far: float = p.distance_squared_to(was)
		if far < glue:
			p = was
			far = 0.0
		if far > 0.008: # so fast that it could be behind a wall now
			_ray.from = was
			_ray.to = p
			var hit: Dictionary = space.intersect_ray(_ray)
			if hit:
				p = hit.position + hit.normal * WIDTH
		if far > 0.0:
			first = mini(first, i)
			final = i
		pts[i] = p
		if p.distance_squared_to(_qa[i]) > NEAR * NEAR: # pulled further than it has looked: look again
			fast.append(i)
	if fast.size() > 0:
		_push_out(fast, n)
		_solve(n, Vector3.ZERO)
		fast.clear()
		for i in range(_lo, mini(_hi, n - 2) + 1):
			if pts[i].distance_squared_to(_qa[i]) > 0.0009:
				fast.append(i)
		_push_out(fast, n)
	if final < 0:
		_calm += 1
		if _calm > 12:
			_hi = -1
			_lo = 0
			_remember(n)
			for i in n:
				old[i] = pts[i]
		return
	_calm = 0
	_lo = maxi(2, first - 5 if first > _lo + 2 else first - 14)
	_hi = mini(n, final + 5 if final < _hi - 2 else final + 14)


## For points that were pulled further than they had looked: look again, and out of everything
func _push_out(which: PackedInt32Array, n: int) -> void:
	for i in which:
		_touch(i, n, pts[i], pts[i + 1])
		if _n1[i] != Vector3.ZERO:
			pts[i] -= _n1[i] * minf(0.0, _n1[i].dot(pts[i]) - _d1[i])
		if _nm[i] != Vector3.ZERO:
			var t: float = _tm[i]
			var deep: float = _nm[i].dot(pts[i].lerp(pts[i + 1], t)) - _dm[i]
			if deep < 0.0:
				deep /= (1.0 - t) * (1.0 - t) + t * t
				pts[i] -= _nm[i] * (deep * (1.0 - t))
				if i < n - 2:
					pts[i + 1] -= _nm[i] * (deep * t)


## The wave of water runs through: it jumps
func shake(from: float, to: float, how: float) -> void:
	var i0: int = clampi(int(from / SEG), 2, pts.size())
	var i1: int = clampi(int(to / SEG) + 1, 2, pts.size() - 2)
	for i in range(i0, i1):
		var d: Vector3 = (pts[i + 1] - pts[i - 1]).normalized()
		var side: Vector3 = d.cross(Vector3.UP) * sin(i * 1.7) * 0.5
		old[i] -= (Vector3.UP + side) * how
	if i1 > i0:
		wake(i0 - 8, i1 + 4)


## Is somebody standing on it? Not right at the ends
func under(foot: Vector3) -> bool:
	return at(foot) >= 0.0


## Metres from the truck to this foot, or -1 if it does not stand on the hose
func at(foot: Vector3, r: float = 0.3) -> float:
	var best: float = r * r
	var out: float = -1.0
	for i in range(5, pts.size() - 6):
		var p: Vector3 = pts[i]
		if absf(p.y - foot.y) < 0.3:
			var far: float = Vector2(p.x - foot.x, p.z - foot.z).length_squared()
			if far < best:
				best = far
				out = i * SEG
	return out


# ---------- drawing ----------

## Tells the shader something, if it has changed
func say(what: String, value: Variant) -> void:
	if _said.get(what) != value:
		_said[what] = value
		_mat.set_shader_parameter(what, value)


## Puts the sausage on the points. end: where the drawn hose ends (that may be somewhere else than the real end: in front of your own eyes)
func draw(end: Vector3) -> void:
	var n: int = pts.size()
	if n < 5:
		return
	var off: Vector3 = end - pts[n - 1]
	var moved: bool = off.length_squared() > 0.0000001
	if not _dirty and not moved and not _said.get("off", false):
		return
	_dirty = false
	_said.off = moved
	var bend: int = 9 if moved else 0
	var up: Vector3 = _up_at[0] if _up_at[0] != Vector3.ZERO else Vector3.UP
	var prev: Vector3 = pts[0]
	var here: Vector3 = prev
	var lo: Vector3 = here
	var hi: Vector3 = here
	var next: Vector3
	for i in n:
		if i < n - 1:
			next = pts[i + 1]
			if i + 1 >= n - bend:
				var w: float = 1.0 - float(n - 2 - i) / bend
				next += off * (w * w * (3.0 - 2.0 * w))
		var d: Vector3 = (next - prev).normalized()
		up = (up - d * up.dot(d)).normalized()
		var want := Vector3(-d.x * d.y, 1.0 - d.y * d.y, -d.z * d.y) # straight up, as far as the hose lets it
		up = (up + want * (0.5 if up.dot(want) >= 0.0 else -0.5)).normalized()
		if i == 0:
			_up_at[0] = up
			_way[0] = Vector4(here.x * 2.0 - next.x, here.y * 2.0 - next.y, here.z * 2.0 - next.z, 0.0)
			_ups[0] = Vector4(up.x, up.y, up.z, 0.0)
		_way[i + 1] = Vector4(here.x, here.y, here.z, _lies[i])
		_ups[i + 1] = Vector4(up.x, up.y, up.z, 0.0)
		lo = lo.min(here)
		hi = hi.max(here)
		if i == n - 1:
			_way[n + 1] = Vector4(here.x * 2.0 - prev.x, here.y * 2.0 - prev.y, here.z * 2.0 - prev.z, 0.0)
			_ups[n + 1] = _ups[n]
		prev = here
		here = next
	_mat.set_shader_parameter("way", _way)
	_mat.set_shader_parameter("ups", _ups)
	say("last", float(n - 1))
	say("tail", tail / SEG)
	say("len", length())
	custom_aabb = AABB(lo - Vector3.ONE * 0.6, hi - lo + Vector3.ONE * 1.2)
	var size: int = clampi(int(length() / Tune.HOSE_LENGTH * 4.0), 0, 3)
	if mesh != _tubes[size]:
		mesh = _tubes[size]


## The sausage before it is put on the points: UV: metres along the hose and angle, UV2.x: metres from the middle of the next cream ring
static func tube(long: float, sides: int = 10) -> ArrayMesh:
	var st: Array = []
	st.resize(Mesh.ARRAY_MAX)
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var rows: int = 0
	for k in ceili(long / 0.3) + 1:
		for q: float in [-0.0205, -0.0145, 0.0, 0.0145, 0.0205, 0.032, 0.09, 0.15, 0.21, 0.268]:
			var s: float = k * 0.3 + q
			if s < 0.0 or s > long:
				continue
			for a in sides:
				v.append(Vector3(0, 0, s))
				uv.append(Vector2(s, TAU * a / sides))
				uv2.append(Vector2(q if q <= 0.15 else q - 0.3, 0.0))
			if rows > 0:
				for a in sides:
					var i: int = rows * sides + a
					var j: int = rows * sides + (a + 1) % sides
					idx.append_array([i - sides, j - sides, i, i, j - sides, j])
			rows += 1
	for k in 49: # the fine piece for the balloon
		for a in sides * 2:
			v.append(Vector3(0, 0, k))
			uv.append(Vector2(-0.45 + k * 0.01875, TAU * a / (sides * 2)))
			uv2.append(Vector2(0.0, 1.0))
			if k > 0:
				var i: int = v.size() - 1
				var j: int = i - a + (a + 1) % (sides * 2)
				idx.append_array([i - sides * 2, j - sides * 2, i, i, j - sides * 2, j])
	st[Mesh.ARRAY_VERTEX] = v
	st[Mesh.ARRAY_TEX_UV] = uv
	st[Mesh.ARRAY_TEX_UV2] = uv2
	st[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st)
	return m
