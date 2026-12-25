shader_type spatial;
// Modelling clay: thumb prints, small lumps and scratches as normals (object space, so they stick to the piece), soft light with a bit of light inside the clay
render_mode diffuse_lambert;
uniform float rough = 0.75;
uniform float print_size = 0.17; // size of one thumb print cell, metres
uniform float ridge = 0.0105; // distance between two ridges
uniform float prints = 0.75; // how many cells carry a print
uniform float bump = 1.0;
uniform float lump = 1.0;
uniform float dimple = 0.35; // finger dents without geometry: how deep, and how far apart (metres)
uniform float dimple_size = 0.16;
uniform float dimple_shift = 0.0;
uniform float smear = 0.0; // long strokes of the thumb (the painted sky)
uniform vec3 big_print = vec3(0.0); // x, z, radius: the animator left a thumb print on the set
uniform vec3 big_print2 = vec3(0.0);
uniform float glaze = 0.0; // 1 = shiny (eyes, glass)
uniform vec3 emission : source_color = vec3(0.0);
uniform float flat_light = 0.0; // the painted backdrop shines by itself, so that it has no hard shadows
varying vec3 p;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

float h1(vec3 q) { q = fract(q * 0.3183 + vec3(0.71, 0.113, 0.419)); q *= 17.0; return fract(q.x * q.y * q.z * (q.x + q.y + q.z)); }
vec3 h3(vec3 q) { return vec3(h1(q), h1(q + 19.3), h1(q + 41.7)); }
float noise(vec3 q) {
	vec3 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h1(i), h1(i + vec3(1, 0, 0)), f.x), mix(h1(i + vec3(0, 1, 0)), h1(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h1(i + vec3(0, 0, 1)), h1(i + vec3(1, 0, 1)), f.x), mix(h1(i + vec3(0, 1, 1)), h1(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float giant(vec3 q, vec3 b, float turn) {
	if (b.z < 0.01) return 0.0;
	vec2 f = q.xz - b.xy;
	f = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * f / b.z;
	f.y *= 0.72;
	float d = length(f);
	if (d > 1.3) return 0.0;
	vec2 w = f - vec2(0.05, 0.18);
	float ring = length(w * vec2(1.45, 0.68)) + 0.07 * sin(w.x * 6.0 + 2.0) * w.y + 0.03 * sin(w.y * 7.0);
	return -0.05 * b.z * (1.0 - smoothstep(0.55, 1.0, d)) + 0.035 * b.z * exp(-pow((d - 1.06) / 0.10, 2.0)) + 0.011 * b.z * sin(ring * 50.0) * (1.0 - smoothstep(0.72, 0.95, d));
}
float height(vec3 q, float fine) {
	float h = (noise(q * 15.0) * 0.0095 + noise(q * 38.0) * 0.0018) * lump;
	h += giant(q, big_print, 0.5) + giant(q, big_print2, -0.9) + (smear > 0.0 ? smear * noise(q * vec3(0.35, 2.6, 0.35)) : 0.0);
	vec3 qd = q + vec3(0.0, dimple_shift, 0.0), dc = floor(qd / dimple_size), dr = h3(dc + 7.0), df = qd / dimple_size - dc - 0.5 - (dr - 0.5) * 0.4;
	df += normalize(dr - 0.5 + 0.01) * dot(df, normalize(dr - 0.5 + 0.01)) * 0.5;
	float dd = min(dot(df, df) / 0.16, 1.0);
	h -= (1.0 - dd) * (1.0 - dd) * step(dr.y, 0.7) * dimple * dimple_size * 0.28;
	if (fine > 0.01) {
		vec3 c = floor(q / print_size), r = h3(c), f = q / print_size - c - 0.5 - (r - 0.5) * 0.35;
		if (r.x < prints) {
			vec3 a = normalize(r - 0.5 + 0.01);
			f += a * dot(f, a) * 0.6;
			float d = length(f + 0.05 * sin(f.yzx * 9.0 + r * 6.0));
			h += sin(d * print_size / ridge * 6.2832) * ridge * 0.13 * smoothstep(0.47, 0.30, d) * fine;
		}
		h += smoothstep(0.62, 0.8, noise(q * vec3(24.0, 150.0, 30.0))) * -0.0011 * fine; // brush and tool scratches
	}
	return h * bump;
}
void vertex() {
	p = VERTEX;
	ax = normalize((MODELVIEW_MATRIX * vec4(1, 0, 0, 0)).xyz);
	ay = normalize((MODELVIEW_MATRIX * vec4(0, 1, 0, 0)).xyz);
	az = normalize((MODELVIEW_MATRIX * vec4(0, 0, 1, 0)).xyz);
}
void fragment() {
	float px = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.22, 0.5, px / ridge);
	float coarse = 1.0 - smoothstep(0.15, 0.5, px / dimple_size);
	float e = max(0.0014, px * 0.5);
	float h0 = height(p, fine);
	vec3 g = (vec3(height(p + vec3(e, 0, 0), fine), height(p + vec3(0, e, 0), fine), height(p + vec3(0, 0, e), fine)) - h0) / e;
	g = (ax * g.x + ay * g.y + az * g.z) * coarse * (1.0 - glaze);
	vec3 n = normalize(NORMAL);
	NORMAL = normalize(n - (g - n * dot(g, n)));
	ALBEDO = COLOR.rgb * (1.0 - flat_light) * (1.0 + clamp((giant(p, big_print, 0.5) / max(big_print.z, 0.1) + giant(p, big_print2, -0.9) / max(big_print2.z, 0.1)) * 2.4, -0.22, 0.12));
	ROUGHNESS = rough + (h0 * 6.0 - 0.05) * (1.0 - glaze);
	SPECULAR = mix(0.38, 0.6, glaze);
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.5);
	EMISSION = emission + COLOR.rgb * (rim * 0.10 * (1.0 - flat_light) + flat_light); // faint sheen
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	float d = max((nl + 0.22) / 1.22, 0.0);
	vec3 glow_in = ALBEDO * smoothstep(-0.35, 0.10, nl) * (1.0 - smoothstep(0.05, 0.5, nl)) * 0.35; // light that comes out again at the edge of the shadow
	DIFFUSE_LIGHT += (d * d * 0.35 + d * 0.65 + glow_in) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 hv = normalize(LIGHT + VIEW);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02);
	float nh = max(dot(NORMAL, hv), 0.0);
	float q = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += min(a * a / (PI * q * q), 12.0) * 0.045 * max(nl, 0.0) * ATTENUATION * LIGHT_COLOR;
}
