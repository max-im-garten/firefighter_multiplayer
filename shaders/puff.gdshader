shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
// Smoke, steam, drops and sparks. INSTANCE_CUSTOM: glow, seed, age, unused. COLOR: colour of the puff
uniform int look = 0;
varying vec3 tint; varying float glow; varying float seed; varying vec3 mp;
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	tint = INSTANCE_CUSTOM.w > 0.5 ? COLOR.rgb : COLOR.rgb; glow = INSTANCE_CUSTOM.x; seed = INSTANCE_CUSTOM.y; mp = VERTEX;
	if (look == 0 || look == 2) VERTEX *= 1.0 + 0.14 * sin(VERTEX.x * 9.0 + seed * 20.0 + TIME * 1.5) * cos(VERTEX.y * 8.0 + seed * 9.0);
	if (look == 1 || look == 3) {
		vec3 right = INV_VIEW_MATRIX[0].xyz; vec3 up = INV_VIEW_MATRIX[1].xyz; float sc = length(MODEL_MATRIX[1].xyz);
		vec3 w = MODEL_MATRIX[3].xyz + (right * VERTEX.x + up * VERTEX.y) * sc;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz; NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.2, 1.0, 0.3));
	}
}
void fragment() {
	vec3 c = tint;
	if (look == 1) { vec2 q = floor(mp.xy * 9.0) / 9.0 + 0.055; float d = length(q) + (h1(q + seed) - 0.5) * 0.35; if (d > 0.95) discard; c *= d > 0.62 ? 0.72 : (q.x + q.y < -0.2 ? 0.86 : 1.1); }
	if (look == 3) { float a = atan(mp.y, mp.x); float d = length(mp.xy); float edge = 0.82 + 0.14 * abs(sin(a * 3.0 + seed * 6.0)); if (d > edge) discard; c *= d > edge - 0.09 ? 1.25 : 0.9 + 0.14 * h1(floor(mp.xy * 30.0)); }
	if (look == 2) c *= dot(normalize(NORMAL), normalize((VIEW_MATRIX * vec4(0.4, 1.0, 0.3, 0.0)).xyz)) > 0.1 ? 1.0 : 0.72;
	ALBEDO = c; ROUGHNESS = 1.0;
	EMISSION = c * (glow * 1.5 + (look == 2 ? 0.45 : 0.12));
}
