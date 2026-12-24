shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// The black outline of the comic style: the same shape again, a little bigger, seen from inside
uniform float width = 0.018;
void vertex() {
	vec3 d = COLOR.a < 0.5 ? COLOR.rgb * 2.0 - 1.0 : NORMAL;
	float dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX += normalize(d) * (width * 0.35 + dist * 0.0022) / max(s, vec3(0.01));
}
void fragment() { ALBEDO = vec3(0.012, 0.01, 0.025); }
