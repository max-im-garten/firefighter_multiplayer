shader_type sky;
uniform sampler2D tex : filter_linear, repeat_enable;
uniform float power = 1.0;
void sky() { vec2 uv = vec2(atan(EYEDIR.x, -EYEDIR.z) / 6.2831853, acos(clamp(EYEDIR.y, -1.0, 1.0)) / 3.14159265); COLOR = textureLod(tex, uv, 0.0).rgb * power; }
