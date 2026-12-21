shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D day_tex : source_color, filter_linear_mipmap;
uniform sampler2D night_tex : source_color, filter_linear_mipmap;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float rain : hint_range(0.0, 1.0) = 0.0;
uniform float brightness = 1.15;
uniform vec2 fov_deg = vec2(110.0, 75.0);
uniform float horizon_v = 0.42;
uniform float center_u = 0.5;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

const float knee = 0.6;
float ease_edge(float x) {
	float a = abs(x);
	if (a <= knee) {
		return x;
	}
	return sign(x) * (knee + (1.0 - knee) * tanh((a - knee) / (1.0 - knee)));
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 dir = inverse(mat3(MODEL_MATRIX)) * normalize(world - CAMERA_POSITION_WORLD);
	float yaw = atan(dir.x, -dir.z);
	float pitch = atan(dir.y, length(dir.xz));
	float du = yaw / radians(fov_deg.x);
	float dv = -pitch / radians(fov_deg.y);
	float room_u = du < 0.0 ? center_u : 1.0 - center_u;
	float room_v = dv < 0.0 ? horizon_v : 1.0 - horizon_v;
	vec2 uv = vec2(center_u + ease_edge(du / room_u) * room_u, horizon_v + ease_edge(dv / room_v) * room_v);
	uv = clamp(uv, vec2(0.002), vec2(0.998));
	vec3 day = texture(day_tex, uv).rgb;
	vec3 nite = texture(night_tex, uv).rgb;
	vec3 c = mix(day, nite, night);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 wet = mix(vec3(lum), c, 0.45) * vec3(0.82, 0.86, 0.92) * 0.78;
	c = mix(c, wet, rain);
	float cols = 220.0;
	float col = floor(UV.x * cols);
	float speed = 1.6 + hash(col) * 1.4;
	float y = fract(UV.y * 2.5 - TIME * speed + hash(col + 7.0));
	float streak = smoothstep(0.0, 0.08, y) * (1.0 - smoothstep(0.08, 0.1, y));
	float lane = 1.0 - smoothstep(0.0, 0.35, abs(fract(UV.x * cols) - 0.5));
	streak *= lane * step(0.55, hash(col + 3.0));
	c += vec3(0.75, 0.8, 0.88) * streak * 0.35 * rain;
	ALBEDO = c * brightness;
}
