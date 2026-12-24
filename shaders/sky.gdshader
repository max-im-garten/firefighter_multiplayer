shader_type sky;
uniform int look = 0;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	vec3 d = EYEDIR; float h = clamp(d.y, 0.0, 1.0); float a = atan(d.x, -d.z); vec3 c;
	if (look == 0) c = mix(vec3(0.72, 0.90, 0.98), vec3(0.16, 0.50, 0.90), pow(h, 0.6));
	else if (look == 1) { // the evening sky of "Drop Everything!"
		float s = h * 9.0 + (h1(floor(vec2(a * 90.0, d.y * 90.0))) - 0.5) * 0.9;
		c = s < 0.9 ? vec3(0.80, 0.30, 0.16) : (s < 1.9 ? vec3(0.55, 0.13, 0.15) : (s < 3.4 ? vec3(0.28, 0.07, 0.17) : (s < 5.5 ? vec3(0.12, 0.05, 0.16) : vec3(0.045, 0.03, 0.11))));
		if (s > 4.5 && h1(floor(vec2(a * 70.0, d.y * 90.0)) + 3.0) > 0.994) c = vec3(0.9, 0.85, 0.7); }
	else if (look == 2) { // sun rays and dots
		float ray = step(0.5, fract(a * 14.0 / 6.28318)); c = mix(vec3(0.25, 0.68, 0.95), vec3(0.42, 0.79, 0.98), ray);
		vec2 g = vec2(a * 40.0, d.y * 40.0); float dots = length(fract(g + vec2(floor(g.y) * 0.5, 0.0)) - 0.5); if (dots < 0.42 - h * 1.0) c = vec3(1.0, 0.92, 0.55); }
	else if (look == 4) { // late afternoon: soft, a little darker, so that the fire shines
		vec3 s = normalize(vec3(-0.75, 0.30, -0.55)); float g = max(dot(d, s), 0.0);
		c = mix(vec3(0.80, 0.62, 0.47), vec3(0.42, 0.52, 0.62), smoothstep(0.0, 0.28, h)); c = mix(c, vec3(0.16, 0.27, 0.42), smoothstep(0.2, 0.95, h));
		float cl = n2(vec2(a * 5.0, d.y * 26.0)) * 0.6 + n2(vec2(a * 13.0, d.y * 60.0)) * 0.4; c = mix(c, vec3(0.88, 0.68, 0.55), smoothstep(0.52, 0.85, cl) * 0.45 * smoothstep(0.7, 0.1, h));
		c += vec3(1.0, 0.62, 0.30) * (pow(g, 6.0) * 0.28 + pow(g, 60.0) * 0.4); }
	else { // a painted sheet of paper behind the stage
		c = mix(vec3(0.78, 0.87, 0.86), vec3(0.36, 0.63, 0.78), smoothstep(0.0, 0.7, h)); c *= 0.93 + 0.1 * n2(vec2(a * 3.0, d.y * 50.0)) + 0.04 * n2(vec2(a * 200.0, d.y * 200.0));
		float seam = abs(fract(a * 8.0 / 6.28318) - 0.5); c *= 1.0 - 0.12 * smoothstep(0.012, 0.0, seam); }
	COLOR = c;
}
