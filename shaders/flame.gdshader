shader_type spatial;
render_mode unshaded, skip_vertex_transform, fog_disabled, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Realistic flames: big soft pictures that overlap and melt together. Colours follow the temperature of a wood fire.
// INSTANCE_CUSTOM: strength, seed, size, unused
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float str; varying float seed; varying float size;
void vertex() {
	str = INSTANCE_CUSTOM.x; seed = INSTANCE_CUSTOM.y; size = INSTANCE_CUSTOM.z;
	UV.y = 1.0 - UV.y; // 0 = foot of the flame
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.25));
	vec3 back = INV_VIEW_MATRIX[2].xyz;
	vec3 c = MODEL_MATRIX[3].xyz;
	vec3 w = c + right * VERTEX.x * size + up * VERTEX.y * size * 1.9 + back * 0.25;
	w.x += 0.10 * size * UV.y * UV.y * sin(TIME * 1.7 + seed * 20.0) + UV.y * UV.y * size * 0.14; // the wind
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
vec3 fire(float t) { // from dark red over orange to a hot yellow-white
	vec3 c = vec3(1.0, 0.13, 0.012) * smoothstep(0.0, 0.35, t);
	c = mix(c, vec3(1.0, 0.36, 0.045), smoothstep(0.22, 0.55, t));
	c = mix(c, vec3(1.0, 0.68, 0.20), smoothstep(0.5, 0.82, t));
	return mix(c, vec3(1.0, 0.93, 0.66), smoothstep(0.8, 1.15, t));
}
void fragment() {
	vec2 uv = UV; float t = TIME * (0.85 + 0.35 * seed) + seed * 37.0;
	// two layers of noise that rise at different speeds and bend each other
	vec2 q = vec2(uv.x * 0.30 + seed * 7.0, uv.y * 0.26 * size - t * 0.42);
	float warp = texture(noise_tex, q * 0.8).r - 0.5;
	float n1 = texture(noise_tex, q + vec2(warp * 0.22, warp * 0.10)).r;
	float n2 = texture(noise_tex, q * 2.6 + vec2(0.3, -t * 0.55) + warp * 0.12).r;
	float n = n1 * 0.68 + n2 * 0.32;
	float x = (uv.x - 0.5) * 2.0 + warp * 0.9 * uv.y;
	float width = mix(0.88, 0.20, pow(uv.y, 0.85));
	float shape = 1.0 - smoothstep(0.0, width, abs(x));
	float body = shape * (1.25 - uv.y * 1.05) * smoothstep(0.0, 0.10, uv.y);
	float heat = body * 0.75 + (n - 0.55) * 1.9 * (0.45 + uv.y) + 0.12;
	heat *= 0.55 + 0.6 * str;
	heat *= smoothstep(0.0, 0.18, shape) * smoothstep(1.0, 0.72, uv.y);
	float d = texture(depth_tex, SCREEN_UV).r; // no hard cut where the flame touches something
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
	float soft = clamp((-v.z / v.w * 1.0 + VERTEX.z) / 0.35, 0.0, 1.0);
	float a = smoothstep(0.04, 0.42, heat) * soft;
	vec3 c = fire(clamp(heat, 0.0, 1.3));
	ALBEDO = c * a * 1.22;
	ALPHA = a * mix(0.68, 0.24, smoothstep(0.7, 0.2, heat));
}
