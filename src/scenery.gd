class_name Scenery
## All the things that stand around in Lindenbrook: truck, station, houses, trees and small props.
## Every function adds a new Node3D to `parent` and returns it. Fronts face -Z unless said otherwise.
## Small pieces of the same colour are glued into one mesh (see Bag), so a prop stays cheap to draw.


## Collects pieces and makes one mesh for every colour and kind
class Bag:
	var _items: Dictionary = {}

	## Adds any mesh with a place, a turn and (if wanted) a stretch
	func add(mesh: Mesh, color: Color, pos: Vector3, kind: String = "solid", rot: Vector3 = Vector3.ZERO, scale: Vector3 = Vector3.ONE) -> void:
		var key: String = kind + " " + color.to_html()
		if not _items.has(key):
			_items[key] = {color = color, kind = kind, list = []}
		var b: Basis = Basis.from_euler(rot) * Basis.from_scale(scale)
		(_items[key].list as Array).append([mesh, Transform3D(b, pos)])

	## Adds a box
	func box(size: Vector3, color: Color, pos: Vector3, kind: String = "solid", rot: Vector3 = Vector3.ZERO, bevel: float = 0.03) -> void:
		add(Geo.box(size, bevel), color, pos, kind, rot)

	## Turns everything into parts of `parent`
	func build(parent: Node3D) -> Array[MeshInstance3D]:
		var out: Array[MeshInstance3D] = []
		for key: String in _items:
			var it: Dictionary = _items[key]
			out.append(Geo.part(parent, Scenery.merge(it.list), Vector3.ZERO, it.color, it.kind))
		_items.clear()
		return out


## Glues meshes together. Also turns the corner directions in COLOR, which the comic outline needs
static func merge(list: Array) -> ArrayMesh:
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var idx: PackedInt32Array = []
	for item: Array in list:
		var a: Array = (item[0] as Mesh).surface_get_arrays(0)
		var t: Transform3D = item[1]
		var nb: Basis = t.basis.inverse().transposed()
		var base: int = v.size()
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ac: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in av.size():
			v.append(t * av[i])
			n.append((nb * an[i]).normalized())
			var d := Vector3(ac[i].r, ac[i].g, ac[i].b) * 2.0 - Vector3.ONE
			d = (nb * d).normalized() * 0.5 + Vector3.ONE * 0.5
			c.append(Color(d.x, d.y, d.z, 0.0))
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		uv2.append_array(a[Mesh.ARRAY_TEX_UV2])
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(base + i)
	return Geo._mesh(v, n, idx, c, uv, uv2)


## A flat board cut in any convex shape: points in the XY plane, `depth` thick along Z
static func slab(points: PackedVector2Array, depth: float) -> ArrayMesh:
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var idx: PackedInt32Array = []
	var mid := Vector2.ZERO
	for p: Vector2 in points:
		mid += p / points.size()
	var face := func(corners: PackedVector3Array, normal: Vector3) -> void:
		var base: int = v.size()
		for p: Vector3 in corners:
			v.append(p)
			n.append(normal)
			var out: Vector3 = Vector3(p.x - mid.x, p.y - mid.y, p.z).normalized() * 0.5 + Vector3.ONE * 0.5
			c.append(Color(out.x, out.y, out.z, 0.0))
			uv.append(Vector2(p.x, p.y))
			uv2.append(Vector2.ZERO)
		for k in range(1, corners.size() - 1):
			if (corners[k] - corners[0]).cross(corners[k + 1] - corners[0]).dot(normal) > 0.0:
				idx.append_array([base, base + k + 1, base + k])
			else:
				idx.append_array([base, base + k, base + k + 1])
	var h: float = depth * 0.5
	for side: float in [-1.0, 1.0]:
		var cap: PackedVector3Array = []
		for p: Vector2 in points:
			cap.append(Vector3(p.x, p.y, h * side))
		face.call(cap, Vector3(0, 0, side))
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var out := Vector2((b - a).y, -(b - a).x).normalized()
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		face.call(PackedVector3Array([Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h)]), Vector3(out.x, out.y, 0))
	return Geo._mesh(v, n, idx, c, uv, uv2)


## A flat ring on the ground, from radius `r0` out to `r1`
static func torus_flat(r0: float, r1: float, sides: int) -> ArrayMesh:
	var v: PackedVector3Array = []
	var n: PackedVector3Array = []
	var c: PackedColorArray = []
	var uv: PackedVector2Array = []
	var uv2: PackedVector2Array = []
	var idx: PackedInt32Array = []
	for s in sides + 1:
		var a: float = TAU * s / sides
		for r: float in [r0, r1]:
			v.append(Vector3(cos(a) * r, 0, sin(a) * r))
			n.append(Vector3.UP)
			c.append(Color(0.5, 1.0, 0.5, 0.0))
			uv.append(Vector2.ZERO)
			uv2.append(Vector2.ZERO)
	for s in sides:
		var i: int = s * 2
		idx.append_array([i, i + 1, i + 2, i + 2, i + 1, i + 3])
	return Geo._mesh(v, n, idx, c, uv, uv2)


## A ring lying flat: `ring` is the big radius, `thick` the radius of the tube
static func torus(ring: float, thick: float, sides: int = 24, around: int = 8) -> ArrayMesh:
	var p: PackedVector2Array = []
	for k in around + 1:
		var a: float = TAU * k / around - PI * 0.5
		p.append(Vector2(ring + cos(a) * thick, sin(a) * thick))
	return Geo.lathe(p, sides)


