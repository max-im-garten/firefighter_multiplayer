extends Level
## The clay test stage: a village green on a film set, made to look at animation (MOVES, right), hose physics (HOSE, left),
## fire (FIRE, ahead) and water (WATER, right front). There are no steps, it is all free play.

const SHED: int = 4
const NEW: int = 5
const TRUCK_AT := Vector3(-8.8, 0, 3.6)
const TRUCK_YAW: float = 0.35
const PORTS: Array[float] = [-0.16, -0.63, -1.10]
const PODIUM := Vector3(4.3, 0, 3.3)
const SHED_AT := Vector3(0, 0, -13)
const STANDS: Array[Vector3] = [Vector3(-3.9, 0, -3.4), Vector3(-1.9, 0, -4.8), Vector3(1.9, 0, -4.8), Vector3(3.9, 0, -3.4)]
const BIG: float = 1.35 ## how big the sculptures on the stands are
const STAND_TOP: float = 0.46
const PLATFORM_X: float = -11.0
const STEP_FOOT: float = -2.2 ## z where the steps begin
const PLATFORM_HIGH: float = 1.6
const SPAWN := Vector3(0, 0, 8)
const MOVES: PackedStringArray = ["idle", "walk", "run", "sneak", "aims the hose", "full water kicks", "talks", "waves", "cheers", "shrugs",
	"thumb up", "falls over", "trousers on fire", "coughs", "scared", "angry", "smug", "happy", "sad", "points", "salutes", "looks around"]

const CREAM := Color("f1e2c0")
const RED := Color("c8372b")
const BROWN := Color("8a5a35")
const WOOD := Color("c58d52")
const DARK := Color("3a3134")
const NAVY := Color("3a5684")
const BRASS := Color("e0ab3a")
const STEEL := Color("c5cbca")
const BLUE := Color("3f8fc4")
const YELLOW := Color("f0bd3c")
const GRASS := Color("86ad3c")
const GREEN := Color("5f9038")

## Letters of rolled sausage: strokes in a square of 1 x 1. A stroke with "~" is bent, the others have corners
const ABC: Dictionary = {
	"A": "0,0 .5,1 1,0;.22,.4 .78,.4", "B": "0,0 0,1;~0,1 .8,.95 .8,.6 0,.52;~0,.52 .95,.45 .95,.08 0,0", "C": "~1,.85 .5,1 0,.5 .5,0 1,.15",
	"D": "0,0 0,1;~0,1 .7,.92 1,.5 .7,.08 0,0", "E": "1,1 0,1 0,0 1,0;0,.52 .75,.52", "F": "1,1 0,1 0,0;0,.52 .75,.52",
	"G": "~1,.85 .5,1 0,.5 .5,0 .95,.15 .95,.45;.95,.45 .55,.45", "H": "0,0 0,1;1,0 1,1;0,.5 1,.5", "I": ".5,0 .5,1", "K": "0,0 0,1;.9,1 .05,.45;.35,.62 1,0",
	"L": "0,1 0,0 .9,0", "M": "0,0 .08,1 .5,.35 .92,1 1,0", "N": "0,0 0,1 1,0 1,1", "O": "~.5,0 0,.5 .5,1 1,.5 .5,0",
	"P": "0,0 0,1;~0,1 .9,.95 .9,.55 0,.48", "R": "0,0 0,1;~0,1 .9,.95 .9,.55 0,.5;.35,.5 1,0", "S": "~.95,.85 .5,1 .08,.76 .5,.52 .92,.26 .5,0 .05,.15",
	"T": "0,1 1,1;.5,1 .5,0", "U": "~0,1 .05,.25 .5,0 .95,.25 1,1", "V": "0,1 .5,0 1,1", "W": "0,1 .22,0 .5,.65 .78,0 1,1", "X": "0,0 1,1;0,1 1,0",
	"Y": "0,1 .5,.5 1,1;.5,.5 .5,0", "Z": "0,1 1,1 0,0 1,0", "!": ".5,1 .5,.34;.5,.03 .5,.06", "?": "~.1,.8 .5,1 .9,.75 .5,.5 .5,.32;.5,.03 .5,.06",
	"-": ".15,.5 .85,.5", "'": ".5,1 .45,.78", ".": ".5,.03 .5,.06", "1": ".2,.75 .55,1 .55,0", "2": "~.08,.78 .5,1 .9,.75 .5,.4 .05,0;.05,0 .95,0",
	"3": "~.08,.9 .6,1 .9,.76 .4,.52;~.4,.52 .95,.3 .6,0 .05,.1", "7": "0,1 1,1 .35,0",
}

var props: Array[Prop] = []
var move: int = 0
var actor: Figure
var walker: Figure
var bucket_fill: float = 0.0 ## 0..1, host
var bucket_tip: float = 0.0 ## seconds left of tipping over
var wheel_spin: float = 0.0

var _still: Node3D ## everything that never moves, later baked into a few meshes
var _letters: Dictionary = {}
var _slabs: Dictionary = {}
var _noise := FastNoiseLite.new()
var _knobs: Array[Dictionary] = []
var _podium: Node3D
var _nozzle: Node3D
var _name_board: Node3D
var _shown_move: int = -1
var _move_time: float = 0.0
var _walk_t: float = 0.0
var _wheel: Node3D
var _wheel_axle: Vector3
var _creak: float = 0.0
var _bucket: Node3D
var _bucket_water: MeshInstance3D
var _bucket_at: Vector3
var _was_tipping: bool = false
var _bell: Node3D
var _ding: float = 0.0
var _swing: float = 0.0
var _things_mats: Array[ShaderMaterial] = []
var _things: Node3D
var _things_shown: float = -1.0
var _sheep: Array[Node3D] = []
var _clock: float = 0.0
var _send_props: float = 0.0
var _bits: Array[Node3D] = []


## Something the water and nothing else cares about: tells its owner what hit it
class Hit:
	var then: Callable
	func splashed(p: Vector3, v: Vector3, power: float, flow: int) -> void:
		then.call(p, v, power, flow)


func begin() -> void:
	for a in 4:
		world.sim.keep[a] = 0.35 # the stands are for looking: they never burn down


func _ready() -> void:
	title = "Clay stage: hose left, fire ahead, water and moves right"
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 1.0
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_still = Node3D.new()
	add_child(_still)
	_ground()
	_thumb_print(Vector2(-2.4, 4.8))
	_far_away()
	_film_set()
	_green()
	_truck()
	_moves()
	_course()
	_fire()
	_range()
	_signs()
	_bake(_still)


# ================================================================ kit ================================================================

func _face_spawn(p: Vector3) -> float:
	return atan2(SPAWN.x - p.x, SPAWN.z - p.z)


## A piece of the set
func _add(mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, what: Dictionary = {}, parent: Node3D = null) -> MeshInstance3D:
	return Clay.add(parent if parent else _still, mesh, pos, color, rot, false, what)


func _rope(points: PackedVector3Array, r: Variant, color: Color, parent: Node3D = null, sides: int = 6, fine: int = 2) -> MeshInstance3D:
	return _add(Clay.sausage(points, r, sides, false, 0.008, int(absf(points[0].x * 7.0 + points[0].z * 3.0)) % 6, fine), Vector3.ZERO, color, Vector3.ZERO, {}, parent)


## Like Clay.slab, with far fewer triangles: the stage has hundreds of planks and bricks
func _slab(size: Vector3, edge: float = 0.06, wob: float = 0.018, seed_: int = 0) -> ArrayMesh:
	var key: String = "%.2v %.3f %.3f %d" % [size, edge, wob, seed_ % 6]
	if _slabs.has(key):
		return _slabs[key]
	var h: Vector3 = size * 0.5
	var r: float = minf(edge, minf(h.x, minf(h.y, h.z)) * 0.96)
	var lines: Array[PackedFloat32Array] = []
	for a in 3:
		var l: PackedFloat32Array = [-h[a]]
		var flat: float = (h[a] - r) * 2.0
		var n: int = clampi(roundi(flat / 0.8), 1, 4)
		for k in n + 1:
			l.append(-h[a] + r + flat * k / n)
		l.append(h[a])
		lines.append(l)
	var v: PackedVector3Array = []
	var idx: PackedInt32Array = []
	var core: Vector3 = h - Vector3.ONE * r
	for a in 3:
		var b: int = (a + 1) % 3
		var c: int = (a + 2) % 3
		for side: float in [-1.0, 1.0]:
			var first: int = v.size()
			for y: float in lines[c]:
				for x: float in lines[b]:
					var p := Vector3.ZERO
					p[a] = h[a] * side
					p[b] = x
					p[c] = y
					var q: Vector3 = p.clamp(-core, core)
					v.append(q + (p - q).normalized() * r)
			var w: int = lines[b].size()
			for y in lines[c].size() - 1:
				for x in w - 1:
					var i: int = first + y * w + x
					idx.append_array([i, i + w, i + 1, i + 1, i + w, i + w + 1] if side > 0.0 else [i, i + 1, i + w, i + 1, i + w + 1, i + w])
	_slabs[key] = Clay._finish(v, idx, wob, 2.2, seed_ % 6)
	return _slabs[key]


