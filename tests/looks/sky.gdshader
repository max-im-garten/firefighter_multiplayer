shader_type sky;
// Style round 1, only for choosing: one sky for all candidates
uniform vec3 low; uniform vec3 mid; uniform vec3 top; uniform vec3 cloud; uniform vec3 glow;
uniform float clouds = 0.45; uniform float cover = 0.0; uniform float disc = 0.0; uniform float stars = 0.0;
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void sky() {
	vec3 d = EYEDIR; float h = clamp(d.y, 0.0, 1.0); float a = atan(d.x, -d.z); float g = max(dot(d, normalize(sun_dir)), 0.0);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.28, h)); c = mix(c, top, smoothstep(0.2, 0.95, h));
	if (stars > 0.0) { vec2 q = vec2(a * 60.0, d.y * 80.0); vec2 f = fract(q) - 0.5; float r = h1(floor(q)); c += vec3(0.85, 0.9, 1.0) * stars * step(0.955, r) * smoothstep(0.22 * fract(r * 91.0) + 0.05, 0.0, length(f)) * smoothstep(0.05, 0.3, h); }
	float cl = n2(vec2(a * 5.0, d.y * 26.0)) * 0.6 + n2(vec2(a * 13.0, d.y * 60.0)) * 0.4;
	float big = n2(vec2(a * 3.0, d.y * 7.0)) * 0.6 + n2(vec2(a * 8.0, d.y * 18.0)) * 0.4;
	c = mix(c, cloud, smoothstep(0.52, 0.85, cl) * clouds * smoothstep(0.7, 0.1, h));
	c = mix(c, cloud * (0.80 + 0.35 * big), cover);
	c += glow * (pow(g, 6.0) * 0.28 + pow(g, 60.0) * 0.4) + vec3(1.0, 0.97, 0.9) * disc * smoothstep(0.9988, 0.9992, g);
	COLOR = c;
}
