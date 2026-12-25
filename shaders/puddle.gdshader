shader_type spatial;
render_mode blend_mix, fog_disabled, depth_draw_never, shadows_disabled;
// Water on the ground: dark, wet edge, mirrors the sky. INSTANCE_CUSTOM: amount, seed
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sky_color : source_color = vec3(0.5, 0.6, 0.75);
uniform vec3 sun_dir = vec3(0.4, 0.6, 0.3);
varying vec2 k; varying vec3 wp;
void vertex() { k = INSTANCE_CUSTOM.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(UV * 2.0 - 1.0); float n = texture(noise_tex, wp.xz * 0.16).r;
	float v = k.x * 1.25 - r + (n - 0.5) * 1.1;
	float wetness = smoothstep(0.0, 0.35, v); float pool = smoothstep(0.38, 0.5, v);
	vec2 rip = vec2(texture(noise_tex, wp.xz * 0.5 + TIME * 0.05).r, texture(noise_tex, wp.xz * 0.5 - TIME * 0.06).r) - 0.5;
	vec3 see = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); vec3 up = normalize(vec3(rip.x * 0.25, 1.0, rip.y * 0.25));
	float fres = pow(1.0 - clamp(dot(see, up), 0.0, 1.0), 3.0);
	float spec = pow(clamp(dot(reflect(-see, up), normalize(sun_dir)), 0.0, 1.0), 180.0);
	ALBEDO = vec3(0.05, 0.045, 0.035);
	EMISSION = pool * (sky_color * (0.10 + 0.9 * fres) + vec3(1.0, 0.85, 0.6) * spec);
	ROUGHNESS = 0.25; ALPHA = max(wetness * 0.30, pool * (0.38 + 0.5 * fres)) * smoothstep(1.0, 0.85, r);
}
