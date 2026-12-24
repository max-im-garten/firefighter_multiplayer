shader_type spatial;
render_mode unshaded, skip_vertex_transform, fog_disabled, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Realistic jet: long streaks along the way of the water, clear and dense near the nozzle, white and torn further away.
// INSTANCE_CUSTOM: seed, seconds in the air, thickness, length
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.75);
uniform vec3 sky_color : source_color = vec3(0.5, 0.6, 0.75);
varying vec4 k; varying vec3 side; varying float along;
void vertex() {
	k = INSTANCE_CUSTOM;
	vec3 c = MODEL_MATRIX[3].xyz; vec3 y = normalize(MODEL_MATRIX[1].xyz);
	vec3 see = normalize(CAMERA_POSITION_WORLD - c);
	vec3 x = cross(y, see); along = 1.0 - length(x); // seen from behind the streak gets round
	x = normalize(mix(x, INV_VIEW_MATRIX[0].xyz, step(0.97, along)));
	float torn = smoothstep(0.05, 0.9, k.y);
	float w = k.z * mix(1.7, 6.5, torn); float l = max(k.w, k.z * 2.0); w = min(w, l * 0.36);
	vec3 up = normalize(mix(y, cross(see, x), along * along));
	vec3 p = c + x * VERTEX.x * w + up * VERTEX.y * l;
	side = x;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float torn = smoothstep(0.05, 0.9, k.y);
	float n = texture(noise_tex, vec2(UV.x * 0.55 + k.x * 9.0, UV.y * 0.22 + k.x * 5.0 - TIME * 0.9)).r;
	float fine = texture(noise_tex, vec2(UV.x * 1.9 + k.x * 3.0, UV.y * 0.7 - TIME * 1.6)).r;
	float across = 1.0 - p.x * p.x; float ends = 1.0 - smoothstep(0.45, 1.0, abs(p.y));
	float body = across * ends;
	float a = body * mix(1.0, smoothstep(0.30, 0.60, n * 0.6 + fine * 0.4), 0.15 + 0.85 * torn);
	// a round column of water: it bends the picture behind it and mirrors the sky
	vec3 nrm = normalize((VIEW_MATRIX * vec4(side, 0.0)).xyz * (p.x * 0.9 + (fine - 0.5) * 1.1) + vec3(0.0, 0.0, 1.0));
	vec3 behind = textureLod(screen_tex, SCREEN_UV + nrm.xy * 0.035, 1.0).rgb;
	vec3 sd = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz);
	float spec = pow(clamp(dot(reflect(-sd, nrm), vec3(0.0, 0.0, 1.0)), 0.0, 1.0), 24.0);
	float rim = 1.0 - nrm.z;
	vec3 clear_ = mix(behind * vec3(0.80, 0.92, 0.97), sky_color * 1.15, 0.38 + rim * 1.2);
	vec3 foam = (sky_color * 0.85 + sun_color * 0.75) * (0.75 + 0.5 * fine);
	vec3 c = mix(clear_, foam, clamp(0.18 + torn * 1.1 + smoothstep(0.5, 0.7, fine) * 0.7, 0.0, 1.0)) + sun_color * spec * 0.9;
	a *= mix(1.0, 0.72, torn) * mix(1.0, 0.45, smoothstep(1.5, 3.5, k.y)) * smoothstep(0.1, 0.5, -VERTEX.z);
	ALBEDO = c * a; ALPHA = a;
}
