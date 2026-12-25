extends MockWorld
## Style "clay": a stop-motion film set. Everything is kneaded, rolled and squashed; nothing is straight.

const SHADER := preload("res://mockups/clay/clay.gdshader")
const TREES: Array = [["tree_b", Vector3(-6.2, 0, -14.5), 20.0, 1.25], ["tree_a", Vector3(-10.8, 0, -15.5), 60.0, 1.2], ["tree_c", Vector3(4.9, 0, -14.6), 0.0, 1.1],
	["tree_a", Vector3(13.4, 0, -14.0), 200.0, 1.15], ["tree_b", Vector3(-13.6, 0, -8.5), 90.0, 1.1], ["tree_c", Vector3(-3.2, 0, -19.0), 40.0, 1.15], ["tree_b", Vector3(14.5, 0, -7.0), 160.0, 1.0]]
const SHEEP: Array = [[Vector3(6.4, 0, 1.4), 200.0, 1.0], [Vector3(-1.6, 0.02, 4.6), 160.0, 1.05], [Vector3(10.6, 0.05, -4.4), 235.0, 1.0], [Vector3(-8.6, 0.05, 0.6), 130.0, 1.0]]
var mats: Dictionary = {}


## Every imported material becomes clay; its roughness says how: under 0.3 shiny (eyes, glass), glowing ones keep their light. Colours stay in the corners
func _clay(old: Material) -> ShaderMaterial:
	var o: BaseMaterial3D = old as BaseMaterial3D
	var r: float = o.roughness if o else 0.8
	var e: Color = o.emission * o.emission_energy_multiplier if o and o.emission_enabled else Color.BLACK
	var key: String = "%.2f %s" % [r, e]
	if not mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("rough", r if r < 0.7 else 0.72)
		m.set_shader_parameter("glaze", 1.0 if r < 0.3 else 0.0)
		m.set_shader_parameter("emission", e)
		mats[key] = m
	return mats[key]


func clay(n: Node, changes: Dictionary = {}) -> Node3D:
	each_mesh(n, func(m: MeshInstance3D) -> void:
		for i in m.mesh.get_surface_count():
			var c: ShaderMaterial = _clay(m.mesh.surface_get_material(i))
			if changes:
				c = c.duplicate()
				for k: String in changes:
					c.set_shader_parameter(k, changes[k])
			m.set_surface_override_material(i, c))
	return n


## Fence, grass, flowers and stones: one mesh each, repeated
func _small_things() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var pickets: Array[Transform3D] = []
	var way: Curve3D = Curve3D.new()
	for p: Vector3 in [Vector3(-15.5, 0, -3), Vector3(-15, 0, -12), Vector3(-10, 0, -18), Vector3(-3, 0, -16.6), Vector3(3, 0, -16.2), Vector3(5.2, 0, -16.8)]:
		way.add_point(p)
	for p: Vector3 in [Vector3(12.2, 0, -17), Vector3(15.5, 0, -11), Vector3(16, 0, -3)]:
		way.add_point(p)
	var d: float = 0.0
	while d < way.get_baked_length():
		var p: Vector3 = way.sample_baked(d)
		if p.x < 5.3 or p.x > 12.0:
			pickets.append(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.14, 0.14), r.randf() * 6.0, r.randf_range(-0.14, 0.14))).scaled(Vector3.ONE * r.randf_range(0.85, 1.12)), p + Vector3(0, _height(p) - 0.05, 0)))
		d += 0.62
	_many("picket", pickets)
	var rails: Array[Transform3D] = []
	for i in pickets.size() - 1:
		var a: Vector3 = pickets[i].origin
		var b: Vector3 = pickets[i + 1].origin
		if a.distance_to(b) < 1.3:
			for h: float in [0.62]:
				var x: Vector3 = (b - a).normalized()
				rails.append(Transform3D(Basis(x * a.distance_to(b) * 1.8, Vector3.UP, x.cross(Vector3.UP)), (a + b) * 0.5 + Vector3(0, h, 0) + Vector3.UP.cross(x) * 0.09))
	_many("rail", rails)
	var tufts: Array[Transform3D] = []
	var flowers: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var tones: PackedColorArray = []
	var greys: PackedColorArray = []
	for i in 900:
		var p := Vector3(r.randf_range(-15, 16), 0, r.randf_range(-19, 5))
		var on_yard: bool = _yard(p) > -0.25
		if absf(p.x) < 3.6 and p.z < -6.0 and p.z > -12.0 or (p - Vector3(-7.0, 0, -7.8)).length() < 3.2 or (p - Vector3(8.5, 0, -20)).length() < 4.5 or (p - Vector3(4.6, 0, 3.6)).length() < 1.9:
			continue
		if on_yard:
			if i % 9 == 0:
				stones.append(_spot(r, p, r.randf_range(0.25, 0.8)))
				greys.append(Color.from_hsv(r.randf_range(0.05, 0.12), 0.12, r.randf_range(0.6, 1.0)))
		elif sin(p.x * 0.9 + 1.0) * cos(p.z * 0.8) > 0.45 or i % 14 == 0:
			flowers.append(_spot(r, p, r.randf_range(0.6, 1.0)))
			tones.append([Color(0.95, 0.35, 0.45), Color(1, 1, 0.95), Color(0.62, 0.42, 0.85), Color(1.0, 0.55, 0.2)][r.randi() % 4])
		elif tufts.size() < 150:
			tufts.append(_spot(r, p, r.randf_range(0.8, 1.5)))
	_many("tuft", tufts)
	_many("flower", flowers, tones)
	_many("stone", stones, greys)


