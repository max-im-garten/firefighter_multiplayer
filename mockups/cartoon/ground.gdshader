shader_type spatial;
render_mode ambient_light_disabled;
// Painted meadow with a pale path. Two greens in big soft shapes, darker brush strokes, clean wobbly edges
uniform vec3 sky_up : source_color = vec3(0.62, 0.85, 0.95);
uniform float ambient = 0.62;
varying vec3 wp;

float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wp.xz;
	float a = n(p * 0.16 + 3.0) * 0.65 + n(p * 0.42) * 0.35;
	vec3 c = mix(vec3(0.095, 0.350, 0.210), vec3(0.200, 0.470, 0.190), smoothstep(0.38, 0.62, a));
	c = mix(c, vec3(0.420, 0.600, 0.180), smoothstep(0.62, 0.70, a) * 0.6);
	float s = n(vec2(p.x * 2.3 + n(p) * 2.0, p.y * 7.0));
	c *= 0.92 + 0.14 * smoothstep(0.45, 0.60, s);
	// the yard in front of the shed and the lanes to the truck, the house and to us
	float wob = (n(p * 0.7) - 0.5) * 0.9 + (n(p * 2.6) - 0.5) * 0.22;
	float d = length((p - vec2(0.2, -4.4)) * vec2(0.62, 1.0)) - 2.6;
	d = min(d, seg(p, vec2(0.5, -4.0), vec2(2.4, 4.0)) - 1.15);
	d = min(d, seg(p, vec2(2.4, 4.0), vec2(1.0, 16.0)) - 1.25);
	d = min(d, seg(p, vec2(-1.0, -4.2), vec2(-8.5, -4.0)) - 1.35);
	d = min(d, seg(p, vec2(-8.5, -4.0), vec2(-22.0, 3.0)) - 1.4);
	d = min(d, seg(p, vec2(2.5, -4.5), vec2(6.2, -10.0)) - 0.8);
	d = min(d, seg(p, vec2(6.2, -10.0), vec2(8.4, -17.0)) - 0.8);
	d += wob;
	vec3 sand = mix(vec3(0.560, 0.400, 0.290), vec3(0.720, 0.560, 0.400), smoothstep(0.35, 0.65, n(p * 0.55 + 7.0)));
	sand *= 0.93 + 0.12 * smoothstep(0.50, 0.58, n(vec2(p.x * 1.6, p.y * 5.0) + 4.0));
	vec2 q = p * 1.7; float peb = length(fract(q + n(floor(q)) * 0.0) - 0.5 - (vec2(h(floor(q)), h(floor(q) + 9.0)) - 0.5) * 0.6); // a few flat pebbles
	sand = mix(sand, vec3(0.420, 0.330, 0.330), (1.0 - smoothstep(0.10, 0.13, peb)) * step(0.80, h(floor(q) + 3.0)));
	float aa = 0.03 + length(fwidth(p));
	c = mix(c * mix(0.72, 1.0, smoothstep(0.0, 0.35, d)), sand, 1.0 - smoothstep(-aa, aa, d));
	c = mix(c, sand * 0.80, (1.0 - smoothstep(-aa, aa, d)) * smoothstep(-0.22, -0.18, d) * 0.7);
	float in_shed = max(abs(p.x) - 2.85, abs(p.y + 9.0) - 2.6);
	c = mix(c, vec3(0.10, 0.065, 0.055), 1.0 - smoothstep(-0.1, 0.1, in_shed));
	c = mix(c, vec3(0.06, 0.05, 0.05), smoothstep(1.4, 0.2, length((p - vec2(2.6, -6.3)) * vec2(0.8, 1.2)) + wob * 0.6) * 0.7); // soot
	c *= COLOR.r * COLOR.r;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = c * sky_up * ambient;
}
void light() {
	DIFFUSE_LIGHT += smoothstep(-0.1, 0.8, dot(NORMAL, LIGHT)) * ATTENUATION * LIGHT_COLOR / PI;
}