## Turned on a wheel: points of (radius, height) from bottom to top, a bit crooked. For podium, stands, cans, bucket
func _turned(profile: PackedVector2Array, sides: int = 20, wob: float = 0.012, seed_: int = 0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rows: int = profile.size()
	for r in rows:
		for s in sides:
			var a: float = TAU * s / sides
			var p := Vector3(cos(a) * profile[r].x, profile[r].y, sin(a) * profile[r].x)
			var shade: float = 1.0 + 0.14 * _noise.get_noise_3d(p.x * 3.0 + seed_, p.y * 3.0, p.z * 3.0)
			st.set_color(Color(shade, shade, shade))
			var w: float = wob if profile[r].x > 0.02 else 0.0
			st.add_vertex(p + Vector3(_noise.get_noise_3d(p.x * 2.0 + seed_, p.y * 2.0, p.z * 2.0), _noise.get_noise_3d(p.x * 2.0, p.y * 2.0 + seed_, p.z * 2.0) * 0.4, _noise.get_noise_3d(p.x * 2.0, p.y * 2.0, p.z * 2.0 + 9.0)) * w)
	for r in rows - 1:
		for s in sides:
			var a: int = r * sides + s
			var b: int = r * sides + (s + 1) % sides
			for i: int in [a, b, a + sides, b, b + sides, a + sides]:
				st.add_index(i)
	st.generate_normals()
	return st.commit()


## A fat round disc or drum with soft edges, standing on y = 0
func _drum(r: float, h: float, sides: int = 16, seed_: int = 0) -> ArrayMesh:
	var e: float = minf(0.08, minf(r, h) * 0.4)
	return _turned([Vector2(0, 0), Vector2(r - e, 0), Vector2(r, e), Vector2(r, h - e), Vector2(r - e * 0.3, h - e * 0.3), Vector2(r - e, h), Vector2(r * 0.5, h + 0.008), Vector2(0, h)], sides, 0.012, seed_)


func _wall(size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO, parent: Node3D = null) -> StaticBody3D:
	return Geo.wall(parent if parent else self, size, pos, rot)


func _solid_round(r: float, h: float, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = h
	c.shape = s
	b.add_child(c)
	b.position = pos + Vector3.UP * h * 0.5
	add_child(b)


## A thin rolled sausage for letters, much cheaper than Clay.sausage: round ends of one ring and a tip
func _stroke(way: PackedVector3Array, r: float, seed_: int) -> ArrayMesh:
	var first: Vector3 = (way[0] - way[1]).normalized() * r
	var last: Vector3 = (way[-1] - way[-2]).normalized() * r
	var at: PackedVector3Array = [way[0] + first, way[0] + first * 0.65]
	at.append_array(way)
	at.append_array([way[-1] + last * 0.65, way[-1] + last])
	var v: PackedVector3Array = []
	var idx: PackedInt32Array = []
	var m: int = at.size()
	for i in m:
		var d: Vector3 = (at[mini(i + 1, m - 1)] - at[maxi(i - 1, 0)]).normalized()
		var x: Vector3 = d.cross(Vector3.BACK).normalized()
		var fat: float = r * (0.04 if i == 0 or i == m - 1 else (0.8 if i == 1 or i == m - 2 else 1.0))
		for s in 4:
			var a: float = TAU * s / 4.0 + 0.785
			v.append(at[i] + (Vector3.BACK * cos(a) + x * sin(a)) * fat * 1.12)
	for i in m - 1:
		for s in 4:
			var a: int = i * 4 + s
			var b: int = i * 4 + (s + 1) % 4
			idx.append_array([a, a + 4, b, b, a + 4, b + 4])
	return Clay._finish(v, idx, 0.016, 4.0, seed_)


## One letter, one unit high, its lower left corner at the origin
func _letter(ch: String) -> ArrayMesh:
	if _letters.has(ch):
		return _letters[ch]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thick: float = 0.11
	for stroke: String in ABC[ch].split(";"):
		var bent: bool = stroke.begins_with("~")
		var pts: PackedVector3Array = []
		for pair: String in stroke.trim_prefix("~").split(" "):
			var n: PackedStringArray = pair.split(",")
			pts.append(Vector3(n[0].to_float() * 0.62, n[1].to_float(), 0))
		if bent:
			var way: PackedVector3Array = []
			for i in pts.size() - 1:
				for k in 2:
					way.append(pts[i].cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], k * 0.5))
			way.append(pts[-1])
			st.append_from(_stroke(way, thick, ch.unicode_at(0) % 6), 0, Transform3D.IDENTITY)
		else:
			for i in pts.size() - 1:
				st.append_from(_stroke([pts[i], pts[i + 1]], thick, i), 0, Transform3D.IDENTITY)
	_letters[ch] = st.commit()
	return _letters[ch]


func _width(text: String, high: float) -> float:
	return (text.length() * 0.92 - 0.3) * high


## A word of sausage letters, middle at pos, readable from +Z
func _write(parent: Node3D, text: String, pos: Vector3, high: float, color: Color, what: Dictionary = {}) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var x: float = pos.x - _width(text, high) * 0.5
	for i in text.length():
		var ch: String = text[i]
		if ABC.has(ch):
			var m: MeshInstance3D = Clay.add(parent, _letter(ch), Vector3(x, pos.y - high * 0.5 + sin(i * 2.3) * high * 0.05, pos.z), color, Vector3(0, 0, sin(i * 4.1) * 0.06), false, what)
			m.scale = Vector3.ONE * high
			out.append(m)
		x += high * 0.92
	return out


## A board with writing. pos: the middle of the board. posts: down to the ground
func _board(lines: PackedStringArray, pos: Vector3, high: float, yaw: float, posts: bool = true, board: Color = CREAM, ink: Color = RED, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	(parent if parent else _still).add_child(n)
	var wide: float = 0.0
	for t: String in lines:
		wide = maxf(wide, _width(t, high))
	var size := Vector3(wide + high * 1.1, lines.size() * high * 1.5 + high * 0.5, high * 0.3)
	Clay.add(n, _slab(size, high * 0.2, high * 0.05, lines[0].length()), Vector3.ZERO, board)
	Clay.add(n, Clay.sausage([Vector3(-size.x / 2, size.y / 2, 0), Vector3(0, size.y / 2 + 0.02, 0), Vector3(size.x / 2, size.y / 2, 0)], high * 0.14), Vector3.ZERO, WOOD)
	for i in lines.size():
		_write(n, lines[i], Vector3(0, (lines.size() - 1) * high * 0.75 - i * high * 1.5, size.z * 0.5 + high * 0.02), high, ink)
	if posts:
		for x: float in [-1.0, 1.0]:
			var at := Vector3(x * size.x * 0.36, 0, -size.z * 0.6)
			Clay.add(n, Clay.sausage([at + Vector3(0, -pos.y - 0.1, 0), at + Vector3(x * 0.03, (-pos.y) * 0.5, 0), at], maxf(0.05, high * 0.16), 7), Vector3.ZERO, BROWN)
	return n


## Everything that never moves is pressed together by material: only a few things to draw for an old laptop
func _bake(root: Node3D) -> void:
	var tools: Dictionary = {}
	var into: Transform3D = root.global_transform.affine_inverse()
	var shadows: Dictionary = {}
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var mat: Material = m.material_override
		if not mat:
			continue
		var small: bool = (m.global_transform * m.mesh.get_aabb()).get_longest_axis_size() < 0.45
		var key: Array = [mat, small]
		if not tools.has(key):
			tools[key] = SurfaceTool.new()
			tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[key].append_from(m.mesh, 0, into * m.global_transform)
		m.free()
	for key: Array in tools:
		var m := MeshInstance3D.new()
		m.mesh = tools[key].commit()
		m.material_override = key[0]
		if key[1]:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)


