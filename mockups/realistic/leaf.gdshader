shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// Cards with leaves or grass on them. The normals point out of the crown, so that a tree is lit like one big soft thing
uniform sampler2D tex : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float cut = 0.45;
uniform vec3 tint : source_color = vec3(1.0);
uniform float boost = 0.25;
uniform float wind = 0.02;
uniform float shine = 0.6;
varying vec3 wn; varying float along;
void vertex() { along = 1.0 - UV.y; vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; VERTEX.x += sin(TIME * 1.3 + w.x * 2.0 + w.z) * wind * along; }
void fragment() {
	vec4 t = texture(tex, UV); vec2 s = vec2(textureSize(tex, 0)); vec2 dx = dFdx(UV * s), dy = dFdy(UV * s); float lod = max(0.0, 0.5 * log2(max(dot(dx, dx), dot(dy, dy))));
	ALPHA = t.a * (1.0 + lod * boost); ALPHA_SCISSOR_THRESHOLD = cut; ALPHA_ANTIALIASING_EDGE = cut + 0.15; ALPHA_TEXTURE_COORDINATE = UV * s;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL; NORMAL = normalize(mix(normalize(NORMAL), vec3(0.0, 0.0, 1.0), 0.0));
	ALBEDO = t.rgb * COLOR.rgb * tint; ROUGHNESS = 0.62; BACKLIGHT = t.rgb * COLOR.rgb * tint * vec3(0.75, 0.85, 0.30) * shine;
}
