shader_type spatial;
render_mode unshaded, skip_vertex_transform, fog_disabled, blend_premul_alpha, cull_disabled, shadows_disabled, depth_draw_never;
// Realistic smoke, steam, spray, sparks and ash, all in one go, drawn from back to front.
// INSTANCE_CUSTOM: kind (0 smoke, 1 steam, 2 spray, 3 spark, 4 ash, 5 mist), seed, age 0..1, light from the fire
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.3);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.75);
uniform vec3 sky_color : source_color = vec3(0.5, 0.6, 0.75);
varying vec4 k; varying vec3 tint; varying flat float cs; varying flat float sn;
void vertex() {
	k = INSTANCE_CUSTOM; tint = COLOR.rgb;
	float a = k.y * 6.283 + (k.y - 0.5) * k.z * 1.6;
	cs = cos(a); sn = sin(a);
	float s = length(MODEL_MATRIX[1].xyz); vec3 c = MODEL_MATRIX[3].xyz;
	vec3 r = INV_VIEW_MATRIX[0].xyz; vec3 u = INV_VIEW_MATRIX[1].xyz;
	VERTEX = (VIEW_MATRIX * vec4(c + (r * VERTEX.x + u * VERTEX.y) * s, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p);
	if (r > 1.0) discard;
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, d) * 2.0 - 1.0, 1.0);
	float gap = -v.z / v.w + VERTEX.z;
	int kind = int(k.x + 0.5); float age = k.z;
	if (kind == 3) { // spark: a white-hot dot with a red glow
		float g = exp(-r * r * 7.0); ALBEDO = (vec3(1.0, 0.35, 0.05) * g + vec3(1.0, 0.8, 0.5) * exp(-r * r * 60.0) * 2.0) * (1.0 - age * age) * 1.6; ALPHA = 0.0;
	} else {
		vec2 q = vec2(p.x * cs - p.y * sn, p.x * sn + p.y * cs);
		float n1 = texture(noise_tex, q * 0.17 + k.y * 9.0 + vec2(0.0, age * 0.10)).r;
		float n2 = texture(noise_tex, q * 0.46 - k.y * 5.0 - vec2(0.0, age * 0.18)).r;
		float n = n1 * 0.62 + n2 * 0.38;
		float dens = smoothstep(0.0, 1.0, (1.0 - r) * 1.15 + (n - 0.55) * 2.3 - age * 0.35);
		dens *= smoothstep(1.0, 0.8, r);
		// a round body with lumps, lit by the sun, the sky and the fire below
		float h = sqrt(max(0.0, 1.0 - r * r));
		vec3 nrm = normalize(vec3(p * 0.9 + (vec2(n1, n2) - 0.5) * 2.4, h + 0.25));
		vec3 sd = normalize((VIEW_MATRIX * vec4(sun_dir, 0.0)).xyz); vec3 ud = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		float sun = clamp(dot(nrm, sd) * 0.6 + 0.4, 0.0, 1.0); float up = dot(nrm, ud) * 0.5 + 0.5;
		vec3 light = sun_color * sun * 0.85 + sky_color * (0.35 + 0.45 * up);
		vec3 c = tint * light * (0.45 + 1.0 * n) * (kind == 0 ? mix(0.7, 1.35, age) : 1.0);
		if (kind != 0 && kind != 4) c = tint * (light * 0.75 + 0.30) * (0.75 + 0.45 * n); // white: light goes through
		c += vec3(1.0, 0.30, 0.05) * k.w * (0.25 + 0.9 * (1.0 - up)) * (0.5 + n) * 0.8;
		float a = dens;
		if (kind == 0) a *= 0.72 * smoothstep(0.0, 0.10, age) * pow(1.0 - age, 1.1);
		else if (kind == 1) a *= 0.50 * smoothstep(0.0, 0.10, age) * smoothstep(1.0, 0.25, age);
		else if (kind == 2) { // spray: a handful of fine drops
			vec2 g = q * 7.0 + k.y * 40.0; vec2 cell = floor(g); vec2 f = fract(g) - 0.5;
			float e = fract(sin(dot(cell, vec2(12.99, 78.23))) * 43758.5);
			float dot_ = smoothstep(0.32 * e, 0.0, length(f + (vec2(e, fract(e * 17.0)) - 0.5) * 0.4));
			a = (dot_ * 0.9 * step(0.45, e) + 0.30 * dens) * smoothstep(1.0, 0.4, r + age * 0.4); c = (light * 0.75 + 0.30) * (0.8 + 0.5 * dot_); }
		else if (kind == 5) a *= 0.30 * smoothstep(1.0, 0.2, age);
		else a *= smoothstep(1.0, 0.6, age);
		a *= clamp(gap / (kind == 2 ? 0.08 : 0.7), 0.0, 1.0) * smoothstep(0.15, 1.0, -VERTEX.z);
		ALBEDO = c * a; ALPHA = a;
	}
}
