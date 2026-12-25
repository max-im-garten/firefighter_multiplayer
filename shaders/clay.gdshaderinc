// The surface of modelling clay: thumb prints, lumps and scratches from one picture (models/skin.py), soft light. Used by everything solid.
uniform sampler2D skin_tex : repeat_enable, filter_linear_mipmap_anisotropic; // r, g: slope; b: height; a: distance to the next crack
uniform float skin_size = 0.8; // metres that one picture covers
uniform float bump = 1.0;
uniform float rough = 0.72;
uniform float glaze = 0.0; // 1: shiny (eyes, glass, water), no prints
uniform float wet = 0.0;
uniform vec3 boil = vec3(0.0); // moves the prints a little: the animator has touched it again

// p: place on the piece (metres, sticks to the piece), n: its direction there. Gives height and crack, and the slope in slope
vec2 clay_skin(vec3 p, vec3 n, out vec3 slope) {
	p = (p + boil) / skin_size;
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	vec4 a = texture(skin_tex, p.zy), b = texture(skin_tex, p.xz + 0.37), c = texture(skin_tex, p.xy + 0.71);
	vec2 sa = (a.rg * 2.0 - 1.0) * w.x, sb = (b.rg * 2.0 - 1.0) * w.y, sc = (c.rg * 2.0 - 1.0) * w.z;
	slope = vec3(sb.x + sc.x, sa.y + sc.y, sa.x + sb.y) * bump * (1.0 - glaze) * (1.0 - 0.45 * wet);
	return a.ba * w.x + b.ba * w.y + c.ba * w.z;
}
// Bends the normal. v: VERTEX, px, py: dFdx(p), dFdy(p). Works on parts that move and bend, too
vec3 clay_normal(vec3 n, vec3 vx, vec3 vy, vec3 px, vec3 py, vec3 slope) {
	vec3 r1 = cross(vy, n), r2 = cross(n, vx);
	float det = dot(vx, r1);
	vec3 g = sign(det) * (dot(slope, px) * r1 + dot(slope, py) * r2);
	return normalize(abs(det) * n - g);
}
float clay_rough(float height) { return mix(mix(clamp(rough + (height - 0.5) * 0.35, 0.3, 1.0), 0.16, glaze), 0.22, wet * 0.8); }

void light() {
	float nl = dot(NORMAL, LIGHT);
	float d = max((nl + 0.22) / 1.22, 0.0);
	float edge = smoothstep(-0.35, 0.10, nl) * (1.0 - smoothstep(0.05, 0.5, nl)) * 0.35; // light that comes out again at the edge of the shadow
	DIFFUSE_LIGHT += (d * d * 0.35 + d * 0.65 + ALBEDO * edge) * ATTENUATION * LIGHT_COLOR / PI;
	float a = max(ROUGHNESS * ROUGHNESS, 0.02), nh = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), q = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += min(a * a / (PI * q * q), 12.0) * 0.045 * max(nl, 0.0) * ATTENUATION * LIGHT_COLOR;
}
