class_name Geo
## Small building kit: every model in the game is put together from these parts.
## UV holds metres on a face, UV2 the size of the face, COLOR the direction of the corner (for ink outlines).

static var _boxes: Dictionary = {}


## A box with slightly rounded edges
static func box(size: Vector3, bevel: float = 0.03) -> ArrayMesh:
	bevel = minf(bevel, minf(size.x, minf(size.y, size.z)) * 0.3)
	var key: String = "%.3f %.3f %.3f %.3f" % [size.x, size.y, size.z, bevel]
	if _boxes.has(key):
		return _boxes[key]
	var h: Vector3 = size * 0.5
	var verts: PackedVector3Array = []
	var norms: PackedVector3Array = []
	var cols: PackedColorArray = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var id := func(c: int, axis: int) -> int: return c * 3 + axis
	for c in 8:
		var s := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		for axis in 3:
			var v: Vector3 = s * (h - Vector3.ONE * bevel)
			v[axis] = s[axis] * h[axis]
			var n := Vector3.ZERO
			n[axis] = s[axis]
			verts.append(v)
			norms.append(n)
			var corner: Vector3 = s.normalized() * 0.5 + Vector3.ONE * 0.5
			cols.append(Color(corner.x, corner.y, corner.z, 0.0))
			var a: int = 2 if axis == 0 else 0
			var b: int = 1 if axis != 1 else 2
			uv.append(Vector2(v[a] + h[a], v[b] + h[b]))
			uv2.append(Vector2(size[a], size[b]))
	var tri := func(a: int, b: int, c: int) -> void:
		var out: Vector3 = verts[a] + verts[b] + verts[c]
		if (verts[b] - verts[a]).cross(verts[c] - verts[a]).dot(out) > 0.0:
			idx.append_array([a, c, b])
		else:
			idx.append_array([a, b, c])
	var quad := func(a: int, b: int, c: int, d: int) -> void:
		tri.call(a, b, c)
		tri.call(b, d, c)
	for axis in 3:
		var u: int = 1 << ((axis + 1) % 3)
		var w: int = 1 << ((axis + 2) % 3)
		for side in 2:
			var o: int = side << axis
			quad.call(id.call(o, axis), id.call(o | u, axis), id.call(o | w, axis), id.call(o | u | w, axis))
		for k in 4: # the four edges that run along this axis
			var e: int = (u if k & 1 else 0) | (w if k & 2 else 0)
			var f: int = e | (1 << axis)
			quad.call(id.call(e, (axis + 1) % 3), id.call(e, (axis + 2) % 3), id.call(f, (axis + 1) % 3), id.call(f, (axis + 2) % 3))
	for c in 8:
		tri.call(id.call(c, 0), id.call(c, 1), id.call(c, 2))
	var m: ArrayMesh = _mesh(verts, norms, idx, cols, uv, uv2)
	_boxes[key] = m
	return m


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, i: PackedInt32Array, c: PackedColorArray, uv: PackedVector2Array, uv2: PackedVector2Array) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = i
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## A round shape from a side view: points of (radius, height) from bottom to top. Used for flames, drops, trees, helmets
static func lathe(profile: PackedVector2Array, sides: int = 10) -> ArrayMesh:
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var rows: int = profile.size()
	var top: float = profile[rows - 1].y - profile[0].y
	for r in rows:
		var d: Vector2 = profile[mini(r + 1, rows - 1)] - profile[maxi(r - 1, 0)]
		var slope := Vector2(d.y, -d.x).normalized()
		for s in sides + 1:
			var a: float = TAU * s / sides
			var dir := Vector3(cos(a), 0, sin(a))
			var nn: Vector3 = (dir * slope.x + Vector3.UP * slope.y).normalized()
			v.append(dir * profile[r].x + Vector3.UP * profile[r].y)
			n.append(nn)
			c.append(Color(nn.x * 0.5 + 0.5, nn.y * 0.5 + 0.5, nn.z * 0.5 + 0.5, 0.0))
			uv.append(Vector2(float(s) / sides, (profile[r].y - profile[0].y) / maxf(top, 0.001)))
			uv2.append(Vector2.ZERO)
	for r in rows - 1:
		for s in sides:
			var a: int = r * (sides + 1) + s
			var b: int = a + sides + 1
			idx.append_array([a, a + 1, b, a + 1, b + 1, b])
	return _mesh(v, n, idx, c, uv, uv2)


## plain = without corner colours, for meshes that get their colour from a MultiMesh
static func plain(m: ArrayMesh) -> ArrayMesh:
	var a: Array = m.surface_get_arrays(0)
	a[Mesh.ARRAY_COLOR] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


static func ball(r: float, sides: int = 12) -> ArrayMesh:
	var p: PackedVector2Array = []
	var rows: int = maxi(4, sides / 2)
	for k in rows + 1:
		var a: float = PI * k / rows - PI * 0.5
		p.append(Vector2(cos(a), sin(a)) * r)
	return lathe(p, sides)


static func tube(r0: float, r1: float, height: float, sides: int = 12) -> ArrayMesh:
	var b: float = minf(0.03, minf(maxf(r0, r1), height) * 0.25)
	var h: float = height * 0.5
	return lathe([Vector2(0, -h), Vector2(maxf(r0 - b, 0), -h), Vector2(r0, -h + b), Vector2(r1, h - b), Vector2(maxf(r1 - b, 0), h), Vector2(0, h)], sides)


## Adds a part with a colour. kind: solid, grass, glow, cloth, metal, burn (see Style.dress)
static func part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, kind: String = "solid", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	m.rotation = rot
	parent.add_child(m)
	Style.dress(m, color, kind)
	return m


## A box you can see. With solid = true people and water cannot go through
static func block(parent: Node3D, size: Vector3, pos: Vector3, color: Color, solid: bool = false, kind: String = "solid", rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m: MeshInstance3D = part(parent, box(size), pos, color, kind, rot)
	if solid:
		wall(parent, size, pos, rot)
	return m


## A wall that you cannot see: only for collisions
static func wall(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO, layer: int = 1) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	b.position = pos
	b.rotation = rot
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	parent.add_child(b)
	return b
