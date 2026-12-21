class_name SettingsPanel
extends Control

signal closed


func _init(allow_wipe := false) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.full_rect(Color(0.02, 0.02, 0.04, 0.6)))
	var box := UiKit.center_column(self, 420.0)
	box.add_child(UiKit.label("SETTINGS_TITLE", 28))
	var lo: float = Balance.num("settings.sensitivity_min")
	var hi: float = Balance.num("settings.sensitivity_max")
	box.add_child(_slider_row("SETTINGS_SENSITIVITY", lo, hi, Settings.sensitivity,
			func(v: float) -> void: Settings.sensitivity = v))
	var full := CheckButton.new()
	full.text = "SETTINGS_FULLSCREEN"
	full.button_pressed = Settings.fullscreen
	full.add_theme_font_size_override(&"font_size", 16)
	full.toggled.connect(func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply())
	box.add_child(full)
	if not Settings.locked_low():
		box.add_child(_graphics_row())
	if allow_wipe:
		box.add_child(_language_row())
	var close := UiKit.button("SETTINGS_CLOSE")
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_panel)
	box.add_child(close)
	if allow_wipe:
		box.add_child(_wipe_row())


func _graphics_row() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	col.add_child(UiKit.label("SETTINGS_GRAPHICS", 16))
	var row := HBoxContainer.new()
	row.name = "Graphics"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	col.add_child(row)
	var group := ButtonGroup.new()
	for q in [["high", "SETTINGS_GRAPHICS_HIGH"], ["low", "SETTINGS_GRAPHICS_LOW"]]:
		var b := UiKit.button(q[1])
		b.name = "Graphics_" + q[0]
		b.custom_minimum_size = Vector2(150, 40)
		b.add_theme_font_size_override(&"font_size", 16)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = Settings.graphics == q[0]
		_mark_selected_style(b)
		b.pressed.connect(func() -> void:
			Settings.graphics = q[0]
			Settings.apply_graphics())
		row.add_child(b)
	return col


func _mark_selected_style(b: Button) -> void:
	var theme_res: Theme = load("res://assets/ui/theme.tres")
	var st := theme_res.get_stylebox(&"normal", &"Button").duplicate() as StyleBoxFlat
	if st == null:
		return
	st.bg_color = Color(1, 1, 1, 0.16)
	st.set_border_width_all(2)
	st.border_color = Color(1, 1, 1, 0.85)
	b.add_theme_stylebox_override(&"pressed", st)
	b.add_theme_stylebox_override(&"hover_pressed", st)
	b.add_theme_color_override(&"font_pressed_color", Color.WHITE)
	b.add_theme_color_override(&"font_hover_pressed_color", Color.WHITE)


func _language_row() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 6)
	col.add_child(UiKit.label("SETTINGS_LANGUAGE", 16))
	var row := HBoxContainer.new()
	row.name = "Language"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 10)
	col.add_child(row)
	var group := ButtonGroup.new()
	for lang in Lang.available():
		var b := UiKit.button(lang[1])
		b.name = "Lang_" + lang[0]
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.custom_minimum_size = Vector2(150, 44)
		b.add_theme_font_size_override(&"font_size", 17)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = lang[0] == Lang.code()
		_mark_selected_style(b)
		b.pressed.connect(func() -> void: _pick_language(lang[0]))
		row.add_child(b)
	return col


func _pick_language(code: String) -> void:
	if code == Lang.code():
		return
	Settings.language = code
	Settings.save()
	if OS.has_feature("web"):
		await get_tree().create_timer(2.0, true, false, true).timeout
		JavaScriptBridge.eval("location.reload()")
		return
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()


func _wipe_row() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	var wipe := Button.new()
	wipe.name = "Wipe"
	wipe.text = "SETTINGS_WIPE"
	wipe.flat = true
	wipe.add_theme_font_size_override(&"font_size", 14)
	wipe.add_theme_color_override(&"font_color", Color(1.0, 0.45, 0.45))
	wipe.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(wipe)
	var ask := VBoxContainer.new()
	ask.hide()
	ask.add_child(UiKit.label("SETTINGS_WIPE_ASK", 15, Color(1.0, 0.6, 0.6)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 12)
	ask.add_child(row)
	var yes := UiKit.button("DIALOG_OK")
	yes.name = "WipeYes"
	yes.custom_minimum_size.x = 140
	yes.pressed.connect(func() -> void:
		SaveGame.wipe_all()
		get_tree().reload_current_scene())
	row.add_child(yes)
	var no := UiKit.button("DIALOG_CANCEL")
	no.custom_minimum_size.x = 140
	no.pressed.connect(func() -> void:
		ask.hide()
		wipe.show())
	row.add_child(no)
	col.add_child(ask)
	wipe.pressed.connect(func() -> void:
		wipe.hide()
		ask.show())
	return col


func close_panel() -> void:
	Settings.save()
	hide()
	closed.emit()


func _slider_row(key: String, lo: float, hi: float, value: float, on_change: Callable) -> Control:
	var col := VBoxContainer.new()
	col.add_child(UiKit.label(key, 16))
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = (hi - lo) / 20.0
	s.value = value
	s.custom_minimum_size = Vector2(380, 24)
	s.value_changed.connect(on_change)
	col.add_child(s)
	return col
