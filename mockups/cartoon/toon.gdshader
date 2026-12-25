shader_type spatial;
render_mode ambient_light_disabled;
// Clean painted surfaces: colour comes from the corners (stored as square root), soft wrapped light with a warm edge, light from the sky and the ground, a soft rim and a painted sky reflection on shiny things
uniform float gloss = 0.0; // 0 cloth .. 1 paint and glass
uniform float glow = 0.0;
uniform vec3 sky_up : source_color = vec3(0.62, 0.85, 0.95);
uniform vec3 sky_low : source_color = vec3(0.98, 0.86, 0.70);
uniform vec3 ground : source_color = vec3(0.28, 0.45, 0.45);
uniform float ambient = 0.61;
uniform float rim = 0.55;
uniform float charred = 0.0; // the burning shed: cracks with glowing embers in everything black
varying vec3 wn;
varying vec3 wp;

vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
vec2 cell(vec2 p) { // nearest and second nearest distance
	vec2 i = floor(p); vec2 r = vec2(9.0);
	for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) { vec2 o = vec2(float(x), float(y)); float d = length(o + h2(i + o) * 0.8 + 0.1 - fract(p)); if (d < r.x) r = vec2(d, r.x); else if (d < r.y) r.y = d; }
	return r;
}

void vertex() { wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 c = COLOR.rgb * COLOR.rgb;
	vec3 n = normalize(wn);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float f = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	vec3 amb = mix(ground, mix(sky_low, sky_up, smoothstep(0.0, 0.8, n.y)), smoothstep(-0.9, 0.5, n.y));
	float ember = 0.0;
	if (charred > 0.5) {
		float black = 1.0 - smoothstep(0.02, 0.07, max(c.r, max(c.g, c.b)));
		vec3 an = abs(n);
		vec2 q = an.x > an.z ? wp.zy : (an.y > 0.75 ? wp.xz : wp.xy);
		vec2 k = cell(q * vec2(9.0, 2.2));
		float crack = 1.0 - smoothstep(0.02, 0.10, k.y - k.x);
		c *= mix(1.0, mix(1.5, 0.45, crack), black);
		ember = crack * black * smoothstep(0.55, 0.85, h2(floor(q * vec2(2.0, 1.1))).x) * smoothstep(0.4, 2.2, wp.x) * (1.0 - smoothstep(3.2, 3.6, wp.x));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 e = c * amb * ambient + (c * 0.75 + 0.05) * sky_up * smoothstep(0.55, 1.0, f) * (0.35 + 0.65 * smoothstep(-0.3, 0.7, n.y)) * rim;
	if (gloss > 0.01) {
		vec3 r = reflect(-v, n);
		float band = smoothstep(0.05, 0.16, r.y) * (1.0 - smoothstep(0.45, 0.95, r.y) * 0.75);
		e += mix(sky_low, sky_up, smoothstep(0.0, 0.7, r.y)) * band * gloss * (0.06 + 0.5 * pow(f, 2.5));
	}
	EMISSION = e + c * glow + vec3(1.0, 0.27, 0.04) * ember * 0.45;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float w = smoothstep(-0.18, 0.95, d);
	vec3 edge = mix(vec3(1.12, 0.86, 0.80), vec3(1.0), smoothstep(0.0, 0.45, w));
	DIFFUSE_LIGHT += w * edge * ATTENUATION * LIGHT_COLOR / PI;
	if (gloss > 0.01) {
		float h = max(0.0, dot(NORMAL, normalize(LIGHT + VIEW)));
		DIFFUSE_LIGHT += (smoothstep(0.965, 0.995, h) * 0.9 + pow(h, 24.0) * 0.25) * gloss * ATTENUATION * LIGHT_COLOR / PI;
	}
}
