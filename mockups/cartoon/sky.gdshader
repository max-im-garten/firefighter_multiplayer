shader_type sky;
uniform vec3 top : source_color = vec3(0.16, 0.52, 0.66);
uniform vec3 mid : source_color = vec3(0.47, 0.80, 0.82);
uniform vec3 low : source_color = vec3(0.99, 0.87, 0.66);
void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(low, mid, smoothstep(0.02, 0.34, y));
	c = mix(c, top, smoothstep(0.25, 0.9, y));
	COLOR = c;
}
