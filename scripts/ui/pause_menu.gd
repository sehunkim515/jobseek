extends CanvasLayer

var _root: Control
var _settings: SettingsPanel


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.theme = UiKit.OVERLAY
	var back := UiKit.full_rect(Color(0, 0, 0, 1))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/ui/screen_blur.gdshader")
	back.material = mat
	_root.add_child(back)
	var box := UiKit.center_column(_root, 320.0)
	box.add_child(UiKit.label("PAUSE_TITLE", 28))
	var rows := [["PAUSE_RESUME", close], ["PAUSE_SETTINGS", _open_settings], ["PAUSE_TO_TITLE", App.to_title]]
	if not OS.has_feature("web"):
		rows.append(["PAUSE_QUIT", App.quit_game])
	for pair in rows:
		var b := UiKit.button(pair[0])
		b.pressed.connect(pair[1])
		box.add_child(b)
	_root.hide()


func _open_settings() -> void:
	if _settings == null:
		_settings = SettingsPanel.new()
		_root.add_child(_settings)
	_settings.show()


func is_open() -> bool:
	return _root.visible


func open() -> void:
	_root.show()
	get_tree().paused = true
	App.capture_mouse(false)


func close() -> void:
	_root.hide()
	get_tree().paused = false
	App.capture_mouse(true)


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and event.is_action_pressed(&"back"):
		get_viewport().set_input_as_handled()
		if _settings and _settings.visible:
			_settings.close_panel()
		else:
			close()
