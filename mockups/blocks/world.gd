extends MockWorld
## "blocks": everything is built of little cubes; a small town on a late summer evening.

const GLOW := """
shader_type spatial;
render_mode unshaded;
uniform float power = 1.25;
void fragment() { ALBEDO = COLOR.rgb * power; }
"""

const SKY := """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;
uniform vec3 c0 : source_color; uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform vec3 c3 : source_color; uniform vec3 c4 : source_color; uniform vec3 c5 : source_color;
varying vec3 dir;
void vertex() { dir = VERTEX; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 d = normalize(dir);
	vec2 a = vec2(atan(d.x, -d.z), asin(d.y)) / 0.0105; // sky pixels
	vec2 p = floor(a);
	float e = (p.y + 0.5) * 0.0105;
	// bands of colour with a chequered step between them
	float t = clamp(e / 0.62, 0.0, 1.0);
	float x = pow(t, 0.75) * 9.0;
	float i = floor(x); float f = fract(x);
	float chk = mod(p.x + p.y, 2.0);
	if (f > 0.72 && chk > 0.5) i += 1.0;
	float k = i / 9.0;
	vec3 col = mix(c0, c1, clamp(k * 5.0, 0.0, 1.0));
	col = mix(col, c2, clamp(k * 5.0 - 1.0, 0.0, 1.0));
	col = mix(col, c3, clamp(k * 5.0 - 2.0, 0.0, 1.0));
	col = mix(col, c4, clamp(k * 5.0 - 3.0, 0.0, 1.0));
	col = mix(col, c5, clamp(k * 5.0 - 4.0, 0.0, 1.0));
	// square stars, some with a little cross
	vec2 cell = floor(p / 9.0); vec2 in_c = p - cell * 9.0;
	vec2 at = floor(vec2(h(cell), h(cell + 3.7)) * 6.0) + 1.0;
	float kind = h(cell + 9.1);
	vec2 q = in_c - at;
	if (e > 0.13 && kind < 0.36) {
		if (q == vec2(0.0)) col = mix(col, vec3(1.0, 0.93, 0.75), 0.55 + 0.45 * step(kind, 0.12));
		else if (kind < 0.05 && abs(q.x) + abs(q.y) <= 1.0) col = mix(col, vec3(1.0, 0.8, 0.7), 0.55);
	}
	ALBEDO = col;
}
"""

const GROUND := """
shader_type spatial;
render_mode specular_disabled;
uniform vec3 g0 : source_color; uniform vec3 g1 : source_color; uniform vec3 g2 : source_color; uniform vec3 g3 : source_color;
uniform vec3 s0 : source_color; uniform vec3 s1 : source_color; uniform vec3 s2 : source_color; uniform vec3 mortar : source_color;
uniform vec3 r0 : source_color; uniform vec3 r1 : source_color; uniform vec3 soot : source_color;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 ab = b - a; float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0); return length(p - a - ab * t); }
void fragment() {
	const float S = 0.09;
	vec2 px = floor(wp.xz / S);
	vec2 p = (px + 0.5) * S;
	float v = n(p * 0.7) * 0.7 + n(p * 2.3) * 0.3 + (h(px) - 0.5) * 0.22;
	vec3 col = v < 0.36 ? g0 : (v < 0.55 ? g1 : (v < 0.72 ? g2 : g1));
	if (h(px + 5.0) > 0.975) col = g3;
	// paving in front of the shed and a path to the house
	float path = min(seg(p, vec2(0.3, 2.5), vec2(0.0, -6.3)) - 1.15, seg(p, vec2(0.5, -4.6), vec2(8.3, -17.0)) - 0.75);
	path = min(path, seg(p, vec2(8.3, -17.0), vec2(8.5, -18.2)) - 0.75);
	path += (n(p * 3.0) - 0.5) * 0.35;
	if (path < 0.0) {
		float row = floor(p.y / 0.54);
		vec2 q = vec2(p.x + mod(row, 2.0) * 0.36, p.y);
		vec2 tile = vec2(floor(q.x / 0.72), row);
		vec2 in_t = vec2(q.x - tile.x * 0.72, q.y - row * 0.54);
		float k = h(tile);
		col = k < 0.33 ? s0 : (k < 0.66 ? s1 : mix(s0, s1, 0.5));
		if (in_t.y > 0.45 || in_t.x > 0.63) col = s2;
		if (h(px + 2.0) > 0.93) col = mix(col, s2, 0.6);
		if (in_t.x < S || in_t.y < S) col = mortar;
		else if (path > -0.12 && h(px + 7.0) > 0.5) col = g0;
	}
	// the road the truck stands on
	float road = seg(p, vec2(-6.0, -3.5), vec2(-12.0, -11.0)) - 2.3 + (n(p * 2.0) - 0.5) * 0.4;
	road = min(road, seg(p, vec2(-6.0, -3.5), vec2(-2.0, 6.0)) - 1.9 + (n(p * 2.0) - 0.5) * 0.4);
	if (road < 0.0) {
		col = h(px) < 0.3 ? r0 : r1;
		float row = floor(px.y / 3.0);
		if (mod(px.x + row * 2.0, 4.0) < 1.0 || mod(px.y, 3.0) < 1.0) col = mix(col, r0, 0.7);
	}
	// trampled, burnt ground at the shed
	float burn = length((p - vec2(1.4, -8.6)) * vec2(0.55, 0.45)) + (n(p * 2.5) - 0.5) * 0.8;
	if (burn < 1.0 && h(px + 1.0) > burn * 0.55 - 0.1) col = mix(soot, col, clamp(burn * 0.7 - 0.2, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
"""


