class_name RecordsPanel
extends Control

signal closed

const ENDINGS := 6

var _list: VBoxContainer
var _tabs: Array[Button] = []
var header := ""
var _box: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.full_rect(Color(0.02, 0.02, 0.04, 0.94)))
	var box := UiKit.center_column(self, 760.0)
	_box = box
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 12)
	box.add_child(row)
	for pair in [["RECORDS_TITLE", _show_records], ["CODEX_TITLE", _show_codex], ["ACHIEVEMENTS_TITLE", _show_achievements]]:
		var b := UiKit.button(pair[0])
		b.name = pair[0]
		b.custom_minimum_size.x = 200
		b.toggle_mode = true
		b.pressed.connect(pair[1])
		row.add_child(b)
		_tabs.append(b)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 8)
	scroll.add_child(_list)
	var close := UiKit.button("SETTINGS_CLOSE")
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_panel)
	box.add_child(close)
	_show_records()


func _ready() -> void:
	if header != "":
		var l := _cell(header, 17, Color(0.78, 0.76, 0.7), true)
		l.name = "Header"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_box.add_child(l)
		_box.move_child(l, 0)


func close_panel() -> void:
	hide()
	closed.emit()


func _select(i: int) -> void:
	for j in _tabs.size():
		_tabs[j].button_pressed = j == i
		_tabs[j].modulate.a = 1.0 if j == i else 0.55
		if j == i:
			_tabs[j].add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.4))
			_tabs[j].add_theme_color_override(&"font_pressed_color", Color(1.0, 0.85, 0.4))
		else:
			_tabs[j].remove_theme_color_override(&"font_color")
			_tabs[j].remove_theme_color_override(&"font_pressed_color")
	for c in _list.get_children():
		c.queue_free()


func _show_records() -> void:
	_select(0)
	var list := SaveGame.records()
	if list.is_empty():
		_list.add_child(UiKit.label("RECORDS_EMPTY", 18, Color(0.6, 0.6, 0.65)))
		return
	for i in list.size():
		_list.add_child(_record_row(i + 1, list[i]))


func _record_row(rank: int, r: Dictionary) -> Control:
	var card := PanelContainer.new()
	var style := UiKit.box(Color(1, 1, 1, 0.1 if rank > 1 else 0.18), 10)
	style.set_content_margin_all(12)
	card.add_theme_stylebox_override(&"panel", style)
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 16)
	card.add_child(h)
	var gold := Color(1.0, 0.85, 0.4)
	var rank_label := _cell(tr(&"RECORD_RANK").format({"rank": rank}), 22, gold if rank == 1 else Color(0.95, 0.95, 0.97))
	rank_label.custom_minimum_size.x = 56
	rank_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(rank_label)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(col)
	col.add_child(_cell("%s · %s %s" % [r.get("name", ""), r.get("school", ""), r.get("major", "")], 18, Color(0.95, 0.95, 0.97), true))
	col.add_child(_cell(line_of(r), 15, Color(0.7, 0.7, 0.75), true))
	if r.get("speed", false):
		h.add_child(_speed_chip())
	var score := _cell(tr(&"RECORD_SCORE").format({"score": UiKit.num(int(r.get("score", 0)))}), 20, gold)
	score.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(score)
	return card


func _speed_chip() -> Control:
	var chip := PanelContainer.new()
	var st := UiKit.box(Color(0.95, 0.45, 0.25, 0.9), 6)
	UiKit.pad(st, 8, 2)
	chip.add_theme_stylebox_override(&"panel", st)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := _cell(tr(&"RECORD_SPEED"), 12, Color(1, 1, 1))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	chip.add_child(l)
	return chip


static func line_of(r: Dictionary) -> String:
	return TranslationServer.translate(&"RECORD_HIRED").format({"age": r.get("age", 0), "company": r.get("company", "")})


func _show_achievements() -> void:
	_select(2)
	_list.add_child(_cell(tr(&"ACHIEVEMENTS_COUNT").format({"n": Achievements.unlocked_count(), "total": Achievements.list.size()}), 16, Color(0.6, 0.6, 0.65)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	_list.add_child(grid)
	var gold := Color(1.0, 0.85, 0.4)
	for a in Achievements.list:
		var done := Achievements.is_unlocked(a.id)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(370, 76)
		var style := UiKit.box(Color(1.0, 0.85, 0.4, 0.16) if done else Color(1, 1, 1, 0.06), 10)
		style.set_content_margin_all(10)
		card.add_theme_stylebox_override(&"panel", style)
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 2)
		card.add_child(col)
		col.add_child(_cell(a.name, 17, gold if done else Color(0.75, 0.75, 0.8), true))
		col.add_child(_cell(a.desc, 13, Color(0.7, 0.7, 0.75), true))
		var n := mini(Achievements.stat(a.stat), int(a.target))
		var bar := ProgressBar.new()
		bar.max_value = float(a.target)
		bar.value = float(n)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 5)
		var fill := UiKit.box(gold if done else Color(0.55, 0.6, 0.7), 3)
		var back := UiKit.box(Color(1, 1, 1, 0.08), 3)
		bar.add_theme_stylebox_override(&"fill", fill)
		bar.add_theme_stylebox_override(&"background", back)
		if int(a.target) > 1:
			col.add_child(bar)
		grid.add_child(card)


func _show_codex() -> void:
	_select(1)
	var seen := SaveGame.seen_endings()
	_list.add_child(_cell(tr(&"CODEX_COUNT").format({"n": seen.size(), "total": ENDINGS}), 16, Color(0.6, 0.6, 0.65)))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	_list.add_child(grid)
	for id in range(1, ENDINGS + 1):
		var known := id in seen
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(370, 84)
		var style := UiKit.box(Color(1, 1, 1, 0.14 if known else 0.05), 10)
		style.set_content_margin_all(12)
		card.add_theme_stylebox_override(&"panel", style)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(col)
		col.add_child(_cell("%02d" % id, 14, Color(0.6, 0.6, 0.65)))
		col.add_child(_cell(tr(StringName("ENDING_%d" % id)) if known else "???", 20,
				Color(0.95, 0.95, 0.97) if known else Color(0.45, 0.45, 0.5)))
		grid.add_child(card)


func _cell(text: String, size: int, color: Color, left := false) -> Label:
	var l := UiKit.label(text, size, color)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if left:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"back"):
		get_viewport().set_input_as_handled()
		close_panel()
