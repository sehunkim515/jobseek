extends CanvasLayer

@onready var screen: TextureRect = %Screen

var _monitor: Node = null
var _fade: Tween


func _ready() -> void:
	visible = false
	screen.gui_input.connect(_on_screen_input)


func open(monitor: Node) -> void:
	_monitor = monitor
	screen.texture = monitor.get_desktop_texture()
	visible = true
	screen.modulate.a = 0.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(screen, "modulate:a", 1.0, 0.15)


func close() -> void:
	_monitor = null
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(screen, "modulate:a", 0.0, Balance.num("ui.overlay_close_seconds"))
	_fade.tween_callback(func() -> void:
		if _monitor == null:
			visible = false
			screen.texture = null)


func go_back() -> bool:
	return _monitor != null and _monitor.go_back()


func is_open() -> bool:
	return _monitor != null


func _on_screen_input(event: InputEvent) -> void:
	if _monitor == null or not (event is InputEventMouse) or screen.size.x <= 0.0:
		return
	var to_desktop := Vector2(_monitor.get_desktop_size()) / screen.size
	var e: InputEventMouse = event.duplicate()
	e.position = event.position * to_desktop
	e.global_position = e.position
	if e is InputEventMouseMotion:
		e.relative = event.relative * to_desktop
	_monitor.push_desktop_input(e)
	screen.accept_event()
