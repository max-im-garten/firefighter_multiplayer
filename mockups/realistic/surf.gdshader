shader_type spatial;
render_mode cull_disabled;
// Nearly everything in the realistic look: a picture for colour and one for bumps, laid on from three sides (no picture seams).
// The colour itself and soft shadows come from the corners of the model (COLOR).
uniform sampler2D a_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D n_tex : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D grunge : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float size = 0.4;        // metres per picture
uniform float bump = 1.0;
uniform float tone = 1.0;        // how much of the colour picture is used
uniform float rough = 0.8;
uniform float rough_var = 0.5;
uniform float metal = 0.0;
uniform float spec = 0.5;
uniform float dirt = 0.0;        // stains
uniform float dirt_size = 1.3;
uniform vec3 dirt_color : source_color = vec3(0.20, 0.17, 0.12);
uniform float mud_height = 0.0;  // splashes from below, up to this height over the ground
uniform float streaks = 0.0;     // rain streaks on walls
uniform int mode = 0;            // 1 = coat with reflecting bands, 2 = uses UV (boards: u along the grain in metres)
uniform float coat = 0.0;        // clear varnish
uniform float glow = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform sampler2D ca_tex : repeat_enable, filter_linear_mipmap_anisotropic; // burnt wood (mode 2)
uniform sampler2D cn_tex : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 op; varying vec3 on; varying vec3 wp; varying mat3 m3; varying float inst;
void vertex() { op = VERTEX; on = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; m3 = mat3(MODEL_MATRIX); inst = INSTANCE_CUSTOM.x; }
void fragment() {
	vec3 n0 = normalize(on); vec3 a; vec3 nr; vec3 n;
	if (mode == 2) {
		a = texture(a_tex, UV).rgb; nr = texture(n_tex, UV).rgb;
		vec3 px = dFdx(op), py = dFdy(op); vec2 ux = dFdx(UV), uy = dFdy(UV); // tangent space from the picture itself
		vec3 r1 = cross(py, n0), r2 = cross(n0, px); float dt = dot(px, r1); vec3 T = r1 * ux.x + r2 * uy.x, B = r1 * ux.y + r2 * uy.y; float s = inversesqrt(max(dot(T, T), dot(B, B)) + 1e-12);
		n = n0 + (T * (nr.r * 2.0 - 1.0) + B * (nr.g * 2.0 - 1.0)) * s * bump * sign(dt);
	} else {
		vec3 w = pow(abs(n0), vec3(4.0)); w /= w.x + w.y + w.z; vec3 q = op / size;
		vec3 nx = texture(n_tex, q.zy).rgb, ny = texture(n_tex, q.xz).rgb, nz = texture(n_tex, q.xy).rgb;
		a = texture(a_tex, q.zy).rgb * w.x + texture(a_tex, q.xz).rgb * w.y + texture(a_tex, q.xy).rgb * w.z;
		nr = nx * w.x + ny * w.y + nz * w.z;
		vec2 dx = nx.rg * 2.0 - 1.0, dy = ny.rg * 2.0 - 1.0, dz = nz.rg * 2.0 - 1.0;
		n = n0 + (vec3(0.0, dx.y, dx.x) * w.x + vec3(dy.x, 0.0, dy.y) * w.y + vec3(dz.xy, 0.0) * w.z) * bump;
	}
	vec3 c = COLOR.rgb * tint * mix(vec3(1.0), a * 2.0, tone); float r = rough + (nr.b * 2.0 - 1.0) * rough_var; float m = metal; float sp = spec; vec3 em = vec3(0.0);
	if (mode == 2) { // UV2: how black, how near to the fire
		float k = smoothstep(0.15, 0.75, UV2.x + (nr.b - 0.5) * 0.4);
		if (k > 0.001) {
			vec3 w = pow(abs(n0), vec3(4.0)); w /= w.x + w.y + w.z; vec3 q = op / 0.55; vec3 h = texture(ca_tex, q.zy).rgb * w.x + texture(ca_tex, q.xz).rgb * w.y + texture(ca_tex, q.xy).rgb * w.z;
			vec2 dx = texture(cn_tex, q.zy).rg * 2.0 - 1.0, dy = texture(cn_tex, q.xz).rg * 2.0 - 1.0, dz = texture(cn_tex, q.xy).rg * 2.0 - 1.0;
			vec3 cn = n0 + (vec3(0.0, dx.y, dx.x) * w.x + vec3(dy.x, 0.0, dy.y) * w.y + vec3(dz.xy, 0.0) * w.z) * 0.55; float shade = clamp(dot(COLOR.rgb, vec3(6.0)), 0.3, 1.0);
			c = mix(c, vec3(0.022, 0.020, 0.019) * h * 2.0 * shade, k); n = mix(n, cn, k * 0.8); r = mix(r, 0.72, k);
			em += vec3(1.0, 0.16, 0.015) * smoothstep(0.30, 0.16, h.r) * smoothstep(0.85, 1.35, UV2.y + texture(grunge, op.xy * 1.3 + op.zz).r * 0.4) * k * 1.6; // glow in the cracks
		}
	}
	if (mode == 1) {
		float d = abs(UV.x) + step(0.10, UV.y); float aa = fwidth(UV.x) * 0.7 + 0.0004; float lum = dot(COLOR.rgb, vec3(0.33)); float sh = clamp(lum / 0.16, 0.35, 1.0);
		float outer = 1.0 - smoothstep(0.0265 - aa, 0.0265 + aa, d); float inner = 1.0 - smoothstep(0.0125 - aa, 0.0125 + aa, d); float seam = smoothstep(0.004, 0.0, abs(d - 0.0285));
		c *= 1.0 - 0.45 * seam;
		vec3 lime = vec3(0.62, 0.80, 0.04), silver = vec3(0.60, 0.62, 0.62); float cell = 0.93 + 0.07 * sin(op.y * 900.0) * sin((op.x + op.z) * 900.0);
		c = mix(c, lime * (0.8 + 0.2 * a.r * 2.0), outer); c = mix(c, silver * cell, inner); r = mix(r, 0.42, outer); em += lime * 0.05 * (outer - inner); m = mix(m, 0.35, inner); n = mix(n, n0, 0.45 * outer);
	}
	vec3 g1 = texture(grunge, (op.xy + op.zy * vec2(0.73, 0.21)) / dirt_size).rgb, g2 = texture(grunge, (op.xz * 0.9 + op.y * 0.37) / dirt_size * 0.43 + 0.31).rgb;
	if (dirt > 0.0) { float k = smoothstep(0.50, 0.95, g1.r * 0.55 + g2.r * 0.55 + g1.b * 0.12) * dirt; c = mix(c, dirt_color * (0.7 + 0.6 * g1.b), clamp(k, 0.0, 0.9)); r = mix(r, 0.92, clamp(k * 1.3, 0.0, 1.0)); m *= 1.0 - clamp(k, 0.0, 1.0); }
	if (streaks > 0.0) { float s2 = smoothstep(0.55, 0.9, texture(grunge, vec2((op.x + op.z) / dirt_size, op.y / dirt_size * 0.5)).g) * streaks; c *= 1.0 - 0.55 * s2; r = mix(r, 0.9, s2); }
	if (mud_height > 0.0) { float k = smoothstep(mud_height, 0.0, wp.y + (g1.r - 0.5) * mud_height * 1.4) * smoothstep(0.25, 0.62, g1.b * 0.6 + g2.r * 0.6 + 0.35 * (1.0 - wp.y / mud_height)); c = mix(c, dirt_color * (0.6 + 0.6 * g1.b), k * 0.9); r = mix(r, 0.88, k); m *= 1.0 - k; }
	if (!FRONT_FACING) { n = -n; c *= 0.55; }
	NORMAL = normalize((VIEW_MATRIX * vec4(m3 * n, 0.0)).xyz);
	ALBEDO = c; ROUGHNESS = clamp(r, 0.04, 1.0); METALLIC = m; SPECULAR = sp; EMISSION = em + c * glow;
	if (coat > 0.0) { CLEARCOAT = coat; CLEARCOAT_ROUGHNESS = 0.06; }
}
