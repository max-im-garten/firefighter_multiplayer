shader_type sky;
// The painted sky of a film set: clay, smeared on with the thumb
uniform sampler2D skin_tex : repeat_enable, filter_linear_mipmap;
void sky() {
	vec3 d = EYEDIR; float a = atan(d.x, -d.z) / 6.2832, h = d.y;
	float bend = 0.05 * sin(a * 18.85 + h * 3.0) + 0.02 * sin(a * 50.27);
	vec4 s = texture(skin_tex, vec2(a * 3.0, (h + bend) * 2.6)), t = texture(skin_tex, vec2(a * 7.0 + 0.4, (h + bend) * 9.0));
	float smear = (s.b - 0.5) * 0.6 + (t.b - 0.5) * 0.5;
	float k = clamp(h + smear * 0.16, 0.0, 1.0);
	vec3 c = mix(vec3(0.70, 0.80, 0.74), vec3(0.30, 0.58, 0.68), smoothstep(0.0, 0.32, k)); c = mix(c, vec3(0.13, 0.36, 0.52), smoothstep(0.25, 0.95, k));
	COLOR = c * (1.0 + smear * 0.22);
}
