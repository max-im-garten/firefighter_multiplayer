extends MockWorld
## Realistic: real proportions, real gear, thrown-on clothes, pictures for every surface. See make.py and tex.py

const TRUCK := Vector3(-7.3, 0, -6.6)
var mats: Dictionary = {}

func pic(n: String, mips: bool = true) -> Texture2D:
	var i := Image.load_from_file(ProjectSettings.globalize_path("%s/out/tex/%s.png" % [dir, n]))
	if mips:
		i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

## what: pictures (without _a/_n), then every number of surf.gdshader that is different
func surface(name_: String, what: String, p: Dictionary) -> void:
	var m := ShaderMaterial.new()
	m.shader = load(dir + "/surf.gdshader")
	for k: String in ["a", "n"]:
		var key: String = what + "_" + k
		if not mats.has(key):
			mats[key] = pic(key)
		m.set_shader_parameter(k + "_tex", mats[key])
	if not mats.has("grunge"):
		mats.grunge = pic("grunge")
	m.set_shader_parameter("grunge", mats.grunge)
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	mats[name_] = m

func surfaces() -> void:
	surface("cloth", "cloth", {size = 0.42, bump = 0.75, rough = 0.86, spec = 0.35, mode = 1, dirt = 0.4, dirt_size = 1.7, dirt_color = Color("3a3226")})
	surface("cloth_plain", "cloth", {size = 0.35, bump = 0.5, rough = 0.86, spec = 0.35, dirt = 0.4, dirt_size = 0.9, dirt_color = Color("2b241b")})
	surface("tshirt", "cloth", {size = 0.7, bump = 0.35, tone = 0.5, rough = 0.95, spec = 0.2, dirt = 0.28, dirt_size = 0.8, dirt_color = Color("6a6152")})
	surface("knit", "cloth", {size = 0.16, bump = 0.8, rough = 0.95, spec = 0.2})
	surface("leather", "leather", {size = 0.20, bump = 0.8, rough = 0.68, rough_var = 0.45, dirt = 0.22, dirt_size = 0.45, dirt_color = Color("2a2119")})
	surface("rubber", "leather", {size = 0.3, bump = 0.25, tone = 0.6, rough = 0.6})
	surface("plastic", "metal", {size = 0.4, bump = 0.4, rough = 0.42})
	surface("webbing", "cloth", {size = 0.10, bump = 0.4, rough = 0.8})
	surface("steel", "metal", {size = 0.5, bump = 0.5, rough = 0.32, metal = 0.9})
	surface("shell", "metal", {size = 0.6, bump = 0.12, rough = 0.28, dirt = 0.35, dirt_size = 0.7, coat = 0.6, dirt_color = Color("3a3227")})
	surface("reflex", "metal", {size = 0.3, bump = 0.2, rough = 0.38, metal = 0.25, dirt = 0.25})
	surface("vinyl", "metal", {size = 0.6, bump = 0.1, tone = 0.4, rough = 0.25})
	surface("visor_gold", "metal", {size = 0.7, bump = 0.05, tone = 0.2, rough = 0.07, metal = 1.0, rough_var = 0.12, tint = Color("ffcf7a")})
	surface("visor_dark", "metal", {size = 0.7, bump = 0.05, tone = 0.2, rough = 0.12, metal = 0.0, spec = 0.35, rough_var = 0.12, tint = Color("14181c")})
	surface("skin", "leather", {size = 0.5, bump = 0.12, tone = 0.4, rough = 0.6})
	surface("anodized", "metal", {size = 0.4, bump = 0.3, rough = 0.34, metal = 0.55})
	surface("hose", "cloth", {size = 0.09, bump = 0.5, rough = 0.85, dirt = 0.6, dirt_size = 0.8})
	surface("glaze", "metal", {size = 0.7, bump = 0.05, tone = 0.2, rough = 0.12, rough_var = 0.1})
	surface("varnish", "wood", {size = 0.4, bump = 0.3, rough = 0.4})
	surface("coffee", "metal", {size = 0.7, bump = 0.05, tone = 0.1, rough = 0.06, rough_var = 0.05})
	surface("sausage", "leather", {size = 0.12, bump = 0.4, tone = 0.5, rough = 0.25, rough_var = 0.2})
	surface("visor_clear", "metal", {size = 0.7, bump = 0.05, tone = 0.2, rough = 0.06, rough_var = 0.1, tint = Color("2b3136"), spec = 0.8})
	var mud := {dirt = 0.06, dirt_size = 2.2, dirt_color = Color("4a4030")}
	surface("paint", "metal", {size = 1.6, bump = 0.05, tone = 0.5, rough = 0.5, rough_var = 0.15, spec = 0.3, coat = 0.8, mud_height = 0.75}.merged(mud))
	surface("paintplain", "metal", {size = 1.0, bump = 0.05, tone = 0.5, rough = 0.35, coat = 0.8})
	surface("glass", "metal", {size = 1.5, bump = 0.02, tone = 0.0, rough = 0.04, rough_var = 0.05, spec = 0.4, tint = Color("6a747c"), dirt = 0.12, dirt_size = 1.4, dirt_color = Color("8a8272")})
	surface("mirror", "metal", {tone = 0.0, bump = 0.0, rough = 0.03, rough_var = 0.0, metal = 1.0})
	surface("blackpl", "metal", {size = 0.6, bump = 0.3, rough = 0.55, mud_height = 0.7}.merged(mud))
	surface("chrome", "metal", {glow = 0.06, size = 0.8, bump = 0.05, tone = 0.2, rough = 0.08, rough_var = 0.05, metal = 1.0})
	surface("alu", "metal", {size = 0.7, bump = 0.25, rough = 0.42, metal = 0.75}.merged(mud))
	surface("rim", "metal", {size = 0.7, bump = 0.2, rough = 0.38, metal = 0.7, dirt = 0.9, dirt_size = 0.7, dirt_color = Color("3b3329")})
	surface("checker", "metal", {size = 0.3, bump = 1.0, rough = 0.5, metal = 0.6}.merged(mud))
	surface("tyre", "leather", {size = 0.4, bump = 0.4, rough = 0.85, mud_height = 0.9, dirt = 0.5, dirt_color = Color("5a4c38")})
	surface("reflexw", "metal", {size = 0.6, bump = 0.1, tone = 0.4, rough = 0.4, mud_height = 0.8}.merged(mud))
	surface("yellowrail", "metal", {rough = 0.4})
	surface("blue", "metal", {tone = 0.0, bump = 0.0, rough = 0.1, coat = 1.0, glow = 0.9})
	surface("amber", "metal", {tone = 0.0, bump = 0.0, rough = 0.15, coat = 1.0, glow = 0.25})
	surface("lampon", "metal", {tone = 0.0, bump = 0.0, rough = 0.2, glow = 1.0})
	surface("wood", "wood", {mode = 2, bump = 1.1, rough = 0.85})
	mats["char_a"] = pic("char_a")
	mats["char_n"] = pic("char_n")
	mats.wood.set_shader_parameter("ca_tex", mats["char_a"])
	mats.wood.set_shader_parameter("cn_tex", mats["char_n"])
	surface("rusty", "rust", {size = 0.4, bump = 0.8, rough = 0.75, metal = 0.35})
	surface("iron", "metal", {size = 1.3, bump = 0.5, rough = 0.55, metal = 0.35, dirt = 0.7, dirt_size = 1.6, dirt_color = Color("5c3018"), streaks = 0.5})
	surface("castiron", "leather", {size = 0.3, bump = 0.35, tone = 0.5, rough = 0.45, coat = 0.5, dirt = 0.6, dirt_size = 0.8, dirt_color = Color("3a2a1c"), mud_height = 0.25})
	surface("enamel", "metal", {size = 0.7, bump = 0.05, tone = 0.4, rough = 0.2, coat = 1.0, dirt = 0.5})
	surface("clayware", "metal", {size = 0.4, bump = 0.4, rough = 0.5, dirt = 0.6, dirt_size = 0.5, dirt_color = Color("3b352a")})
	surface("bark", "bark", {size = 0.6, bump = 1.2, rough = 0.95})
	surface("plaster", "plaster", {size = 1.4, bump = 0.6, rough = 0.92, dirt = 0.15, dirt_size = 5.0, dirt_color = Color("8d8575"), streaks = 0.18, mud_height = 0.5})
	surface("tiles", "tiles", {size = 1.7, bump = 0.5, rough = 0.85, dirt = 0.45, dirt_size = 4.0, dirt_color = Color("3d3a2e")})
	surface("brick", "tiles", {size = 0.8, bump = 0.8, rough = 0.9})
	leafy("leaves", "leaves", 0.36, Color(1.0, 1.04, 0.98))
	mats.leaves.set_shader_parameter("shine", 0.9)
	leafy("grass", "grass", 0.36, Color(0.98, 0.95, 0.90))
	mats.grass.set_shader_parameter("boost", 0.12)
	leafy("far", "far", 0.5, Color(0.9, 0.95, 0.9))
	surface("lamp", "metal", {rough = 0.2, glow = 0.5})