## Many of the same small model
func _many(file: String, where: Array[Transform3D], shadow: bool = false) -> void:
	var src: Node3D = load("res://assets/clay/%s.glb" % file).instantiate()
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh.duplicate()
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, Clay.like(mesh.surface_get_material(s)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = where.size()
		for i in where.size():
			mm.set_instance_transform(i, where[i] * mi.transform)
		var m := MultiMeshInstance3D.new()
		m.multimesh = mm
		if not shadow:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	src.free()


func _button(pos: Vector3, label: String, act_text: String, what: String, args: Array = [], color: Color = RED) -> void:
	_add(_drum(0.11, 0.66, 12), pos, BROWN)
	_add(_drum(0.19, 0.08, 14), pos, DARK)
	_add(Clay.lump(Vector3(0.26, 0.17, 0.26), 0.012, 2, 16), pos + Vector3(0, 0.72, 0), color)
	_solid_round(0.2, 0.75, pos)
	_board([label], pos + Vector3(0, 0.36, 0.17), 0.09, 0.0, false)
	_knobs.append({pos = pos + Vector3.UP * 0.85, text = act_text, what = what, args = args})


# ================================================================ the set ================================================================

## How much sand: 0 grass, 1 the yard and the path, with a kneaded edge
func _sand(x: float, z: float) -> float:
	var d: float = 9.0
	for e: Array in [[0.0, -11.0, 5.0, 4.2], [-6.6, 2.0, 2.8, 4.4], [0.0, -4.4, 5.2, 2.3], [0.1, 1.0, 1.1, 5.5], [-0.2, 8.5, 1.2, 4.0], [7.6, -3.8, 3.8, 3.0]]:
		d = minf(d, (Vector2((x - e[0]) / e[2], (z - e[1]) / e[3]).length() - 1.0) * minf(e[2], e[3]))
	d += _noise.get_noise_2d(x * 0.9, z * 0.9) * 0.7 + _noise.get_noise_2d(x * 2.7 + 7.0, z * 2.7) * 0.2
	return clampf(0.5 - d * 4.0, 0.0, 1.0)


func _axis(from: float, to: float, a: float, b: float, fine: float, rough: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	var x: float = from
	while x < to:
		out.append(x)
		x += fine if x >= a and x < b else rough
	out.append(to)
	return out


func _ground() -> void:
	_wall(Vector3(130, 1, 130), Vector3(0, -0.5, 0))
	var xs: PackedFloat32Array = _axis(-70, 70, -12, 12, 0.48, 4.0)
	var zs: PackedFloat32Array = _axis(-70, 50, -15, 10, 0.48, 4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var dents: Array[Array] = []
	for i in 260:
		dents.append([Vector2(rng.randf_range(-15, 15), rng.randf_range(-18, 12)), rng.randf_range(0.25, 0.8), rng.randf_range(0, PI), rng.randf_range(0.008, 0.018)])
	var deep: PackedFloat32Array = []
	deep.resize(xs.size() * zs.size())
	for d: Array in dents:
		var c: Vector2 = d[0]
		var r: float = d[1]
		var turn: Basis = Basis(Vector3.UP, d[2])
		for i in range(xs.bsearch(c.x - r * 1.3), xs.bsearch(c.x + r * 1.3)):
			for j in range(zs.bsearch(c.y - r * 1.3), zs.bsearch(c.y + r * 1.3)):
				var q: Vector3 = turn * Vector3(xs[i] - c.x, 0, zs[j] - c.y)
				var l: float = Vector2(q.x, q.z / 0.65).length() / r
				deep[i * zs.size() + j] += (-pow(maxf(0.0, 1.0 - l * l), 2) + 0.3 * exp(-pow((l - 1.1) / 0.2, 2))) * d[3]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var grass_a := Color("80a050")
	var grass_b := Color("5e8846")
	var grass_c := Color("9bad60")
	var sand := Color("d6b283")
	var sand_b := Color("bf9a6c")
	for i in xs.size():
		for j in zs.size():
			var x: float = xs[i]
			var z: float = zs[j]
			var far: float = clampf((Vector2(x, z + 4.0).length() - 21.0) / 14.0, 0.0, 1.0)
			var s: float = _sand(x, z)
			var y: float = clampf(deep[i * zs.size() + j], -0.022, 0.006) - 0.004 - s * 0.006 + far * far * (_noise.get_noise_2d(x * 0.07, z * 0.07) + 0.45) * 5.0
			var col: Color = grass_a.lerp(grass_b, clampf(_noise.get_noise_2d(x * 0.33, z * 0.33) * 1.8 + 0.2, 0.0, 1.0))
			col = col.lerp(grass_c, clampf((_noise.get_noise_2d(x * 0.8 + 31.0, z * 0.8) - 0.3) * 3.0, 0.0, 1.0))
			col = col.lerp(sand.lerp(sand_b, clampf(_noise.get_noise_2d(x * 0.7, z * 0.7 + 11.0) * 1.6, 0.0, 1.0)), s)
			st.set_color(col.srgb_to_linear())
			st.add_vertex(Vector3(x, y, z))
	var w: int = zs.size()
	for i in xs.size() - 1:
		for j in w - 1:
			var a: int = i * w + j
			for k: int in [a, a + w, a + 1, a + 1, a + w, a + w + 1]:
				st.add_index(k)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Clay.mat({col = Color.WHITE, skin_size = 2.2})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## A giant thumb print: somebody has held the set here. A fine piece of its own, the big sheet is too coarse for the ridges
func _thumb_print(at: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var rings: int = 30
	var sides: int = 40
	for i in rings + 1:
		for k in sides:
			var a: float = TAU * k / sides
			var r: float = float(i) / rings
			var x: float = at.x + cos(a) * r * 1.35
			var z: float = at.y + sin(a) * r * 1.0
			# rings that do not quite close, like the lines of a skin
			var ridge: float = sin(r * 30.0 + sin(a * 2.0) * 1.2 + a / TAU * TAU + _noise.get_noise_2d(x * 2.0, z * 2.0) * 1.5) if i > 1 else 1.0
			var edge: float = smoothstep(1.0, 0.82, r)
			var col: Color = Color("76974b").lerp(Color("d6b283"), _sand(x, z))
			col = col.darkened(maxf(0.0, -ridge) * 0.13 * edge).lightened(maxf(0.0, ridge) * 0.05 * edge)
			st.set_color(col.srgb_to_linear())
			st.add_vertex(Vector3(x, lerpf(-0.02, 0.012 + ridge * 0.011, edge), z))
	for i in rings:
		for k in sides:
			var a: int = i * sides + k
			var b: int = i * sides + (k + 1) % sides
			for n: int in [a, a + sides, b, b, a + sides, b + sides]:
				st.add_index(n)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Clay.mat({col = Color.WHITE, skin_size = 2.2})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Hills, a village, clouds and the sun: seen, never reached
func _far_away() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var back := Node3D.new()
	add_child(back)
	for i in 15:
		var a: float = TAU * i / 15.0 + rng.randf_range(-0.1, 0.1)
		var d: float = rng.randf_range(52.0, 66.0)
		var size := Vector3(rng.randf_range(11, 19), rng.randf_range(4, 9), rng.randf_range(9, 14))
		var col: Color = [Color("7a9a55"), Color("5f8658"), Color("6b9060")][i % 3]
		_add(Clay.lump(size, 0.9, i, 12), Vector3(sin(a) * d, -0.6, -cos(a) * d - 4.0), col, Vector3(0, rng.randf() * 3.0, 0), {skin_size = 6.0}, back)
	var walls: Array[Color] = [Color("e8c9a0"), Color("f1e2c0"), Color("dba97e"), Color("e6d08a")]
	for i in 7:
		var p := Vector3(-30.0 + i * 3.4 + (i % 2) * 0.6, 0.8 + 0.5 * sin(i * 2.0), -36.0 - (i % 3) * 2.0)
		var tall: float = 2.0 + (i % 3) * 0.4
		_add(_slab(Vector3(2.4, tall, 2.2), 0.2, 0.12, i), p + Vector3(0, tall * 0.5, 0), walls[i % 4], Vector3(0, sin(i * 5.0) * 0.3, 0), {}, back)
		_add(_turned([Vector2(0, 0), Vector2(1.9, 0), Vector2(1.75, 0.2), Vector2(0.12, 1.5), Vector2(0, 1.55)], 9, 0.15, i), p + Vector3(0, tall - 0.1, 0), RED if i != 3 else NAVY, Vector3.ZERO, {}, back)
		_add(_slab(Vector3(0.45, 0.6, 0.1), 0.05, 0.03, i), p + Vector3(-0.3, tall * 0.5, 1.15), NAVY, Vector3.ZERO, {}, back)
	var church := Vector3(-19.0, 1.0, -40.0)
	_add(_slab(Vector3(2.0, 5.0, 2.0), 0.2, 0.15, 3), church + Vector3(0, 2.5, 0), CREAM, Vector3.ZERO, {}, back)
	_add(_turned([Vector2(0, 0), Vector2(1.6, 0), Vector2(1.45, 0.3), Vector2(0.9, 1.6), Vector2(0.1, 3.6), Vector2(0, 3.65)], 9, 0.1, 5), church + Vector3(0, 4.8, 0), NAVY, Vector3.ZERO, {}, back)
	_add(Clay.lump(Vector3(0.5, 0.5, 0.12), 0.02, 1, 12), church + Vector3(0, 3.8, 1.05), YELLOW, Vector3.ZERO, {}, back)
	for c: Array in [[-26, 20, -40, 1.5], [-6, 26, -52, 1.9], [17, 19, -38, 1.3], [34, 23, -20, 1.6], [-40, 22, -8, 1.4], [30, 25, 30, 1.7], [-22, 24, 34, 1.5]]:
		var at := Vector3(c[0], c[1], c[2])
		var s: float = c[3]
		var yaw := Vector3(0, atan2(-at.x, -at.z), 0)
		var side: Vector3 = Basis.from_euler(yaw).x
		for k: Array in [[-2.0, -0.2, 1.3], [-0.7, 0.4, 1.9], [0.9, 0.2, 1.6], [2.2, -0.3, 1.1], [0.1, -0.5, 1.7]]:
			_add(Clay.lump(Vector3(k[2], k[2] * 0.72, k[2] * 0.7) * s, 0.12 * s, int(k[0] + 3), 16), at + side * k[0] * s + Vector3(0, k[1] * s, 0), Color("f4eadb"), yaw, {flat_light = 0.4, shine = Color("5a5850")}, back)
	var sun := Vector3(-19, 25, -48)
	_add(Clay.lump(Vector3(2.4, 2.4, 0.9), 0.12, 2, 24), sun, YELLOW, Vector3.ZERO, {shine = Color("8a5e10")}, back)
	for i in 11:
		var a: float = TAU * i / 11.0
		var d := Vector3(cos(a), sin(a), 0)
		_add(Clay.sausage([sun + d * 3.0, sun + d * (4.1 + 0.4 * (i % 2))], [0.36, 0.18], 7), Vector3.ZERO, Color("ec8f2a"), Vector3.ZERO, {shine = Color("5a2c05")}, back)
	for m: MeshInstance3D in back.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bake(back)


## At the edge you see that it is all a film
func _film_set() -> void:
	# two giant studio lamps on tripods
	for p: Vector3 in [Vector3(-13.5, 0, -15.5), Vector3(14.5, 0, -14.5)]:
		var head: Vector3 = p + Vector3(0, 6.4, 0)
		for k in 3:
			var a: float = TAU * k / 3.0
			_rope([p + Vector3(sin(a) * 2.0, 0.05, cos(a) * 2.0), p + Vector3(0, 3.2, 0)], 0.14, DARK)
		_rope([p + Vector3(0, 3.0, 0), head + Vector3(0.05, -0.6, 0)], 0.13, STEEL)
		var lamp := Node3D.new()
		lamp.position = head
		_still.add_child(lamp)
		lamp.look_at(Vector3(0, 1.0, -4.0), Vector3.UP, true) # its +Z to the middle of the stage
		lamp.rotate_object_local(Vector3.RIGHT, PI / 2) # and the wheel's up along it
		_add(_turned([Vector2(0, -0.8), Vector2(0.55, -0.75), Vector2(0.7, -0.3), Vector2(1.15, 0.65), Vector2(1.25, 0.8), Vector2(1.05, 0.82)], 14, 0.04, 2), Vector3.ZERO, DARK, Vector3.ZERO, {}, lamp)
		_add(_turned([Vector2(1.1, 0.78), Vector2(0.7, 0.86), Vector2(0, 0.9)], 14, 0.03, 4), Vector3.ZERO, Color("fff0c0"), Vector3.ZERO, {shine = Color("b08a40")}, lamp)
		for side: float in [-1.0, 1.0]:
			_add(_slab(Vector3(1.9, 0.08, 0.6), 0.03, 0.03, 2), Vector3(0, 1.0, side * 1.3), DARK, Vector3(-side * 0.5, 0, 0), {}, lamp)
		_wall(Vector3(1.0, 3.0, 1.0), p + Vector3(0, 1.5, 0))
	# the clapperboard
	var clap := Node3D.new()
	clap.position = Vector3(-8.6, 0.6, -16.0)
	clap.rotation.y = _face_spawn(clap.position)
	_still.add_child(clap)
	_add(_slab(Vector3(3.6, 2.3, 0.3), 0.1, 0.04, 1), Vector3(0, 1.2, 0), DARK, Vector3.ZERO, {}, clap)
	for k in 2:
		var bar := Node3D.new()
		bar.position = Vector3(-1.8, 2.5 + k * 0.38, 0)
		bar.rotation.z = k * 0.22
		clap.add_child(bar)
		_add(_slab(Vector3(3.6, 0.34, 0.34), 0.08, 0.02, k), Vector3(1.8, 0, 0), DARK, Vector3.ZERO, {}, bar)
		for i in 5:
			_add(_slab(Vector3(0.3, 0.33, 0.04), 0.015, 0.01, i), Vector3(0.45 + i * 0.68, 0, 0.18), CREAM, Vector3(0, 0, -0.5 if k else 0.5), {}, bar)
	for l: Array in [["HOSE IT", 1.8, 0.32], ["SCENE 1", 1.15, 0.28], ["TAKE 37", 0.55, 0.28]]:
		_write(clap, l[0], Vector3(0, l[1], 0.17), l[2], CREAM)
	for x: float in [-1.4, 1.4]:
		_add(Clay.sausage([Vector3(x, -0.7, -0.1), Vector3(x, 0.15, -0.1)], 0.12, 7), Vector3.ZERO, BROWN, Vector3.ZERO, {}, clap)
	_wall(Vector3(3.6, 3.0, 0.4), clap.position + Vector3(0, 1.5, 0), Vector3(0, clap.rotation.y, 0))
	# the camera that films it all
	var cam := Node3D.new()
	cam.position = Vector3(13.2, 0, -6.0)
	cam.rotation.y = _face_spawn(cam.position) - 0.5
	_still.add_child(cam)
	for k in 3:
		var a: float = TAU * k / 3.0 + 0.4
		_add(Clay.sausage([Vector3(sin(a) * 1.0, 0.05, cos(a) * 1.0), Vector3(0, 2.0, 0)], 0.09, 7), Vector3.ZERO, BROWN, Vector3.ZERO, {}, cam)
	_add(_slab(Vector3(0.9, 0.95, 1.5), 0.18, 0.04, 3), Vector3(0, 2.5, 0), NAVY, Vector3.ZERO, {}, cam)
	_add(Clay.sausage([Vector3(0, 2.5, 0.7), Vector3(0, 2.5, 1.35)], [0.24, 0.38], 14), Vector3.ZERO, DARK, Vector3.ZERO, {}, cam)
	_add(Clay.lump(Vector3(0.28, 0.28, 0.1), 0.01, 1, 14), Vector3(0, 2.5, 1.62), BLUE, Vector3.ZERO, {glaze = 1.0}, cam)
	for i in 2:
		var reel := Vector3(0, 3.35 + i * 0.12, -0.45 + i * 0.95)
		_add(_drum(0.5 - i * 0.07, 0.22, 18, i), reel - Vector3(0.11, 0, 0), STEEL, Vector3(0, 0, -PI / 2), {}, cam)
		_add(Clay.lump(Vector3(0.12, 0.17, 0.17), 0.01, i, 12), reel + Vector3(0.14, 0, 0), RED, Vector3.ZERO, {}, cam)
	_wall(Vector3(1.2, 3.0, 1.6), cam.position + Vector3(0, 1.5, 0), Vector3(0, cam.rotation.y, 0))


## The village green: fence, trees, sheep, house, grass and flowers
func _green() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var pickets: Array[Transform3D] = []
	var corners: Array[Vector3] = [Vector3(-17, 0, -22), Vector3(17, 0, -22), Vector3(17, 0, 15), Vector3(-17, 0, 15)]
	for c in 4:
		var a: Vector3 = corners[c]
		var b: Vector3 = corners[(c + 1) % 4]
		var n: int = int(a.distance_to(b) / 1.15)
		var along: Vector3 = (b - a).normalized()
		var yaw: float = atan2(-along.z, along.x)
		for i in n:
			var at: Vector3 = a.lerp(b, (i + 0.5) / n)
			pickets.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.07, 0.07), yaw + rng.randf_range(-0.2, 0.2), rng.randf_range(-0.07, 0.07))).scaled(Vector3.ONE * rng.randf_range(0.8, 0.95)), at))
		for h: float in [0.35, 0.76]:
			var way: PackedVector3Array = []
			for i in 13:
				way.append(a.lerp(b, i / 12.0) + Vector3(0, h + rng.randf_range(-0.04, 0.04), 0))
			_add(Clay.sausage(way, 0.055, 5, false, 0.012, c, 1), Vector3.ZERO, CREAM)
		_wall(Vector3(a.distance_to(b), 1.2, 0.2), (a + b) * 0.5 + Vector3(0, 0.6, 0), Vector3(0, yaw, 0))
	_many("picket", pickets, true)
	Clay.model("house", self, Vector3(10.6, 0, -18.0), -0.35)
	_wall(Vector3(6.6, 3.0, 4.8), Vector3(10.6, 1.5, -18.0), Vector3(0, -0.35, 0))
	for t: Array in [["tree_a", -12.6, -18.5, 1.25], ["tree_c", -4.4, -20.5, 1.0], ["tree_b", 5.0, -20.5, 1.1], ["tree_a", -15.5, -5.5, 1.1]]:
		var p := Vector3(t[1], 0, t[2])
		Clay.model(t[0], self, p, rng.randf_range(-0.6, 0.6), t[3])
		_solid_round(0.35, 2.0, p)
	for s: Array in [[-13.2, -3.0, 2.2], [13.0, 1.5, -2.0], [11.5, -10.5, -0.8]]:
		var n: Node3D = Clay.model("sheep", self, Vector3(s[0], 0, s[1]), s[2])
		_sheep.append(n)
		_wall(Vector3(0.6, 0.9, 1.0), Vector3(s[0], 0.45, s[1]), Vector3(0, s[2], 0))
	Clay.model("hydrant", self, Vector3(-11.5, 0, -11.6), 0.4)
	_solid_round(0.3, 0.9, Vector3(-11.5, 0, -11.6))
	var tufts: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	while tufts.size() < 70 or flowers.size() < 34:
		var p := Vector3(rng.randf_range(-19, 19), 0, rng.randf_range(-24, 17))
		if _sand(p.x, p.z) > 0.0 or p.distance_to(PODIUM) < 1.6 or (absf(p.x - PLATFORM_X) < 2.0 and p.z < STEP_FOOT + 0.5 and p.z > -9.0) or Vector2(p.x + 2.4, p.z - 4.8).length() < 1.7:
			continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.75, 1.15)), p)
		if tufts.size() < 70:
			tufts.append(t)
		elif _noise.get_noise_2d(p.x * 0.4 + 3.0, p.z * 0.4) > -0.05:
			flowers.append(t)
	while stones.size() < 20:
		var p := Vector3(rng.randf_range(-12, 13), -0.02, rng.randf_range(-16, 13))
		var s: float = _sand(p.x, p.z)
		if s > 0.0 and s < 1.0 or (s >= 1.0 and rng.randf() < 0.01):
			stones.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.25, 0.6)), p))
	_many("tuft", tufts)
	_many("flower", flowers)
	_many("stone", stones)


