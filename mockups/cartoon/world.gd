extends MockWorld
## Style "cartoon": an animated feature film. Swooping, top-heavy shapes, painted gradients, late sun, teal world with a red truck.
var toon: Shader = load("res://mockups/cartoon/toon.gdshader")
var mats: Dictionary = {}
var places: Dictionary = {}

func model(file: String, pos: Vector3 = Vector3.ZERO, yaw: float = 0.0, size: float = 1.0, parent: Node3D = self) -> Node3D:
	if not FileAccess.file_exists("%s/out/%s.glb" % [dir, file]):
		return Node3D.new()
	var n: Node3D = put(file, pos, yaw, size, parent)
	each_mesh(n, paint)
	return n

func paint(m: MeshInstance3D) -> void:
	for i in m.mesh.get_surface_count():
		m.set_surface_override_material(i, mat(m.mesh.surface_get_material(i)))

func mat(old: Material) -> ShaderMaterial:
	var s: StandardMaterial3D = old
	var gloss: float = clampf((0.62 - s.roughness) / 0.4, 0.0, 1.0)
	var glow: float = s.emission_energy_multiplier if s.emission_enabled else 0.0
	var key: String = "%.2f %.2f" % [gloss, glow]
	if not mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = toon
		m.set_shader_parameter("gloss", gloss)
		m.set_shader_parameter("glow", glow)
		mats[key] = m
	return mats[key]

func spot(n: Node3D, file: String, what: String) -> Vector3:
	var a: Array = places[file][what]
	return n.transform * Vector3(a[0], a[1], a[2])