## Gives a loaded model our own surfaces, chosen by the material names from Blender
func glass() -> void:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.55, 0.62, 0.66, 0.16)
	g.roughness = 0.05
	g.metallic_specular = 0.9
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats["visor_glass"] = g
	var h: StandardMaterial3D = g.duplicate()
	h.albedo_color = Color(0.9, 0.95, 1.0, 0.10)
	mats["clear"] = h

func skin(n: Node3D) -> Node3D:
	each_mesh(n, func(m: MeshInstance3D) -> void:
		for i in m.mesh.get_surface_count():
			var old: Material = m.mesh.surface_get_material(i)
			var k: String = old.resource_name if old else ""
			if mats.has(k):
				m.set_surface_override_material(i, mats[k])
			else:
				printerr("res:// no surface called ", k))
	return n

func light() -> void:
	sun.rotation_degrees = Vector3(-30, 38, 0)
	sun.light_color = Color("ffe2bd")
	sun.light_energy = 1.7
	sun.shadow_blur = 1.3
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.9
	sun.directional_shadow_max_distance = 32.0
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(dir + "/out/tex/sky.f16"))
	var sm := ShaderMaterial.new()
	sm.shader = load(dir + "/sky.gdshader")
	sm.set_shader_parameter("tex", ImageTexture.create_from_image(Image.create_from_data(2048, 1024, false, Image.FORMAT_RGBAH, raw)))
	sm.set_shader_parameter("power", 1.05)
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sm
	env.sky.radiance_size = Sky.RADIANCE_SIZE_512
	env.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("a9b9cf")
	env.ambient_light_energy = 1.25
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.tonemap_exposure = 1.12
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 0.55
	env.fog_depth_begin = 14.0
	env.fog_depth_end = 170.0
	env.fog_depth_curve = 0.9
	env.fog_light_color = Color("b9c4cc")
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.1

