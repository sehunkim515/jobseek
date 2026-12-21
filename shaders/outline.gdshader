shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.86, 0.5, 1.0);
uniform float width = 0.008;
uniform float glow = 2.4;
uniform float pulse_speed = 4.0;

void vertex() {
	VERTEX += sign(VERTEX) * width;
}

void fragment() {
	float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);
	ALBEDO = color.rgb * glow * pulse;
}
