class_name Rope
extends MultiMeshInstance3D
## A hose on the ground. It lies where you walked, gets pulled tight around corners and is reeled in when you walk back.

const SEG: float = 0.5
const MAX: int = int(Tune.HOSE_LENGTH / SEG)
const WIDTH: float = 0.055

var pts: PackedVector3Array = []
var old: PackedVector3Array = []
var full: bool = false ## pressure in the hose
var blocked: float = 0.0
var pull: Vector3 = Vector3.ZERO ## how the hose pulls at the one who holds it, when all of it is out
var _query := PhysicsRayQueryParameters3D.new()
var _time: float = 0.0


func _ready() -> void:
	top_level = true
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Geo.tube(1.0, 1.0, 1.0, 7)
	multimesh.instance_count = MAX * 2 + 8
	multimesh.visible_instance_count = 0
	custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	Style.dress(self, Pal.SAND, "cloth")
	_query.collision_mask = 3


func clear() -> void:
	pts.clear()
	old.clear()
	multimesh.visible_instance_count = 0
	pull = Vector3.ZERO


func start(a: Vector3, b: Vector3) -> void:
	clear()
	var n: int = clampi(ceili(a.distance_to(b) / SEG), 3, MAX)
	for i in n + 1:
		var p: Vector3 = a.lerp(b, float(i) / n)
		pts.append(p if i == 0 or i == n else Vector3(p.x, minf(p.y, WIDTH), p.z))
	old = pts.duplicate()


## a: the port, out: away from the truck, b: the loose end
func update(a: Vector3, out: Vector3, b: Vector3, dt: float) -> void:
	if pts.size() < 3:
		start(a, b)
	var n: int = pts.size()
	# unroll and reel in at the loose end
	if pts[n - 2].distance_to(b) > SEG * 1.15 and n <= MAX:
		pts.insert(n - 1, pts[n - 2].lerp(b, 0.7))
		old.insert(n - 1, pts[n - 1])
		n += 1
	elif n > 4 and pts[n - 4].distance_to(b) < SEG * 2.0:
		pts.remove_at(n - 2)
		old.remove_at(n - 2)
		n -= 1
	pts[0] = a
	pts[1] = a + out * 0.3
	pts[n - 1] = b
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	for i in range(2, n - 1):
		var p: Vector3 = pts[i]
		var v: Vector3 = p - old[i]
		var ground: bool = p.y < WIDTH * 1.6
		v *= 0.35 if ground else 0.93
		if v.length_squared() < 0.000004:
			v = Vector3.ZERO
		v.y -= 9.0 * dt * dt
		old[i] = p
		pts[i] = p + v
	for turn in 5:
		for i in n - 1:
			var d: Vector3 = pts[i + 1] - pts[i]
			var l: float = d.length()
			if l < SEG or l < 0.0001: # a hose can be pushed together, but not stretched
				continue
			var f: Vector3 = d * ((l - SEG) / l)
			var free_a: bool = i > 1
			var free_b: bool = i + 1 < n - 1
			if free_a and free_b:
				pts[i] += f * 0.5
				pts[i + 1] -= f * 0.5
			elif free_a:
				pts[i] += f
			elif free_b:
				pts[i + 1] -= f
	for i in range(2, n - 1):
		if pts[i].distance_squared_to(old[i]) > 0.00001:
			_query.from = old[i] + Vector3.UP * 0.02
			_query.to = pts[i]
			var hit: Dictionary = space.intersect_ray(_query)
			if hit:
				pts[i] = hit.position + hit.normal * WIDTH
		pts[i].y = maxf(pts[i].y, WIDTH)
	# all of it is out: it holds you back
	pull = Vector3.ZERO
	if n > MAX:
		var long: float = 0.0
		for i in n - 1:
			long += pts[i].distance_to(pts[i + 1])
		var over: float = long - MAX * SEG
		if over > 0.0:
			pull = (pts[n - 3] - b).normalized() * over


## Is somebody standing on it? Not right at the ends
func under(foot: Vector3) -> bool:
	for i in range(3, pts.size() - 4):
		var p: Vector3 = pts[i]
		if absf(p.y - foot.y) < 0.3 and Vector2(p.x - foot.x, p.z - foot.z).length_squared() < 0.09:
			return true
	return false


func _process(dt: float) -> void:
	_time += dt
	var n: int = pts.size()
	if n < 3:
		return
	var count: int = 0
	var w: float = WIDTH if full else WIDTH * 0.72
	var prev: Vector3 = pts[0]
	for i in n - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p3: Vector3 = pts[mini(i + 2, n - 1)]
		var mid: Vector3 = pts[i].cubic_interpolate(pts[i + 1], p0, p3, 0.5)
		for q: Vector3 in [mid, pts[i + 1]]:
			var d: Vector3 = q - prev
			var l: float = maxf(d.length(), 0.001)
			var y: Vector3 = d / l
			var x: Vector3 = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
			var z: Vector3 = x.cross(y)
			var fat: float = w
			if full: # lumps of water travel through it, and it swells when somebody stands on it
				fat *= 1.0 + 0.22 * maxf(0.0, sin(count * 0.55 - _time * 16.0)) + blocked * 0.9 * (0.6 + 0.4 * sin(count * 0.8 + _time * 30.0))
			multimesh.set_instance_transform(count, Transform3D(Basis(x * fat, y * (l + fat * 0.9), z * fat), prev + d * 0.5))
			count += 1
			prev = q
	multimesh.visible_instance_count = count
