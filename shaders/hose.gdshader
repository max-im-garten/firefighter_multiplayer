shader_type spatial;
render_mode diffuse_lambert, cull_back;
// One rolled sausage of clay. The mesh (Rope.tube) is a list of rings that know their place along the hose; this shader puts
// them on a smooth curve through the points of the hose. Water, balloon, bulges and the foot are worked out here, too.
#include "clay.gdshaderinc"
const int SIZE = 112; // the same as Rope.ROOM
const float R = 0.055;
const float STEP = 0.3; // from one cream ring to the next
uniform vec4 way[SIZE]; // points of the hose, one extra at each end; w: 1 where it lies on something
uniform vec4 ups[SIZE]; // which side is up, so that nothing twists
uniform float last = 3.0; // number of the last point
uniform float seg = 0.26;
uniform float tail = 1.0; // how long the last piece is, compared with the others
uniform float len = 1.0; // metres
uniform float front = 1000.0; // so far the water has come
uniform float flow = 0.0; // strength of the pulses
uniform float foot = -9.0; // somebody stands here
uniform vec2 balloon = vec2(-9.0, 0.0); // place, size: behind a foot, or on its way to the nozzle
uniform vec3 blue : source_color = vec3(0.247, 0.561, 0.769);
uniform vec3 cream : source_color = vec3(0.945, 0.886, 0.753);
varying vec3 p;
varying vec3 pn;
varying float ring;
varying float shade;
varying float below;