func leafy(n: String, file: String, cut: float, tint: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = load(dir + "/leaf.gdshader")
	m.set_shader_parameter("tex", pic(file))
	m.set_shader_parameter("cut", cut)
	m.set_shader_parameter("tint", tint)
	mats[n] = m

## height of the land: flat in the yard, hills far away
func land(x: float, z: float) -> float:
	var r: float = Vector2(x, z + 4.0).length()
	return smoothstep(27.0, 120.0, r) * (5.0 + 6.5 * sin(x * 0.031 + 1.2) * cos(z * 0.024) + 3.0 * sin(x * 0.07 + z * 0.05))

func ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 56
	var at := func(i: int) -> float:
		var t: float = 2.0 * i / n - 1.0
		return signf(t) * (absf(t) * 26.0 + pow(absf(t), 4.0) * 150.0)
	for j in n + 1:
		for i in n + 1:
			var x: float = at.call(i)
			var z: float = at.call(j)
			st.set_normal(Vector3(land(x - 1, z) - land(x + 1, z), 2.0, land(x, z - 1) - land(x, z + 1)).normalized())
			st.add_vertex(Vector3(x, land(x, z), z))
	for j in n:
		for i in n:
			var k: int = j * (n + 1) + i
			for q: int in [k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1]:
				st.add_index(q)
	var g := MeshInstance3D.new()
	g.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load(dir + "/ground.gdshader")
	m.set_shader_parameter("map", pic("ground"))
	m.set_shader_parameter("grunge", mats.grunge)
	for k: Array in [["l", "lawn"], ["g", "gravel"], ["s", "soil"]]:
		m.set_shader_parameter(k[0] + "a", pic(k[1] + "_a"))
		m.set_shader_parameter(k[0] + "n", pic(k[1] + "_n"))
	g.material_override = m
	add_child(g)

## one card (or several crossed ones) for grass and far trees. part = which quarter of the picture
func cards(count: int, part: int, w: float, h: float, up: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in count:
		var a: float = PI * c / count + 0.3 * part
		var d := Vector3(cos(a), 0, sin(a)) * w * 0.5
		var u: float = part * 0.25
		var i: int = c * 4
		for p: Array in [[-d, Vector2(u, 1)], [d, Vector2(u + 0.25, 1)], [d + Vector3(0, h, 0), Vector2(u + 0.25, 0)], [-d + Vector3(0, h, 0), Vector2(u, 0)]]:
			st.set_normal((Vector3.UP * up + p[0].normalized() * (1.0 - up)).normalized())
			st.set_uv(p[1])
			st.set_color(Color.WHITE)
			st.add_vertex(p[0])
		for q: int in [0, 1, 2, 0, 2, 3]:
			st.add_index(i + q)
	return st.commit()

func plants() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var map := Image.load_from_file(ProjectSettings.globalize_path(dir + "/out/tex/ground.png"))
	var spots: Array = [[], [], [], []]
	var tints: Array = [[], [], [], []]
	var to_truck := Transform3D(Basis(Vector3.UP, deg_to_rad(35)), TRUCK).affine_inverse()
	for i in 31000:
		var x: float = r.randf_range(-20, 15)
		var z: float = r.randf_range(-22, 8)
		if i % 3 == 0:
			x = r.randf_range(-7, 9)
			z = r.randf_range(-8, 3)
		var m: Color = map.get_pixel(int((x / 64.0 + 0.5) * 1024), int((z / 64.0 + 0.5) * 1024))
		var bare: float = maxf(m.r, m.g) + r.randf_range(-0.2, 0.2)
		var t: Vector3 = to_truck * Vector3(x, 0, z)
		if bare > 0.42 or (absf(x) < 3.1 and z > -11.6 and z < -6.4) or (absf(t.x) < 1.2 and absf(t.z) < 3.4) or (x > 4.7 and x < 12.3 and z < -20):
			continue
		var wild: float = maxf(smoothstep(-14.5, -17.0, z), smoothstep(0.12, 0.34, bare) * 0.55) # not cut along the fence and at the edges
		if minf(absf(absf(x) - 3.2), 9.0) < 0.35 and z > -12 and z < -6.4:
			wild = 0.8
		if Vector2(x - 4.6, z + 1.6).length() < 0.4 or Vector2(x - 3.85, z + 7.3).length() < 0.6:
			wild = 0.9
		var high: bool = r.randf() < wild * 0.75 + 0.015
		var k: int = r.randi() % 2 + (2 if high else 0)
		var tall: float = r.randf_range(0.20, 0.42) if high else r.randf_range(0.09, 0.15)
		var wide: float = tall * 1.3 if high else r.randf_range(0.24, 0.40)
		if m.a > 0.45:
			tall *= 0.6
		spots[k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_euler(Vector3(r.randf_range(-0.18, 0.18), 0, 0)) * Basis.from_scale(Vector3(wide, tall, wide)), Vector3(x, -0.01, z)))
		var big: float = sin(x * 0.9 + sin(z * 0.7) * 2.0) * sin(z * 0.8 + 1.0) # patches
		var c := Color(1.0 + 0.16 * big + r.randf_range(-0.08, 0.14), 1.0, 0.92 + r.randf_range(-0.1, 0.1)) * r.randf_range(0.70, 0.95)
		tints[k].append(c * (1.0 - 0.85 * smoothstep(0.35, 0.7, m.a)))
	var sum: int = 0
	for k in 4:
		var places: Array[Transform3D] = []
		places.assign(spots[k])
		sum += places.size()
		many(cards(1 if k < 2 else 2, k, 1.0, 1.0, 0.92), places, mats.grass, PackedColorArray(tints[k])).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	print("print: tufts ", sum)
	# woods at the horizon
	for k in 4:
		var places: Array[Transform3D] = []
		var col: PackedColorArray = []
		for i in 90:
			var a: float = r.randf_range(-2.6, 2.6) + PI * 0.0
			var d: float = r.randf_range(38, 62) if i % 3 else r.randf_range(62, 120)
			var x: float = sin(a) * d
			var z: float = -cos(a) * d - 4.0
			var s: float = r.randf_range(6.5, 11.0)
			places.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(x, land(x, z) - 0.3, z)))
			var b: float = r.randf_range(0.7, 1.05)
			col.append(Color(b * r.randf_range(0.9, 1.15), b, b * 0.9))
		many(cards(2, k, 1.0, 1.0, 0.45), places, mats.far, col)