func _shader(code: String, params: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = code
	m.shader = s
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


const CLOUD := """
shader_type spatial;
render_mode unshaded;
varying vec3 nw;
void vertex() { nw = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	// lit from below by the sunset: pink bellies, violet tops
	vec3 n = normalize(nw);
	vec3 c = vec3(0.43, 0.11, 0.24);
	if (n.y < -0.5) c = vec3(0.62, 0.17, 0.22);
	else if (n.y > 0.5) c = vec3(0.34, 0.09, 0.25);
	else if (abs(n.z) > 0.5) c = vec3(0.50, 0.14, 0.23);
	ALBEDO = c;
}
"""

var glow: ShaderMaterial


func model(file: String, pos: Vector3 = Vector3.ZERO, yaw: float = 0.0, size: float = 1.0, parent: Node3D = self) -> Node3D:
	var n: Node3D = put(file, pos, yaw, size, parent)
	each_mesh(n, func(m: MeshInstance3D) -> void:
		if String(m.name).begins_with("glow"):
			m.material_override = glow
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	return n


func build() -> void:
	glow = _shader(GLOW)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/out/info.json"))
	var v3 := func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
	nozzle = v3.call(info.nozzle)

	env.background_color = Color("3a2350")
	env.ambient_light_color = Color(0.62, 0.55, 0.86)
	env.ambient_light_energy = 0.78
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.0
	sun.light_color = Color(1.0, 0.8, 0.62)
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-33, 28, 0)

	var sky := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 300.0
	sm.height = 600.0
	sky.mesh = sm
	sky.material_override = _shader(SKY, {c0 = Color("f7a25c"), c1 = Color("e86a5c"), c2 = Color("b5507a"), c3 = Color("7a3a70"), c4 = Color("4a2a5e"), c5 = Color("262044")})
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(240, 240)
	ground.mesh = pm
	ground.material_override = _shader(GROUND, {
		g0 = Color("27564a"), g1 = Color("356e45"), g2 = Color("478545"), g3 = Color("78b04c"),
		s0 = Color("937c82"), s1 = Color("a68c86"), s2 = Color("75606f"), mortar = Color("4a3a54"),
		r0 = Color("453b5a"), r1 = Color("5e5270"), soot = Color("2b1f2e")})
	add_child(ground)

	model("shed", Vector3(0, 0, -9))
	model("truck", Vector3(-7.6, 0, -5.5), 35)
	model("house", Vector3(8.5, 0, -20), -8)
	model("cat", Vector3(9.55, 6.45, -18.5), -14)
	model("hydrant", Vector3(4.6, 0, -1.6), -20)
	model("hose")
	model("bucket", Vector3(-3.55, 0, -5.9), 20)
	model("hills")
	model("moon", Vector3(-52, 54, -100), 26, 1.0)
	var cloud_mat: ShaderMaterial = _shader(CLOUD)
	for c: Array in [[0, -42, 27, -90, 1.5], [1, 6, 34, -95, 1.2], [0, 62, 24, -80, 1.2], [1, -20, 46, -100, 1.6], [0, -85, 30, -40, 1.4], [1, 85, 32, -30, 1.4]]:
		var cl: Node3D = model("cloud%d" % c[0], Vector3(c[1], c[2], c[3]), 0, c[4])
		each_mesh(cl, func(m: MeshInstance3D) -> void:
			m.material_override = cloud_mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	for t: Array in [[0, -6.3, -12.8, 20, 1.0], [1, -10.5, -12.0, 0, 1.15], [2, -4.6, -16.5, 70, 1.1], [1, 2.6, -17.5, 10, 1.3], [0, 14.6, -18.0, 120, 1.05], [2, 12.8, -8.0, 200, 0.95],
			[1, 17.0, -12.5, 30, 1.2], [1, -15.5, -6.0, 50, 1.0], [0, -13.0, -19.0, 160, 1.2], [1, 4.6, -26.0, 0, 1.2], [2, -19.0, -13.0, 0, 1.0], [0, 20.0, -25.0, 40, 1.1]]:
		model("tree%d" % t[0], Vector3(t[1], 0, t[2]), t[3], t[4])

	# picket fence behind the shed and along the sides
	for x in range(-9, 10):
		var px: float = x * 2.0
		if x < 3 or x > 4:
			model("fence", Vector3(px, 0, -14.2), 0)
	for z in 7:
		model("fence", Vector3(13.8, 0, -13.2 + z * 2.0), 90)

	model("bed", Vector3(5.2, 0, 2.2), 24)
	model("bed", Vector3(7.8, 0, -1.2), 24)
	model("gnome", Vector3(3.5, 0, 1.6), 30)
	model("gnome", Vector3(-4.7, 0, -10.6), 30)
	model("bench", Vector3(9.8, 0, -8.2), -60)
	model("wash", Vector3(11.0, 0, -11.4), -35)
	model("lamp", Vector3(-3.4, 0, 2.8), 0)
	model("lamp", Vector3(6.4, 0, -13.2), 0)
	_lamp(Vector3(-3.4, 2.7, 2.8), Color(1.0, 0.82, 0.45), 1.2, 6.0, self)
	_lamp(Vector3(6.4, 2.7, -13.2), Color(1.0, 0.82, 0.45), 1.2, 6.0, self)

	_plants()

	# the two at work
	model("chief_play", v3.call(info.a_pos), info.a_yaw, 1.0, play)
	model("rookie_play", v3.call(info.b_pos), info.b_yaw, 1.0, play)
	# portrait
	model("chief_crew", Vector3(-0.74, 0, -2.6), 14, 1.0, crew)
	model("rookie_crew", Vector3(0.8, 0, -2.9), -13, 1.0, crew)
	model("hands", Vector3.ZERO, 0, 1.0, hands)
	each_mesh(hands, func(m: MeshInstance3D) -> void: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	# warm light of the sunset on the faces, a cool rim from behind
	_lamp(Vector3(-0.3, 1.5, 0.3), Color(1.0, 0.9, 0.82), 1.0, 5.5, crew)
	_lamp(Vector3(1.9, 2.0, -3.8), Color(1.0, 0.55, 0.25), 1.3, 3.0, crew)
	_lamp(Vector3(1.6, 2.4, -2.2), Color(1.0, 0.86, 0.75), 0.7, 3.5, play)
	# windows and lamps shine a little on their surroundings
	_lamp(Vector3(8.6, 1.6, -17.0), Color(1.0, 0.7, 0.35), 1.5, 6.0, self)
	_lamp(Vector3(-5.6, 1.0, -2.6), Color(1.0, 0.8, 0.5), 0.6, 3.5, self)


func _lamp(pos: Vector3, col: Color, energy: float, reach: float, parent: Node3D) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	parent.add_child(l)


## grass tufts and flowers everywhere except on paths, road and in the shed
func _plants() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var places: Array = [[], [], [], []]
	var clear := func(p: Vector2) -> bool:
		if p.x > -3.4 and p.x < 3.4 and p.y < -6.0 and p.y > -11.9:
			return false
		for s: Array in [[Vector2(0.3, 2.5), Vector2(0.0, -6.3), 1.4], [Vector2(0.5, -4.6), Vector2(8.3, -17.0), 1.0], [Vector2(-6, -3.5), Vector2(-12, -11), 2.5], [Vector2(-6, -3.5), Vector2(-2, 6), 2.1]]:
			if Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p) < s[2]:
				return false
		return not (p.x > 4.6 and p.x < 12.4 and p.y < -17.5 and p.y > -22.5)
	for i in 160:
		var p := Vector2(r.randf_range(-16, 16), r.randf_range(-22, 9))
		if not clear.call(p):
			continue
		var k: int = 3 if r.randf() < 0.65 else r.randi() % 3
		var n: int = 1 if k == 3 else 2
		for j in n:
			var q: Vector2 = p + Vector2(r.randf_range(-0.5, 0.5), r.randf_range(-0.5, 0.5)) * float(j > 0)
			if clear.call(q):
				places[k].append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * r.randf_range(0.8, 1.1)), Vector3(q.x, 0, q.y)))
	for k in 4:
		var n: Node3D = put("tuft%d" % k, Vector3.ZERO, 0, 1.0, self)
		var mesh: Mesh = first_mesh(n)
		n.queue_free()
		var list: Array[Transform3D] = []
		list.assign(places[k])
		many(mesh, list)
