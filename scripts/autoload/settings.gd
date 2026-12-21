extends Node

const PATH := "user://settings.cfg"
const ENV_PATH := "res://assets/env/room_environment.tres"

var sensitivity := 1.0
var volume := 1.0
var fullscreen := false
var language := Lang.DEFAULT
var graphics := "high"

var _env: Environment
var _env_high := {}


func _ready() -> void:
	Lang.setup_ui()
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	sensitivity = cfg.get_value("settings", "sensitivity", 1.0)
	volume = cfg.get_value("settings", "volume", Balance.num("settings.default_volume"))
	fullscreen = cfg.get_value("settings", "fullscreen", false)
	language = cfg.get_value("settings", "language", Lang.DEFAULT)
	graphics = cfg.get_value("settings", "graphics", _default_graphics())
	if App.user_arg("--graphics=") != "":
		graphics = App.user_arg("--graphics=")
	if locked_low():
		graphics = "low"
	_env = load(ENV_PATH)
	for key in [&"ssao_enabled", &"ssil_enabled", &"ssr_enabled", &"glow_enabled", &"volumetric_fog_enabled", &"sdfgi_enabled"]:
		_env_high[key] = _env.get(key)
	get_tree().node_added.connect(_on_node_added)
	apply()


func reset() -> void:
	sensitivity = 1.0
	volume = Balance.num("settings.default_volume")
	fullscreen = false
	language = Lang.DEFAULT
	graphics = _default_graphics()
	apply()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	apply_graphics()


func locked_low() -> bool:
	return OS.has_feature("web")


func _default_graphics() -> String:
	if locked_low():
		return "low"
	return "low" if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU else "high"


func apply_graphics() -> void:
	var low := graphics == "low" or locked_low()
	var vp := get_tree().root
	vp.msaa_3d = Viewport.MSAA_DISABLED if low else ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0)
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if low and not compat else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = false
	var fsr := low and not compat
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if fsr else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = Balance.num("graphics.low_scale_3d") if low else 1.0
	vp.mesh_lod_threshold = Balance.num("graphics.low_mesh_lod_threshold") if low else 1.0
	vp.positional_shadow_atlas_size = Balance.integer("graphics.low_shadow_atlas" if low else "graphics.high_shadow_atlas")
	RenderingServer.directional_shadow_atlas_set_size(
			Balance.integer("graphics.low_directional_shadow" if low else "graphics.high_directional_shadow"), true)
	for key in _env_high:
		_env.set(key, _env_high[key] and not low)
	for light in get_tree().root.find_children("*", "Light3D", true, false):
		_light_quality(light as Light3D)


func _on_node_added(node: Node) -> void:
	if node is Light3D:
		_light_quality(node as Light3D)


func _light_quality(light: Light3D) -> void:
	var low := graphics == "low" or locked_low()
	if not light.has_meta(&"hq_shadow"):
		light.set_meta(&"hq_shadow", light.shadow_enabled)
		if light is DirectionalLight3D:
			light.set_meta(&"hq_mode", (light as DirectionalLight3D).directional_shadow_mode)
	if light is DirectionalLight3D:
		(light as DirectionalLight3D).directional_shadow_mode = 				DirectionalLight3D.SHADOW_ORTHOGONAL if low else light.get_meta(&"hq_mode")
		return
	light.shadow_enabled = light.get_meta(&"hq_shadow") and not low


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "sensitivity", sensitivity)
	cfg.set_value("settings", "volume", volume)
	cfg.set_value("settings", "fullscreen", fullscreen)
	cfg.set_value("settings", "language", language)
	cfg.set_value("settings", "graphics", graphics)
	cfg.save(PATH)


func _exit_tree() -> void:
	_env = null