func _truck() -> void:
	truck = Clay.model("truck", self, TRUCK_AT, TRUCK_YAW)
	_wall(Vector3(2.55, 2.5, 7.0), Vector3(0, 1.25, -0.1), Vector3.ZERO, truck)
	for k in Tune.HOSES:
		var m := Marker3D.new()
		m.name = "Port%d" % k
		m.position = Vector3(1.35, 0.70, PORTS[k])
		m.rotation.y = PI / 2
		truck.add_child(m)


# ================================================================ moves ================================================================

func _moves() -> void:
	_solid_round(1.1, 0.3, PODIUM)
	_podium = Node3D.new()
	_podium.position = PODIUM
	add_child(_podium)
	Clay.add(_podium, _drum(1.14, 0.2, 24), Vector3.ZERO, RED)
	Clay.add(_podium, _drum(1.0, 0.12, 24, 3), Vector3(0, 0.19, 0), CREAM)
	for i in 10:
		var a: float = TAU * i / 10.0
		Clay.add(_podium, Clay.lump(Vector3(0.09, 0.07, 0.09), 0.006, i, 10), Vector3(cos(a) * 1.13, 0.11, sin(a) * 1.13), YELLOW)
	actor = Figure.new()
	actor.face = 3
	actor.position.y = 0.31
	_podium.add_child(actor)
	actor.build(Color(RED), Pal.SKINS[0], "")
	_nozzle = Hoses.make_nozzle(self)
	Clay.add(_nozzle, Clay.sausage([Vector3(0, 0, Hoses.TAIL - 0.04), Vector3(0, -0.18, 0.72), Vector3(0.05, -0.5, 0.8), Vector3(0.1, -0.72, 1.0)], 0.055, 8), Vector3.ZERO, BLUE)
	_nozzle.visible = false
	walker = Figure.new()
	walker.face = 8
	add_child(walker)
	walker.build(Color(YELLOW), Pal.SKINS[1 % Pal.SKINS.size()], "")
	_button(Vector3(3.2, 0, 4.9), "BACK", "Previous move", "move", [-1], BLUE)
	_button(Vector3(5.4, 0, 4.9), "NEXT", "Next move", "move", [1])
	_name_board = Node3D.new()
	_name_board.position = Vector3(PODIUM.x, 1.0, 4.8)
	add_child(_name_board)
	_show_name()


func _show_name() -> void:
	_shown_move = move
	_move_time = 0.0
	for c: Node in _name_board.get_children():
		c.free()
	_board([MOVES[move].to_upper()], Vector3(0, -0.72, 0.0), 0.11, 0.0, false, NAVY, CREAM, _name_board)


## Sets the figure as this move wants it. t: seconds since the move began
func _play(f: Figure, name_: String, t: float) -> void:
	var v: Dictionary = {speed = 0.0, crouch = 0.0, holding = false, pitch = 0.0, lying = 0.0, burning = 0.0, talk = 0.0, push = 0.0, act = "", mood = ""}
	match name_:
		"walk":
			v.speed = 1.6
		"run":
			v.speed = 5.5
		"sneak":
			v.speed = 1.2
			v.crouch = 1.0
		"aims the hose":
			v.holding = true
			v.pitch = sin(t * 1.3) * 0.8
		"full water kicks":
			v.holding = true
			v.pitch = 0.12 + sin(t * 21.0) * 0.07
			v.push = 1.0
			v.crouch = 0.25
		"talks":
			v.talk = 1.0
		"waves":
			v.act = "wave"
		"cheers":
			v.act = "cheer"
		"shrugs":
			v.act = "shrug"
		"thumb up":
			v.act = "thumb"
		"falls over":
			var k: float = fmod(t, 4.0)
			v.lying = clampf(minf((k - 0.6) * 4.0, (3.0 - k) * 2.0), 0.0, 1.0)
		"trousers on fire":
			v.burning = 1.0
		"coughs":
			v.act = "cough"
		"scared":
			v.mood = "scared"
		"angry":
			v.mood = "angry"
			v.talk = 1.0
		"smug":
			v.mood = "smug"
		"happy":
			v.mood = "happy"
		"sad":
			v.mood = "sad"
		"points":
			v.act = "point"
		"salutes":
			v.act = "salute"
		"looks around":
			v.act = "look"
	for k: String in v:
		f.set(k, v[k])


func _animate(dt: float) -> void:
	if _shown_move != move:
		_show_name()
		Snd.at("adjust", PODIUM + Vector3.UP)
	_move_time += dt
	_podium.rotation.y = 2.4 + sin(_clock * 0.3) * 1.3 # turns to and fro: mostly the face, sometimes the side
	_play(actor, MOVES[move], _move_time)
	var name_: String = MOVES[move]
	_nozzle.visible = actor.holding
	if actor.holding:
		var t: Transform3D = People.aim(actor.global_position, actor.global_rotation.y, actor.pitch, actor.crouch)
		_nozzle.global_transform = t
		if name_ == "full water kicks" and randf() < dt * 30.0:
			world.fx.puff("mist", t.origin, -t.basis.z * randf_range(3.0, 5.0), Color(0.9, 0.95, 1.0))
	if name_ == "trousers on fire":
		world.people.burn_fx(actor.global_position, actor.global_rotation.y, dt)
	# the other one walks around, so that you see walking from the side
	_walk_t += dt * 0.34
	var c := Vector3(0.0, 0, -0.9)
	var p: Vector3 = c + Vector3(sin(_walk_t) * 5.2, 0, cos(_walk_t) * 1.35)
	var d := Vector3(cos(_walk_t) * 5.2, 0, -sin(_walk_t) * 1.35) * 0.34
	walker.position = p
	walker.rotation.y = atan2(-d.x, -d.z)
	walker.speed = d.length()


# ================================================================ hose course ================================================================

func _course() -> void:
	# slalom of fat posts
	for i in 4:
		var p := Vector3(-4.9 - (i % 2) * 1.5, 0, -2.8 - i * 1.6)
		_add(_drum(0.22, 1.15, 14, i), p, [RED, BLUE][i % 2])
		_add(_drum(0.245, 0.14, 14, i), p + Vector3(0, 0.72, 0), CREAM)
		_add(Clay.lump(Vector3(0.28, 0.2, 0.28), 0.015, i, 14), p + Vector3(0, 1.2, 0), YELLOW)
		_solid_round(0.23, 1.3, p)
	# steps up to a platform. The steps are for the eye, the feet and the hose get a ramp through their middles
	var x: float = PLATFORM_X
	for i in 7:
		var h: float = (i + 1) * 0.2
		_add(_slab(Vector3(1.6, h, 0.42), 0.05, 0.012, i), Vector3(x, h * 0.5 - 0.005, STEP_FOOT - 0.2 - i * 0.4), WOOD if i % 2 else Color("d6a366"))
	var top: float = STEP_FOOT - 3.0
	var lo := Vector3(x, 0, STEP_FOOT + 0.2)
	var hi := Vector3(x, PLATFORM_HIGH, top)
	var slope: float = atan2(PLATFORM_HIGH, lo.z - hi.z)
	_wall(Vector3(1.6, 0.2, lo.distance_to(hi)), (lo + hi) * 0.5 - Basis(Vector3.RIGHT, slope).y * 0.1, Vector3(slope, 0, 0))
	var mid := Vector3(x, 0, STEP_FOOT - 4.3)
	_add(_slab(Vector3(3.2, 0.3, 3.0), 0.09, 0.015, 2), mid + Vector3(0, PLATFORM_HIGH - 0.15, 0), Color("b97c45"))
	_wall(Vector3(3.2, 0.3, 2.8), Vector3(x, PLATFORM_HIGH - 0.15, top - 1.4), Vector3.ZERO)
	for k: Array in [[-1.4, -1.3], [1.4, -1.3], [-1.4, 1.3], [1.4, 1.3]]:
		var p: Vector3 = mid + Vector3(k[0], 0, k[1])
		_rope([p, p + Vector3(0.04, 0.7, 0), p + Vector3(0, 1.4, 0)], 0.15, BROWN)
		_solid_round(0.15, 1.3, p)
	# a rail along the back and the far side only: the hose hangs over the other edges
	var post: Array[Vector3] = [mid + Vector3(-1.45, PLATFORM_HIGH, 1.35), mid + Vector3(-1.45, PLATFORM_HIGH, -1.35), mid + Vector3(1.45, PLATFORM_HIGH, -1.35)]
	for p in post:
		_rope([p, p + Vector3(0, 0.95, 0)], 0.08, BROWN)
	for i in 2:
		_rope([post[i] + Vector3(0, 0.9, 0), (post[i] + post[i + 1]) * 0.5 + Vector3(0, 0.82, 0), post[i + 1] + Vector3(0, 0.9, 0)], 0.075, RED)
		var d: Vector3 = post[i + 1] - post[i]
		_wall(Vector3(absf(d.x) + 0.12, 1.0, absf(d.z) + 0.12), (post[i] + post[i + 1]) * 0.5 + Vector3(0, 0.5, 0))
	# a wall with a gap to drag the hose through
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for part: Array in [[-8.8, -6.75], [-5.55, -3.9]]:
		var a: float = part[0]
		var b: float = part[1]
		var long: float = b - a
		for row in 5:
			var n: int = maxi(1, roundi(long / 0.6))
			var edge: float = a
			for i in n + (row % 2):
				var w: float = long / n
				if row % 2 and (i == 0 or i == n):
					w *= 0.5
				_add(_slab(Vector3(w - 0.015, 0.29, 0.38), 0.06, 0.018, row * 3 + i), Vector3(edge + w * 0.5, 0.145 + row * 0.285, -10.2), [Color("b8503c"), Color("c9684a"), Color("a94a3a")][rng.randi() % 3])
				edge += w
		_wall(Vector3(long, 1.43, 0.38), Vector3((a + b) * 0.5, 0.715, -10.2))


