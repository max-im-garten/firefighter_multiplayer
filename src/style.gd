extends Node
## The art styles. The level is the same in all of them; a style decides about materials, flames, water, smoke, sky, light and font.
## Every model part goes through dress(), so the style can change while you play (F4).

signal changed

enum { TOY, PIXEL, COMIC, CARD, REAL }

const NAMES: Array[String] = ["Toy Box", "Pixel Storybook", "Comic", "Cardboard", "Real Fire"]
const ABOUT: Array[String] = [
	"Shiny plastic toys on a sunny day.",
	"The colours and big pixels of \"Drop Everything!\", now in 3D.",
	"Ink lines, dots and sound words.",
	"A stage made of painted boxes, paper flames and paper water.",
	"A toy world, but fire, smoke and water look real.",
]
const FONTS: Array[String] = ["fredoka-latin-600-normal", "pixelify-sans-latin-700-normal", "bangers-latin-400-normal", "patrick-hand-latin-400-normal", "fredoka-latin-600-normal"]
const KINDS: Dictionary = {solid = 0, grass = 1, glow = 2, cloth = 3, metal = 4, burn = 5, road = 6, skin = 7}

var cur: int = TOY
var extra: bool = false ## realistic fire and water in the other styles, too
var sun: DirectionalLight3D
var env: Environment
var _screen: ColorRect
var _surface: Array[Shader] = []
var _ink: ShaderMaterial
var _cache: Dictionary = {}
var _fonts: Array[Font] = []
var _fx: Dictionary = {}
var _noise: Texture2D


func _ready() -> void:
	for n: String in ["toy", "pixel", "comic", "card", "toy"]:
		_surface.append(load("res://shaders/%s.gdshader" % n))
	_ink = ShaderMaterial.new()
	_ink.shader = load("res://shaders/ink.gdshader")
	for f: String in FONTS:
		_fonts.append(load("res://assets/fonts/%s.woff2" % f))
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky.sky_material = _shader("sky")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)
	var layer := CanvasLayer.new()
	layer.layer = -1
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.material = _shader("screen_pixel")
	var cols: PackedVector3Array = []
	for c: Color in Pal.ALL:
		cols.append(Vector3(c.r, c.g, c.b))
	var n: int = cols.size()
	cols.resize(40)
	_screen.material.set_shader_parameter("pal", cols)
	_screen.material.set_shader_parameter("count", n)
	layer.add_child(_screen)
	add_child(layer)
	_apply()


func _shader(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % file)
	return m


## Are fire, smoke and water realistic at the moment?
func real() -> bool:
	return extra or cur == REAL


## Cloudy noise for everything that is realistic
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


func font() -> Font:
	return _fonts[cur]


func use(style: int) -> void:
	cur = posmod(style, NAMES.size())
	_apply()
	for n: Node in get_tree().get_nodes_in_group("styled"):
		_paint(n)
	for n: Node in get_tree().get_nodes_in_group("only"):
		n.visible = _fits(n.get_meta("only"))
	changed.emit()


func _apply() -> void:
	env.sky.sky_material.set_shader_parameter("look", cur)
	_screen.visible = cur == PIXEL
	env.glow_enabled = cur == TOY or real()
	env.glow_intensity = 0.7 if real() else 0.5
	env.glow_hdr_threshold = 0.95 if real() else 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = cur == TOY or cur == CARD or cur == REAL
	env.adjustment_saturation = 1.12 if cur == TOY else 0.98
	env.fog_enabled = cur != COMIC
	env.fog_density = 0.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 170.0
	env.fog_sky_affect = 0.0
	match cur:
		TOY:
			_light(Vector3(-52, 38, 0), Color("fff1d6"), 1.35, Color("a9c9ee"), 0.62, Color("bfe3f7"))
		PIXEL:
			_light(Vector3(-26, 58, 0), Color("ffb884"), 1.5, Color("9c8bd0"), 1.0, Color("5c2436"))
		COMIC:
			_light(Vector3(-48, 40, 0), Color.WHITE, 1.0, Color("a7a3d8"), 0.72, Color("bfe3f7"))
		REAL:
			_light(Vector3(-20, 126, 0), Color("ffc58c"), 1.25, Color("8ea6c8"), 0.62, Color("a99a90"))
		CARD:
			_light(Vector3(-58, -32, 0), Color("fff0d8"), 1.3, Color("d8cbb8"), 0.55, Color("a9c6c8"))


func _light(angle: Vector3, color: Color, energy: float, ambient: Color, amb_energy: float, fog: Color) -> void:
	sun.rotation_degrees = angle
	sun.light_color = color
	sun.light_energy = energy
	sun.shadow_blur = 0.2 if cur == COMIC or cur == PIXEL else 1.6
	env.ambient_light_color = ambient
	env.ambient_light_energy = amb_energy
	env.fog_light_color = fog


## Gives a mesh its material and remembers colour and kind for the next change of style
func dress(m: GeometryInstance3D, color: Color, kind: String = "solid") -> void:
	m.set_meta("color", color)
	m.set_meta("kind", kind)
	m.add_to_group("styled")
	_paint(m)


func recolor(m: GeometryInstance3D, color: Color) -> void:
	m.set_meta("color", color)
	_paint(m)


