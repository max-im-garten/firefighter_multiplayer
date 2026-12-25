shader_type spatial;
render_mode diffuse_lambert;
// Everything solid. Can take a colour, get wet, burn (it goes dark, cracks, shrinks and sags) and glow
#include "clay.gdshaderinc"
uniform vec4 col : source_color = vec4(1.0);
uniform bool corners = true; // colours in the corners of the mesh count
uniform bool rest = false; // UV and UV2.x hold the place on the piece before bending, UV2.y says how much of tint it takes
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 shine : source_color = vec3(0.0); // glows by itself
uniform float char_ = 0.0; // 0 fresh, 1 burnt black
uniform float ember = 0.0;
uniform float flat_light = 0.0; // painted things far away: no shadows
varying vec3 p;
varying vec3 pn;
varying vec3 paint;

void vertex() {
	p = rest ? vec3(UV, UV2.x) : VERTEX;
	pn = NORMAL;
	paint = (corners ? COLOR.rgb : vec3(1.0)) * col.rgb * mix(vec3(1.0), tint.rgb, rest ? UV2.y : 0.0);
	if (char_ > 0.0) {
		vec3 w = sin(p * 11.0 + sin(p.yzx * 7.0) * 2.0);
		VERTEX -= NORMAL * char_ * (0.02 + 0.014 * w.x) + vec3(0.0, char_ * char_ * 0.035 * (1.0 + w.z), 0.0);
	}
}
void fragment() {
	vec3 slope;
	vec2 s = clay_skin(p, normalize(pn), slope);
	vec3 c = paint * (0.90 + 0.20 * s.x * (1.0 - glaze)) * (1.0 - 0.28 * wet);
	float crack = 1.0 - smoothstep(0.02, 0.34, s.y);
	if (char_ > 0.0) {
		float b = char_ * 1.35 - s.x * 0.35;
		c = mix(c, c * vec3(0.50, 0.33, 0.22), smoothstep(0.0, 0.3, b));
		c = mix(c, vec3(0.030, 0.026, 0.028) * (0.7 + 0.8 * s.x), smoothstep(0.2, 0.75, b));
		c *= 1.0 - 0.75 * crack * smoothstep(0.1, 0.5, char_);
	}
	NORMAL = clay_normal(normalize(NORMAL), dFdx(VERTEX), dFdy(VERTEX), dFdx(p), dFdy(p), slope);
	ALBEDO = c * (1.0 - flat_light);
	ROUGHNESS = clay_rough(s.x);
	SPECULAR = mix(0.38, 0.6, max(glaze, wet));
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.5);
	float pulse = 0.65 + 0.35 * sin(TIME * 2.3 + p.x * 9.0 + p.y * 7.0);
	EMISSION = shine + c * (rim * 0.10 * (1.0 - flat_light) + flat_light) + vec3(1.0, 0.24, 0.03) * ember * pulse * (crack * 2.2 + 0.25 * s.x);
}
