shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float vignette_strength = 0.3;
uniform float vignette_radius = 0.85;
uniform float vignette_softness = 0.6;
uniform float grain_amount = 0.03;
uniform float grain_fps = 24.0;
uniform float low_health : hint_range(0.0, 1.0) = 0.0;
uniform float low_health_blur = 2.5;
uniform float low_health_darken = 0.35;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 d = SCREEN_UV - 0.5;
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float edge = smoothstep(0.25, 0.8, length(d)) * low_health;
	vec3 c = textureLod(screen_tex, SCREEN_UV, edge * low_health_blur).rgb;
	c *= 1.0 - edge * low_health_darken;
	float v = smoothstep(vignette_radius, vignette_radius - vignette_softness, length(d));
	c *= mix(1.0 - vignette_strength, 1.0, v);
	float frame = floor(TIME * grain_fps);
	float n = hash(mod(floor(FRAGCOORD.xy), 1024.0) + vec2(frame * 13.0, frame * 7.0)) - 0.5;
	c += n * grain_amount;
	COLOR = vec4(c, 1.0);
}
