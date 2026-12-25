// what: 0 floorboards, 1 wallpaper, 2 play rug, 3 the garden behind the glass, 4 child's drawing. All drawn in world metres
shader_type spatial;
#include "noise.gdshaderinc"
uniform int what = 0;
uniform vec4 rug = vec4(-0.5, -9.0, 14.5, 16.0); // middle x z, half size
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float rbox(vec2 p, vec2 c, vec2 h, float r) { vec2 q = abs(p - c) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float aas(float d) { float w = fwidth(d) + 0.012; return 1.0 - smoothstep(-w, w, d); }
void fragment() {
	if (what == 0) {
		float bw = 2.3; float b = floor(wp.x / bw); float L = 19.0; float zz = wp.z + h12(vec2(b, 3.0)) * L; float k = floor(zz / L); float id = h12(vec2(b * 7.0, k)); vec2 f = vec2(fract(wp.x / bw) * bw, fract(zz / L) * L);
		vec3 q = vec3(wp.x + id * 31.0, id * 17.0, wp.z + id * 77.0); float warp = n3(q * vec3(0.9, 1, 0.16)); float rr = (wp.x + warp * 1.6) * 5.5; float r = fract(rr + n3(q * vec3(5, 1, 0.5)) * 0.6); r = smoothstep(0.0, 0.7, r) * (1.0 - smoothstep(0.85, 1.0, r)); r = mix(r, 0.5, clamp(fwidth(rr) * 1.4, 0.0, 1.0));
		float fade = clamp(1.0 - fwidth(wp.x) * 14.0, 0.0, 1.0); float fib = mix(0.5, n3(q * vec3(38, 1, 1.4)), fade);
		vec3 c = mix(vec3(0.42, 0.215, 0.085), vec3(0.56, 0.32, 0.145), id) * (0.78 + 0.26 * (1.0 - r) + 0.26 * (fib - 0.5) + 0.12 * warp);
		float gap = min(min(f.x, bw - f.x), min(f.y, L - f.y)); float w = fwidth(wp.x) + 0.015; c *= mix(0.25, 1.0, smoothstep(0.0, 0.035 + w, gap)); 
		float dr = rbox(wp.xz, rug.xy, rug.zw, 1.6); c *= 0.45 + 0.55 * smoothstep(-0.1, 0.9, dr); // contact shadow of the rug
		ALBEDO = c; ROUGHNESS = 0.30 + 0.2 * fib + 0.1 * r; SPECULAR = 0.5; NORMAL = bump(NORMAL, VERTEX, smoothstep(0.0, 0.05, gap) * 0.02 + fib * 0.002, 0.6 * fade);
	} else if (what == 1) {
		float u = abs(wn.z) > 0.5 ? wp.x : wp.z; vec2 p = vec2(u, wp.y); float s = smoothstep(0.46, 0.5, abs(fract(p.x / 3.2) - 0.5) * 1.0 + 0.23);
		vec3 a = vec3(0.50, 0.60, 0.55); vec3 b = vec3(0.60, 0.68, 0.60); vec3 c = mix(a, b, s);
		// little printed clouds and stars between the stripes
		vec2 cell = p / vec2(3.2, 3.6); cell.y += 0.5 * mod(floor(cell.x), 2.0); vec2 i = floor(cell); vec2 q = (fract(cell) - 0.5) * vec2(3.2, 3.6);
		float cl = min(min(length(q - vec2(-0.32, 0)) - 0.27, length(q - vec2(0.05, 0.16)) - 0.36), min(length(q - vec2(0.42, 0.0)) - 0.25, rbox(q, vec2(0.05, -0.14), vec2(0.55, 0.13), 0.12)));
		float an = atan(q.y, q.x); float st = length(q) - 0.20 * (1.0 + 0.32 * cos(an * 5.0)); float d = mod(i.x + i.y * 2.0, 3.0) < 1.0 ? cl : st; vec3 mc = mod(i.x + i.y * 2.0, 3.0) < 1.0 ? vec3(0.86, 0.85, 0.77) : vec3(0.80, 0.58, 0.22);
		c = mix(c, mc, aas(d) * 0.75); c *= 0.95 + 0.08 * n2(p * 0.7); c *= 0.62 + 0.38 * smoothstep(1.8, 9.0, wp.y);
		ALBEDO = c; ROUGHNESS = 0.9; SPECULAR = 0.2;
	} else if (what == 2) {
		vec2 p = wp.xz; float edge = rbox(p, rug.xy, rug.zw, 1.6);
		vec3 grass = mix(vec3(0.215, 0.30, 0.125), vec3(0.255, 0.35, 0.15), smoothstep(0.4, 0.6, n2(p * 0.35)));
		float road = min(min(seg(p, vec2(-15, -2.6), vec2(-6, -4.4)), seg(p, vec2(-6, -4.4), vec2(-1.5, -2.2))), min(seg(p, vec2(-1.5, -2.2), vec2(5.5, -1.0)), seg(p, vec2(5.5, -1.0), vec2(14, -2.6))));
		road = min(road, min(seg(p, vec2(5.8, -1.0), vec2(8.2, -9.0)), seg(p, vec2(8.2, -9.0), vec2(8.5, -17.0)))); road = min(road, seg(p, vec2(-1.5, -2.2), vec2(-2.0, 8.0)));
		float yard = rbox(p, vec2(0.0, -8.6), vec2(4.3, 4.4), 0.9); road = min(road, max(yard + 1.5, 0.0));
		vec3 c = grass; c = mix(c, vec3(0.75, 0.70, 0.55), aas(road - 1.72)); c = mix(c, vec3(0.20, 0.225, 0.25), aas(road - 1.5));
		c = mix(c, vec3(0.46, 0.36, 0.20), aas(yard));
		float fl = length(fract(p * 0.55 + 0.2) - 0.5 + (h12(floor(p * 0.55 + 0.2)) - 0.5) * 0.5) - 0.10; float ok = step(0.72, h12(floor(p * 0.55 + 0.2) + 9.0)) * step(2.0, road) * step(0.3, yard) * step(edge, -2.4); c = mix(c, h12(floor(p * 0.55 + 0.2) + 3.0) > 0.5 ? vec3(0.75, 0.68, 0.52) : vec3(0.72, 0.42, 0.08), (1.0 - smoothstep(-0.012, 0.012, fl)) * ok);
		c = mix(c, vec3(0.50, 0.085, 0.05), aas(-edge - 0.55)); c = mix(c, vec3(0.72, 0.62, 0.42), aas(abs(edge + 0.75) - 0.09));
		// woven loops
		vec2 lp = p * 24.0; lp.x += 0.5 * mod(floor(lp.y), 2.0); vec2 li = floor(lp); vec2 lf = fract(lp) - 0.5; float f = clamp(1.3 - length(fwidth(lp)) * 1.5, 0.0, 1.0); float hgt = 1.0 - smoothstep(0.1, 0.55, length(lf * vec2(1.0, 1.15)));
		c *= mix(0.80, 0.62 + 0.42 * hgt, f) * (0.90 + 0.2 * mix(0.5, h12(li), max(f, 0.25))) * (0.9 + 0.2 * n2(p * 1.3));
		ALBEDO = c * COLOR.r; ROUGHNESS = 1.0; SPECULAR = 0.08; NORMAL = bump(NORMAL, VERTEX, hgt * 0.03, 0.7 * f);
	} else if (what == 3) {
		vec2 p = vec2(wp.z, wp.y); vec3 c = mix(vec3(1.0, 0.97, 0.86), vec3(0.72, 0.88, 1.0), smoothstep(6.0, 26.0, p.y)); float t = n2(p * 0.22 + 4.0) * 0.6 + n2(p * 0.5) * 0.4; 
		c = mix(c, mix(vec3(0.42, 0.60, 0.22), vec3(0.80, 0.86, 0.42), n2(p * 0.45 + 9.0)), smoothstep(0.35, 0.65, t + (13.0 - p.y) * 0.05)); ALBEDO = vec3(0.0); SPECULAR = 0.0; EMISSION = c * 1.05;
	}
	if (what == 4) { // a fire engine, drawn by somebody aged five
		vec2 p = UV * vec2(8.0, 6.0); p.y = 6.0 - p.y; p += 0.10 * (vec2(n2(p * 1.7), n2(p * 1.7 + 9.0)) - 0.5); vec3 c = vec3(0.90, 0.87, 0.78); float g = n2(p * vec2(26, 26));
		float s = step(0.36, g + 0.25 * n2(p * vec2(3.0, 40.0))); float a = min(rbox(p, vec2(3.4, 2.6), vec2(1.9, 0.8), 0.1), rbox(p, vec2(5.6, 2.3), vec2(0.8, 1.1), 0.1)); c = mix(c, vec3(0.70, 0.06, 0.03), aas(a) * s);
		c = mix(c, vec3(0.35, 0.60, 0.85), aas(rbox(p, vec2(5.7, 2.9), vec2(0.45, 0.35), 0.05)) * s); c = mix(c, vec3(0.04), aas(min(abs(length(p - vec2(2.6, 1.5)) - 0.42), abs(length(p - vec2(5.3, 1.4)) - 0.42)) - 0.09) * s);
		c = mix(c, vec3(0.55, 0.32, 0.05), aas(min(abs(p.y - 3.7 - (p.x - 1.5) * 0.12), abs(p.y - 4.05 - (p.x - 1.5) * 0.12)) - 0.05) * step(1.4, p.x) * step(p.x, 5.4) * s); c = mix(c, vec3(0.12, 0.42, 0.08), aas(abs(p.y - 0.75 + 0.08 * sin(p.x * 9.0)) - 0.12) * s);
		vec2 q = p - vec2(6.9, 4.9); float an = atan(q.y, q.x); c = mix(c, vec3(0.92, 0.60, 0.04), aas(min(length(q) - 0.42, max(abs(fract(an * 1.432) - 0.5) * length(q) - 0.05, max(length(q) - 0.85, 0.55 - length(q))))) * s);
		ALBEDO = c; ROUGHNESS = 0.9; SPECULAR = 0.2;
	}
}
