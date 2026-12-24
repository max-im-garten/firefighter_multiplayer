shader_type spatial;
// Cardboard: painted boxes with worn edges. Thin sides show the waves of the corrugated board
#include "common.gdshaderinc"
varying vec3 wp;
varying vec3 lp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; lp = VERTEX; }
void fragment() {
	vec3 kraft = vec3(0.60, 0.40, 0.22);
	vec3 p = kind == 1 || kind == 6 ? wp : lp;
	float fibre = noise(p * vec3(60.0, 9.0, 60.0)) * 0.5 + noise(p * 24.0) * 0.5;
	float brush = noise(p * vec3(3.0, 26.0, 3.0));
	vec3 paint = mix(col.rgb, kraft, 0.12) * (0.86 + 0.24 * brush);
	float worn = 0.0;
	if (UV2.x > 0.0 && kind != 1 && kind != 6) {
		vec2 e = min(UV, UV2 - UV); float d = min(e.x, e.y);
		float thin = min(UV2.x, UV2.y);
		if (thin < 0.13 && max(UV2.x, UV2.y) > 0.4) { // the open side of the board
			float along = UV2.x > UV2.y ? UV.x : UV.y; float across = (UV2.x > UV2.y ? UV.y : UV.x) / thin;
			float wave = abs(across - 0.5 - 0.3 * sin(along * 75.0));
			paint = kraft * (wave < 0.14 || across < 0.14 || across > 0.86 ? 1.25 : 0.42); }
		else worn = smoothstep(0.045, 0.0, d - 0.03 * noise(p * 14.0)); }
	if (kind == 1) { float n = noise(vec3(wp.x, 0.0, wp.z) * 0.8); paint *= n > 0.55 ? 0.9 : 1.02; float fold = abs(fract(wp.x / 4.0) - 0.5); worn = smoothstep(0.012, 0.0, fold) * 0.35; }
	vec3 c = mix(paint, kraft * 1.35, worn * 0.8);
	c *= 0.9 + 0.2 * fibre;
	c = mix(c, vec3(0.07, 0.05, 0.04), smoothstep(0.0, 0.35, char_ * 1.35 - noise(p * 6.0)));
	c *= 1.0 - 0.38 * wet;
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	EMISSION = kind == 2 ? c * 0.8 : vec3(1.0, 0.3, 0.05) * ember * step(0.45, noise(p * 9.0 + floor(TIME * 8.0) * 0.2)) * 0.9;
}
