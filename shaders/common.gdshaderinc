// Shared by all surface shaders. Every style gets the same inputs and draws them its own way.
uniform vec4 col : source_color = vec4(1.0);
uniform int kind = 0;       // 0 solid, 1 grass, 2 glow, 3 cloth, 4 metal, 5 burnable, 6 road, 7 skin
uniform float char_ = 0.0;  // 0 fresh, 1 burnt black
uniform float wet = 0.0;
uniform float ember = 0.0;  // glowing embers

float hash(vec3 p) { p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419)); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
