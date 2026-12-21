extends Node

var phase := 0.0
var night := 0.0
var rain := 0.0
var _rain_target := 0.0
var _rain_left := 0.0
var _forced := false
var _rng := RandomNumberGenerator.new()

@onready var _main: Node3D = get_parent()
var _sun: DirectionalLight3D
var _fill: SpotLight3D
var _env: Environment
var _view: ShaderMaterial
var _ceiling: OmniLight3D
var _fixture: StandardMaterial3D
var _sun_energy := 0.0
var _fill_energy := 0.0
var _ambient := 0.0
var _ambient_color := Color.WHITE


func _ready() -> void:
	add_to_group(&"weather")
	_rng.randomize()
	_sun = _main.get_node_or_null(^"Sun")
	_fill = _main.get_node_or_null(^"WindowFill")
	var we := _main.get_node_or_null(^"WorldEnvironment") as WorldEnvironment
	if we:
		_env = we.environment.duplicate()
		we.environment = _env
		_ambient = _env.ambient_light_energy
		_ambient_color = _env.ambient_light_color
	if _sun:
		_sun_energy = _sun.light_energy
	if _fill:
		_fill_energy = _fill.light_energy
	var view := _main.get_node_or_null(^"Window/Daylight") as MeshInstance3D
	if view:
		_view = view.material_override as ShaderMaterial
	_ceiling = _main.get_node_or_null(^"CeilingLight") as OmniLight3D
	var fixture := _main.get_node_or_null(^"CeilingLight/Fixture") as MeshInstance3D
	if fixture:
		_fixture = fixture.material_override as StandardMaterial3D
	_apply()


func force(night_amount: float, rain_amount: float) -> void:
	_forced = true
	night = night_amount
	rain = rain_amount
	_apply()


func _process(delta: float) -> void:
	if _forced:
		return
	var cycle := Balance.num("weather.cycle_seconds")
	phase = fmod(phase + delta / cycle, 1.0)
	night = _night_at(phase)
	_update_rain(delta)
	_apply()


func _night_at(p: float) -> float:
	var day := Balance.num("weather.day_share")
	var fade := Balance.num("weather.fade_share")
	if p < day:
		return 0.0
	if p < day + fade:
		return smoothstep(0.0, 1.0, (p - day) / fade)
	if p < 1.0 - fade:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (p - (1.0 - fade)) / fade)


func _update_rain(delta: float) -> void:
	_rain_left -= delta
	if _rain_left <= 0.0:
		var showers := _rng.randf() < Balance.num("weather.rain_chance")
		_rain_target = 1.0 if showers else 0.0
		_rain_left = _rng.randf_range(Balance.num("weather.rain_seconds_min"), Balance.num("weather.rain_seconds_max"))
	rain = move_toward(rain, _rain_target, delta / Balance.num("weather.rain_fade_seconds"))


func _apply() -> void:
	var dusk := clampf(1.0 - absf(night - 0.5) * 2.0, 0.0, 1.0)
	var dark := clampf(maxf(night, rain * Balance.num("weather.rain_darkness")), 0.0, 1.0)
	if _view:
		_view.set_shader_parameter(&"night", night)
		_view.set_shader_parameter(&"rain", rain)
	if _sun:
		_sun.light_energy = _sun_energy * (1.0 - night) * (1.0 - 0.75 * rain)
		_sun.light_color = Color(1, 0.96, 0.9).lerp(Color(1.0, 0.72, 0.5), dusk)
		_sun.visible = _sun.light_energy > 0.02
	if _fill:
		_fill.light_energy = _fill_energy * lerpf(1.0, Balance.num("weather.night_fill"), night) * (1.0 - 0.35 * rain)
		_fill.light_color = Color(0.86, 0.91, 1).lerp(Color(0.45, 0.55, 0.95), night)
	if _env:
		_env.ambient_light_energy = _ambient * lerpf(1.0, Balance.num("weather.night_ambient"), dark)
		_env.ambient_light_color = _ambient_color.lerp(Color(0.62, 0.66, 0.78), night * 0.6)
	var on := smoothstep(0.25, 0.7, dark)
	if _ceiling:
		_ceiling.light_energy = lerpf(Balance.num("weather.ceiling_day_energy"), Balance.num("weather.ceiling_energy"), on)
		_ceiling.visible = _ceiling.light_energy > 0.01
	if _fixture:
		_fixture.emission_energy_multiplier = 0.6 + 2.0 * on