# ================================================================ fire ================================================================

## A burning thing of clay
var _k: float = 1.0 ## sculptures are written small and built this much bigger
var _o := Vector3.ZERO


func _at(p: Vector3) -> Vector3:
	return _o + (p - _o) * _k


func _burn(mesh: Mesh, size: Vector3, pos: Vector3, color: Color, kind: String, area: int, rot: Vector3 = Vector3.ZERO) -> FireView.Piece:
	return world.view.piece(self, size, pos, color, kind, area, rot, mesh)


func _plank(size: Vector3, pos: Vector3, color: Color, kind: String, area: int, rot: Vector3 = Vector3.ZERO, seed_: int = 0) -> FireView.Piece:
	size *= _k
	return _burn(_slab(size, minf(0.07, minf(size.x, minf(size.y, size.z)) * 0.45), 0.018, seed_), size, _at(pos), color, kind, area, rot)


func _ball(radii: Vector3, pos: Vector3, color: Color, kind: String, area: int, rot: Vector3 = Vector3.ZERO, seed_: int = 0) -> FireView.Piece:
	radii *= _k
	return _burn(Clay.lump(radii, minf(0.03, radii.y * 0.2), seed_, 12), radii * 1.7, _at(pos), color, kind, area, rot)


## Stuck on a burning thing: eyes, noses, letters. It goes black and away with it
func _stick(on: FireView.Piece, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, size: float = 1.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var t := Transform3D(Basis.from_euler(rot).scaled(Vector3.ONE * size * _k), _at(pos))
	m.transform = on.mesh.transform.affine_inverse() * t
	m.material_override = Clay.mat({col = color}, true)
	on.mesh.add_child(m)
	on.skins.append(m.material_override)


func _eyes(on: FireView.Piece, at: Vector3, apart: float, r: float) -> void:
	for x: float in [-1.0, 1.0]:
		_stick(on, Clay.lump(Vector3.ONE * r, 0.0, 0, 10), at + Vector3(x * apart, 0, 0), CREAM)
		_stick(on, Clay.lump(Vector3.ONE * r * 0.45, 0.0, 1, 8), at + Vector3(x * apart * 0.85, 0, r * 0.85), DARK)


func _fire() -> void:
	var names: Array[String] = ["WOOD", "BEAM", "HAY", "CLOTH"]
	for i in 4:
		var p: Vector3 = STANDS[i]
		_add(_drum(0.72, STAND_TOP, 20, i), p, Color("9d948c"))
		_solid_round(0.72, STAND_TOP, p)
		_board([names[i]], p + Vector3(0, 0.23, 0.79), 0.15, 0.0, false)
		_button(p + Vector3(0.75, 0, 1.05), "FIRE", "Light the %s" % ["wooden dog", "tower of beams", "hay pony", "teddy"][i], "light", [i])
	_k = BIG
	var make: Array[Callable] = [_dog, _tower_of_beams, _pony, _teddy]
	for i in 4:
		_o = STANDS[i] + Vector3.UP * STAND_TOP
		make[i].call(_o)
	_k = 1.0
	_o = Vector3.ZERO
	_shed()
	_button(Vector3(-3.0, 0, -8.6), "SHED", "Light the shed", "light", [SHED], YELLOW)
	_button(Vector3(3.0, 0, -8.6), "NEW", "Make everything new", "light", [NEW], BLUE)


func _dog(p: Vector3) -> void:
	for x: float in [-0.3, 0.24]:
		for z: float in [-0.16, 0.16]:
			_plank(Vector3(0.12, 0.34, 0.12), p + Vector3(x, 0.17, z), BROWN, "wood", 0)
	var body: FireView.Piece = _plank(Vector3(0.84, 0.34, 0.42), p + Vector3(-0.02, 0.5, 0), WOOD, "wood", 0, Vector3(0, 0, 0.04), 1)
	_stick(body, Clay.sausage([Vector3(0, -0.18, 0.02), Vector3(0, 0.18, 0.02)], 0.035, 7), p + Vector3(0.18, 0.5, 0.2), RED)
	var head: FireView.Piece = _plank(Vector3(0.42, 0.42, 0.42), p + Vector3(0.45, 0.88, 0.05), Color("d6a366"), "wood", 0, Vector3(0, 0, -0.12), 2)
	_eyes(head, p + Vector3(0.45, 0.98, 0.28), 0.1, 0.095)
	_stick(head, Clay.lump(Vector3(0.15, 0.1, 0.09), 0.006, 1, 12), p + Vector3(0.45, 0.8, 0.24), Color("ecc996"))
	_stick(head, Clay.lump(Vector3(0.075, 0.055, 0.055), 0.004, 2, 10), p + Vector3(0.45, 0.84, 0.34), DARK)
	_stick(head, _slab(Vector3(0.09, 0.15, 0.04), 0.018, 0.008), p + Vector3(0.45, 0.68, 0.27), RED, Vector3(0.3, 0, 0.1))
	for x: float in [-1.0, 1.0]:
		_plank(Vector3(0.11, 0.3, 0.16), p + Vector3(0.45 + x * 0.27, 0.95, 0.0), BROWN, "wood", 0, Vector3(0, 0, x * 0.35))
	_plank(Vector3(0.1, 0.38, 0.1), p + Vector3(-0.48, 0.8, 0), BROWN, "wood", 0, Vector3(0, 0, 0.7))


func _tower_of_beams(p: Vector3) -> void:
	for k in 5:
		var along: bool = k % 2 == 0
		for s: float in [-1.0, 1.0]:
			var off := Vector3(0, 0, s * 0.27) if along else Vector3(s * 0.27, 0, 0)
			_plank(Vector3(0.82, 0.17, 0.18) if along else Vector3(0.18, 0.17, 0.82), p + off + Vector3(0, 0.09 + k * 0.17, 0), [Color("7d5030"), Color("96633a")][k % 2], "beam", 1, Vector3(0, sin(k * 3.0 + s) * 0.08, 0), k + int(s))
	var top: FireView.Piece = _plank(Vector3(0.34, 0.3, 0.34), p + Vector3(0, 1.02, 0), Color("96633a"), "beam", 1, Vector3(0, 0.15, 0), 4)
	_eyes(top, p + Vector3(0, 1.06, 0.2), 0.075, 0.055)
	_stick(top, Clay.sausage([Vector3(-0.09, 0.02, 0), Vector3(0, -0.015, 0.01), Vector3(0.09, 0.02, 0)], 0.022, 7), p + Vector3(0, 0.95, 0.18), DARK)


func _pony(p: Vector3) -> void:
	var hay := Color("e3b64a")
	for x: float in [-0.24, 0.2]:
		for z: float in [-0.14, 0.14]:
			_ball(Vector3(0.09, 0.2, 0.09), p + Vector3(x, 0.17, z), hay, "hay", 2, Vector3.ZERO, int(x * 9))
	var body: FireView.Piece = _ball(Vector3(0.46, 0.29, 0.29), p + Vector3(-0.03, 0.55, 0), Color("d9a940"), "hay", 2, Vector3.ZERO, 2)
	for i in 7:
		_stick(body, Clay.sausage([Vector3(0, 0, 0), Vector3(0.04, 0.07, 0.02), Vector3(0.11, 0.1, 0.01)], [0.026, 0.02, 0.008], 6), p + Vector3(-0.34 + i * 0.1, 0.45 + (i % 3) * 0.07, 0.25 - absf(i - 3) * 0.015), [Color("b9822c"), Color("efca5e")][i % 2], Vector3(0, 0, sin(i * 5.0) * 0.9))
	_ball(Vector3(0.15, 0.3, 0.17), p + Vector3(0.33, 0.82, 0), hay, "hay", 2, Vector3(0, 0, -0.5), 3)
	var head: FireView.Piece = _ball(Vector3(0.26, 0.19, 0.19), p + Vector3(0.53, 1.07, 0.02), Color("edc158"), "hay", 2, Vector3(0, -0.2, -0.3), 4)
	_eyes(head, p + Vector3(0.52, 1.17, 0.17), 0.07, 0.055)
	for x: float in [-1.0, 1.0]:
		_stick(head, Clay.lump(Vector3(0.04, 0.12, 0.03), 0.005, 1, 10), p + Vector3(0.43 + x * 0.08, 1.27, 0), BROWN, Vector3(0, 0, -x * 0.3))
	for k in 4:
		_ball(Vector3(0.12, 0.1, 0.08), p + Vector3(0.32 - k * 0.06, 1.13 - k * 0.13, 0), Color("c77a2e"), "hay", 2, Vector3.ZERO, k)
	_ball(Vector3(0.1, 0.26, 0.1), p + Vector3(-0.53, 0.55, 0), Color("c77a2e"), "hay", 2, Vector3(0, 0, -0.6), 5)


func _teddy(p: Vector3) -> void:
	var fur := Color("b5774a")
	for x: float in [-1.0, 1.0]:
		_ball(Vector3(0.15, 0.13, 0.26), p + Vector3(x * 0.24, 0.13, 0.18), fur, "cloth", 3, Vector3(0, x * 0.35, 0), int(x))
		_ball(Vector3(0.11, 0.24, 0.11), p + Vector3(x * 0.36, 0.55, 0.05), fur, "cloth", 3, Vector3(0, 0, x * 0.7), 2 + int(x))
	var belly: FireView.Piece = _ball(Vector3(0.32, 0.36, 0.27), p + Vector3(0, 0.45, -0.02), fur, "cloth", 3, Vector3.ZERO, 1)
	_stick(belly, Clay.lump(Vector3(0.18, 0.22, 0.06), 0.01, 3, 14), p + Vector3(0, 0.42, 0.24), Color("e0b98a"))
	var head: FireView.Piece = _ball(Vector3(0.3, 0.26, 0.26), p + Vector3(0, 0.98, 0.02), fur, "cloth", 3, Vector3(0, 0, 0.1), 2)
	_stick(head, Clay.lump(Vector3(0.13, 0.1, 0.09), 0.006, 2, 12), p + Vector3(0, 0.9, 0.27), Color("e0b98a"))
	_stick(head, Clay.lump(Vector3(0.055, 0.04, 0.035), 0.003, 1, 10), p + Vector3(0, 0.94, 0.36), DARK)
	_eyes(head, p + Vector3(0, 1.07, 0.24), 0.085, 0.052)
	for x: float in [-1.0, 1.0]:
		_ball(Vector3(0.12, 0.12, 0.07), p + Vector3(x * 0.25, 1.24, 0), fur, "cloth", 3, Vector3.ZERO, 4)
	var tie: FireView.Piece = _plank(Vector3(0.14, 0.14, 0.1), p + Vector3(0, 0.74, 0.25), RED, "cloth", 3)
	for x: float in [-1.0, 1.0]:
		_stick(tie, Clay.lump(Vector3(0.12, 0.09, 0.05), 0.006, 0, 10), p + Vector3(x * 0.14, 0.74, 0.27), RED, Vector3(0, 0, x * 0.2))


## A shed full of things, open to the front, about 6 x 5 metres
func _shed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var h: Vector3 = SHED_AT
	_add(_slab(Vector3(6.4, 0.05, 5.4), 0.02, 0.008, 1), h + Vector3(0, -0.005, 0), Color("a9805a"))
	var woods: Array[Color] = [Color("cf9659"), Color("bf8447"), Color("d8a468"), Color("b97c45")]
	for i in 12: # back wall, up into the gable
		var x: float = -2.75 + i * 0.5
		var tall: float = 2.6 + (1.0 - absf(x) / 3.0) * 1.3 + rng.randf_range(-0.1, 0.08)
		_plank(Vector3(0.47, tall, 0.13), h + Vector3(x, tall * 0.5, -2.45), woods[rng.randi() % 4], "wood", SHED, Vector3(0, 0, rng.randf_range(-0.025, 0.025)), i)
	for s: float in [-1.0, 1.0]:
		for i in 10:
			var tall: float = 2.62 + rng.randf_range(-0.1, 0.08)
			_plank(Vector3(0.13, tall, 0.47), h + Vector3(s * 3.0, tall * 0.5, -2.2 + i * 0.49), woods[rng.randi() % 4], "wood", SHED, Vector3(rng.randf_range(-0.025, 0.025), 0, 0), i)
		for z: float in [-2.5, 2.45]: # posts
			_plank(Vector3(0.32, 2.85, 0.32), h + Vector3(s * 3.02, 1.42, z), Color("8a5a35"), "beam", SHED, Vector3(0, 0, s * 0.012), int(z))
		for i in 2: # the beam over the walls, in two halves
			_plank(Vector3(0.24, 0.22, 2.55), h + Vector3(s * 3.02, 2.82, -1.25 + i * 2.5), Color("7d5030"), "beam", SHED, Vector3(0.012, 0, 0), i)
		_plank(Vector3(3.0, 0.24, 0.26), h + Vector3(s * 1.5, 2.8, 2.47), Color("8a5a35"), "beam", SHED, Vector3(0, 0, s * 0.015), 3)
		# the roof: fat tiles in two colours
		var lean: float = 0.47
		for row in 4:
			for k in 5:
				var d: float = 0.38 + row * 0.86
				var at := Vector3(s * d * cos(lean), 4.42 - d * sin(lean) + 0.02 * (k % 2), -2.2 + k * 1.1)
				_plank(Vector3(0.95, 0.14, 1.08), h + at + Vector3(0, row * 0.012, 0), [Color("3d5f95"), Color("4a72aa"), Color("35527f")][rng.randi() % 3], "wood", SHED, Vector3(0, rng.randf_range(-0.04, 0.04), -s * (lean - 0.09)), row * 5 + k)
	for i in 2:
		_plank(Vector3(0.28, 0.26, 2.75), h + Vector3(0, 4.45, -1.35 + i * 2.7), Color("7d5030"), "beam", SHED, Vector3.ZERO, i + 2)
	for s: float in [-1.0, 1.0]: # the two front boards of the gable
		_plank(Vector3(3.6, 0.22, 0.2), h + Vector3(s * 1.55, 3.62, 2.66), Color("96633a"), "beam", SHED, Vector3(0, 0, -s * 0.47), int(s) + 2)
	# inside. On the left stand bicycle, shelf, crate and gnome (the finished model), so the fun is in the middle and right
	_things = Clay.model("things", self, h)
	for m: MeshInstance3D in _things.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat: ShaderMaterial = m.get_surface_override_material(i).duplicate()
			m.set_surface_override_material(i, mat)
			_things_mats.append(mat)
	# a sofa with a very relaxed cat
	for i in 2:
		_plank(Vector3(0.95, 0.45, 0.85), h + Vector3(0.45 + i * 0.95, 0.33, -1.55), Color("7a4f8f"), "cloth", SHED, Vector3(0, 0.04 - i * 0.08, 0), i)
		_plank(Vector3(0.95, 0.75, 0.25), h + Vector3(0.45 + i * 0.95, 0.85, -2.05), Color("8d5fa3"), "cloth", SHED, Vector3(-0.15, 0, 0), i + 2)
	for x: float in [-0.12, 2.0]:
		_plank(Vector3(0.24, 0.55, 0.9), h + Vector3(x, 0.5, -1.55), Color("6a4380"), "cloth", SHED, Vector3.ZERO, int(x))
	var cat: FireView.Piece = _ball(Vector3(0.42, 0.22, 0.28), h + Vector3(0.9, 0.75, -1.5), Color("6c6660"), "cloth", SHED, Vector3.ZERO, 3)
	var cathead: FireView.Piece = _ball(Vector3(0.22, 0.19, 0.19), h + Vector3(1.3, 0.93, -1.35), Color("6c6660"), "cloth", SHED, Vector3.ZERO, 4)
	_eyes(cathead, h + Vector3(1.3, 0.97, -1.18), 0.085, 0.065)
	for x: float in [-1.0, 1.0]:
		_stick(cathead, Clay.lump(Vector3(0.06, 0.11, 0.04), 0.005, 0, 8), h + Vector3(1.3 + x * 0.13, 1.1, -1.38), Color("6c6660"), Vector3(0, 0, -x * 0.4))
	_stick(cat, Clay.sausage([Vector3.ZERO, Vector3(-0.3, -0.05, 0.1), Vector3(-0.35, -0.35, 0.18)], 0.055, 7), h + Vector3(0.55, 0.75, -1.4), Color("6c6660"))
	# a box of fireworks, well labelled
	var box: FireView.Piece = _plank(Vector3(1.0, 0.6, 0.6), h + Vector3(2.25, 0.32, 0.6), RED, "paper", SHED, Vector3(0, -0.35, 0))
	for i in 5:
		var rocket: FireView.Piece = _plank(Vector3(0.14, 0.5, 0.14), h + Vector3(1.94 + i * 0.16, 0.82, 0.5 + i * 0.07), [CREAM, BLUE, YELLOW, GREEN, CREAM][i], "paper", SHED, Vector3(0, 0, sin(i * 4.0) * 0.2), i)
		_stick(rocket, _turned([Vector2(0, 0), Vector2(0.1, 0), Vector2(0, 0.17)], 9, 0.004), rocket.mesh.position + Vector3(-sin(rocket.mesh.rotation.z) * 0.24, 0.23, 0), RED)
	var turn := Vector3(0, -0.35, 0)
	var front: Vector3 = Basis.from_euler(turn).z
	_stick(box, _slab(Vector3(0.8, 0.26, 0.04), 0.015, 0.008), box.mesh.position + front * 0.31, CREAM, turn)
	for i in 4:
		_stick(box, _letter("BOOM"[i]), box.mesh.position + Basis.from_euler(turn) * Vector3(-0.29 + i * 0.16, -0.08, 0.35), DARK, turn, 0.16)
	# piles of homework
	for stack: Array in [[2.4, -0.5, 5], [1.85, 1.55, 3]]:
		for i in int(stack[2]):
			_plank(Vector3(0.62, 0.13, 0.46), h + Vector3(stack[0], 0.09 + i * 0.135, stack[1]), [CREAM, Color("e8d9b0"), Color("dfe8ea")][i % 3], "paper", SHED, Vector3(0, sin(i * 2.7) * 0.25, 0), i)
	# a hay bale with a rubber chicken on top
	_plank(Vector3(1.0, 0.6, 0.7), h + Vector3(-0.35, 0.32, -0.1), Color("e3b64a"), "hay", SHED, Vector3(0, 0.3, 0), 2)
	var hen: FireView.Piece = _ball(Vector3(0.24, 0.2, 0.18), h + Vector3(-0.35, 0.8, -0.1), YELLOW, "cloth", SHED, Vector3.ZERO, 1)
	var neck: FireView.Piece = _ball(Vector3(0.09, 0.24, 0.09), h + Vector3(-0.17, 1.02, -0.05), YELLOW, "cloth", SHED, Vector3(0, 0, -0.3), 2)
	_eyes(neck, h + Vector3(-0.12, 1.18, 0.04), 0.045, 0.045)
	_stick(neck, _turned([Vector2(0, 0), Vector2(0.06, 0), Vector2(0, 0.14)], 8, 0.003), h + Vector3(-0.08, 1.1, 0.05), Color("e8852a"), Vector3(0, 0, -PI / 2))
	_stick(hen, Clay.lump(Vector3(0.04, 0.08, 0.02), 0.003, 1, 8), h + Vector3(-0.13, 1.28, -0.02), RED)
	# washing on a line
	var line: Array[Vector3] = [h + Vector3(-1.0, 2.35, -2.2), h + Vector3(0.7, 2.18, -2.2), h + Vector3(2.8, 2.35, -2.2)]
	_rope(PackedVector3Array(line), 0.025, DARK)
	for i in 6:
		var x: float = -0.6 + i * 0.6
		var y: float = 2.18 + pow((x - 0.7) / 1.9, 2) * 0.16
		if i % 3 == 0: # a huge pair of underpants
			var pants: FireView.Piece = _plank(Vector3(0.5, 0.24, 0.07), h + Vector3(x, y - 0.17, -2.2), CREAM, "cloth", SHED, Vector3.ZERO, i)
			for s: float in [-1.0, 1.0]:
				_stick(pants, _slab(Vector3(0.2, 0.26, 0.06), 0.02, 0.01), h + Vector3(x + s * 0.14, y - 0.38, -2.2), CREAM, Vector3(0, 0, s * 0.2))
			for d: Array in [[-0.13, -0.14], [0.08, -0.2], [0.17, -0.1], [-0.04, -0.09]]:
				_stick(pants, Clay.lump(Vector3(0.04, 0.04, 0.02), 0.002, 0, 8), h + Vector3(x + d[0], y + d[1], -2.15), RED)
		else:
			_plank(Vector3(0.22, 0.5, 0.07), h + Vector3(x, y - 0.28, -2.2), [RED, BLUE, CREAM, GREEN][i % 4], "cloth", SHED, Vector3(0, 0, sin(i * 5.0) * 0.1), i)
	# the lantern that is to blame for everything, on a little table
	_plank(Vector3(0.6, 0.12, 0.6), h + Vector3(0.9, 0.6, 0.3), WOOD, "wood", SHED)
	_plank(Vector3(0.18, 0.55, 0.18), h + Vector3(0.9, 0.28, 0.3), BROWN, "wood", SHED)
	_add(Clay.lump(Vector3(0.14, 0.19, 0.14), 0.008, 2, 14), h + Vector3(0.9, 0.84, 0.3), Color("ffd36b"), Vector3.ZERO, {shine = Color("c07010"), glaze = 1.0})
	_add(_drum(0.14, 0.07, 12), h + Vector3(0.9, 0.99, 0.3), DARK)
	# the collision of walls you can see burning comes from the pieces themselves


# ================================================================ water range ================================================================

func _prop(looks: Node3D, shape: Shape3D, weight: float, at: Vector3, reach: float, voice: String = "", turn: float = 0.0) -> Prop:
	var p := Prop.new()
	p.reach = reach
	p.voice = voice
	p.setup(looks, shape, weight, Transform3D(Basis(Vector3.UP, turn), at))
	add_child(p)
	props.append(p)
	return p


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, what: Dictionary = {}) -> MeshInstance3D:
	return Clay.add(parent, mesh, pos, color, rot, false, what)


