extends Node3D

const ROOM_SCENE := preload("res://scenes/main.tscn")
const BLUR := preload("res://assets/ui/title_blur.gdshader")
const DROP := ["Player", "PostFX", "HUD", "DesktopOverlay", "Narrator", "PauseMenu", "CollapseScreen",
		"EndingScreen", "DebugOverlay"]

var _cam: Camera3D
var _base: Transform3D
var _offset := Vector2.ZERO
var _dir := Vector2(1.0, 0.45).normalized()
var _ui: Control
var _menu: VBoxContainer
var _dialog: Control
var _settings: SettingsPanel
var _panel: Control
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	DisplayServer.window_set_title(tr(&"TITLE_NAME"))
	App.capture_mouse(false)
	get_tree().paused = false
	_rng.randomize()
	_build_room()
	_build_ui()


func _build_room() -> void:
	var room := ROOM_SCENE.instantiate()
	room.set_script(null)
	var start: Transform3D = room.get_node("Player").transform
	for n in DROP:
		var node := room.get_node_or_null(n)
		if node:
			room.remove_child(node)
			node.free()
	add_child(room)
	_cam = Camera3D.new()
	_cam.fov = Balance.num("title.fov")
	add_child(_cam)
	_base = start.translated_local(Vector3(0, Balance.num("player.eye_height") + Balance.num("title.camera_up"),
			Balance.num("title.camera_back")))
	_base.basis = _base.basis * Basis(Vector3.RIGHT, deg_to_rad(Balance.num("title.pitch_deg")))
	_cam.global_transform = _base
	_cam.current = true


func _process(delta: float) -> void:
	var box := Vector2(Balance.num("title.drift_x"), Balance.num("title.drift_y"))
	_offset += _dir * Balance.num("title.drift_speed") * delta
	var turned := false
	if absf(_offset.x) > box.x:
		_offset.x = signf(_offset.x) * box.x
		_dir.x = -_dir.x
		turned = true
	if absf(_offset.y) > box.y:
		_offset.y = signf(_offset.y) * box.y
		_dir.y = -_dir.y
		turned = true
	if turned:
		_dir = _dir.rotated(_rng.randf_range(-0.35, 0.35)).normalized()
	_cam.global_transform = _base.translated_local(Vector3(_offset.x, _offset.y, 0))


func _build_ui() -> void:
	var blur := CanvasLayer.new()
	blur.layer = 1
	add_child(blur)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = BLUR
	mat.set_shader_parameter(&"lod", Balance.num("title.blur_lod"))
	mat.set_shader_parameter(&"dim", Balance.num("title.dim"))
	rect.material = mat
	blur.add_child(rect)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = UiKit.OVERLAY
	layer.add_child(_ui)
	var title := UiKit.label("TITLE_NAME", 52)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = Balance.num("title.name_top")
	title.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.5))
	title.add_theme_constant_override(&"outline_size", 8)
	_ui.add_child(title)
	_menu = UiKit.center_column(_ui, 280.0)
	_menu.get_parent().offset_top = Balance.num("title.menu_shift")
	_menu.get_parent().offset_bottom = Balance.num("title.menu_shift")
	_menu.add_theme_constant_override(&"separation", 12)
	var made := UiKit.label("TITLE_MADE_WITH", 13, Color(1, 1, 1, 0.45))
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	made.autowrap_mode = TextServer.AUTOWRAP_OFF
	_ui.add_child(made)
	made.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_menu.visibility_changed.connect(func() -> void:
		title.visible = _menu.visible
		made.visible = _menu.visible)
	_add("TITLE_NEW", _on_new)
	if not Demo.on():
		var cont := _add("TITLE_CONTINUE", App.continue_run)
		cont.disabled = not SaveGame.exists()
		var inf := _add("TITLE_INFINITE", _on_infinite)
		if not SaveGame.infinite_unlocked():
			inf.modulate.a = 0.45
	_add("TITLE_RECORDS", _open_panel.bind(RecordsPanel))
	_add("TITLE_SETTINGS", _on_settings)
	_add("TITLE_CREDITS", _open_panel.bind(CreditsPanel))
	if not OS.has_feature("web"):
		_add("TITLE_QUIT", App.quit_game)


