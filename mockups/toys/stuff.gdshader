// everything that is not wood. what: 0 tin, 1 glossy lacquer, 2 plaited cord, 3 knitted or woven cloth, 4 paper, 5 burnt wood, 6 rubber, 7 glow, 8 felt
shader_type spatial;
render_mode cull_disabled;
#include "noise.gdshaderinc"
uniform int what = 0;
varying vec3 g;
varying float id;
varying vec3 wp;
void vertex() { g = vec3(UV, UV2.x); id = UV2.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 col = COLOR.rgb * COLOR.rgb; float e = 1.0 - COLOR.a; float far = length(fwidth(g)); vec3 q = g + id * vec3(37, 11, 91);
	ALBEDO = col; ROUGHNESS = 0.6;
	if (what == 0) {
		float n = n3(q * 7.0); float s = n3(q * vec3(40, 40, 3));
		ALBEDO = col * (0.85 + 0.25 * n); METALLIC = 0.85; ROUGHNESS = 0.27 + 0.18 * n + 0.08 * s; NORMAL = bump(NORMAL, VERTEX, n3(q * 5.0) * 0.004, 0.5);
	} else if (what == 1) {
		ROUGHNESS = 0.08; SPECULAR = 0.7; RIM = 0.4;
	} else if (what == 2) {
		float k = max(g.y, 0.004); vec2 u = vec2(g.x * 8.0, g.z / (k * 1.05)); float a = u.x + u.y; float b = u.x - u.y;
		float sel = step(0.5, fract((floor(a) + floor(b)) * 0.5)); float sa = abs(fract(a) - 0.5) * 2.0; float sb = abs(fract(b) - 0.5) * 2.0;
		float fade = clamp(1.3 - fwidth(a) * 1.8, 0.0, 1.0); float hgt = mix(1.0 - sa * sa, 1.0 - sb * sb, sel) ; hgt *= 1.0 - 0.7 * pow(max(sa, sb), 6.0);
		vec3 second = vec3(0.60, 0.045, 0.03); float red = step(0.70, fract(floor(a) * 0.25)) * sel;
		ALBEDO = mix(col, second * col * 1.1, red) * mix(0.8, 0.42 + 0.62 * hgt, fade); NORMAL = bump(NORMAL, VERTEX, hgt * k * 0.4, 0.8 * fade); ROUGHNESS = 0.95; SPECULAR = 0.2;
	} else if (what == 3) {
		vec2 u = vec2(g.x * 90.0, g.z * 9.0); u.y += abs(fract(u.x) - 0.5) * 0.9; float f = clamp(1.4 - max(fwidth(u.x), fwidth(u.y)) * 1.6, 0.0, 1.0);
		float hgt = (1.0 - pow(abs(fract(u.x) * 2.0 - 1.0), 3.0)) * (0.55 + 0.45 * sin(fract(u.y) * 3.1416));
		ALBEDO = col * mix(0.85, 0.5 + 0.6 * hgt, f) * (0.92 + 0.16 * n3(wp * 3.0)); NORMAL = bump(NORMAL, VERTEX, hgt * 0.02, f * 0.8); ROUGHNESS = 1.0; SPECULAR = 0.1; RIM = 0.35; RIM_TINT = 0.8;
	} else if (what == 4) {
		ALBEDO = col * (0.94 + 0.12 * n3(wp * 6.0)); ROUGHNESS = 0.85; SPECULAR = 0.25;
	} else if (what == 5) {
		// charcoal: rectangular cracks across the grain, ash on the edges, a last glow deep in some cracks
		vec3 p = q * vec3(5.0, 5.0, 3.4); p += 0.22 * vec3(n3(q * 7.0), n3(q * 7.0 + 5.0), n3(q * 7.0 + 9.0)); vec3 c = abs(fract(p) - 0.5) * 2.0; float cr = smoothstep(0.86, 0.985, max(c.x, max(c.y, c.z)));
		float a = n3(q * 11.0); ALBEDO = mix(vec3(0.020, 0.016, 0.014), vec3(0.085, 0.075, 0.07), a * a + e * 0.45) * (1.0 - cr * 0.8) * (0.5 + 0.5 * col.g / 0.02);
		float hot = cr * smoothstep(0.50, 0.80, n3(q * 1.7 + 3.0)); EMISSION = vec3(1.0, 0.17, 0.02) * hot * 1.7; ROUGHNESS = 0.55 + 0.3 * a; NORMAL = bump(NORMAL, VERTEX, -cr * 0.03 + a * 0.008, 0.8);
	} else if (what == 6) {
		ROUGHNESS = 0.7; ALBEDO = col * (0.9 + 0.2 * n3(q * 20.0));
	} else if (what == 7) {
		EMISSION = col * 1.6; ROUGHNESS = 0.2;
	} else if (what == 8) {
		float f = clamp(1.0 - length(fwidth(wp)) * 30.0, 0.0, 1.0); float a = n3(wp * vec3(45, 45, 45)); ALBEDO = col * (0.88 + 0.24 * mix(0.5, a, f)); ROUGHNESS = 1.0; SPECULAR = 0.1; RIM = 0.4; RIM_TINT = 0.9; NORMAL = bump(NORMAL, VERTEX, a * 0.01, 0.6 * f);
	} else if (what == 9) { // beach ball, soft shine
		ROUGHNESS = 0.32; ALBEDO = col;
	} else if (what == 10) { // book pages from the side
		ALBEDO = col * (0.72 + 0.35 * mix(0.5, h12(vec2(floor(wp.y * 22.0), 1.0)), clamp(1.4 - fwidth(wp.y) * 22.0, 0.0, 1.0))); ROUGHNESS = 0.95;
	} else if (what == 11) { // curtain with the sun behind it
		ALBEDO = col * (0.9 + 0.1 * n3(wp * vec3(3, 9, 9))); EMISSION = col * 0.35; ROUGHNESS = 1.0; SPECULAR = 0.05;
	} else if (what == 12) { // blue light, lit
		ALBEDO = col; EMISSION = col * 0.9 + vec3(0.05, 0.12, 0.3) * pow(max(dot(NORMAL, VIEW), 0.0), 3.0); ROUGHNESS = 0.06; SPECULAR = 0.7;
	}
}