func _table(at: Vector3, wide: float, deep: float, high: float) -> void:
	_add(_slab(Vector3(wide, 0.14, deep), 0.06, 0.012, int(wide * 7)), at + Vector3(0, high - 0.07, 0), WOOD)
	_wall(Vector3(wide, 0.14, deep), at + Vector3(0, high - 0.07, 0))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var p: Vector3 = at + Vector3(x * (wide * 0.5 - 0.14), 0, z * (deep * 0.5 - 0.14))
			_rope([p, p + Vector3(x * 0.02, high * 0.5, 0), p + Vector3(0, high - 0.1, 0)], 0.075, BROWN)
			_solid_round(0.08, high - 0.14, p)


func _range() -> void:
	# a pyramid of six cans
	var table := Vector3(6.3, 0, -3.8)
	_table(table, 1.5, 0.7, 0.85)
	var can: ArrayMesh = _turned([Vector2(0, -0.17), Vector2(0.11, -0.17), Vector2(0.135, -0.15), Vector2(0.125, -0.12), Vector2(0.125, 0.12), Vector2(0.135, 0.15), Vector2(0.11, 0.17), Vector2(0, 0.155)], 16, 0.007, 2)
	var label: ArrayMesh = _turned([Vector2(0.126, -0.08), Vector2(0.137, -0.065), Vector2(0.137, 0.065), Vector2(0.126, 0.08)], 16, 0.005, 3)
	var shape := CylinderShape3D.new()
	shape.radius = 0.135
	shape.height = 0.34
	shape.margin = 0.01
	var i: int = 0
	for row in 3:
		for k in 3 - row:
			var n := Node3D.new()
			_part(n, can, Vector3.ZERO, STEEL, Vector3.ZERO, {rough = 0.45})
			_part(n, label, Vector3.ZERO, [RED, BLUE, YELLOW, GREEN, NAVY, RED][i])
			_part(n, Clay.lump(Vector3(0.045, 0.045, 0.018), 0.002, i, 8), Vector3(0, 0, 0.136), CREAM)
			_prop(n, shape, 0.12, table + Vector3((k - (2 - row) * 0.5) * 0.3, 1.021 + row * 0.342, 0), 0.17)
			i += 1
	# a big ball
	var ball := Node3D.new()
	_part(ball, Clay.lump(Vector3.ONE * 0.42, 0.008, 1, 24), Vector3.ZERO, RED)
	for d: Vector3 in [Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var dot: MeshInstance3D = _part(ball, Clay.lump(Vector3(0.13, 0.035, 0.13), 0.004, 2, 12), d * 0.4, CREAM)
		dot.quaternion = Quaternion(Vector3.UP, d) if d.y > -0.9 else Quaternion(Vector3.RIGHT, PI)
	var round := SphereShape3D.new()
	round.radius = 0.42
	_prop(ball, round, 0.35, Vector3(5.9, 0.425, -1.2), 0.42, "tick")
	# a duck of clay
	var stool := Vector3(8.6, 0, -2.6)
	_table(stool, 0.9, 0.7, 0.6)
	var duck := Node3D.new()
	_part(duck, Clay.lump(Vector3(0.3, 0.19, 0.23), 0.012, 1, 18), Vector3(0, 0, 0), YELLOW)
	_part(duck, Clay.sausage([Vector3(-0.2, 0.02, 0), Vector3(-0.36, 0.14, 0)], [0.1, 0.02], 8), Vector3.ZERO, YELLOW)
	_part(duck, Clay.lump(Vector3(0.17, 0.165, 0.16), 0.008, 2, 16), Vector3(0.14, 0.25, 0), YELLOW)
	_part(duck, Clay.lump(Vector3(0.11, 0.04, 0.1), 0.004, 3, 12), Vector3(0.31, 0.22, 0), Color("e8772a"))
	for s: float in [-1.0, 1.0]:
		_part(duck, Clay.lump(Vector3.ONE * 0.05, 0.0, 0, 10), Vector3(0.25, 0.31, s * 0.08), CREAM)
		_part(duck, Clay.lump(Vector3.ONE * 0.024, 0.0, 1, 8), Vector3(0.292, 0.31, s * 0.092), DARK)
		_part(duck, Clay.lump(Vector3(0.15, 0.08, 0.045), 0.006, 4, 10), Vector3(-0.03, 0.02, s * 0.22), Color("f3cf55"), Vector3(0, 0, 0.2))
	var body := BoxShape3D.new()
	body.size = Vector3(0.52, 0.36, 0.4)
	_prop(duck, body, 0.25, stool + Vector3(0, 0.785, 0), 0.3, "duck", -2.0)
	_water_wheel()
	_bucket_post()
	_bell_target()
	_button(Vector3(6.6, 0, 0.3), "RESET", "Put everything back", "props", [], BLUE)


func _listener(body: CollisionObject3D, f: Callable) -> void:
	var h := Hit.new()
	h.then = f
	body.set_meta("prop", h)


func _target_body(parent: Node3D, shape: Shape3D, pos: Vector3, f: Callable) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 4
	b.collision_mask = 0
	b.position = pos
	var c := CollisionShape3D.new()
	c.shape = shape
	b.add_child(c)
	parent.add_child(b)
	_listener(b, f)
	return b


func _water_wheel() -> void:
	var at := Vector3(10.0, 1.25, -6.0)
	var yaw: float = _face_spawn(at) * 0.7
	var frame := Node3D.new()
	frame.position = at
	frame.rotation.y = yaw
	add_child(frame)
	_wheel = Node3D.new()
	frame.add_child(_wheel)
	for z: float in [-0.2, 0.2]:
		var ring: PackedVector3Array = []
		for i in 12:
			ring.append(Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0) * 0.95 + Vector3(0, 0, z))
		_part(_wheel, Clay.sausage(ring, 0.065, 7, true, 0.012, 2, 3), Vector3.ZERO, BROWN)
		for i in 4:
			var d := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0) * 0.95
			_part(_wheel, Clay.sausage([-d + Vector3(0, 0, z), d + Vector3(0, 0, z)], 0.05, 7), Vector3.ZERO, WOOD)
	for i in 8:
		var a: float = TAU * i / 8.0 + 0.2
		_part(_wheel, _slab(Vector3(0.36, 0.08, 0.55), 0.03, 0.01, i), Vector3(cos(a), sin(a), 0) * 1.03, [RED, CREAM][i % 2], Vector3(0, 0, a))
	_part(_wheel, Clay.lump(Vector3(0.18, 0.18, 0.34), 0.008, 1, 14), Vector3.ZERO, BRASS, Vector3.ZERO, {rough = 0.45})
	for z: float in [-0.4, 0.4]:
		for x: float in [-0.7, 0.7]:
			_part(frame, Clay.sausage([Vector3(x, -1.25, z), Vector3(0, 0, z)], 0.09, 8), Vector3.ZERO, Color("8a5a35"))
		_part(frame, Clay.lump(Vector3(0.13, 0.13, 0.07), 0.006, 1, 10), Vector3(0, 0, z), DARK)
	var shape := CylinderShape3D.new()
	shape.radius = 1.1
	shape.height = 0.55
	var body: StaticBody3D = _target_body(frame, shape, Vector3.ZERO, func(p: Vector3, v: Vector3, power: float, _flow: int) -> void:
		var r: Vector3 = p - frame.global_position
		var side: float = signf(r.dot(frame.global_basis.x) + 0.001) # hit on the right: it turns clockwise
		wheel_spin = clampf(wheel_spin - side * power * 0.09 - frame.global_basis.z.dot(r.cross(v.normalized())) * 0.02, -5.0, 5.0))
	body.rotation.x = PI / 2
	_wall(Vector3(1.6, 1.0, 1.0), at + Vector3(0, -0.75, 0), Vector3(0, yaw, 0))