func _add(key: String, action: Callable) -> Button:
	var b := UiKit.button(key)
	b.name = key
	b.pressed.connect(action)
	_menu.add_child(b)
	return b


func _on_new() -> void:
	if Demo.on():
		App.start_new()
		return
	if _dialog:
		_dialog.queue_free()
	_menu.hide()
	_dialog = Control.new()
	_dialog.name = "ModePick"
	_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog.add_child(UiKit.full_rect(Color(0.02, 0.02, 0.04, 0.6)))
	_ui.add_child(_dialog)
	var box := UiKit.center_column(_dialog, 560.0)
	box.add_theme_constant_override(&"separation", 18)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 20)
	box.add_child(row)
	for speed in [false, true]:
		row.add_child(_mode_card(speed))
	var cancel := UiKit.button("DIALOG_CANCEL")
	cancel.custom_minimum_size.x = 160
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(_close_dialog)
	box.add_child(cancel)


func _mode_card(speed: bool) -> Button:
	var b := UiKit.button("")
	b.name = "ModeSpeed" if speed else "ModeNormal"
	b.custom_minimum_size = Vector2(250, 120)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var title := UiKit.label("MODE_SPEED" if speed else "MODE_NORMAL", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	var age := Balance.integer("speed_mode.limit_age" if speed else "time.limit_age")
	var sub := UiKit.label(tr(&"MODE_LIMIT").format({"age": age}), 14, Color(0.75, 0.77, 0.82))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sub)
	b.pressed.connect(func() -> void:
		if SaveGame.exists():
			_ask("TITLE_NEW_CONFIRM", App.start_new.bind(false, speed))
		else:
			App.start_new(false, speed))
	return b


func _on_infinite() -> void:
	if SaveGame.infinite_unlocked():
		_ask("TITLE_INFINITE_ASK", App.start_new.bind(true))
	else:
		_ask("TITLE_INFINITE_ASK", Callable())


func _on_settings() -> void:
	if _settings == null:
		_settings = SettingsPanel.new(true)
		_ui.add_child(_settings)
	_settings.show()
	_menu.hide()
	if not _settings.closed.is_connected(_menu.show):
		_settings.closed.connect(_menu.show)


func _open_panel(kind: GDScript) -> void:
	if _panel:
		_panel.queue_free()
	_panel = kind.new()
	_ui.add_child(_panel)
	_menu.hide()
	_panel.closed.connect(_menu.show)
	if not App.is_capture_run():
		_panel.modulate.a = 0.0
		create_tween().tween_property(_panel, "modulate:a", 1.0, Balance.num("transitions.panel_fade_seconds"))


func _close_dialog() -> void:
	if _dialog:
		_dialog.queue_free()
		_dialog = null
	_menu.show()


func _ask(key: String, on_yes: Callable) -> void:
	if _dialog:
		_dialog.queue_free()
	_menu.hide()
	_dialog = Control.new()
	_dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialog.add_child(UiKit.full_rect(Color(0.02, 0.02, 0.04, 0.6)))
	_ui.add_child(_dialog)
	var box := UiKit.center_column(_dialog, 420.0)
	box.add_child(UiKit.label(key, 20))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 16)
	box.add_child(row)
	if on_yes.is_valid():
		var yes := UiKit.button("DIALOG_OK")
		yes.custom_minimum_size.x = 160
		yes.pressed.connect(on_yes)
		row.add_child(yes)
	var no := UiKit.button("DIALOG_CANCEL" if on_yes.is_valid() else "DIALOG_CLOSE")
	no.custom_minimum_size.x = 160
	no.pressed.connect(_close_dialog)
	row.add_child(no)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"back"):
		if _settings and _settings.visible:
			_settings.close_panel()
		elif _dialog:
			_close_dialog()
