extends MockWorld
## Folded-paper diorama: an autumn evening in a mountain village.

var _mat := StandardMaterial3D.new()
var _glow := StandardMaterial3D.new()


func build() -> void:
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.95
	_mat.metallic_specular = 0.15
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.albedo_color = Color(1.5, 1.5, 1.5)

	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/out/meta.json"))
	nozzle = Vector3(meta.nozzle[0], meta.nozzle[1], meta.nozzle[2])

	for f: String in ["ground", "scene", "truck"]:
		_add(f, self)
	_add("play", play)
	_add("crew", crew)
	_add("hands", hands)
	_add("far", self, false)

	var sky_shader := Shader.new()
	sky_shader.code = """
shader_type sky;
uniform vec3 sun_dir;
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 low = vec3(0.98, 0.69, 0.52);
	vec3 mid = vec3(0.72, 0.60, 0.74);
	vec3 top = vec3(0.30, 0.38, 0.66);
	vec3 c = mix(low, mid, smoothstep(0.02, 0.20, h));
	c = mix(c, top, smoothstep(0.18, 0.55, h));
	COLOR = c;
}
"""
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = sky_shader
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.52, 0.86)
	env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.5

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.82, 0.62, 0.66)
	env.fog_depth_begin = 16.0
	env.fog_depth_end = 300.0
	env.fog_depth_curve = 0.65
	env.fog_density = 0.92
	env.fog_sky_affect = 0.0

	sun.light_color = Color(1.0, 0.8, 0.55)
	sun.light_energy = 1.55
	sun.rotation_degrees = Vector3(-24, -38, 0)
	sun.shadow_blur = 0.6

	# cool light from the other side, so that the shaded facets still differ
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.5, 0.55, 1.0)
	fill.light_energy = 0.4
	fill.light_specular = 0.0
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	fill.rotation_degrees = Vector3(-18, 70, 0)
	add_child(fill)


func _add(file: String, parent: Node3D, shadows: bool = true) -> void:
	var n: Node3D = put(file, Vector3.ZERO, 0.0, 1.0, parent)
	each_mesh(n, func(m: MeshInstance3D) -> void:
		for i in m.mesh.get_surface_count():
			var name: String = m.mesh.surface_get_material(i).resource_name
			m.set_surface_override_material(i, _glow if name.begins_with("glow") else _mat)
		if not shadows:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
