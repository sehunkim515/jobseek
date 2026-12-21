class_name CreditsPanel
extends Control

signal closed

const PATH := "res://data/credits.json"
const HEAD_COLOR := Color(1.0, 0.85, 0.4)
const TEXT_COLOR := Color(0.85, 0.85, 0.9)

var _data: Dictionary
var _scroll: ScrollContainer
var _list: VBoxContainer
var _toggle: Button
var _showing_licenses := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.full_rect(Color(0.02, 0.02, 0.04, 0.94)))
	var box := UiKit.center_column(self, 760.0)
	box.add_child(UiKit.label("CREDITS_TITLE", 28))
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(760, 460)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 6)
	_scroll.add_child(_list)
	_data = DataFile.json(PATH)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 14)
	box.add_child(row)
	_toggle = UiKit.button("CREDITS_LICENSES")
	_toggle.name = "Licenses"
	_toggle.pressed.connect(_flip)
	row.add_child(_toggle)
	var close := UiKit.button("SETTINGS_CLOSE")
	close.pressed.connect(close_panel)
	row.add_child(close)
	_show_credits()


func _flip() -> void:
	_showing_licenses = not _showing_licenses
	_toggle.text = "CREDITS_BACK" if _showing_licenses else "CREDITS_LICENSES"
	if _showing_licenses:
		_show_licenses()
	else:
		_show_credits()


func _clear() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_scroll.scroll_vertical = 0


func _show_credits() -> void:
	_clear()
	for section in _data.sections:
		_list.add_child(UiKit.label(section.head, 18, HEAD_COLOR))
		for line in section.lines:
			var l := UiKit.text(line, 15, TEXT_COLOR)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_list.add_child(l)
		_gap()


func _show_licenses() -> void:
	_clear()
	_section("Godot Engine", Engine.get_license_text())
	var parts := PackedStringArray()
	for component in Engine.get_copyright_info():
		for part in component.parts:
			parts.append("%s\n© %s\n%s" % [component.name, "\n© ".join(part.copyright), part.license])
	_section("Godot Engine third-party components", "\n\n".join(parts))
	var licenses: Dictionary = Engine.get_license_info()
	for name in licenses:
		_section(name, licenses[name])
	for entry in _data.get("license_files", []):
		_section(entry[0], FileAccess.get_file_as_string(entry[1]))


func _section(head: String, body: String) -> void:
	_list.add_child(UiKit.text(head, 17, HEAD_COLOR))
	var l := UiKit.text(body.strip_edges(), 12, TEXT_COLOR)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)
	_gap()


func _gap() -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	_list.add_child(gap)


func close_panel() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"back"):
		get_viewport().set_input_as_handled()
		close_panel()
