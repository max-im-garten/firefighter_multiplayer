shader_type sky;
// Late afternoon: soft and a little darker, so that the fire shines
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	vec3 d = EYEDIR; float h = clamp(d.y, 0.0, 1.0); float a = atan(d.x, -d.z);
	vec3 s = normalize(vec3(-0.75, 0.30, -0.55)); float g = max(dot(d, s), 0.0);
	vec3 c = mix(vec3(0.80, 0.62, 0.47), vec3(0.42, 0.52, 0.62), smoothstep(0.0, 0.28, h)); c = mix(c, vec3(0.16, 0.27, 0.42), smoothstep(0.2, 0.95, h));
	float cl = n2(vec2(a * 5.0, d.y * 26.0)) * 0.6 + n2(vec2(a * 13.0, d.y * 60.0)) * 0.4;
	c = mix(c, vec3(0.88, 0.68, 0.55), smoothstep(0.52, 0.85, cl) * 0.45 * smoothstep(0.7, 0.1, h));
	COLOR = c + vec3(1.0, 0.62, 0.30) * (pow(g, 6.0) * 0.28 + pow(g, 60.0) * 0.4);
}
