shader_type canvas_item;
// Makes big pixels and reduces the picture to the colours of "Drop Everything!"
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float rows = 240.0;
uniform vec3 pal[40];
uniform int count = 32;
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE; float px = max(1.0, floor(res.y / rows + 0.5));
	vec2 cell = floor(FRAGCOORD.xy / px);
	vec3 c = texture(screen, (cell + 0.5) * px / res).rgb;
	int b = int(mod(cell.x, 4.0)) + int(mod(cell.y, 4.0)) * 4;
	c += (BAYER[b] / 16.0 - 0.47) * 0.085;
	float best = 1e9; vec3 o = c;
	for (int i = 0; i < count; i++) { vec3 e = (c - pal[i]) * vec3(0.8, 1.1, 0.7); float q = dot(e, e); if (q < best) { best = q; o = pal[i]; } }
	COLOR = vec4(o, 1.0);
}
