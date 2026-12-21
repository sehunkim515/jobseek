extends CanvasLayer

signal closed

const BLUR := preload("res://assets/ui/title_blur.gdshader")
const LINES := [&"INTRO_LINE_1", &"INTRO_LINE_2", &"INTRO_LINE_3", &"INTRO_LINE_4", &"INTRO_LINE_5"]
const BREAK_AFTER := [1]


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	App.capture_mouse(false)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UiKit.OVERLAY
	add_child(root)
	root.add_child(load("res://scenes/apps/profile/profile.tscn").instantiate())
	var blur := ColorRect.new()
	blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = BLUR
	mat.set_shader_parameter(&"lod", Balance.num("intro.blur_lod"))
	mat.set_shader_parameter(&"dim", Balance.num("intro.dim"))
	blur.material = mat
	root.add_child(blur)
	var box := UiKit.center_column(root, 860.0)
	var vars := {
		"age": GameState.age(),
		"school": GameState.profile.get("university", {}).get("name", ""),
		"name": GameState.profile.get("name", ""),
		"limit": GameState.limit_age(),
	}
	var step := Balance.num("intro.line_seconds")
	var i := 0
	for key in LINES:
		var l := UiKit.label(TextFill.fill(tr(key), vars), 24)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_fade_in(l, i * step)
		box.add_child(l)
		if i in BREAK_AFTER:
			var br := Control.new()
			br.custom_minimum_size = Vector2(0, 18)
			box.add_child(br)
		i += 1
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	box.add_child(gap)
	var b := UiKit.button("INTRO_START")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_close)
	_fade_in(b, i * step)
	box.add_child(b)


func _fade_in(c: Control, delay: float) -> void:
	c.modulate.a = 0.0
	var t := create_tween()
	t.tween_interval(maxf(delay, 0.01))
	t.tween_property(c, "modulate:a", 1.0, Balance.num("intro.fade_seconds"))


func _close() -> void:
	GameState.intro_seen = true
	get_tree().paused = false
	closed.emit()
	queue_free()