static func _root(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	return n


static func _label(parent: Node3D, text: String, pos: Vector3, size: int, pixel: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Style.font()
	l.font_size = size
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.add_to_group("styled_label")
	parent.add_child(l)
	return l


static func _no_shadow(meshes: Array[MeshInstance3D]) -> void:
	for m: MeshInstance3D in meshes:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The fire truck: about 7 m long, cab at -Z, pump panel with three ports at +Z
static func truck(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var t: Node3D = _root(parent, pos, yaw)
	var b := Bag.new()
	var side := Vector3(0, 0, PI / 2) # lays a tube along X
	var fore := Vector3(PI / 2, 0, 0) # lays a tube along Z

	# chassis and big wheels
	b.box(Vector3(2.0, 0.35, 6.7), Pal.DARK, Vector3(0, 0.68, 0))
	for x: float in [-1.08, 1.08]:
		for z: float in [-2.45, 2.15]:
			b.add(Geo.tube(0.57, 0.57, 0.44, 16), Pal.BLACK, Vector3(x, 0.57, z), "road", side)
			b.add(Geo.tube(0.29, 0.29, 0.5, 12), Pal.SILVER, Vector3(x, 0.57, z), "metal", side)
			b.add(Geo.ball(0.12, 8), Pal.RED, Vector3(x * 1.24, 0.57, z), "solid")
			b.box(Vector3(0.18, 0.13, 1.3), Pal.DARK, Vector3(x * 1.14, 1.19, z))
			for e: float in [-0.72, 0.72]:
				b.box(Vector3(0.18, 0.13, 0.36), Pal.DARK, Vector3(x * 1.14, 1.04, z + e), "solid", Vector3(0.75 * signf(e), 0, 0))

	# cab
	b.add(Geo.box(Vector3(2.4, 1.9, 2.0), 0.22), Pal.RED, Vector3(0, 1.7, -2.5))
	b.add(Geo.box(Vector3(2.2, 0.16, 1.8), 0.07), Pal.WHITE, Vector3(0, 2.68, -2.5))
	b.box(Vector3(2.06, 0.82, 0.06), Pal.BLUE, Vector3(0, 2.1, -3.5), "metal")
	b.box(Vector3(0.07, 0.82, 0.08), Pal.RED, Vector3(0, 2.1, -3.51))
	for x: float in [-0.68, 0.42]:
		b.box(Vector3(0.09, 0.62, 0.02), Pal.SILVER, Vector3(x, 2.1, -3.535), "solid", Vector3(0, 0, -0.55))
	for x: float in [-1.2, 1.2]:
		b.box(Vector3(0.06, 0.72, 0.62), Pal.BLUE, Vector3(x, 2.1, -2.95), "metal")
		b.box(Vector3(0.06, 0.72, 0.62), Pal.BLUE, Vector3(x, 2.1, -2.18), "metal")
		b.box(Vector3(0.07, 0.07, 0.24), Pal.SILVER, Vector3(x, 1.55, -1.98), "metal")
		b.box(Vector3(0.05, 0.1, 0.1), Pal.DARK, Vector3(x * 1.06, 1.95, -3.38))
		b.add(Geo.box(Vector3(0.12, 0.42, 0.24), 0.05), Pal.DARK, Vector3(x * 1.14, 2.02, -3.4))
	b.box(Vector3(1.2, 0.5, 0.06), Pal.SILVER, Vector3(0, 1.3, -3.5), "metal")
	for y: float in [1.16, 1.3, 1.44]:
		b.box(Vector3(1.04, 0.05, 0.04), Pal.DARK, Vector3(0, y, -3.54))
	for x: float in [-0.88, 0.88]:
		b.add(Geo.tube(0.19, 0.19, 0.1, 12), Pal.SILVER, Vector3(x, 1.3, -3.51), "metal", fore)
		b.add(Geo.ball(0.13, 10), Pal.YELLOW, Vector3(x, 1.3, -3.55), "glow", Vector3.ZERO, Vector3(1, 1, 0.6))
	b.add(Geo.box(Vector3(2.5, 0.3, 0.3), 0.1), Pal.SILVER, Vector3(0, 0.82, -3.5), "metal")
	# blue lights
	b.box(Vector3(1.5, 0.08, 0.26), Pal.DARK, Vector3(0, 2.8, -2.9))
	for x: float in [-0.6, 0.6]:
		b.add(Geo.lathe([Vector2(0.17, 0.0), Vector2(0.16, 0.1), Vector2(0.09, 0.18), Vector2(0.0, 0.2)], 10), Pal.SKY, Vector3(x, 2.83, -2.9), "glow")

	# rear body
	b.add(Geo.box(Vector3(2.4, 1.7, 4.9), 0.12), Pal.RED, Vector3(0, 1.62, 1.05))
	for x: float in [-1.205, 1.205]:
		b.box(Vector3(0.02, 0.17, 6.55), Pal.WHITE, Vector3(x, 1.38, 0.0), "solid", Vector3.ZERO, 0.005)
	b.box(Vector3(2.1, 0.17, 0.02), Pal.WHITE, Vector3(0, 1.62, -3.505), "solid", Vector3.ZERO, 0.005)

	# closed lockers on the left
	for z: float in [0.05, 1.95]:
		b.box(Vector3(0.04, 0.82, 1.5), Pal.SILVER, Vector3(-1.21, 1.95, z), "metal")
		for k in 4:
			b.box(Vector3(0.02, 0.03, 1.42), Pal.GREY, Vector3(-1.235, 1.66 + k * 0.19, z), "metal", Vector3.ZERO, 0.005)

	# open locker on the right, with things in it
	b.box(Vector3(0.04, 0.85, 2.2), Pal.BLACK, Vector3(1.19, 1.97, 0.85))
	b.box(Vector3(0.1, 0.92, 0.08), Pal.SILVER, Vector3(1.23, 1.95, -0.28), "metal")
	b.box(Vector3(0.1, 0.92, 0.08), Pal.SILVER, Vector3(1.23, 1.95, 1.98), "metal")
	b.box(Vector3(0.24, 0.05, 2.2), Pal.SILVER, Vector3(1.28, 1.52, 0.85), "metal")
	b.add(Geo.tube(0.09, 0.09, 2.3, 10), Pal.SILVER, Vector3(1.26, 2.42, 0.85), "metal", fore)
	for r: float in [0.27, 0.16]:
		b.add(torus(r, 0.065, 18), Pal.SAND, Vector3(1.28, 1.88, 0.22), "cloth", side)
	b.add(Geo.ball(0.07, 8), Pal.SILVER, Vector3(1.28, 1.88, 0.22), "metal")
	b.add(Geo.tube(0.13, 0.13, 0.5, 10), Pal.LIME, Vector3(1.29, 1.8, 0.8))
	b.add(Geo.ball(0.11, 8), Pal.SILVER, Vector3(1.29, 2.08, 0.8), "metal")
	b.box(Vector3(0.22, 0.28, 0.46), Pal.YELLOW, Vector3(1.28, 1.7, 1.32))
	b.box(Vector3(0.18, 0.2, 0.34), Pal.SKY, Vector3(1.28, 1.95, 1.32))
	b.add(Geo.tube(0.035, 0.035, 0.66, 8), Pal.TAN, Vector3(1.28, 1.9, 1.77))
	b.box(Vector3(0.09, 0.18, 0.3), Pal.SILVER, Vector3(1.28, 2.18, 1.7), "metal")

	# ladder on the roof
	for x: float in [-0.36, 0.36]:
		b.box(Vector3(0.08, 0.09, 4.9), Pal.SILVER, Vector3(x, 2.72, 0.95), "metal")
		for z: float in [-0.9, 2.9]:
			b.box(Vector3(0.1, 0.24, 0.1), Pal.DARK, Vector3(x, 2.58, z))
	for k in 11:
		b.box(Vector3(0.72, 0.05, 0.07), Pal.SILVER, Vector3(0, 2.72, -1.35 + k * 0.45), "metal")

	# pump panel at the back
	b.box(Vector3(2.15, 1.45, 0.05), Pal.SILVER, Vector3(0, 1.5, 3.525), "metal")
	for x: float in [-0.6, 0.0, 0.6]:
		b.add(Geo.tube(0.13, 0.13, 0.05, 12), Pal.DARK, Vector3(x, 1.0, 3.56), "solid", fore)
		b.add(Geo.tube(0.08, 0.08, 0.17, 12), Pal.SILVER, Vector3(x, 1.0, 3.615), "metal", fore)
		b.add(torus(0.085, 0.022, 14, 6), Pal.SILVER, Vector3(x, 1.0, 3.678), "metal", fore)
		b.add(torus(0.085, 0.025, 14, 6), Pal.YELLOW, Vector3(x, 1.3, 3.585), "solid", fore)
		b.box(Vector3(0.17, 0.03, 0.03), Pal.YELLOW, Vector3(x, 1.3, 3.585))
		b.add(Geo.ball(0.035, 8), Pal.DARK, Vector3(x, 1.3, 3.6))
	for x: float in [-0.55, -0.1]:
		b.add(Geo.tube(0.18, 0.18, 0.06, 14), Pal.DARK, Vector3(x, 1.83, 3.56), "solid", fore)
		b.add(Geo.tube(0.14, 0.14, 0.04, 14), Pal.WHITE, Vector3(x, 1.83, 3.58), "solid", fore)
		b.box(Vector3(0.025, 0.12, 0.02), Pal.RED, Vector3(x + 0.03, 1.86, 3.605), "solid", Vector3(0, 0, -0.7), 0.004)
	for x: float in [-1.02, 1.04]:
		b.add(Geo.box(Vector3(0.2, 0.24, 0.08), 0.05), Pal.FLAME, Vector3(x, 2.34, 3.5), "glow")
	b.box(Vector3(2.4, 0.14, 0.34), Pal.DARK, Vector3(0, 0.66, 3.52))
	b.box(Vector3(0.24, 1.08, 0.03), Pal.DARK, Vector3(0.9, 1.55, 3.555))
	b.build(t)

	var gauge := Node3D.new()
	gauge.name = "Gauge"
	gauge.position = Vector3(0.9, 1.05, 3.595)
	t.add_child(gauge)
	Geo.block(gauge, Vector3(0.14, 1.0, 0.05), Vector3(0, 0.5, 0), Pal.SKY, false, "glow")

	for i in 3:
		var port := Marker3D.new()
		port.name = "Port%d" % i
		port.position = Vector3(-0.6 + 0.6 * i, 1.0, 3.7)
		t.add_child(port)

	Geo.wall(t, Vector3(2.45, 2.1, 2.2), Vector3(0, 1.65, -2.55))
	Geo.wall(t, Vector3(2.45, 2.0, 4.95), Vector3(0, 1.55, 1.05))
	Geo.wall(t, Vector3(0.9, 0.5, 4.9), Vector3(0, 2.75, 0.95))
	return t


## Fire station: 14 m wide, 6 m deep, with a hose tower. The front faces +Z
static func station(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var s: Node3D = _root(parent, pos, yaw)
	var b := Bag.new()
	b.box(Vector3(14, 5, 6), Pal.SAND, Vector3(0, 2.5, 0), "solid", Vector3.ZERO, 0.08)
	b.box(Vector3(14.15, 0.5, 6.15), Pal.BROWN, Vector3(0, 0.25, 0))
	b.box(Vector3(14.5, 0.3, 6.5), Pal.RUST, Vector3(0, 5.1, 0), "solid", Vector3.ZERO, 0.1)
	b.box(Vector3(13.6, 0.22, 5.6), Pal.DBROWN, Vector3(0, 5.34, 0), "solid", Vector3.ZERO, 0.08)
	# two big red gates
	for x: float in [-3.9, 0.2]:
		b.box(Vector3(3.6, 3.45, 0.1), Pal.WHITE, Vector3(x, 1.7, 3.0))
		b.box(Vector3(3.24, 3.2, 0.1), Pal.RED, Vector3(x, 1.6, 3.04))
		for y: float in [0.65, 1.3, 1.95]:
			b.box(Vector3(3.24, 0.04, 0.02), Pal.WINE, Vector3(x, y, 3.095), "solid", Vector3.ZERO, 0.005)
		for k in 4:
			b.box(Vector3(0.55, 0.45, 0.04), Pal.SKY, Vector3(x - 1.14 + k * 0.76, 2.6, 3.09), "metal")
		b.add(Geo.ball(0.08, 8), Pal.YELLOW, Vector3(x, 1.0, 3.13), "metal")
	# small door and windows
	b.box(Vector3(1.4, 2.5, 0.08), Pal.WHITE, Vector3(3.3, 1.25, 3.0))
	b.box(Vector3(1.14, 2.34, 0.08), Pal.RED, Vector3(3.3, 1.18, 3.04))
	b.add(Geo.tube(0.22, 0.22, 0.05, 14), Pal.SKY, Vector3(3.3, 1.75, 3.09), "metal", Vector3(PI / 2, 0, 0))
	b.add(Geo.ball(0.07, 8), Pal.YELLOW, Vector3(3.65, 1.1, 3.11), "metal")
	for x: float in [5.4]:
		b.box(Vector3(1.7, 1.5, 0.08), Pal.WHITE, Vector3(x, 1.95, 3.0))
		b.box(Vector3(1.45, 1.25, 0.08), Pal.SKY, Vector3(x, 1.95, 3.03), "metal")
		b.box(Vector3(0.09, 1.25, 0.05), Pal.WHITE, Vector3(x, 1.95, 3.08))
		b.box(Vector3(1.45, 0.09, 0.05), Pal.WHITE, Vector3(x, 1.95, 3.085))
		b.box(Vector3(1.9, 0.14, 0.25), Pal.BROWN, Vector3(x, 1.14, 3.08))
		for k in 5:
			b.add(Geo.ball(0.14, 8), Pal.RED if k % 2 == 0 else Pal.PINK, Vector3(x - 0.68 + k * 0.34, 1.32, 3.12), "cloth")
	# windows on the sides
	for x: float in [-7.0, 7.0]:
		for z: float in [-1.4, 1.4]:
			b.box(Vector3(0.1, 1.3, 1.3), Pal.WHITE, Vector3(x, 2.4, z))
			b.box(Vector3(0.14, 1.05, 1.05), Pal.SKY, Vector3(x, 2.4, z), "metal")
	# sign board
	b.box(Vector3(10.4, 0.95, 0.1), Pal.RED, Vector3(0, 4.3, 3.02))
	b.box(Vector3(10.1, 0.72, 0.06), Pal.WHITE, Vector3(0, 4.3, 3.07))
	# hose tower behind the roof
	var tx: float = 5.0
	var tz: float = -1.2
	b.box(Vector3(2.2, 7.2, 2.2), Pal.TAN, Vector3(tx, 3.6, tz), "solid", Vector3.ZERO, 0.08)
	b.box(Vector3(2.45, 0.2, 2.45), Pal.DBROWN, Vector3(tx, 7.25, tz))
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.95, 0.95]:
			b.box(Vector3(0.22, 1.2, 0.22), Pal.WHITE, Vector3(tx + x, 7.9, tz + z))
	b.box(Vector3(2.45, 0.18, 2.45), Pal.DBROWN, Vector3(tx, 8.55, tz))
	b.add(Geo.lathe([Vector2(0.0, 0.0), Vector2(1.95, 0.0), Vector2(1.9, 0.1), Vector2(0.0, 1.7)], 4), Pal.RUST, Vector3(tx, 8.62, tz), "solid", Vector3(0, PI / 4, 0))
	b.add(Geo.ball(0.16, 8), Pal.YELLOW, Vector3(tx, 10.35, tz), "metal")
	# the bell
	b.box(Vector3(1.9, 0.1, 0.1), Pal.DARK, Vector3(tx, 8.42, tz))
	b.add(Geo.lathe([Vector2(0.0, 0.0), Vector2(0.48, 0.0), Vector2(0.4, 0.1), Vector2(0.3, 0.4), Vector2(0.24, 0.55), Vector2(0.0, 0.66)], 14), Pal.AMBER, Vector3(tx, 7.72, tz), "metal")
	b.add(Geo.ball(0.1, 8), Pal.DARK, Vector3(tx, 7.72, tz), "metal")
	# clock
	b.add(Geo.tube(0.72, 0.72, 0.1, 20), Pal.DARK, Vector3(tx, 6.25, tz + 1.12), "solid", Vector3(PI / 2, 0, 0))
	b.add(Geo.tube(0.6, 0.6, 0.06, 20), Pal.WHITE, Vector3(tx, 6.25, tz + 1.17), "solid", Vector3(PI / 2, 0, 0))
	b.box(Vector3(0.07, 0.45, 0.03), Pal.BLACK, Vector3(tx, 6.45, tz + 1.215), "solid", Vector3.ZERO, 0.01)
	b.box(Vector3(0.34, 0.07, 0.03), Pal.BLACK, Vector3(tx + 0.14, 6.25, tz + 1.22), "solid", Vector3.ZERO, 0.01)
	for k in 4:
		var a: float = k * PI / 2
		b.box(Vector3(0.07, 0.07, 0.03), Pal.RED, Vector3(tx + sin(a) * 0.5, 6.25 + cos(a) * 0.5, tz + 1.21), "solid", Vector3.ZERO, 0.01)
	b.build(s)
	var l: Label3D = _label(s, "FIRE BRIGADE LINDENBROOK", Vector3(0, 4.3, 3.12), 98, 0.0065, Pal.WINE)
	l.name = "Sign"
	Geo.wall(s, Vector3(14.1, 5.4, 6.1), Vector3(0, 2.7, 0))
	Geo.wall(s, Vector3(2.2, 3.4, 2.2), Vector3(tx, 7.0, tz))
	return s


## A little house with a gabled roof. The door faces +Z
static func house(parent: Node3D, pos: Vector3, yaw: float, wall: Color, roof: Color) -> Node3D:
	var h: Node3D = _root(parent, pos, yaw)
	var b := Bag.new()
	var w: float = 5.0
	var d: float = 4.2
	var hi: float = 3.0
	var rise: float = 1.7
	b.box(Vector3(w, hi, d), wall, Vector3(0, hi / 2, 0), "solid", Vector3.ZERO, 0.06)
	b.box(Vector3(w + 0.12, 0.35, d + 0.12), Pal.SLATE, Vector3(0, 0.175, 0))
	# gables
	var tri := slab(PackedVector2Array([Vector2(-d / 2, 0), Vector2(d / 2, 0), Vector2(0, rise)]), 0.2)
	for x: float in [-w / 2 + 0.1, w / 2 - 0.1]:
		b.add(tri, wall, Vector3(x, hi, 0), "solid", Vector3(0, PI / 2, 0))
		b.add(Geo.tube(0.3, 0.3, 0.06, 12), Pal.WHITE, Vector3(x + 0.1 * signf(x), hi + 0.6, 0), "solid", Vector3(0, 0, PI / 2))
		b.add(Geo.tube(0.21, 0.21, 0.06, 12), Pal.BLUE, Vector3(x + 0.13 * signf(x), hi + 0.6, 0), "metal", Vector3(0, 0, PI / 2))
	# roof slopes, overlapping at the ridge
	var ang: float = atan2(rise, d / 2)
	var len: float = Vector2(rise, d / 2).length() + 0.45
	for s: float in [-1.0, 1.0]:
		var down := Vector3(0, -sin(ang), cos(ang) * s)
		var up := Vector3(0, cos(ang), sin(ang) * s)
		var mid: Vector3 = Vector3(0, hi + rise, 0) + down * (len / 2) + up * 0.09
		b.box(Vector3(w + 0.5, 0.18, len), roof, mid, "solid", Vector3(ang * s, 0, 0))
	b.add(Geo.tube(0.14, 0.14, w + 0.55, 10), roof.darkened(0.2), Vector3(0, hi + rise + 0.13, 0), "solid", Vector3(0, 0, PI / 2))
	# chimney
	b.box(Vector3(0.55, 1.5, 0.55), Pal.RUST, Vector3(1.4, hi + 1.3, -0.7))
	b.box(Vector3(0.7, 0.16, 0.7), Pal.DBROWN, Vector3(1.4, hi + 2.1, -0.7))
	# door
	b.box(Vector3(1.15, 2.1, 0.08), Pal.WHITE, Vector3(0, 1.05, d / 2))
	b.box(Vector3(0.92, 1.95, 0.08), Pal.DBROWN, Vector3(0, 0.98, d / 2 + 0.03))
	b.add(Geo.ball(0.06, 8), Pal.YELLOW, Vector3(0.3, 0.95, d / 2 + 0.1), "metal")
	b.box(Vector3(1.5, 0.12, 0.6), roof, Vector3(0, 2.3, d / 2 + 0.25), "solid", Vector3(0.25, 0, 0))
	# windows front and back
	for x: float in [-1.6, 1.6]:
		for z: float in [-d / 2, d / 2]:
			var out: float = signf(z)
			b.box(Vector3(1.1, 1.1, 0.08), Pal.WHITE, Vector3(x, 1.7, z))
			b.box(Vector3(0.9, 0.9, 0.08), Pal.SKY, Vector3(x, 1.7, z + 0.02 * out), "metal")
			b.box(Vector3(0.07, 0.9, 0.04), Pal.WHITE, Vector3(x, 1.7, z + 0.07 * out))
			b.box(Vector3(0.9, 0.07, 0.04), Pal.WHITE, Vector3(x, 1.7, z + 0.075 * out))
			b.box(Vector3(1.25, 0.18, 0.22), Pal.BROWN, Vector3(x, 1.08, z + 0.1 * out))
			for k in 4:
				b.add(Geo.ball(0.1, 6), Pal.RED if k % 2 == 0 else Pal.YELLOW, Vector3(x - 0.42 + k * 0.28, 1.22, z + 0.13 * out), "cloth")
	b.build(h)
	Geo.wall(h, Vector3(w, hi + 0.8, d), Vector3(0, (hi + 0.8) / 2, 0))
	return h


## A tree, about 3.5 m high at size 1. Looks different in every style
static func tree(parent: Node3D, pos: Vector3, size: float = 1.0) -> Node3D:
	var t: Node3D = _root(parent, pos)
	t.scale = Vector3.ONE * size
	var trunk := Bag.new()
	trunk.add(Geo.tube(0.24, 0.16, 1.7, 8), Pal.DBROWN, Vector3(0, 0.85, 0))
	trunk.add(Geo.tube(0.34, 0.22, 0.18, 8), Pal.DBROWN, Vector3(0, 0.09, 0))
	trunk.build(t)
	var b := Bag.new()
	var toy: Node3D = Style.only(_root(t, Vector3.ZERO), [Style.TOY])
	b.add(Geo.ball(1.05, 16), Pal.GREEN, Vector3(0, 2.3, 0), "grass")
	b.add(Geo.ball(0.72, 14), Pal.LIME, Vector3(-0.62, 2.85, 0.25), "grass")
	b.add(Geo.ball(0.68, 14), Pal.GREEN, Vector3(0.72, 2.7, -0.15), "grass")
	b.add(Geo.ball(0.66, 14), Pal.LIME, Vector3(0.18, 3.25, 0.05), "grass")
	for p: Vector3 in [Vector3(-0.7, 2.25, 0.82), Vector3(0.5, 2.0, 0.93), Vector3(0.95, 2.75, 0.43), Vector3(-0.3, 3.0, 0.9)]:
		b.add(Geo.ball(0.11, 8), Pal.RED, p)
	b.build(toy)
	var pix: Node3D = Style.only(_root(t, Vector3.ZERO), [Style.PIXEL])
	for c: Array in [[Vector3(0, 2.05, 0), Vector3(2.1, 1.0, 2.1), Pal.DGREEN], [Vector3(-0.2, 2.85, 0.15), Vector3(1.6, 0.65, 1.6), Pal.GREEN],
			[Vector3(0.15, 3.4, -0.1), Vector3(0.9, 0.5, 0.9), Pal.LIME], [Vector3(1.0, 2.6, 0.4), Vector3(0.6, 0.6, 0.6), Pal.GREEN], [Vector3(-1.05, 2.3, -0.3), Vector3(0.5, 0.5, 0.5), Pal.GREEN]]:
		b.box(c[1], c[2], c[0], "solid", Vector3.ZERO, 0.0)
	b.build(pix)
	var com: Node3D = Style.only(_root(t, Vector3.ZERO), [Style.COMIC])
	b.add(Geo.ball(1.15, 7), Pal.GREEN, Vector3(0, 2.4, 0), "solid", Vector3(0.2, 0.3, 0.1))
	b.add(Geo.ball(0.78, 5), Pal.LIME, Vector3(-0.6, 3.0, 0.3), "solid", Vector3(0.3, 0.2, 0.3))
	b.add(Geo.ball(0.7, 5), Pal.LIME, Vector3(0.75, 2.75, 0.1), "solid", Vector3(-0.2, 0.9, -0.2))
	b.add(Geo.ball(0.6, 5), Pal.GREEN, Vector3(0.1, 3.4, -0.2), "solid", Vector3(0.1, 0.5, 0.2))
	b.build(com)
	var card: Node3D = Style.only(_root(t, Vector3.ZERO), [Style.CARD])
	# two cut-out crowns that cross each other, like stage scenery
	var leaf: PackedVector2Array = []
	for k in 14:
		leaf.append(Vector2.from_angle(TAU * k / 14))
	for turn: float in [0.25, 0.25 + PI / 2]:
		var basis := Basis(Vector3.UP, turn)
		var k: int = 0
		for p: Vector3 in [Vector3(0, 2.3, 0.92), Vector3(-0.6, 2.05, 0.66), Vector3(0.62, 2.15, 0.68), Vector3(-0.42, 2.92, 0.62), Vector3(0.45, 2.88, 0.66), Vector3(0.02, 3.3, 0.52)]:
			b.add(slab(leaf, 0.09), Pal.GREEN, basis * Vector3(p.x, p.y, (k - 2.5) * 0.008), "solid", Vector3(0, turn, 0), Vector3(p.z, p.z, 1))
			k += 1
		for p: Vector2 in [Vector2(-0.6, 2.2), Vector2(0.55, 2.55), Vector2(-0.25, 3.0)]:
			for z: float in [-0.08, 0.08]:
				b.add(Geo.tube(0.13, 0.13, 0.02, 10), Pal.RED, basis * Vector3(p.x, p.y, z), "solid", Vector3(PI / 2, turn, 0))
	b.build(card)
	Geo.wall(t, Vector3(0.5, 2.4, 0.5), Vector3(0, 1.2, 0))
	return t


## A cloud, about 6 m wide at size 1
static func cloud(parent: Node3D, pos: Vector3, size: float = 1.0) -> Node3D:
	var c: Node3D = _root(parent, pos)
	c.scale = Vector3.ONE * size
	var b := Bag.new()
	var soft: Node3D = Style.only(_root(c, Vector3.ZERO), [Style.TOY, Style.COMIC])
	for p: Array in [[Vector3(0, 0.2, 0), 1.45], [Vector3(-1.6, -0.15, 0.2), 1.0], [Vector3(1.6, -0.1, -0.1), 1.1], [Vector3(-2.7, -0.4, 0), 0.65], [Vector3(2.8, -0.4, 0), 0.7], [Vector3(0.8, 0.8, 0.2), 0.9]]:
		b.add(Geo.ball(p[1], 14), Pal.WHITE, p[0], "cloth")
	_no_shadow(b.build(soft))
	var pix: Node3D = Style.only(_root(c, Vector3.ZERO), [Style.PIXEL])
	b.box(Vector3(6.0, 0.7, 0.8), Pal.PINK, Vector3(0, -0.4, 0), "cloth", Vector3.ZERO, 0.0)
	b.box(Vector3(3.6, 0.7, 0.8), Pal.PINK, Vector3(-0.4, 0.3, 0), "cloth", Vector3.ZERO, 0.0)
	b.box(Vector3(1.6, 0.6, 0.8), Pal.PINK, Vector3(0.1, 0.95, 0), "cloth", Vector3.ZERO, 0.0)
	_no_shadow(b.build(pix))
	var card: Node3D = Style.only(_root(c, Vector3.ZERO), [Style.CARD])
	# round boards cut out and glued in front of each other
	var disc: PackedVector2Array = []
	for k in 18:
		disc.append(Vector2.from_angle(TAU * k / 18))
	var k: int = 0
	for p: Vector3 in [Vector3(0, 0.1, 1.35), Vector3(-1.55, -0.2, 1.0), Vector3(1.55, -0.15, 1.1), Vector3(-2.6, -0.45, 0.6), Vector3(2.7, -0.42, 0.66), Vector3(0.75, 0.65, 0.85)]:
		b.add(slab(disc, 0.12), Pal.WHITE, Vector3(p.x, p.y, k * 0.011), "solid", Vector3.ZERO, Vector3(p.z, p.z, 1))
		k += 1
	b.box(Vector3(5.3, 0.6, 0.12), Pal.WHITE, Vector3(0.05, -0.75, 0.075))
	for x: float in [-1.6, 1.5]:
		b.box(Vector3(0.035, 16.0, 0.035), Pal.DARK, Vector3(x, 8.6, 0), "solid", Vector3.ZERO, 0.0)
		b.add(Geo.ball(0.1, 8), Pal.DARK, Vector3(x, 0.55, 0.15))
	_no_shadow(b.build(card))
	return c


## White picket fence from one point to another, with an invisible 2.5 m wall
static func fence(parent: Node3D, from: Vector3, to: Vector3) -> Node3D:
	var d: Vector3 = to - from
	var length: float = Vector2(d.x, d.z).length()
	var f: Node3D = _root(parent, (from + to) * 0.5, atan2(-d.z, d.x)) # local X runs along the fence
	var b := Bag.new()
	var count: int = maxi(2, int(length / 0.28) + 1)
	var picket := slab(PackedVector2Array([Vector2(-0.07, 0), Vector2(0.07, 0), Vector2(0.07, 0.76), Vector2(0, 0.88), Vector2(-0.07, 0.76)]), 0.05)
	for i in count:
		b.add(picket, Pal.WHITE, Vector3(-length / 2 + length * i / (count - 1), 0.04, 0.035))
	for y: float in [0.28, 0.66]:
		b.box(Vector3(length, 0.08, 0.05), Pal.SILVER, Vector3(0, y, -0.015))
	var posts: int = maxi(2, int(length / 2.5) + 1)
	for i in posts:
		var x: float = -length / 2 + length * i / (posts - 1)
		b.box(Vector3(0.14, 0.98, 0.12), Pal.WHITE, Vector3(x, 0.49, -0.07))
		b.add(Geo.ball(0.09, 8), Pal.WHITE, Vector3(x, 1.02, -0.07))
	b.build(f)
	Geo.wall(f, Vector3(length, 2.5, 0.2), Vector3(0, 1.25, 0))
	return f


## A ring of low hills far away, with a few tiny houses
static func hills(parent: Node3D) -> Node3D:
	var h: Node3D = _root(parent, Vector3.ZERO)
	var b := Bag.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var dome: ArrayMesh = Geo.lathe([Vector2(1.0, 0.0), Vector2(0.93, 0.3), Vector2(0.73, 0.65), Vector2(0.42, 0.9), Vector2(0.0, 1.0)], 18)
	for i in 30:
		var a: float = TAU * i / 30 + rng.randf_range(-0.05, 0.05)
		var far: bool = i % 2 == 0
		var r: float = (122.0 if far else 108.0) + rng.randf_range(-6, 6)
		var wide: float = rng.randf_range(17, 25)
		var high: float = rng.randf_range(10, 17) if far else rng.randf_range(5, 9)
		b.add(dome, Pal.DGREEN if far else Pal.GREEN, Vector3(cos(a) * r, -0.3, sin(a) * r), "grass", Vector3.ZERO, Vector3(wide, high, wide))
	var roof := slab(PackedVector2Array([Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, 1.3)]), 3.4)
	for i in 14:
		var a: float = TAU * i / 14 + 0.2 + rng.randf_range(-0.12, 0.12)
		var r: float = rng.randf_range(80, 86)
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		var turn: float = rng.randf_range(0, TAU)
		b.box(Vector3(2.7, 2.2, 3.0), [Pal.SAND, Pal.WHITE, Pal.TAN][i % 3], at + Vector3(0, 1.1, 0), "solid", Vector3(0, turn, 0))
		b.add(roof, [Pal.RED, Pal.RUST, Pal.BLUE][(i / 2) % 3], at + Vector3(0, 2.2, 0), "solid", Vector3(0, turn, 0))
	# meadow that closes the gap between the level and the hills
	b.add(torus_flat(36.0, 140.0, 48), Pal.GREEN, Vector3(0, -0.08, 0), "grass")
	_no_shadow(b.build(h))
	return h


## Blue tarp of 3 x 2 m on the ground, where equipment lies
static func sheet(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var s: Node3D = _root(parent, pos, yaw)
	var b := Bag.new()
	var flat := Vector3(-PI / 2, 0, 0) # lays a slab down: its y points to -Z
	var c: float = 0.32
	b.add(slab(PackedVector2Array([Vector2(-1.5 + c, -1), Vector2(1.5 - c, -1), Vector2(1.5, -1 + c), Vector2(1.5, 1 - c),
			Vector2(1.5 - c, 1), Vector2(-1.5 + c, 1), Vector2(-1.5, 1 - c), Vector2(-1.5, -1 + c)]), 0.02), Pal.SKY, Vector3(0, 0.012, 0), "cloth", flat)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var a := Vector2((1.5 - c) * sx, 1.0 * sy)
			var e := Vector2(1.5 * sx, (1.0 - c) * sy)
			var tip := Vector2((1.5 - c) * sx, (1.0 - c) * sy)
			b.add(slab(PackedVector2Array([a, e, tip]), 0.025), Pal.CYAN, Vector3(0, 0.036, 0), "cloth", flat)
			b.add(torus(0.045, 0.012, 10, 5), Pal.SILVER, Vector3((1.5 - c - 0.1) * sx, 0.026, -(1.0 - 0.12) * sy), "metal")
	for x: float in [-0.5, 0.5]:
		b.box(Vector3(0.025, 0.006, 1.9), Pal.BLUE, Vector3(x, 0.024, 0), "cloth", Vector3.ZERO, 0.0)
	b.build(s)
	return s


## Inflatable paddling pool with a big rubber duck
static func pool(parent: Node3D, pos: Vector3) -> Node3D:
	var p: Node3D = _root(parent, pos)
	var b := Bag.new()
	b.add(torus(1.49, 0.11, 36, 10), Pal.FLAME, Vector3(0, 0.11, 0))
	b.add(torus(1.49, 0.11, 36, 10), Pal.WHITE, Vector3(0, 0.3, 0))
	b.add(Geo.tube(1.48, 1.48, 0.04, 36), Pal.CYAN, Vector3(0, 0.02, 0))
	b.add(Geo.tube(1.45, 1.45, 0.02, 36), Pal.SKY, Vector3(0, 0.29, 0), "metal")
	for r: float in [0.55, 0.95]:
		b.add(torus(r, 0.012, 30, 5), Pal.CYAN, Vector3(0.35, 0.3, 0.1))
	b.build(p)
	var duck: Node3D = _root(p, Vector3(0.35, 0.3, 0.1), 2.5)
	duck.name = "Duck"
	b.add(Geo.ball(0.34, 16), Pal.YELLOW, Vector3(0, 0.17, 0.05), "solid", Vector3.ZERO, Vector3(1.0, 0.8, 1.25))
	b.add(Geo.ball(0.23, 14), Pal.YELLOW, Vector3(0, 0.56, -0.22))
	b.add(Geo.lathe([Vector2(0.16, 0.0), Vector2(0.09, 0.14), Vector2(0.0, 0.2)], 10), Pal.YELLOW, Vector3(0, 0.27, 0.38), "solid", Vector3(0.9, 0, 0))
	b.add(Geo.ball(0.12, 10), Pal.FLAME, Vector3(0, 0.52, -0.44), "solid", Vector3.ZERO, Vector3(1.0, 0.45, 1.1))
	for x: float in [-1.0, 1.0]:
		b.add(Geo.ball(0.04, 8), Pal.BLACK, Vector3(0.1 * x, 0.62, -0.42))
		b.add(Geo.ball(0.18, 10), Pal.AMBER, Vector3(0.3 * x, 0.22, 0.1), "solid", Vector3.ZERO, Vector3(0.35, 0.65, 1.1))
	b.build(duck)
	return p


## Wooden board on two posts with a text. The text side faces +Z
static func sign(parent: Node3D, pos: Vector3, yaw: float, text: String) -> Node3D:
	var s: Node3D = _root(parent, pos, yaw)
	var b := Bag.new()
	for x: float in [-0.8, 0.8]:
		b.box(Vector3(0.14, 1.7, 0.12), Pal.DBROWN, Vector3(x, 0.85, -0.04))
		b.add(Geo.ball(0.1, 8), Pal.DBROWN, Vector3(x, 1.75, -0.04))
	b.box(Vector3(2.2, 1.25, 0.1), Pal.BROWN, Vector3(0, 1.3, 0.04))
	b.box(Vector3(2.04, 1.09, 0.04), Pal.SAND, Vector3(0, 1.3, 0.09))
	for x: float in [-0.93, 0.93]:
		for y: float in [0.86, 1.74]:
			b.add(Geo.ball(0.035, 8), Pal.SLATE, Vector3(x, y, 0.11), "metal")
	b.build(s)
	var l: Label3D = _label(s, text, Vector3(0, 1.3, 0.118), 44, 0.0034, Pal.BARK)
	l.width = 1.9 / 0.0034
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Geo.wall(s, Vector3(2.2, 1.9, 0.2), Vector3(0, 0.95, 0))
	return s


## A string with small flags that hangs in a curve
static func bunting(parent: Node3D, from: Vector3, to: Vector3) -> Node3D:
	var n: Node3D = _root(parent, Vector3.ZERO)
	var b := Bag.new()
	var d: Vector3 = to - from
	var sag: float = minf(0.9, d.length() * 0.07)
	var at := func(t: float) -> Vector3: return from + d * t + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
	var steps: int = maxi(8, int(d.length() / 0.4))
	for i in steps:
		var p: Vector3 = at.call(float(i) / steps)
		var q: Vector3 = at.call(float(i + 1) / steps)
		var basis := Basis.looking_at((q - p).normalized(), Vector3.UP)
		b.box(Vector3(0.02, 0.02, p.distance_to(q) + 0.01), Pal.DARK, (p + q) * 0.5, "cloth", basis.get_euler(), 0.0)
	var flag := slab(PackedVector2Array([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0, -0.32)]), 0.015)
	var yaw: float = atan2(-d.z, d.x)
	for i in range(1, steps):
		b.add(flag, Pal.CREW[(i - 1) % Pal.CREW.size()], at.call(float(i) / steps), "cloth", Vector3(0, yaw, 0))
	b.build(n)
	return n


## Waist-high post with a big red button named "Knob". Faces +Z
static func button(parent: Node3D, pos: Vector3, yaw: float, text: String) -> Node3D:
	var n: Node3D = _root(parent, pos, yaw)
	var b := Bag.new()
	b.add(Geo.tube(0.26, 0.2, 0.1, 14), Pal.DARK, Vector3(0, 0.05, 0))
	b.add(Geo.tube(0.09, 0.09, 0.82, 10), Pal.SILVER, Vector3(0, 0.5, 0), "metal")
	b.add(Geo.box(Vector3(0.46, 0.18, 0.46), 0.05), Pal.YELLOW, Vector3(0, 0.97, 0))
	b.add(torus(0.15, 0.028, 18, 6), Pal.DARK, Vector3(0, 1.07, 0))
	b.box(Vector3(0.62, 0.24, 0.05), Pal.WHITE, Vector3(0, 0.66, 0.12))
	b.build(n)
	var knob: MeshInstance3D = Geo.part(n, Geo.lathe([Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.14, 0.07), Vector2(0.1, 0.12), Vector2(0.0, 0.14)], 16), Vector3(0, 1.06, 0), Pal.RED)
	knob.name = "Knob"
	var l: Label3D = _label(n, text, Vector3(0, 0.66, 0.15), 40, 0.0022, Pal.BARK)
	l.width = 0.58 / 0.0022
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Geo.wall(n, Vector3(0.46, 1.15, 0.46), Vector3(0, 0.57, 0))
	return n


## Orange traffic cone
static func cone(parent: Node3D, pos: Vector3) -> Node3D:
	var n: Node3D = _root(parent, pos)
	var b := Bag.new()
	b.add(Geo.box(Vector3(0.46, 0.07, 0.46), 0.02), Pal.DARK, Vector3(0, 0.035, 0))
	b.add(Geo.tube(0.17, 0.12, 0.22, 14), Pal.FLAME, Vector3(0, 0.18, 0))
	b.add(Geo.tube(0.12, 0.085, 0.16, 14), Pal.WHITE, Vector3(0, 0.37, 0))
	b.add(Geo.tube(0.085, 0.04, 0.22, 14), Pal.FLAME, Vector3(0, 0.56, 0))
	b.build(n)
	return n


## Park bench, you sit looking to +Z
static func bench(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var n: Node3D = _root(parent, pos, yaw)
	var b := Bag.new()
	for x: float in [-0.75, 0.75]:
		b.box(Vector3(0.1, 0.44, 0.1), Pal.DARK, Vector3(x, 0.22, 0.16), "metal")
		b.box(Vector3(0.1, 0.95, 0.1), Pal.DARK, Vector3(x, 0.47, -0.24), "metal", Vector3(-0.12, 0, 0))
		b.box(Vector3(0.12, 0.07, 0.56), Pal.DARK, Vector3(x, 0.66, 0.0), "metal")
		b.box(Vector3(0.08, 0.2, 0.08), Pal.DARK, Vector3(x, 0.55, 0.2), "metal")
	for z: float in [-0.13, 0.04, 0.21]:
		b.box(Vector3(1.75, 0.07, 0.14), Pal.TAN, Vector3(0, 0.47, z))
	for y: float in [0.68, 0.86]:
		b.box(Vector3(1.75, 0.13, 0.06), Pal.TAN, Vector3(0, y, -0.2 - (y - 0.47) * 0.12), "solid", Vector3(-0.12, 0, 0))
	b.build(n)
	Geo.wall(n, Vector3(1.75, 0.9, 0.55), Vector3(0, 0.45, -0.02))
	return n


## Old-fashioned street lamp
static func lamp(parent: Node3D, pos: Vector3) -> Node3D:
	var n: Node3D = _root(parent, pos)
	var b := Bag.new()
	b.add(Geo.tube(0.2, 0.12, 0.3, 10), Pal.DARK, Vector3(0, 0.15, 0), "metal")
	b.add(Geo.tube(0.08, 0.06, 2.8, 8), Pal.DARK, Vector3(0, 1.65, 0), "metal")
	b.add(torus(0.08, 0.03, 10, 6), Pal.DARK, Vector3(0, 2.6, 0), "metal")
	b.add(Geo.tube(0.1, 0.17, 0.12, 8), Pal.DARK, Vector3(0, 3.08, 0), "metal")
	b.add(Geo.lathe([Vector2(0.16, 0.0), Vector2(0.27, 0.36), Vector2(0.24, 0.4)], 8), Pal.YELLOW, Vector3(0, 3.12, 0), "glow")
	b.add(Geo.lathe([Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.33, 0.06), Vector2(0.14, 0.2), Vector2(0.0, 0.24)], 8), Pal.DARK, Vector3(0, 3.5, 0), "metal")
	b.add(Geo.ball(0.06, 8), Pal.DARK, Vector3(0, 3.76, 0), "metal")
	b.build(n)
	Geo.wall(n, Vector3(0.24, 3.2, 0.24), Vector3(0, 1.6, 0))
	return n


## Red water hydrant with a yellow cap
static func hydrant(parent: Node3D, pos: Vector3) -> Node3D:
	var n: Node3D = _root(parent, pos)
	var b := Bag.new()
	b.add(Geo.tube(0.22, 0.22, 0.09, 12), Pal.RED, Vector3(0, 0.045, 0))
	b.add(Geo.tube(0.15, 0.15, 0.55, 12), Pal.RED, Vector3(0, 0.35, 0))
	b.add(Geo.tube(0.2, 0.2, 0.08, 12), Pal.RED, Vector3(0, 0.64, 0))
	b.add(Geo.lathe([Vector2(0.17, 0.0), Vector2(0.15, 0.1), Vector2(0.09, 0.17), Vector2(0.0, 0.19)], 12), Pal.YELLOW, Vector3(0, 0.67, 0))
	b.add(Geo.tube(0.045, 0.045, 0.1, 6), Pal.SILVER, Vector3(0, 0.89, 0), "metal")
	for x: float in [-1.0, 1.0]:
		b.add(Geo.tube(0.08, 0.08, 0.14, 10), Pal.YELLOW, Vector3(0.18 * x, 0.42, 0), "solid", Vector3(0, 0, PI / 2))
	b.add(Geo.tube(0.1, 0.1, 0.12, 10), Pal.SILVER, Vector3(0, 0.4, 0.17), "metal", Vector3(PI / 2, 0, 0))
	b.build(n)
	Geo.wall(n, Vector3(0.42, 0.9, 0.42), Vector3(0, 0.45, 0))
	return n


## A rolled-up fire hose lying flat, with a silver coupling
static func coil(parent: Node3D, pos: Vector3) -> Node3D:
	var n: Node3D = _root(parent, pos)
	var b := Bag.new()
	for i in 4:
		b.add(torus(0.3 - i * 0.07, 0.038, 24, 8), Pal.SAND if i % 2 == 0 else Pal.TAN, Vector3(0, 0.05, 0), "cloth", Vector3.ZERO, Vector3(1, 1.25, 1))
	b.add(Geo.box(Vector3(0.09, 0.09, 0.26), 0.02), Pal.SAND, Vector3(0.3, 0.055, 0.1), "cloth")
	b.add(Geo.tube(0.06, 0.06, 0.13, 10), Pal.SILVER, Vector3(0.3, 0.06, 0.29), "metal", Vector3(PI / 2, 0, 0))
	for z: float in [0.25, 0.33]:
		b.add(torus(0.062, 0.015, 12, 6), Pal.SILVER, Vector3(0.3, 0.06, z), "metal", Vector3(PI / 2, 0, 0))
	b.build(n)
	return n


## The nozzle of a fire hose, pointing to -Z, held at the origin. "Tip" is where the water comes out
static func nozzle(parent: Node3D, pos: Vector3) -> Node3D:
	var n: Node3D = _root(parent, pos)
	var b := Bag.new()
	var fore := Vector3(-PI / 2, 0, 0) # top of a tube points to -Z
	b.add(Geo.tube(0.05, 0.05, 0.2, 12), Pal.SILVER, Vector3(0, 0.045, -0.04), "metal", fore)
	b.add(Geo.tube(0.058, 0.058, 0.07, 10), Pal.DARK, Vector3(0, 0.045, 0.085), "solid", fore)
	b.add(Geo.tube(0.048, 0.072, 0.12, 12), Pal.RED, Vector3(0, 0.045, -0.2), "solid", fore)
	b.add(Geo.tube(0.076, 0.076, 0.05, 12), Pal.DARK, Vector3(0, 0.045, -0.285), "solid", fore)
	b.add(Geo.tube(0.04, 0.04, 0.03, 10), Pal.SILVER, Vector3(0, 0.045, -0.318), "metal", fore)
	b.add(Geo.box(Vector3(0.055, 0.15, 0.065), 0.02), Pal.DARK, Vector3(0, -0.04, 0.0), "solid", Vector3(-0.2, 0, 0))
	b.add(torus(0.075, 0.016, 14, 6), Pal.RED, Vector3(0, 0.135, -0.04), "solid", Vector3(0, 0, PI / 2))
	b.build(n)
	var tip := Marker3D.new()
	tip.name = "Tip"
	tip.position = Vector3(0, 0.045, -0.34)
	n.add_child(tip)
	return n
