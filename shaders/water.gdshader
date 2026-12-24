shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Water in flight. INSTANCE_CUSTOM: seed, whiteness
uniform int look = 0;
varying float seed; varying float white; varying vec3 mp;
void vertex() { seed = INSTANCE_CUSTOM.x; white = INSTANCE_CUSTOM.y; mp = VERTEX; }
void fragment() {
	vec3 a = vec3(0.10, 0.52, 0.95); vec3 b = vec3(0.45, 0.85, 1.0);
	float f = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	if (look == 0) { ALBEDO = mix(a, b, clamp(seed + f * 0.6, 0.0, 1.0)); ROUGHNESS = 0.05; SPECULAR = 0.8; EMISSION = ALBEDO * 0.28; }
	else if (look == 1) { ALBEDO = seed > 0.75 ? vec3(0.9, 0.97, 1.0) : (seed > 0.35 ? vec3(0.17, 0.62, 0.93) : vec3(0.0, 0.25, 0.68)); EMISSION = ALBEDO * 0.5; ROUGHNESS = 1.0; }
	else if (look == 2) { ALBEDO = vec3(0.0); EMISSION = seed > 0.6 ? vec3(0.95, 0.99, 1.0) : vec3(0.16, 0.66, 1.0); }
	else { ALBEDO = seed > 0.8 ? vec3(0.9, 0.93, 0.95) : (seed > 0.4 ? vec3(0.24, 0.6, 0.85) : vec3(0.1, 0.38, 0.72)); ROUGHNESS = 0.9; EMISSION = ALBEDO * 0.25; }
	ALBEDO = mix(ALBEDO, vec3(1.0), white * 0.6);
}