func build() -> void:
	places = JSON.parse_string(FileAccess.get_file_as_string("%s/out/places.json" % dir)) if FileAccess.file_exists("%s/out/places.json" % dir) else {}
	sun.rotation_degrees = Vector3(-31, 38, 0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 0.80
	env.ambient_light_color = Color(0.72, 0.86, 0.90)
	env.ambient_light_energy = 0.7
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://mockups/cartoon/sky.gdshader")
	env.sky.sky_material = sm
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.86, 0.85)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.0
	var fill := OmniLight3D.new() # a photographer's lamp for the portrait: faces under brims stay readable
	fill.position = Vector3(1.0, 1.25, -0.9)
	fill.omni_range = 4.5
	fill.light_energy = 1.0
	fill.light_color = Color(1.0, 0.95, 0.88)
	crew.add_child(fill)
	model("big_crew", Vector3(-0.82, 0, -2.6), 8, 1.0, crew)
	model("noodle_crew", Vector3(0.8, 0, -2.9), -6, 1.0, crew)
	var a: Node3D = model("big_play", Vector3(-2.2, 0, -3.4), 172, 1.0, play)
	if places.has("big_play"):
		nozzle = spot(a, "big_play", "tip")
	model("noodle_play", Vector3(3.7, 0, -3.6), 214, 1.0, play)
	model("truck", Vector3(-7.6, 0, -5.5), 35)
	each_mesh(model("shed", Vector3(0, 0, -9)), func(m: MeshInstance3D) -> void:
		for i in m.mesh.get_surface_count():
			var c: ShaderMaterial = m.get_surface_override_material(i).duplicate()
			c.set_shader_parameter("charred", 1.0)
			m.set_surface_override_material(i, c))
	model("house", Vector3(8.5, 0, -20), -12)
	model("hands", Vector3.ZERO, 0, 1.0, hands)
	model("hose", Vector3.ZERO, 0, 1.0, play)
	model("hills")
	var g: Node3D = put("ground", Vector3.ZERO)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://mockups/cartoon/ground.gdshader")
	each_mesh(g, func(m: MeshInstance3D) -> void: m.material_override = gm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	model("hydrant", Vector3(5.5, 0, -1.7), 12)
	model("lamp", Vector3(5.7, 0, -12.6), 200)
	model("lamp", Vector3(-3.9, 0, -14.5), -20, 1.1)
	# the corner next to us: something close to the eye in the wide picture
	model("fence", Vector3(3.6, 0, 6.2), 64)
	model("fence", Vector3(4.6, 0, 4.0), 66)
	model("fence", Vector3(6.4, 0, 2.5), 16)
	model("lamp", Vector3(-0.6, 0, 3.0), 214, 1.0)
	model("bush", Vector3(5.6, 0, 3.6), 20, 0.8)
	model("bush", Vector3(-4.6, 0, 1.6), 40, 1.1)
	model("tree2", Vector3(-11.5, 0, 1.2), 40, 1.1)
	model("mailbox", Vector3(3.9, 0, 0.7), 60, 1.15)
	model("mailbox", Vector3(5.4, 0, -13.6), -25, 1.1)
	model("sheep", Vector3(6.9, 0, -9.6), -35, 1.15)
	for t: Array in [["tree", -6.4, -13.5, 20, 1.25], ["tree2", 4.9, -15.5, 200, 1.05], ["tree", 14.6, -15.0, 120, 1.35], ["tree2", -13.8, -9.5, 60, 1.5], ["cypress", -9.6, -16.5, 30, 1.3], ["cypress", -11.6, -17.5, 150, 1.0], ["cypress", 13.6, -24.0, 10, 1.4], ["tree2", -19.0, -20.0, 0, 1.6], ["cypress", 1.2, -23.0, 200, 1.5], ["tree", -1.8, -27.0, 90, 1.5],
			["bush", -4.1, -11.8, 10, 1.1], ["bush", 5.0, -11.6, -10, 1.0], ["bush", 12.4, -17.4, 0, 1.2], ["bush", 4.7, -17.6, 20, 0.9], ["bush", -11.0, -12.0, 0, 1.4], ["bush", 9.6, -4.2, -30, 1.1]]:
		model(t[0], Vector3(t[1], 0, t[2]), t[3], t[4])
	# the village on the first hill
	for t: Array in [["house2", -15, -40, 20, 1.0], ["church", -31, -47, 25, 1.5], ["house3", -27, -42, 35, 1.0], ["house3", 0, -42, 0, 1.0], ["house2", 24, -36, -30, 1.0], ["house2", -37, -30, 50, 1.1], ["cypress", -18, -42, 0, 1.5], ["tree", -31, -38, 0, 1.6], ["tree2", 6, -40, 0, 1.6], ["cypress", 20, -40, 40, 1.7], ["house2", -44, -14, 70, 1.1], ["tree", -36, -20, 0, 1.7]]:
		model(t[0], Vector3(t[1], land(t[1], t[2]) - 0.3, t[2]), t[3], t[4])
	for i in 8: # crooked fence behind the yard
		model("fence", Vector3(7.6 + i * 2.35, 0.0, -11.9 + 0.35 * sin(i * 1.3)), 4.0 * sin(i * 2.1))
	for i in 5:
		model("fence", Vector3(-16.5 + i * 2.35, 0.0, -11.4 - i * 0.55), -13.0 + 5.0 * sin(i * 2.0))
	for c: Array in [["cloud1", -70, 40, -120, 10, 5.0], ["cloud2", 30, 48, -130, -10, 5.5], ["cloud2", -125, 48, -60, 60, 5.0], ["cloud1", 110, 45, -80, -50, 4.5]]:
		each_mesh(model(c[0], Vector3(c[1], c[2], c[3]), c[4], c[5]), func(m: MeshInstance3D) -> void: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_grass()

func land(x: float, z: float) -> float:
	var y: float = -z
	var h: float = pow(clampf((Vector2(x * 0.95, y - 7.0).length() - 24.0) / 40.0, 0.0, 1.0), 1.6) * 9.0
	return h * (1.0 + 0.35 * sin(x * 0.09 + 1.0) + 0.3 * cos(y * 0.08))

func _free(p: Vector2) -> bool:
	if absf(p.x) < 3.6 and p.y > -12.2 and p.y < -5.0: return false
	if ((p - Vector2(0.2, -4.4)) * Vector2(0.62, 1.0)).length() < 3.0: return false
	for s: Array in [[0.5, -4, 2.4, 4, 1.7], [2.4, 4, 1, 16, 1.8], [-1, -4.2, -8.5, -4, 1.9], [-8.5, -4, -22, 3, 1.9], [2.5, -4.5, 6.2, -10, 1.3], [6.2, -10, 8.4, -17, 1.3]]:
		if Geometry2D.get_closest_point_to_segment(p, Vector2(s[0], s[1]), Vector2(s[2], s[3])).distance_to(p) < s[4]: return false
	return p.distance_to(Vector2(8.5, -20)) > 4.3 and p.distance_to(Vector2(-7.6, -5.5)) > 3.2

func _grass() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k: Array in [["tuft", 400, 0.9, 1.7], ["flower", 90, 0.9, 1.3]]:
		var places: Array[Transform3D] = []
		while places.size() < k[1]:
			var c := Vector2(r.randf_range(-20, 16), r.randf_range(-24, 7))
			for i in 4: # they grow in groups
				var p: Vector2 = c + Vector2(r.randfn(), r.randfn()) * 0.45
				if _free(p):
					places.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(k[2], k[3])), Vector3(p.x, 0, p.y)))
		var src: Node3D = put(k[0], Vector3.ZERO)
		var mesh: Mesh = first_mesh(src)
		var m: MultiMeshInstance3D = many(mesh, places, mat(mesh.surface_get_material(0)))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		src.queue_free()
