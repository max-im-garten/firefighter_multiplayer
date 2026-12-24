shader_type spatial;
render_mode specular_disabled;
// Pixel Storybook: every surface has a coarse pixel pattern, 14 to the metre
#include "common.gdshaderinc"
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); lp = VERTEX; }
void fragment() {
	vec3 q = floor((kind == 1 || kind == 6 ? wp : lp) * 14.0 + 0.01);
	vec3 c = col.rgb;
	float h = hash(q + 0.5);
	if (kind == 1) { float n = noise(vec3(q.x, 0.0, q.z) * 0.04); c *= n > 0.52 ? 1.12 : 0.94; if (h > 0.93) c *= 1.35; else if (h < 0.1) c *= 0.75; }
	else if (kind == 5) { c *= mod(q.y, 4.0) < 1.0 ? 0.66 : (h > 0.8 ? 1.14 : (h < 0.15 ? 0.84 : 1.0)); }
	else if (kind != 2) c *= h > 0.9 ? 1.08 : (h < 0.12 ? 0.9 : 1.0);
	if (UV2.x > 0.0 && kind != 1 && kind != 6 && min(UV2.x, UV2.y) > 0.25) { // darker frame, lighter top edge: like drawn sprites
		vec2 e = min(UV, UV2 - UV); if (min(e.x, e.y) < 0.07) c *= (UV2.y - UV.y < 0.07 && abs(wn.y) < 0.5) ? 1.25 : 0.7; }
	if (char_ > hash(q * 1.7) * 0.8 + 0.05) c = vec3(0.09, 0.06, 0.09) * (h > 0.7 ? 1.7 : 1.0);
	c *= 1.0 - 0.35 * wet;
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = kind == 2 ? c * 1.2 : vec3(1.0, 0.35, 0.05) * step(0.5, ember * 1.3 * hash(q + floor(TIME * 4.0)));
}