func _bucket_post() -> void:
	_bucket_at = Vector3(7.9, 1.75, -7.2)
	var p := Vector3(_bucket_at.x, 0, _bucket_at.z)
	for s: float in [-1.0, 1.0]:
		var q: Vector3 = p + Vector3(s * 0.55, 0, 0)
		_rope([q, q + Vector3(s * 0.03, 1.1, 0), q + Vector3(0, 2.1, 0)], 0.1, Color("8a5a35"))
		_solid_round(0.1, 2.0, q)
		_add(Clay.lump(Vector3(0.14, 0.1, 0.14), 0.008, 1, 10), q + Vector3(0, 2.18, 0), YELLOW)
	_rope([_bucket_at + Vector3(-0.55, 0, 0), _bucket_at + Vector3(0.55, 0, 0)], 0.045, DARK)
	_bucket = Node3D.new()
	_bucket.position = _bucket_at
	add_child(_bucket)
	var wall: ArrayMesh = _turned([Vector2(0, -0.42), Vector2(0.26, -0.42), Vector2(0.29, -0.38), Vector2(0.4, 0.2), Vector2(0.43, 0.24), Vector2(0.4, 0.27), Vector2(0.36, 0.22), Vector2(0.27, -0.34), Vector2(0, -0.34)], 20, 0.012, 4)
	_part(_bucket, wall, Vector3(0, -0.05, 0), BLUE)
	_part(_bucket, _turned([Vector2(0.33, -0.06), Vector2(0.362, -0.04), Vector2(0.372, 0.03), Vector2(0.35, 0.05)], 20, 0.006, 5), Vector3(0, -0.05, 0), CREAM)
	for s: float in [-1.0, 1.0]:
		_part(_bucket, Clay.lump(Vector3(0.07, 0.07, 0.07), 0.004, 0, 8), Vector3(s * 0.41, 0, 0), BRASS)
	_bucket_water = _part(_bucket, _drum(0.29, 0.06, 18), Vector3(0, -0.38, 0), Color("4aa7d8"), Vector3.ZERO, {glaze = 1.0})
	var shape := CylinderShape3D.new()
	shape.radius = 0.42
	shape.height = 0.7
	_target_body(self, shape, _bucket_at + Vector3(0, -0.1, 0), func(_p: Vector3, _v: Vector3, power: float, _flow: int) -> void:
		if Net.is_host() and bucket_tip <= 0.0:
			bucket_fill = minf(1.0, bucket_fill + power * 0.008))


