shader_type spatial;
render_mode unshaded, skip_vertex_transform, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never;
// Hot air above a fire makes the picture behind it shimmer
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float power = 0.0;
void vertex() {
	vec3 r = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 w = MODEL_MATRIX[3].xyz + r * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 n = vec2(texture(noise_tex, UV * vec2(1.4, 1.0) + vec2(0.0, TIME * 0.55)).r, texture(noise_tex, UV * vec2(1.1, 1.3) + vec2(0.5, TIME * 0.47)).r) - 0.5;
	vec2 e = UV * 2.0 - 1.0; float m = smoothstep(1.0, 0.2, length(e));
	ALBEDO = textureLod(screen_tex, SCREEN_UV + n * 0.016 * m * power, 0.0).rgb; ALPHA = m * clamp(power * 3.0, 0.0, 1.0);
}
