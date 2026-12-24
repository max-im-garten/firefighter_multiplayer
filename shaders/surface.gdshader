shader_type spatial;
// Everything solid: shiny toy plastic that can get wet, burn black and glow
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = col.rgb;
	if (kind == 1) { float n = noise(vec3(wp.x, 0.0, wp.z) * 0.35); c *= mix(0.88, 1.08, smoothstep(0.45, 0.55, n)); }
	if (kind == 6) c *= 0.96 + 0.08 * step(0.5, noise(wp * 0.6));
	float burnt = smoothstep(0.0, 0.7, char_ * 1.3 - noise(wp * 5.0) * 0.5);
	c = mix(c, vec3(0.045, 0.035, 0.04), burnt);
	c *= 1.0 - 0.3 * wet;
	ALBEDO = c;
	ROUGHNESS = kind == 1 || kind == 6 || kind == 3 ? 0.9 : mix(0.36, 0.1, wet);
	if (kind == 5) ROUGHNESS = mix(0.6, 0.12, wet);
	METALLIC = kind == 4 ? 0.35 : 0.0;
	SPECULAR = 0.5;
	RIM = kind == 1 || kind == 6 ? 0.0 : 0.25;
	EMISSION = kind == 2 ? c * 1.6 : vec3(1.0, 0.27, 0.03) * ember * (0.5 + 1.6 * smoothstep(0.35, 0.75, noise(wp * 7.0 + TIME * 0.6)));
}