func _bell_target() -> void:
	var at := Vector3(10.6, 1.5, -2.2)
	var yaw: float = _face_spawn(at)
	_rope([Vector3(at.x, 0, at.z), at + Vector3(0, -0.6, -0.1), at + Vector3(0, 0.75, -0.12)], 0.09, Color("8a5a35"))
	_solid_round(0.09, 1.0, Vector3(at.x, 0, at.z))
	_bell = Node3D.new()
	_bell.position = at
	_bell.rotation.y = yaw
	add_child(_bell)
	for i in 4:
		_part(_bell, _drum(0.55 - i * 0.13, 0.05, 22, i), Vector3(0, 0, -0.06 + i * 0.035), [RED, CREAM, RED, CREAM][i], Vector3(PI / 2, 0, 0))
	var bell := Node3D.new()
	bell.position = Vector3(0, 0.8, 0)
	_bell.add_child(bell)
	_part(bell, _turned([Vector2(0.02, -0.22), Vector2(0.2, -0.2), Vector2(0.16, -0.14), Vector2(0.13, 0.05), Vector2(0.07, 0.11), Vector2(0, 0.12)], 16, 0.006, 1), Vector3.ZERO, BRASS, Vector3.ZERO, {rough = 0.35})
	_part(bell, Clay.lump(Vector3(0.05, 0.05, 0.05), 0.003, 0, 8), Vector3(0, -0.24, 0), DARK)
	var shape := CylinderShape3D.new()
	shape.radius = 0.55
	shape.height = 0.2
	var body: StaticBody3D = _target_body(_bell, shape, Vector3.ZERO, func(_p: Vector3, _v: Vector3, _power: float, _flow: int) -> void:
		if _ding <= 0.0:
			_ding = 0.7
			_swing = 1.0
			Snd.at("bell", at, 2.0)
			world.word("DING!", at + Vector3.UP * 1.0, Pal.YELLOW, 0.8))
	body.rotation.x = PI / 2


func _signs() -> void:
	for s: Array in [["MOVES", Vector3(7.6, 3.7, 0.4), 0.4], ["HOSE", Vector3(-8.0, 3.5, -3.6), 0.6], ["FIRE", Vector3(5.0, 3.0, -9.6), 0.62], ["WATER", Vector3(9.4, 3.1, -8.6), 0.55]]:
		var p: Vector3 = s[1]
		_board([s[0]], p, s[2], _face_spawn(p) * 0.8)
		_solid_round(0.12, p.y, Vector3(p.x, 0, p.z))
	_board(["TRY IT!", "HOSE LEFT", "FIRE AHEAD", "WATER RIGHT"], Vector3(-3.7, 0.95, 3.3), 0.13, _face_spawn(Vector3(-3.7, 0, 3.3)))
	_solid_round(0.3, 1.5, Vector3(-3.7, 0, 3.3))


# ================================================================ playing ================================================================

func step(dt: float) -> void:
	if bucket_tip > 0.0:
		bucket_tip = maxf(0.0, bucket_tip - dt)
	elif bucket_fill >= 1.0:
		bucket_tip = 3.0
		bucket_fill = 0.0
	elif bucket_fill > 0.0:
		bucket_fill = maxf(0.0, bucket_fill - dt * 0.012)
	super(dt)


func _physics_process(dt: float) -> void:
	if not Net.is_host() or not Net.playing:
		return
	for p in props:
		p.kick(world.player.global_position)
		for id: int in world.people.mates:
			p.kick(world.people.mates[id].pos)
	# while things fly around, the others hear about it often
	_send_props -= dt
	if _send_props <= 0.0 and multiplayer.get_peers().size() > 0 and props.any(func(p: Prop) -> bool: return p.moving):
		_send_props = 1.0 / 15.0
		Net.hint("status", [world.hoses.tank, world.hoses.used, status()])


func status() -> Array:
	return [now, note, clock, move, bucket_fill, bucket_tip, props.map(func(p: Prop) -> Array: return p.pack())]


func take_status(s: Array) -> void:
	super(s)
	if Net.is_host() or s.size() < 7: # before the welcome the host may still play another level
		return
	move = s[3]
	bucket_fill = s[4]
	bucket_tip = s[5]
	for i in mini(props.size(), s[6].size()):
		props[i].unpack(s[6][i])


## Tells everybody at once, not only with the next regular message
func _share() -> void:
	if Net.playing and multiplayer.get_peers().size() > 0:
		Net.hint("status", [world.hoses.tank, world.hoses.used, status()])


func light(area: int) -> void:
	world.sim.restore(area)
	match area:
		SHED:
			world.sim.light_at(SHED_AT + Vector3(0.9, 0.7, 0.3), 0.75)
		1:
			world.sim.light_at(STANDS[1] + Vector3(0, STAND_TOP + 0.3, 0), 0.7)
		_:
			world.sim.light_at(STANDS[area] + Vector3(0, STAND_TOP + 0.65, 0), 0.55)


func reset_props() -> void:
	for p in props:
		p.reset()
	bucket_fill = 0.0
	bucket_tip = 0.0
	wheel_spin = 0.0


func asked(_peer: int, what: String, a: Array) -> void:
	match what:
		"light":
			var area: int = int(a[0])
			if area <= SHED:
				light(area)
				Net.tell("sound", ["ignite"])
			else:
				for k in 5:
					world.sim.restore(k)
				Net.tell("sound", ["ok"])
		"move":
			move = posmod(move + int(a[0]), MOVES.size())
			_share()
		"props":
			reset_props()
			_share()
		"restart":
			world.hoses.reset()
			for k in 5:
				world.sim.restore(k)
			reset_props()
			move = 0
			clock = 0.0
		"fill":
			world.hoses.tank = 100.0


func acts(p: Player) -> Array[Player.Act]:
	var out: Array[Player.Act] = super(p)
	for k: Dictionary in _knobs:
		out.append(Player.Act.new(k.text, k.pos, func() -> void:
			Net.ask("level", [k.what] + k.args)
			Snd.play("click")))
	return out


func fires() -> Array[Array]:
	return [["wood", 0], ["beam", 1], ["hay", 2], ["cloth", 3], ["shed", SHED], ["all new", NEW]]


func free_tip() -> String:
	return "Red buttons light things. The blue one by the ducks puts everything back."


func _process(dt: float) -> void:
	super(dt)
	_clock += dt
	_animate(dt)
	# the water wheel
	_wheel.rotation.z = wrapf(_wheel.rotation.z + wheel_spin * dt, -PI, PI)
	wheel_spin = move_toward(wheel_spin, 0.0, dt * (0.25 + absf(wheel_spin) * 0.5))
	_creak -= dt * absf(wheel_spin)
	if _creak <= 0.0:
		_creak = 1.2
		Snd.at("adjust", Vector3(10.0, 1.3, -6.0), -2.0, 0.35 + randf() * 0.15)
	# the bucket
	var tipping: bool = bucket_tip > 0.0
	var lean: float = sin(_clock * 3.0) * 0.03 * bucket_fill + bucket_fill * bucket_fill * 0.15
	if tipping:
		lean = 2.3 * clampf(minf((3.0 - bucket_tip) * 4.0, bucket_tip * 1.2), 0.0, 1.0)
	_bucket.rotation.x = move_toward(_bucket.rotation.x, lean, dt * 9.0)
	_bucket_water.position.y = -0.38 + 0.52 * bucket_fill
	_bucket_water.scale = Vector3(1.0 + 0.2 * bucket_fill, 1, 1.0 + 0.2 * bucket_fill)
	_bucket_water.visible = bucket_fill > 0.02 and not tipping
	if tipping and not _was_tipping:
		var under := Vector3(_bucket_at.x, 0, _bucket_at.z + 0.8)
		Snd.at("splash", _bucket_at, 6.0)
		world.word("SPLASH!", _bucket_at + Vector3.UP * 0.6, Pal.CYAN, 0.9)
		for i in 60:
			world.fx.puff("splash", _bucket_at + Vector3(randf_range(-0.3, 0.3), -0.2, randf_range(0.0, 0.5)), Vector3(randf_range(-2.0, 2.0), randf_range(-1.0, 2.0), randf_range(0.5, 3.0)), Color(0.62, 0.86, 1.0), 1.6)
		for i in 8:
			world.puddles.wet(under + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.5, 0.5)), 0.5)
	_was_tipping = tipping
	# the bell target
	_ding -= dt
	_swing = move_toward(_swing, 0.0, dt * 0.8)
	_bell.get_child(_bell.get_child_count() - 2).rotation.z = sin(_clock * 18.0) * 0.6 * _swing
	# sheep breathe, at film speed
	for i in _sheep.size():
		_sheep[i].scale.y = 1.0 + 0.03 * sin(Clay.now * 2.0 + i * 1.7)
	# bicycle, shelf and gnome go black with the shed around them
	var c: Array = _shed_state()
	if absf(c[0] - _things_shown) > 0.01:
		_things_shown = c[0]
		var gone: float = clampf((c[0] - 0.55) * 2.6, 0.0, 1.0)
		for m in _things_mats:
			m.set_shader_parameter("char_", clampf(c[0] * 1.6, 0.0, 1.0))
		_things.scale = Vector3(1.0, 1.0 - gone * 0.85, 1.0)
		_things.visible = c[0] < 0.97
	for m in _things_mats:
		m.set_shader_parameter("ember", c[1])
		m.set_shader_parameter("wet", c[2])


## [share burnt, glow, wet] of the shed, looked up a few times a second
var _state: Array = [0.0, 0.0, 0.0]
var _state_wait: float = 0.0

func _shed_state() -> Array:
	_state_wait -= get_process_delta_time()
	if _state_wait > 0.0:
		return _state
	_state_wait = 0.3
	var sim: FireSim = world.sim
	var fuel: float = 0.0
	var glow: float = 0.0
	var wet: float = 0.0
	var n: int = 0
	for i in sim.pos.size():
		if sim.area[i] != SHED:
			continue
		fuel += sim.fuel[i] / sim.fuel0[i]
		glow += sim.glow[i] * 0.5 + sim.burn[i]
		wet += sim.wet[i]
		n += 1
	_state = [1.0 - fuel / n, clampf(glow / n * 1.5, 0.0, 0.6), wet / n]
	return _state


func spawn(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(maxi(i, 0) * 1.1 - (2.2 if i > 3 else 0.0), 0.05, 8.0 + (1.2 if i > 3 else 0.0)))


func sheet_place(i: int) -> Transform3D:
	var at: Vector3 = Transform3D(Basis(Vector3.UP, TRUCK_YAW), TRUCK_AT) * Vector3(2.3, 0.0, 0.5 - i * 0.9)
	return Transform3D(Basis(Vector3.UP, TRUCK_YAW), Vector3(at.x, 0.05, at.z))
