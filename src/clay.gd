extends Node
## Everything is made of clay. This is the workshop: materials, finished models (made with Blender, see models/), and
## a kit that kneads simple pieces in the running game, so that a new prop needs only a few lines.
## Also the clock of the stop-motion: figures only move when `beat` changes.

const FOLDER: String = "res://assets/clay/"

var skin: Texture2D = load("res://assets/clay/skin.png")
var beat: int = 0 ## number of the film picture
var now: float = 0.0 ## time of this picture, in seconds
var gap: float = 0.0 ## time since the picture before
var _clock: float = 0.0
var _shader: Shader = load("res://shaders/clay.gdshader")
var _mats: Dictionary = {}
var _meshes: Dictionary = {}
var _noise := FastNoiseLite.new()


func _ready() -> void:
	process_priority = -10
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_noise.frequency = 1.0


func _process(dt: float) -> void:
	_clock += dt
	var t: float = _clock if Tune.frames < 1.0 else floorf(_clock * Tune.frames) / Tune.frames
	if t > now:
		gap = minf(t - now, 0.25)
		now = t
		beat += 1


# ---------- materials ----------

## A clay material. what: any uniform of shaders/clay.gdshader. The same wishes give the same material; with own = true you get one for yourself
func mat(what: Dictionary = {}, own: bool = false) -> ShaderMaterial:
	var key: String = "" if own else str(what)
	if not own and _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("skin_tex", skin)
	for k: String in what:
		m.set_shader_parameter(k, what[k])
	if not own:
		_mats[key] = m
	return m


## A finished model from assets/clay/, looks to +Z as it comes out of Blender.
## Its materials only say how it shines: roughness under 0.3 is glazed (eyes, glass), emission glows. The colours are in the corners
func model(file: String, parent: Node3D = null, pos: Vector3 = Vector3.ZERO, yaw: float = 0.0, size: float = 1.0, what: Dictionary = {}) -> Node3D:
	var n: Node3D = load(FOLDER + file + ".glb").instantiate()
	n.position = pos
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	dress(n, what)
	if parent:
		parent.add_child(n)
	return n


func dress(n: Node, what: Dictionary = {}, own: bool = false) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			m.set_surface_override_material(i, like(m.mesh.surface_get_material(i), what, own))


## The clay version of an imported material
func like(old: Material, what: Dictionary = {}, own: bool = false) -> ShaderMaterial:
	var o: BaseMaterial3D = old as BaseMaterial3D
	var d: Dictionary = {}
	if o and o.roughness < 0.3:
		d.glaze = 1.0
	elif o and o.roughness < 0.7:
		d.rough = snappedf(o.roughness, 0.01)
	if o and o.emission_enabled:
		d.shine = o.emission * o.emission_energy_multiplier
	d.merge(what, true)
	return mat(d, own)


# ---------- the kit ----------

func _n(p: Vector3, scale: float, seed_: float) -> float:
	return _noise.get_noise_3d(p.x * scale + seed_ * 17.3, p.y * scale + seed_ * 5.1, p.z * scale - seed_ * 9.7)


func _finish(v: PackedVector3Array, idx: PackedInt32Array, wob: float, wave: float, seed_: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in v.size():
		var p: Vector3 = v[i]
		var shade: float = 1.0 + 0.16 * _n(p, 3.0, seed_ + 3.0) + 0.08 * _n(p, 9.0, seed_ + 5.0)
		st.set_color(Color(shade, shade, shade))
		st.add_vertex(p + Vector3(_n(p, wave, seed_), _n(p, wave, seed_ + 1.0), _n(p, wave, seed_ + 2.0)) * wob)
	for i in idx:
		st.add_index(i)
	st.generate_normals()
	return st.commit()


## A block, plank or slab with round edges that nobody has cut quite straight. wob: how crooked (metres)
func slab(size: Vector3, edge: float = 0.06, wob: float = 0.018, seed_: int = 0) -> ArrayMesh:
	var key: String = "slab %.2v %.3f %.3f %d" % [size, edge, wob, seed_ % 6]
	if _meshes.has(key):
		return _meshes[key]
	var h: Vector3 = size * 0.5
	var r: float = minf(edge, minf(h.x, minf(h.y, h.z)) * 0.96)
	var lines: Array[PackedFloat32Array] = []
	for a in 3: # where the grid lines are along each edge: close together where it is round
		var l: PackedFloat32Array = [-h[a], -h[a] + r * 0.42, -h[a] + r]
		var flat: float = (h[a] - r) * 2.0
		var n: int = clampi(roundi(flat / 0.22), 1, 12)
		for k in range(1, n):
			l.append(-h[a] + r + flat * k / n)
		l.append_array([h[a] - r, h[a] - r * 0.42, h[a]])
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
	_meshes[key] = _finish(v, idx, wob, 2.2, seed_ % 6)
	return _meshes[key]


## A lump: a ball, squeezed to these three radii
func lump(radii: Vector3, wob: float = 0.03, seed_: int = 0, sides: int = 16) -> ArrayMesh:
	var key: String = "lump %.2v %.3f %d %d" % [radii, wob, seed_ % 6, sides]
	if _meshes.has(key):
		return _meshes[key]
	var v: PackedVector3Array = []
	var idx: PackedInt32Array = []
	var rows: int = maxi(4, sides / 2)
	for y in rows + 1:
		for x in sides + 1:
			var a: float = TAU * (x % sides) / sides
			var b: float = PI * y / rows - PI * 0.5
			v.append(Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b)) * radii)
	for y in rows:
		for x in sides:
			var i: int = y * (sides + 1) + x
			idx.append_array([i, i + 1, i + sides + 1, i + 1, i + sides + 2, i + sides + 1])
	_meshes[key] = _finish(v, idx, wob, 1.6 / maxf(radii.length(), 0.05), seed_ % 6)
	return _meshes[key]


