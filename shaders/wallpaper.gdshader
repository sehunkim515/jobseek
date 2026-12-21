shader_type canvas_item;

uniform vec4 col_a : source_color = vec4(0.13, 0.16, 0.21, 1.0);
uniform vec4 col_b : source_color = vec4(0.20, 0.25, 0.31, 1.0);
uniform vec4 col_c : source_color = vec4(0.40, 0.48, 0.58, 1.0);
uniform vec4 col_d : source_color = vec4(0.26, 0.36, 0.42, 1.0);
uniform float aspect = 1.7778;

void fragment() {
	vec2 uv = UV;
	vec2 s = vec2(aspect, 1.0);
	float t = TIME * 0.06;
	float g = clamp(uv.x * 0.55 + (1.0 - uv.y) * 0.45, 0.0, 1.0);
	vec3 col = mix(col_a.rgb, col_b.rgb, g);
	vec2 p1 = vec2(0.76 + 0.03 * sin(t * 3.0), 0.30 + 0.03 * cos(t * 2.0));
	col = mix(col, col_c.rgb, smoothstep(0.55, 0.0, distance(uv * s, p1 * s)) * 0.5);
	vec2 p2 = vec2(0.22 + 0.02 * cos(t * 2.5), 0.86);
	col = mix(col, col_d.rgb, smoothstep(0.6, 0.0, distance(uv * s, p2 * s)) * 0.35);
	float w = sin(uv.x * 7.0 + uv.y * 3.0 + sin(uv.y * 4.0 + t) * 0.8);
	col += smoothstep(0.985, 1.0, w) * 0.05;
	COLOR = vec4(col, 1.0);
}
