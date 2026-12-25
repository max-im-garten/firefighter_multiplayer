extends MockWorld
## A wooden toy set on the play rug in a child's room. The firefighters are peg dolls, about 20 times enlarged

var mats: Dictionary = {}


func shader(file: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("%s/%s.gdshader" % [dir, file])
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


## the models carry only the name of a material; here are the real ones
func toy(file: String, parent: Node3D = self) -> Node3D:
	var n: Node3D = put(file, Vector3.ZERO, 0.0, 1.0, parent)
	each_mesh(n, func(m: MeshInstance3D) -> void:
		for i in m.mesh.get_surface_count():
			var k: String = m.mesh.surface_get_material(i).resource_name
			m.set_surface_override_material(i, mats.get(k, mats.paint)))
	return n


func plane(size: Vector2, pos: Vector3, rot: Vector3, mat: Material, cuts: int = 0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	p.subdivide_width = cuts
	p.subdivide_depth = cuts
	m.mesh = p
	m.position = pos
	m.rotation_degrees = rot
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func build() -> void:
	mats = {paint = shader("wood"), raw = shader("wood", {raw = 1.0})}
	var k: Array[String] = ["tin", "gloss", "cord", "cloth", "paper", "char", "rubber", "glow", "felt"]
	for i in k.size():
		mats[k[i]] = shader("stuff", {what = i})
	mats.burnt = shader("wood", {burnt = 1.0})
	mats.burntraw = shader("wood", {burnt = 1.0, raw = 1.0})
	mats.white = shader("wood", {wear = 0.0, gloss = 0.35, grainy = 0.25})
	mats.wax = shader("stuff", {what = 6})
	mats.gloss2 = shader("stuff", {what = 9})
	mats.cloth_flat = mats.paper
	mats.pages = shader("stuff", {what = 10})
	mats.curtain = shader("stuff", {what = 11})
	mats.blue = shader("stuff", {what = 12})
	sun.rotation_degrees = Vector3(-37, -46, 0)
	sun.light_color = Color(1.0, 0.925, 0.81)
	sun.light_energy = 1.55
	sun.shadow_blur = 1.6
	var sky := Sky.new()
	sky.sky_material = shader("sky")
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.84, 0.86)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/out/spots.json"))
	nozzle = Vector3(s.nozzle[0], s.nozzle[1], s.nozzle[2])
	my_nozzle = Vector3(s.my_nozzle[0], s.my_nozzle[1], s.my_nozzle[2])
	room()
	toy("crew", crew)
	toy("play", play)
	toy("hands", hands)
	for f: String in ["truck", "shed", "house", "green", "things", "room"]:
		if FileAccess.file_exists("%s/out/%s.glb" % [dir, f]):
			toy(f)


func room() -> void:
	plane(Vector2(90, 90), Vector3(0, -0.12, -5), Vector3.ZERO, shader("room", {what = 0}))
	plane(Vector2(90, 60), Vector3(0, 30, -31), Vector3(90, 0, 0), shader("room", {what = 1}))
	plane(Vector2(90, 60), Vector3(-27, 30, -5), Vector3(90, 90, 0), shader("room", {what = 1}))
	plane(Vector2(90, 60), Vector3(30, 30, -5), Vector3(90, -90, 0), shader("room", {what = 1}))
	plane(Vector2(19, 20), Vector3(-26.93, 16, -17.5), Vector3(90, 90, 0), shader("room", {what = 3}))
	var drawing := plane(Vector2(8, 6), Vector3(-19.6, 13.5, -30.8), Vector3(90, 0, 0), shader("room", {what = 4}))
	drawing.rotation_degrees.z = -4.0
	# the sun comes through a window: bars and wall in front of it, only their shadow is seen
	var holder := Node3D.new()
	holder.position = Vector3(-0.5, 0, -6.5) + sun.basis.z * 26.0
	holder.basis = sun.basis
	add_child(holder)
	for b: Array in [[Vector2(-42, 0), Vector2(20, 90)], [Vector2(29, 0), Vector2(20, 90)], [Vector2(0, 37), Vector2(90, 20)], [Vector2(0, -25), Vector2(90, 20)], [Vector2(8.4, 0), Vector2(1.0, 60)], [Vector2(-10.5, 0), Vector2(1.6, 60)], [Vector2(-21, 0), Vector2(1.0, 60)], [Vector2(0, 8.6), Vector2(60, 0.8)], [Vector2(0, 17.5), Vector2(60, 0.8)], [Vector2(0, -7.6), Vector2(60, 0.8)]]:
		var m := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(b[1].x, b[1].y, 0.1)
		m.mesh = q
		m.position = Vector3(b[0].x, b[0].y, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		holder.add_child(m)
	plane(Vector2(29, 32), Vector3(-0.5, 0, -9), Vector3.ZERO, shader("room", {what = 2}))
