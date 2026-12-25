// only seen in reflections: a room with a big bright window on the left and a softer one behind the camera
shader_type sky;
float pane(vec2 p, vec2 h) { vec2 q = abs(p) - h; float d = max(q.x, q.y); float s = min(abs(p.x), abs(p.y + 0.12)); return (1.0 - smoothstep(-0.03, 0.03, d)) * smoothstep(0.015, 0.05, s); }
void sky() {
	vec3 d = EYEDIR; vec3 c = mix(vec3(0.20, 0.125, 0.07), vec3(0.42, 0.42, 0.37), smoothstep(-0.12, 0.12, d.y)); c = mix(c, vec3(0.62, 0.58, 0.50), smoothstep(0.5, 1.0, d.y));
	vec3 w = normalize(vec3(-0.80, 0.42, 0.42)); vec3 x = normalize(cross(vec3(0, 1, 0), w)); vec3 y = cross(w, x); float f = dot(d, w);
	if (f > 0.0) c += vec3(3.6, 3.3, 2.8) * pane(vec2(dot(d, x), dot(d, y)) / f, vec2(0.42, 0.5));
	w = normalize(vec3(0.75, 0.35, 0.75)); x = normalize(cross(vec3(0, 1, 0), w)); y = cross(w, x); f = dot(d, w);
	if (f > 0.0) c += vec3(0.8, 0.85, 0.95) * pane(vec2(dot(d, x), dot(d, y)) / f, vec2(0.35, 0.4));
	COLOR = c;
}