## A rolled sausage through these points; r: thickness, or one for each point. For posts, ropes, letters, handles, wheels (closed)
func sausage(points: PackedVector3Array, r: Variant, sides: int = 8, closed: bool = false, wob: float = 0.012, seed_: int = 0, fine: int = 4) -> ArrayMesh:
	var way: PackedVector3Array = []
	var fat: PackedFloat32Array = []
	var n: int = points.size()
	for i in (n if closed else n - 1):
		for k in fine:
			var t: float = float(k) / fine
			var j: Array[int] = []
			for o in [-1, 0, 1, 2]:
				j.append(posmod(i + o, n) if closed else clampi(i + o, 0, n - 1))
			way.append(points[j[1]].cubic_interpolate(points[j[2]], points[j[0]], points[j[3]], t))
			fat.append(lerpf(r[j[1]], r[j[2]], t) if r is Array or r is PackedFloat32Array else float(r))
	if not closed: # round ends
		way.append(points[n - 1])
		fat.append(r[n - 1] if r is Array or r is PackedFloat32Array else float(r))
		var a: Vector3 = (way[0] - way[1]).normalized() * fat[0]
		var e: int = way.size() - 1
		var b: Vector3 = (way[e] - way[e - 1]).normalized() * fat[e]
		for k: Array in [[0.55, 0.80], [0.90, 0.42], [1.0, 0.01]]:
			way.insert(0, points[0] + a * k[0])
			fat.insert(0, (r[0] if r is Array or r is PackedFloat32Array else float(r)) * k[1])
			way.append(points[n - 1] + b * k[0])
			fat.append((r[n - 1] if r is Array or r is PackedFloat32Array else float(r)) * k[1])
	var v: PackedVector3Array = []
	var idx: PackedInt32Array = []
	var m: int = way.size()
	var up := Vector3.ZERO
	for i in m:
		var d: Vector3 = (way[(i + 1) % m] - way[posmod(i - 1, m)] if closed else way[mini(i + 1, m - 1)] - way[maxi(i - 1, 0)]).normalized()
		if up == Vector3.ZERO:
			up = d.cross(Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP).normalized()
		up = (up - d * up.dot(d)).normalized()
		var x: Vector3 = d.cross(up)
		for s in sides:
			var a: float = TAU * s / sides
			v.append(way[i] + (up * cos(a) + x * sin(a)) * fat[i])
	for i in (m if closed else m - 1):
		for s in sides:
			var a: int = i * sides + s
			var b: int = i * sides + (s + 1) % sides
			var c: int = (i + 1) % m * sides + s
			var d: int = (i + 1) % m * sides + (s + 1) % sides
			idx.append_array([a, c, b, b, c, d])
	return _finish(v, idx, wob, 4.0, seed_)


## Puts a piece somewhere. With solid = true players, water and the hose cannot go through (its shape is the box around the mesh)
func add(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO, solid: bool = false, what: Dictionary = {}) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation = rot
	m.material_override = mat({col = color}.merged(what))
	parent.add_child(m)
	if solid:
		var b: AABB = mesh.get_aabb()
		Geo.wall(parent, b.size, pos + Basis.from_euler(rot) * b.get_center(), rot)
	return m
