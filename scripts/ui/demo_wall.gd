class_name DemoWall
extends CanvasLayer

var _root: Control


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	App.capture_mouse(false)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.OVERLAY
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var back := UiKit.full_rect(Color(0, 0, 0, 1))
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/ui/screen_blur.gdshader")
	back.material = mat
	_root.add_child(back)
	var box := UiKit.center_column(_root, 640.0)
	box.add_theme_constant_override(&"separation", 22)
	box.add_child(UiKit.label("DEMO_WALL_LINE", 38))
	var gap := Control.new()
	gap.custom_minimum_size.y = 12
	box.add_child(gap)
	for pair in [["DEMO_WALL_GET", _open_store], ["DEMO_WALL_TITLE", _to_title]]:
		var b := UiKit.button(pair[0])
		b.name = pair[0]
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size.x = 320
		b.pressed.connect(pair[1])
		box.add_child(b)
	if not App.is_capture_run():
		_root.modulate.a = 0.0
		create_tween().tween_property(_root, "modulate:a", 1.0, Balance.num("transitions.panel_fade_seconds"))


func _open_store() -> void:
	OS.shell_open(Demo.ITCH_URL)


func _to_title() -> void:
	get_tree().paused = false
	App.go_scene(App.TITLE_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"back"):
		get_viewport().set_input_as_handled()
