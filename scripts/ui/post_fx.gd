extends CanvasLayer

const DESKTOP_LAYER := 11

@onready var overlay: ColorRect = $Overlay
@onready var _room_layer := layer
@onready var _vignette: float = overlay.material.get_shader_parameter(&"vignette_strength")
@onready var _grain: float = overlay.material.get_shader_parameter(&"grain_amount")

var _tween: Tween
var _on := false


func _ready() -> void:
	var mat: ShaderMaterial = overlay.material
	mat.set_shader_parameter(&"low_health_blur", Balance.num("ui.low_health_blur"))
	mat.set_shader_parameter(&"low_health_darken", Balance.num("ui.low_health_darken"))
	mat.set_shader_parameter(&"low_health", 0.0)
	GameState.health_changed.connect(func(_h: float) -> void: _refresh())
	_refresh()


func set_desktop_mode(on: bool) -> void:
	layer = DESKTOP_LAYER if on else _room_layer
	var mat: ShaderMaterial = overlay.material
	mat.set_shader_parameter(&"vignette_strength", 0.0 if on else _vignette)
	mat.set_shader_parameter(&"grain_amount", 0.0 if on else _grain)
	mat.set_shader_parameter(&"low_health_blur", Balance.num("ui.low_health_desktop_blur" if on else "ui.low_health_blur"))


func _refresh() -> void:
	var want := GameState.is_low_health()
	if want == _on:
		return
	_on = want
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(overlay.material, "shader_parameter/low_health", 1.0 if want else 0.0,
			Balance.num("ui.low_health_fx_seconds"))