func build() -> void:
	light()
	surfaces()
	glass()
	ground()
	plants()
	skin(put("chief", Vector3(-0.62, 0, -1.45), 10, 1, crew))
	skin(put("lanky", Vector3(0.66, 0, -1.75), -8, 1, crew))
	var a: Node3D = skin(put("nozzleman", Vector3(-2.2, 0, -3.4), 171, 1, play))
	var t: PackedFloat64Array = FileAccess.get_file_as_string(ProjectSettings.globalize_path(dir + "/out/nozzle.txt")).split_floats(" ")
	nozzle = a.transform * Vector3(t[0], t[2], -t[1])
	skin(put("cook", Vector3(3.7, 0, -3.6), 213, 1, play))
	skin(put("truck", TRUCK, 35))
	skin(put("shed"))
	skin(put("props"))
	skin(put("fence"))
	skin(put("house", Vector3(8.5, 0, -20), -14))
	var trees: Array[Node3D] = [skin(put("tree1", Vector3(-5.6, 0, -19.5), 0, 1.0)), skin(put("tree2", Vector3(3.6, 0, -20.5), 40, 1.05))]
	for p: Array in [[0, -13.0, -17.5, 80, 1.1], [1, -9.4, -21.0, 200, 1.15], [0, 17.5, -17.5, 150, 1.0], [1, 13.6, -21.5, 300, 1.2], [1, -16.5, -8.5, 20, 1.1]]:
		var c: Node3D = trees[p[0]].duplicate()
		c.position = Vector3(p[1], 0, p[2])
		c.rotation_degrees.y = p[3]
		c.scale = Vector3.ONE * p[4]
		add_child(c)
	var h: Node3D = skin(put("hedge"))
	for i in 9:
		var c: Node3D = h.duplicate()
		c.position = Vector3(12.4 + sin(i * 2.0) * 0.05, 0, -15.4 + i * 1.0)
		c.rotation_degrees.y = 90 + 180 * (i % 2)
		add_child(c)
	h.position = Vector3(12.4, 0, -16.4)
	h.rotation_degrees.y = 90
	skin(put("hands", Vector3.ZERO, 0, 1, hands))
	if "--look=crew" in OS.get_cmdline_user_args(): # close checks of the portrait people with a free camera
		for c: Node in crew.get_children():
			c.reparent(self)
	var tri: int = 0
	for m: Node in find_children("*", "GeometryInstance3D", true, false) + hands.find_children("*", "GeometryInstance3D", true, false):
		var me: Mesh = m.mesh if m is MeshInstance3D else m.multimesh.mesh
		var cnt: int = 0
		for i in me.get_surface_count():
			cnt += (me.surface_get_array_index_len(i) if me.surface_get_array_index_len(i) else me.surface_get_array_len(i)) / 3
		tri += cnt * (1 if m is MeshInstance3D else m.multimesh.instance_count)
	print("print: triangles in the whole scene ", tri)
