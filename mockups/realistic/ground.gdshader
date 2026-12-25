shader_type spatial;
// Lawn, gravel, mud, puddles and burnt grass, mixed with a map of the yard
uniform sampler2D map : repeat_disable, filter_linear_mipmap;
uniform sampler2D grunge : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D la : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D ln : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ga : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D gn : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sa : repeat_enable, filter_linear_mipmap_anisotropic; uniform sampler2D sn : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float far = length(p - vec2(0.0, -4.0));
	vec4 m = texture(map, p / 64.0 + 0.5); vec3 g = texture(grunge, p / 9.0).rgb; vec3 g2 = texture(grunge, p / 47.0).rgb;
	float inside = step(abs(p.x), 31.5) * step(abs(p.y), 31.5); m *= inside;
	vec3 lawn = mix(vec3(0.200, 0.250, 0.080), vec3(0.290, 0.280, 0.120), smoothstep(0.45, 0.8, g.r)) * mix(vec3(1.0), texture(la, p / 1.5).rgb * 2.0, 0.8) * (0.75 + 0.5 * g2.r);
	vec3 field = mix(vec3(0.33, 0.39, 0.13), vec3(0.56, 0.50, 0.23), smoothstep(0.42, 0.62, texture(grunge, p / 210.0).r)); lawn = mix(lawn, field * (0.8 + 0.4 * g.r), smoothstep(24.0, 55.0, far));
	vec3 lnn = texture(ln, p / 1.5).rgb, gnn = texture(gn, p / 1.1).rgb, snn = texture(sn, p / 1.7).rgb;
	float gh = texture(ga, p / 1.1).g; float gk = smoothstep(0.35, 0.65, m.r + (gh - 0.45) * 0.5);
	vec3 c = mix(lawn, vec3(0.235, 0.205, 0.165) * texture(ga, p / 1.1).rgb * 2.0 * (0.75 + 0.5 * g.r), gk); vec2 n = mix(lnn.rg, gnn.rg, gk) * 2.0 - 1.0; float r = mix(0.95, 0.88, gk);
	float mk = smoothstep(0.30, 0.62, m.g + (g.r - 0.5) * 0.5 + (gh - 0.5) * 0.2); vec3 sa3 = texture(sa, p / 1.7).rgb * 2.0;
	c = mix(c, vec3(0.135, 0.105, 0.074) * sa3 * (0.7 + 0.6 * g.g), mk * 0.93); n = mix(n, (snn.rg * 2.0 - 1.0) * 1.2, mk); r = mix(r, 0.62 + (snn.b - 0.5) * 0.8, mk);
	float bk = smoothstep(0.25, 0.75, m.a + (g.r - 0.5) * 0.7) * (1.0 - 0.5 * mk); c = mix(c, vec3(0.018, 0.016, 0.014) * (0.6 + 1.2 * texture(la, p / 0.8).g), bk * 0.92);
	float w = smoothstep(0.40, 0.50, m.b + (0.5 - snn.b) * 0.12 + (0.5 - g.r) * 0.25); float damp = smoothstep(0.05, 0.5, m.b);
	c *= 1.0 - 0.45 * damp; r = mix(r, 0.45, damp * 0.7); c = mix(c, vec3(0.045, 0.034, 0.022), w * 0.85); n *= 1.0 - w * 0.97; r = mix(r, 0.05, w);
	n *= smoothstep(60.0, 12.0, far); vec3 wn = normalize(NORMAL * mat3(VIEW_MATRIX) + vec3(n.x, 0.0, n.y) * 0.9);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz); ALBEDO = c; ROUGHNESS = r; SPECULAR = mix(0.35, 0.5, w);
}
