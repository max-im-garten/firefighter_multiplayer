// painted (raw = 0) or oiled (raw = 1) wood with solid grain. UV/UV2 = place in the plank, UV2.y = which plank, COLOR.a = 1 - worn edge
shader_type spatial;
#include "noise.gdshaderinc"
uniform float raw = 0.0;
uniform float gloss = 0.5;
uniform float wear = 1.0;
uniform float grainy = 1.0;
uniform float burnt = 0.0; // 1 = black corners turn into charcoal with a last glow in the cracks
varying vec3 g;
varying float id;
void vertex() { g = vec3(UV, UV2.x); id = UV2.y; }
void fragment() {
	vec3 col = COLOR.rgb * COLOR.rgb;
	float far = length(fwidth(g));
	vec3 q = g + vec3(id * 37.0, id * 11.0, id * 91.0);
	// year rings: long tubes around a wandering heart outside of the plank
	vec2 c = g.xy + (vec2(h13(vec3(id * 91.7, 1, 2)), h13(vec3(id * 47.3, 5, 3))) - 0.5) * 1.1 + 0.05 * (vec2(n3(q * vec3(1.5, 1.5, 0.7)), n3(q.yxz * vec3(1.5, 1.5, 0.7) + 9.0)) - 0.5);
	float rr = length(c) * 26.0 + n3(q * vec3(5, 5, 0.8)) * 1.6;
	float ring = fract(rr); ring = smoothstep(0.0, 0.75, ring) * (1.0 - smoothstep(0.86, 1.0, ring));
	ring = mix(ring, 0.5, clamp(fwidth(rr) * 1.6, 0.0, 1.0));
	float fib = n3(q * vec3(95, 95, 3.2)) * 0.6 + n3(q * vec3(190, 190, 7)) * 0.4;
	fib = mix(fib, 0.5, clamp(far * 60.0, 0.0, 1.0));
	float blot = n3(q * vec3(3.0, 3.0, 1.2));
	vec3 birch = mix(vec3(0.60, 0.36, 0.165), vec3(0.76, 0.53, 0.29), blot) * (0.72 + 0.3 * (1.0 - ring) + 0.22 * (fib - 0.5) + 0.12);
	vec3 oiled = col * (0.80 + 0.30 * (1.0 - ring) + 0.36 * (fib - 0.5)) * (0.9 + 0.2 * blot);
	float ao = clamp(max(col.r, max(col.g, col.b)) * 2.0, 0.0, 1.0);
	// paint: thin, so that the grain still shows a little; brush streaks; rubbed off at the edges
	vec3 paint = col * (1.0 + grainy * (-0.05 + 0.07 * (1.0 - ring) + 0.18 * (fib - 0.5) + 0.10 * (blot - 0.5)));
	float e = (1.0 - COLOR.a) * wear;
	float rub = n3(q * 9.0) * 0.55 + n3(q * 28.0) * 0.3 + fib * 0.15;
	float w = smoothstep(0.70, 0.80, e * 0.62 + rub * 0.62 - 0.08) * step(0.12, e);
	float chip = smoothstep(0.88, 0.89, n3(q * 17.0 + 40.0)) * smoothstep(0.6, 0.7, n3(q * 2.1 + 7.0)) * wear * 0.7;
	w = max(w, chip * step(0.02, e)) * (1.0 - raw);
	paint *= 1.0 - 0.25 * smoothstep(0.55, 0.72, e * 0.62 + rub * 0.62 - 0.08) * step(0.12, e) * (1.0 - w);
	ALBEDO = mix(mix(paint, birch * mix(0.45, 1.0, ao), w), oiled, raw);
	float hgt = (-ring * 0.0010 + fib * 0.0011) * grainy - w * 0.0025;
	float ch = 0.0;
	if (burnt > 0.5) {
		float m = max(col.r, max(col.g, col.b)); ch = 1.0 - smoothstep(0.012, 0.07, m + (blot - 0.5) * 0.05 + (n3(q * 6.0) - 0.5) * 0.05);
		vec3 p = q * vec3(4.2, 4.2, 2.6); p += 0.75 * (vec3(n3(q * 3.1), n3(q * 3.1 + 5.0), n3(q * 3.1 + 9.0)) - 0.5); p.xy += 0.5 * vec2(h12(vec2(floor(p.z), 1.0)), h12(vec2(floor(p.z), 7.0)));
		vec3 cc = abs(fract(p) - 0.5) * 2.0; float cw = max(cc.x, max(cc.y, cc.z)); float crk = smoothstep(0.84, 0.99, cw) * (1.0 - clamp(far * 3.0, 0.0, 0.7)); float a = n3(q * 11.0);
		vec3 coal = mix(vec3(0.016, 0.013, 0.012), vec3(0.075, 0.068, 0.064), a * a * 0.8 + e * 0.35) * (1.0 - crk * 0.7);
		ALBEDO = mix(ALBEDO * mix(vec3(0.45, 0.36, 0.30), vec3(1.0), smoothstep(0.0, 0.3, m)), coal, ch);
		EMISSION = vec3(1.0, 0.20, 0.03) * ch * crk * smoothstep(0.62, 0.85, n3(q * 1.3 + 3.0)) * 1.3; hgt = mix(hgt, -crk * 0.03 + a * 0.008, ch);
	}
	NORMAL = bump(NORMAL, VERTEX, hgt, mix(0.42, 0.8, max(ch, max(raw, w))) * (1.0 - clamp(far * 30.0, 0.0, 0.9) * (1.0 - ch)));
	ROUGHNESS = mix(mix(0.62, 0.20, gloss) + 0.12 * (blot - 0.5) + 0.1 * (fib - 0.5), 0.72, max(w, raw * 0.55)); ROUGHNESS = mix(ROUGHNESS, 0.75, ch);
	SPECULAR = mix(0.5, 0.35, w);
}