## Only visible in these styles
func only(n: Node3D, styles: Array) -> Node3D:
	n.set_meta("only", styles)
	n.add_to_group("only")
	n.visible = _fits(styles)
	return n


## The realistic look uses the models of the toy box
func _fits(styles: Array) -> bool:
	return cur in styles or (cur == REAL and TOY in styles)


func _paint(m: GeometryInstance3D) -> void:
	var kind: String = m.get_meta("kind")
	var color: Color = m.get_meta("color")
	if kind == "burn": # things that burn change on their own, so each has its own material
		var old: ShaderMaterial = m.material_override
		var mat: ShaderMaterial = _make(color, kind)
		if old:
			for p: String in ["char_", "wet", "ember"]:
				mat.set_shader_parameter(p, old.get_shader_parameter(p))
		m.material_override = mat
		return
	var key: String = "%d %s %s" % [cur, kind, color.to_html()]
	if not _cache.has(key):
		_cache[key] = _make(color, kind)
	m.material_override = _cache[key]


func _make(color: Color, kind: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _surface[cur]
	mat.set_shader_parameter("col", tint(color, kind))
	mat.set_shader_parameter("kind", KINDS[kind])
	mat.set_shader_parameter("char_", 0.0)
	mat.set_shader_parameter("wet", 0.0)
	mat.set_shader_parameter("ember", 0.0)
	if cur == COMIC and kind != "grass" and kind != "road":
		mat.next_pass = _ink
	return mat


func tint(c: Color, _kind: String) -> Color:
	match cur:
		TOY:
			return Color.from_hsv(c.h, minf(1.0, c.s * 1.08), minf(1.0, c.v * 1.04))
		COMIC:
			return Color.from_hsv(c.h, minf(1.0, c.s * 1.15), minf(1.0, c.v * 1.12))
		CARD:
			return Color.from_hsv(c.h, c.s * 0.78, minf(1.0, c.v * 1.02))
		REAL:
			return Color.from_hsv(c.h, c.s * 0.80, c.v * 0.90)
	return c


## Material for flames, puffs (smoke, steam, splashes) and water. what: "flame", "puff", "water"
func fx(what: String) -> ShaderMaterial:
	var key: String = "%d %s %s" % [cur, what, real()]
	if real():
		if not _fx.has(key):
			var r: ShaderMaterial = _shader(what if what in ["haze", "puddle"] else what + "_real")
			r.set_shader_parameter("noise_tex", noise())
			r.set_shader_parameter("sun_dir", sun.basis.z)
			r.set_shader_parameter("sun_color", sun.light_color)
			r.set_shader_parameter("sky_color", env.ambient_light_color.lerp(env.fog_light_color, 0.4))
			r.render_priority = {haze = -3, puddle = -2, flame = -1, water = 1, puff = 2}[what] # drawn in this order
			_fx[key] = r
		return _fx[key]
	if not _fx.has(key):
		var m: ShaderMaterial = _shader(what)
		m.set_shader_parameter("look", cur)
		if cur == COMIC:
			m.next_pass = _ink
		_fx[key] = m
	return _fx[key]


func flame_mesh() -> Mesh:
	if real():
		return _card_mesh(1.15, 1.0, 1)
	match cur:
		TOY:
			return Geo.lathe([Vector2(0.0, 0.0), Vector2(0.24, 0.08), Vector2(0.33, 0.3), Vector2(0.27, 0.62), Vector2(0.15, 1.02), Vector2(0.05, 1.4), Vector2(0.0, 1.6)], 9)
		PIXEL:
			return _card_mesh(1.25, 1.5, 1)
		COMIC:
			return Geo.lathe([Vector2(0.0, 0.0), Vector2(0.30, 0.12), Vector2(0.33, 0.36), Vector2(0.18, 0.85), Vector2(0.0, 1.6)], 6)
	return _card_mesh(1.0, 1.4, 2)


func puff_mesh() -> Mesh:
	if real() or cur == PIXEL or cur == CARD:
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		return q
	return Geo.plain(Geo.ball(1.0, 8 if cur == COMIC else 10))


func drop_mesh() -> Mesh:
	if real():
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		return q
	match cur:
		TOY:
			return Geo.lathe([Vector2(0.0, -0.5), Vector2(0.6, -0.25), Vector2(0.6, 0.2), Vector2(0.0, 0.5)], 6)
		PIXEL:
			return Geo.box(Vector3(1.0, 1.0, 1.0), 0.0)
		COMIC:
			return Geo.lathe([Vector2(0.0, -0.5), Vector2(0.7, -0.2), Vector2(0.5, 0.2), Vector2(0.0, 0.5)], 5)
	return Geo.box(Vector3(1.5, 1.0, 0.12), 0.0)


## Upright pictures that cross each other
func _card_mesh(w: float, h: float, planes: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 5
	for p in planes:
		var d := Vector3(cos(PI * p / planes), 0, sin(PI * p / planes)) * w * 0.5
		for r in rows:
			var y0: float = float(r) / rows
			var y1: float = float(r + 1) / rows
			for q: Array in [[-1, y0], [-1, y1], [1, y1], [-1, y0], [1, y1], [1, y0]]:
				st.set_normal(d.cross(Vector3.UP).normalized())
				st.set_uv(Vector2(q[0] * 0.5 + 0.5, q[1]))
				st.add_vertex(d * q[0] + Vector3.UP * q[1] * h)
	return st.commit()
