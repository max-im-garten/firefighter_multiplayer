shader_type spatial;
// Comic: flat colours, one hard shadow, dots in the shade, ink lines on every edge
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = col.rgb;
	if (kind == 1) { float n = noise(vec3(wp.x, 0.0, wp.z) * 0.5); c *= n > 0.62 ? 0.86 : 1.0; }
	float burnt = step(noise(wp * 4.0) * 0.8 + 0.1, char_);
	c = mix(c, vec3(0.08, 0.07, 0.1), burnt);
	c *= 1.0 - 0.28 * wet;
	if (UV2.x > 0.0 && kind != 1 && kind != 6) {
		vec2 e = min(UV, UV2 - UV); vec2 w = fwidth(UV) * 1.1 + 0.004;
		float line = min(smoothstep(0.0, 1.0, e.x / w.x - 0.6), smoothstep(0.0, 1.0, e.y / w.y - 0.6));
		c = mix(vec3(0.05, 0.04, 0.09), c, max(line, smoothstep(18.0, 40.0, -VERTEX.z)));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = kind == 2 ? c * 0.9 : vec3(1.0, 0.3, 0.0) * ember * step(0.5, noise(wp * 6.0 + TIME * 0.5));
}
void light() {
	float l = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	l *= mix(0.45, 1.0, ATTENUATION);
	vec2 g = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * FRAGCOORD.xy / 7.0;
	float dots = length(fract(g) - 0.5);
	float lit = smoothstep(0.60, 0.62, l);
	float half_ = smoothstep(0.38, 0.60, l); // the dots get smaller towards the light
	float shade = max(lit, step(0.62 - half_ * 0.62, dots) * step(0.38, l) * 0.8);
	if (!LIGHT_IS_DIRECTIONAL) shade = step(0.25, ATTENUATION * l);
	DIFFUSE_LIGHT += shade * LIGHT_COLOR / PI;
}
