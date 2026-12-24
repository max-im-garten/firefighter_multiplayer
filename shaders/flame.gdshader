shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// One flame per burning spot. INSTANCE_CUSTOM: strength, phase, hue, unused
uniform int look = 0; // 0 toy, 1 pixel, 2 comic, 3 cardboard
varying float hgt; varying float str; varying float pha;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	str = INSTANCE_CUSTOM.x; pha = INSTANCE_CUSTOM.y * 6.283;
	float t = look == 3 ? floor(TIME * 9.0) / 9.0 : (look == 1 ? floor(TIME * 12.0) / 12.0 : TIME);
	hgt = UV.y;
	float k = hgt * hgt;
	if (look == 1) { // always turned to the camera
		vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
		vec3 c = MODEL_MATRIX[3].xyz; float sc = length(MODEL_MATRIX[1].xyz);
		vec3 w = c + right * VERTEX.x * sc + vec3(0.0, VERTEX.y * sc, 0.0);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	} else {
		VERTEX.x += sin(t * 7.0 + pha + hgt * 3.0) * 0.16 * k;
		VERTEX.z += cos(t * 6.1 + pha * 1.7 + hgt * 2.6) * 0.16 * k;
		VERTEX.y *= 0.88 + 0.2 * sin(t * 9.0 + pha * 2.0);
	}
}
void fragment() {
	vec3 red = vec3(0.86, 0.09, 0.03); vec3 orange = vec3(1.0, 0.32, 0.02); vec3 yellow = vec3(1.0, 0.76, 0.12); vec3 white = vec3(1.0, 0.95, 0.6);
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	if (!FRONT_FACING) f = clamp(-f, 0.0, 1.0);
	if (look == 0) {
		float core = f * (1.15 - hgt);
		ALBEDO = mix(mix(red, orange, smoothstep(0.05, 0.3, core)), yellow, smoothstep(0.3, 0.75, core)) * 1.25;
	} else if (look == 1) {
		vec2 q = floor(UV * vec2(12.0, 16.0)) / vec2(12.0, 16.0) + 0.03;
		float t = floor(TIME * 12.0) / 12.0;
		float x = abs(q.x - 0.5) * 2.0; float n = n2(vec2(q.x * 5.0 + pha * 3.0, q.y * 4.0 - t * 5.0));
		float v = (1.0 - q.y) * 1.25 - x * x * 1.1 + (n - 0.5) * 0.95 - 0.12;
		if (v < 0.12) discard;
		ALBEDO = v > 0.85 ? vec3(1.0, 0.8, 0.3) : (v > 0.52 ? vec3(0.99, 0.42, 0.035) : (v > 0.3 ? vec3(0.93, 0.18, 0.016) : vec3(0.77, 0.056, 0.058)));
	} else if (look == 2) {
		float core = f * (1.2 - hgt);
		ALBEDO = core > 0.62 ? vec3(1.0, 0.9, 0.35) : (core > 0.3 ? vec3(1.0, 0.45, 0.02) : vec3(0.85, 0.07, 0.02));
	} else {
		float t = floor(TIME * 9.0) / 9.0; vec2 p = vec2((UV.x - 0.5) * 2.0, UV.y);
		float tongue = 0.75 * (1.0 - p.y) * (1.0 + 0.35 * sin(p.y * 15.0 + pha + t * 6.0)) + 0.06;
		float d = tongue - abs(p.x + 0.18 * sin(p.y * 6.0 + pha + t * 5.0) * p.y);
		if (d < 0.0 || p.y < 0.01) discard;
		vec3 c = d < 0.05 ? vec3(0.95, 0.85, 0.7) : (d < 0.26 ? vec3(0.87, 0.13, 0.03) : (d < 0.44 ? vec3(0.98, 0.42, 0.03) : vec3(1.0, 0.78, 0.15)));
		ALBEDO = c * (0.88 + 0.16 * n2(UV * 60.0));
	}
	ALBEDO = mix(ALBEDO, ALBEDO * vec3(0.85, 0.6, 0.6), 1.0 - clamp(str * 2.0, 0.0, 1.0));
}