func _spot(r: RandomNumberGenerator, p: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.15, 0.15), r.randf() * 6.3, 0)).scaled(Vector3.ONE * size), p + Vector3(0, _height(p), 0))


## One mesh of a file, repeated. The pieces of the file must all have the same material
func _many(file: String, places: Array[Transform3D], colors: PackedColorArray = []) -> void:
	var n: Node3D = put(file)
	var mesh: Mesh = first_mesh(n)
	many(mesh, places, _clay(mesh.surface_get_material(0)), colors)
	n.queue_free()


var _verts: Dictionary = {}
## Height of the kneaded ground at p (x/z), read from the model; and whether p is on the brown yard
func _read_ground() -> void:
	var g: Node3D = put("ground")
	each_mesh(g, func(m: MeshInstance3D) -> void:
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				var k := Vector2i(roundi(v[i].x / 0.4), roundi(v[i].z / 0.4))
				_verts[k] = maxf(_verts.get(k, -9.0), v[i].y)
			if str(m.name).begins_with("yard"):
				var n: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for i in range(0, n.size(), 3):
					for j in 36: # the triangles are big: look at several places on each
						var c: Vector3 = v[n[i]].lerp(v[n[i + 1]], (j % 6) / 5.0).lerp(v[n[i + 2]], (j / 6) / 5.0)
						if c.y > -0.12:
							_verts[Vector3i(roundi(c.x / 0.4), 0, roundi(c.z / 0.4))] = true
							_verts[Vector2i(roundi(c.x / 0.4), roundi(c.z / 0.4))] = c.y)
	g.queue_free()


func _height(p: Vector3) -> float:
	if _verts.is_empty():
		_read_ground()
	for d: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		var k: Vector2i = Vector2i(roundi(p.x / 0.4), roundi(p.z / 0.4)) + d
		if _verts.has(k):
			return minf(_verts[k], 0.5)
	return 0.0


func _yard(p: Vector3) -> float:
	_height(p)
	return 1.0 if _verts.has(Vector3i(roundi(p.x / 0.4), 0, roundi(p.z / 0.4))) else -1.0


func build() -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.25
	sun.shadow_blur = 5.0
	sun.rotation_degrees = Vector3(-38, 32, 0)
	env.background_color = Color(0.50, 0.72, 0.78)
	env.ambient_light_color = Color(0.80, 0.82, 0.90)
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.1
	env.tonemap_exposure = 1.0
	var fill := DirectionalLight3D.new() # a second studio lamp from the other side, no shadow
	fill.light_color = Color(0.75, 0.86, 1.0)
	fill.light_energy = 0.5
	fill.rotation_degrees = Vector3(-20, -70, 0)
	add_child(fill)

	# the set
	clay(put("ground"), {lump = 1.5, dimple = 0.42, dimple_size = 0.62, dimple_shift = 0.31, big_print = Vector3(-0.5, -3.5, 0.8), big_print2 = Vector3(4.6, 3.6, 1.7)})
	each_mesh(clay(put("backdrop"), {lump = 0.0, prints = 0.0, flat_light = 0.74, dimple = 0.0, smear = 0.15}), func(m: MeshInstance3D) -> void: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	clay(put("shed", Vector3(0, 0, -9)))
	clay(put("things", Vector3(0, 0, -9)))
	clay(put("truck", Vector3(-7.0, 0, -7.8), 36))
	clay(put("house", Vector3(8.5, 0, -20), -14))
	clay(put("hydrant", Vector3(4.6, 0, -1.6), 25))
	for t: Array in SHEEP:
		clay(put("sheep", t[0], t[1], t[2]))
	for t: Array in TREES:
		clay(put(t[0], t[1], t[2], t[3]))
	_small_things()

	# the brigade
	clay(put("chief", Vector3(-0.75, 0, -2.6), 8, 1.0, crew))
	clay(put("rookie", Vector3(0.8, 0, -2.9), -8, 1.0, crew))
	clay(put("line", Vector3.ZERO, 0, 1.0, play))
	var a_pos := Vector3(-2.1, 0, -3.6)
	var a_yaw: float = 180.0 - 14.0
	clay(put("worker", a_pos, a_yaw, 1.0, play))
	nozzle = a_pos + Basis(Vector3.UP, deg_to_rad(a_yaw)) * Vector3(0.05, 1.22, 0.86)
	clay(put("sausage", Vector3(3.6, 0, -4.0), 180 + 20, 1.0, play))
	clay(put("hands", Vector3.ZERO, 0, 1.0, hands), {print_size = 0.07, ridge = 0.0048, prints = 0.95, dimple_size = 0.07})