float lump(float d, float size, float wide) { // round, with a soft neck at both ends
	float x = d / (wide * (0.75 + 0.35 * sqrt(size)));
	float q = max(0.0, 1.0 - x * x);
	return size * (0.88 * q / sqrt(q + 0.12) * 1.058 + 0.12 * exp(-x * x * 2.2));
}
// Half width and half height at this place
vec2 fat(float s, float a) {
	float full = smoothstep(front + 0.30, front - 0.12, s);
	float head = exp(-pow((s - front + 0.25) / 0.28, 2.0)); // the head of the wave is a little thicker
	float n = 1.0 + 0.045 * sin(s * 7.3) + 0.03 * sin(s * 17.1 + 1.0);
	vec2 r = mix(vec2(0.074 + 0.006 * sin(s * 11.0), 0.019 + 0.005 * sin(s * 9.0 + 2.0)), vec2(R), full) * n;
	r *= 1.0 + 0.35 * head;
	float wave = max(0.0, sin(s * 4.2 - TIME * 34.0));
	r *= 1.0 + full * flow * 0.20 * wave * wave;
	float wob = 1.0 + 0.05 * balloon.y * sin(TIME * 21.0) + 0.03 * balloon.y * sin(TIME * 13.0 + a * 2.0);
	if (balloon.y > 0.0) { r += R * lump(s - balloon.x, balloon.y * wob, 0.22); }
	r *= mix(vec2(1.0), vec2(1.3, 0.42), exp(-pow((s - foot) / 0.13, 2.0)));
	return r;
}
void vertex() {
	float s = UV.x;
	float a = UV.y;
	float k = floor(s / STEP + 0.5);
	float q = UV2.x; // from the middle of the cream ring
	bool patch = UV2.y > 0.5; // a piece with many corners, for the balloon. The normal sausage hides inside it
	if (patch) {
		s += balloon.x;
		k = floor(s / STEP + 0.5);
		q = s - k * STEP;
	}
	float hide = balloon.y > 0.0 && !patch && abs(s - balloon.x) < 0.36 ? 0.7 : 1.0;
	if (patch && (balloon.y <= 0.0 || s < 0.0)) { hide = 0.0; }
	float in_ring = step(abs(q), 0.024) * (patch ? 0.0 : 1.0);
	s += in_ring * (0.010 * sin(a + k * 2.4) + 0.004 * sin(a * 2.0 + k)); // nobody has put it on quite straight
	float over = step(len - 0.001, s);
	s = min(s, len);
	float u = s / seg;
	if (u > last - 1.0) { u = min(last - 1.0 + (u - last + 1.0) / tail, last); }
	float i = min(floor(u), last - 1.0);
	float t = u - i;
	int j = int(i) + 1; // way[0] is the extra point
	float t2 = t * t, t3 = t2 * t;
	vec4 w = vec4(1.0 - 3.0 * t + 3.0 * t2 - t3, 4.0 - 6.0 * t2 + 3.0 * t3, 1.0 + 3.0 * t + 3.0 * t2 - 3.0 * t3, t3) / 6.0;
	vec4 d = vec4(-1.0 + 2.0 * t - t2, -4.0 * t + 3.0 * t2, 1.0 + 2.0 * t - 3.0 * t2, t2) * 0.5;
	vec4 c = way[j - 1] * w.x + way[j] * w.y + way[j + 1] * w.z + way[j + 2] * w.w;
	vec3 dir = normalize(way[j - 1].xyz * d.x + way[j].xyz * d.y + way[j + 1].xyz * d.z + way[j + 2].xyz * d.w + vec3(0.0, 0.00001, 0.0));
	vec3 up = ups[j - 1].xyz * w.x + ups[j].xyz * w.y + ups[j + 1].xyz * w.z + ups[j + 2].xyz * w.w;
	up = normalize(up - dir * dot(up, dir));
	vec3 side = cross(dir, up);
	vec2 r = fat(s, a);
	vec2 r2 = fat(s + 0.01, a);
	float slope = dot(r2 - r, vec2(0.5)) * 100.0;
	float far = (s - balloon.x) / 0.36, by = (s - foot) / 0.16;
	float lift = min(r.y, R) - R + R * balloon.y * exp(-far * far) * (1.0 - exp(-by * by)); // a thick balloon lifts the hose next to it
	float h = 0.0;
	if (abs(q) < 0.0225) { // the cream sausage around it
		float x = clamp(q / 0.0205, -1.0, 1.0);
		h = 0.0125 * sqrt(1.0 - x * x) * (1.0 + 0.22 * sin(a * 2.0 + k * 1.7));
		slope -= x * 1.5;
	}
	float ca = cos(a), sa = sin(a);
	vec2 e = (r + h) * (1.0 - over) * hide;
	VERTEX = c.xyz + vec3(0.0, clamp(c.w, 0.0, 1.0) * lift, 0.0) + side * ca * e.x + up * sa * e.y;
	NORMAL = normalize(normalize(side * ca / r.x + up * sa / r.y) - dir * slope);
	TANGENT = dir;
	p = vec3(ca * R, sa * R, s);
	pn = vec3(ca, sa, 0.0);
	ring = abs(q);
	below = max(0.0, -(side.y * ca + up.y * sa)) * c.w; // dark where it touches the ground
	shade = 1.0 + 0.10 * sin(s * 5.1 + sin(a + s)) ;
}
void fragment() {
	vec3 slope;
	vec2 s = clay_skin(p, normalize(pn), slope);
	float edge = clamp(fwidth(ring), 0.0005, 0.006);
	float on = 1.0 - smoothstep(0.0195 - edge * 0.5, 0.0195 + edge * 0.5, ring);
	float dent = 1.0 - 0.45 * smoothstep(0.020, 0.0225, ring) * (1.0 - smoothstep(0.0225, 0.040, ring)); // dark in the groove next to it
	vec3 c = mix(blue * shade * dent, cream, on) * (0.88 + 0.24 * s.x) * (1.0 - 0.55 * below);
	NORMAL = clay_normal(normalize(NORMAL), dFdx(VERTEX), dFdy(VERTEX), dFdx(p), dFdy(p), slope);
	ALBEDO = c;
	ROUGHNESS = clay_rough(s.x);
	SPECULAR = 0.42;
	float rim = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.5);
	EMISSION = c * rim * 0.10;
}
