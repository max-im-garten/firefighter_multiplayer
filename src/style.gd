extends Node
## The look of the game: a toy world in the late afternoon, with realistic fire, smoke and water.
## Every model part goes through dress(), every effect gets its material from fx().

const KINDS: Dictionary = {solid = 0, grass = 1, glow = 2, cloth = 3, metal = 4, burn = 5, road = 6, skin = 7}
## Effects are drawn in this order
const ORDER: Dictionary = {haze = -3, puddle = -2, flame = -1, water = 1, puff = 2}

var sun: DirectionalLight3D
var env: Environment
var _font: Font = load("res://assets/fonts/fredoka-latin-600-normal.woff2")
var _surface: Shader = load("res://shaders/surface.gdshader")
var _cache: Dictionary = {}
var _fx: Dictionary = {}
var _noise: Texture2D


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky.sky_material = _shader("sky")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8ea6c8")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_density = 0.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 170.0
	env.fog_sky_affect = 0.0
	env.fog_light_color = Color("a99a90")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-20, 126, 0)
	sun.light_color = Color("ffc58c")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)


func _shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	return m


func font() -> Font:
	return _font


## Cloudy noise, the raw material of all effects
func noise() -> Texture2D:
	if not _noise:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.018
		f.fractal_octaves = 5
		f.seed = 7
		var img: Image = f.get_seamless_image(256, 256)
		img.generate_mipmaps()
		_noise = ImageTexture.create_from_image(img)
	return _noise


## Gives a mesh its material
func dress(m: GeometryInstance3D, color: Color, kind: String = "solid") -> void:
	m.set_meta("kind", kind)
	if kind == "burn": # things that burn change on their own, so each has its own material
		m.material_override = _make(color, kind)
		return
	var key: String = "%s %s" % [kind, color.to_html()]
	if not _cache.has(key):
		_cache[key] = _make(color, kind)
	m.material_override = _cache[key]


func recolor(m: GeometryInstance3D, color: Color) -> void:
	dress(m, color, m.get_meta("kind"))


func _make(color: Color, kind: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _surface
	mat.set_shader_parameter("col", Color.from_hsv(color.h, color.s * 0.80, color.v * 0.90))
	mat.set_shader_parameter("kind", KINDS[kind])
	mat.set_shader_parameter("char_", 0.0)
	mat.set_shader_parameter("wet", 0.0)
	mat.set_shader_parameter("ember", 0.0)
	return mat


## Material of an effect: "flame", "puff" (smoke, steam, spray, sparks, ash), "water", "haze" or "puddle"
func fx(what: String) -> ShaderMaterial:
	if not _fx.has(what):
		var m: ShaderMaterial = _shader(what)
		m.set_shader_parameter("noise_tex", noise())
		m.set_shader_parameter("sun_dir", sun.basis.z)
		m.set_shader_parameter("sun_color", sun.light_color)
		m.set_shader_parameter("sky_color", env.ambient_light_color.lerp(env.fog_light_color, 0.4))
		m.render_priority = ORDER[what]
		_fx[what] = m
	return _fx[what]


## A flat picture that turns to the camera in the shader. Flames stand on the ground, the others have their middle at zero
func flame_mesh() -> Mesh:
	var m := PlaneMesh.new()
	m.orientation = PlaneMesh.FACE_Z
	m.size = Vector2(1.15, 1.0)
	m.subdivide_depth = 4
	m.center_offset = Vector3(0, 0.5, 0)
	return m


func picture_mesh() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	return q
