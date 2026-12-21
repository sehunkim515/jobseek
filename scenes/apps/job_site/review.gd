extends Control

signal submitted(fields: Array, revisions: int)
signal abandoned
signal marks_changed(count: int)
signal revised
signal tutorial_missed

const INK := Color("1e2330")
const MUTED := Color("6b7280")
const EDGE := Color("dfe3ea")
const FIELD := Color("f6f7f9")
const PAPER := Color("ffffff")
const LOCK_BG := Color("e7effd")
const LOCK_INK := Color("1d4ed8")
const MARKER := Color(1.0, 0.84, 0.1, 0.5)
const FIX_GLOW := Color("3b82f6")
const RUIN_GLOW := Color("ef4444")
const PRIMARY := Color("1f3a68")
const NOTICE_BG := Color("fff7e0")
const NOTICE_INK := Color("8a5a00")

var posting: Dictionary
var fields: Array[Dictionary]
var builder: ApplicationBuilder
var revisions := 0
var can_give_up := true
var tutorial_targets: Array = []

var _boxes := {}
var _sweep := {}
var _glow := {}
var _busy := false
var _request: Button
var _submit_button: Button
var _overlay_layer: Control


func setup(p: Dictionary, f: Array[Dictionary], b: ApplicationBuilder) -> void:
	posting = p
	fields = f
	builder = b


func _ready() -> void:
	add_to_group(&"no_toast")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("eef0f4")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	margin.add_child(col)
	var notices: Array = posting.get("notices", [])
	if not notices.is_empty():
		col.add_child(_notice_box(notices))
	col.add_child(_column_heads())
	var scroll := ScrollContainer.new()
	scroll.name = "Rows"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override(&"separation", 4)
	scroll.add_child(rows)
	_build_rows(rows)
	col.add_child(_buttons())
	_overlay_layer = Control.new()
	_overlay_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_layer)
	_paint_buttons()


func _notice_box(notices: Array) -> Control:
	var box := PanelContainer.new()
	box.name = "Notices"
	var st := UiKit.box(NOTICE_BG, 10)
	UiKit.pad(st, 16, 8)
	box.add_theme_stylebox_override(&"panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	box.add_child(col)
	var head := HBoxContainer.new()
	head.add_child(_icon("circle-alert", NOTICE_INK))
	head.add_child(_label(tr(&"REVIEW_NOTICES"), 16, NOTICE_INK, true))
	col.add_child(head)
	for id in notices:
		var r: Dictionary = JobBoard.rule(id)
		var l := _label("%s · %s" % [r.title, r.text], 14, INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	return box


func _column_heads() -> Control:
	var row := _pair()
	row.get_child(0).add_child(_label(tr(&"REVIEW_DOC_TITLE"), 20, INK, true))
	row.get_child(1).add_child(_label(tr(&"REVIEW_PROFILE"), 20, INK, true))
	return row


func _pair() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	for i in 2:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override(&"separation", 4)
		row.add_child(cell)
	return row


func _build_rows(rows: VBoxContainer) -> void:
	var section := ""
	var cover_left: VBoxContainer
	for f in fields:
		if f.section != section:
			section = f.section
			rows.add_child(_section_row(section))
			if section == "cover":
				var cover_pair := _pair()
				cover_left = cover_pair.get_child(0)
				cover_pair.get_child(1).add_child(_posting_summary())
				rows.add_child(cover_pair)
		if section == "cover":
			cover_left.add_child(_field_box(f))
			continue
		var pair := _pair()
		pair.name = "Row_" + f.id
		pair.get_child(0).add_child(_with_label(tr(f.label), _field_box(f)))
		var right_name := tr(f.label)
		if section == "posting":
			right_name = tr(&"REVIEW_INFO_COMPANY" if f.id == "company" else &"REVIEW_INFO_ROLE")
		pair.get_child(1).add_child(_with_label(right_name, _profile_value(f)))
		rows.add_child(pair)


func _section_row(section: String) -> Control:
	var pair := _pair()
	pair.get_child(0).add_child(_section_title(tr("REVIEW_SECTION_" + section.to_upper())))
	var right := tr("REVIEW_SECTION_" + section.to_upper())
	if section == "posting":
		right = tr(&"REVIEW_POSTING")
	elif section == "cover":
		right = tr(&"REVIEW_SUMMARY")
	pair.get_child(1).add_child(_section_title(right))
	return pair


func _section_title(text: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	box.add_child(gap)
	box.add_child(_label(text, 16, PRIMARY, true))
	var line := ColorRect.new()
	line.color = EDGE
	line.custom_minimum_size.y = 1
	box.add_child(line)
	return box


func _with_label(name_text: String, value: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var l := _label(name_text, 14, MUTED)
	l.custom_minimum_size.x = 88
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	if value.size_flags_horizontal != Control.SIZE_SHRINK_BEGIN:
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(value)
	return row


func _profile_value(f: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(PAPER, 6)
	UiKit.pad(st, 16, 4)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.custom_minimum_size.y = 32
	var text: String = f.profile
	if f.id == "photo":
		text = "-"
	var l := _label(text, 16, INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(l)
	return panel


func _posting_summary() -> Control:
	var panel := PanelContainer.new()
	panel.name = "PostingSummary"
	var st := UiKit.box(PAPER, 10)
	st.set_content_margin_all(16)
	panel.add_theme_stylebox_override(&"panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	panel.add_child(col)
	col.add_child(_label("%s · %s" % [posting.company, posting.role], 16, INK, true))
	col.add_child(_label(tr(&"REVIEW_KEYWORDS"), 14, MUTED))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override(&"h_separation", 8)
	for kw in posting.get("keywords", []):
		var chip := PanelContainer.new()
		var cst := UiKit.box(Color(PRIMARY, 0.08), 6)
		UiKit.pad(cst, 8, 4)
		chip.add_theme_stylebox_override(&"panel", cst)
		chip.add_child(_label(kw, 14, PRIMARY, true))
		chips.add_child(chip)
	col.add_child(chips)
	col.add_child(_label(tr(&"REVIEW_REQUIREMENTS"), 14, MUTED))
	for req in posting.get("requirements", []):
		col.add_child(_label("· " + JobBoard.requirement_text(req), 14, INK))
	var majors := JobBoard.preferred_majors(String(posting.get("role", "")))
	if not majors.is_empty():
		col.add_child(_label(tr(&"REVIEW_MAJORS"), 14, MUTED))
		col.add_child(_label("· " + " · ".join(PackedStringArray(majors)), 14, INK))
	return panel


func _buttons() -> Control:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	var give_up := Button.new()
	give_up.name = "GiveUpButton"
	give_up.text = tr(&"REVIEW_GIVE_UP")
	give_up.visible = can_give_up
	give_up.pressed.connect(_give_up)
	bar.add_child(give_up)
	_request = Button.new()
	_request.name = "RequestButton"
	_request.icon = load("res://assets/ui/icons/sparkles.svg")
	_request.pressed.connect(_revise)
	bar.add_child(_request)
	_submit_button = Button.new()
	_submit_button.name = "SubmitButton"
	_submit_button.theme_type_variation = &"PrimaryButton"
	_submit_button.text = tr(&"REVIEW_SUBMIT")
	_submit_button.pressed.connect(_submit)
	bar.add_child(_submit_button)
	for b in [give_up, _request, _submit_button]:
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size.y = 40
	return bar


func _field_box(f: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.name = "Field_" + f.id
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	box.custom_minimum_size.y = 32
	var l := _label("", 16, INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(l)
	box.set_meta(&"label", l)
	if f.id == "photo":
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		box.custom_minimum_size = Vector2(72, 88)
	box.gui_input.connect(_on_box_input.bind(f))
	box.mouse_entered.connect(_paint.bind(f, true))
	box.mouse_exited.connect(_paint.bind(f, false))
	box.draw.connect(_draw_box.bind(box, f))
	_boxes[f.id] = box
	_paint(f)
	return box


func _paint(f: Dictionary, hover := false) -> void:
	var box: PanelContainer = _boxes[f.id]
	var l: Label = box.get_meta(&"label")
	l.text = "" if f.id == "photo" else String(f.value)
	l.add_theme_color_override(&"font_color", LOCK_INK if f.fixed else INK)
	var st := UiKit.box(LOCK_BG if f.fixed else (Color("eef0f3") if hover and not _busy else FIELD), 6)
	UiKit.pad(st, 16, 4)
	if not f.fixed:
		st.set_border_width_all(1)
		st.border_color = EDGE
	var g: float = _glow.get(f.id, 0.0)
	if g > 0.0:
		var c: Color = FIX_GLOW if f.fixed else RUIN_GLOW
		st.shadow_color = Color(c, 0.55 * g)
		st.shadow_size = 10
	box.add_theme_stylebox_override(&"panel", st)
	box.mouse_default_cursor_shape = Control.CURSOR_ARROW if f.fixed else Control.CURSOR_POINTING_HAND
	box.queue_redraw()


func _on_box_input(event: InputEvent, f: Dictionary) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		toggle_mark(f)


func toggle_mark(f: Dictionary) -> void:
	if _busy or f.fixed:
		return
	f.marked = not f.marked
	if f.marked:
		_sweep[f.id] = 0.0
		var t := create_tween()
		t.tween_method(_set_sweep.bind(f.id), 0.0, 1.0, 0.16)
	_boxes[f.id].queue_redraw()
	_paint_buttons()
	marks_changed.emit(marked_count())


func _set_sweep(v: float, id: String) -> void:
	_sweep[id] = v
	_boxes[id].queue_redraw()


func marked_count() -> int:
	return fields.filter(func(x: Dictionary) -> bool: return x.marked).size()


func _draw_box(box: PanelContainer, f: Dictionary) -> void:
	var l: Label = box.get_meta(&"label")
	if f.id == "photo":
		if f.value == ApplicationBuilder.PHOTO:
			var r := Rect2(Vector2(12, 10), box.size - Vector2(24, 20))
			var tone := Color("9aa3b2")
			box.draw_circle(r.position + Vector2(r.size.x * 0.5, r.size.y * 0.36), r.size.x * 0.22, tone)
			box.draw_circle(r.position + Vector2(r.size.x * 0.5, r.size.y + r.size.x * 0.12), r.size.x * 0.48, tone)
		if f.marked:
			var w: float = (box.size.x - 8) * float(_sweep.get(f.id, 1.0))
			box.draw_rect(Rect2(Vector2(4, box.size.y * 0.42), Vector2(w, box.size.y * 0.2)), MARKER)
		return
	if not f.marked or l.text == "":
		return
	var font := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	var para := TextParagraph.new()
	para.width = l.size.x
	para.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	para.add_string(l.text, font, fs)
	var spacing := l.get_theme_constant(&"line_spacing")
	var total := 0.0
	for i in para.get_line_count():
		total += para.get_line_size(i).y + (spacing if i > 0 else 0)
	var y := l.position.y + (l.size.y - total) * 0.5
	var sweep: float = _sweep.get(f.id, 1.0)
	var lines := para.get_line_count()
	for i in lines:
		var ls := para.get_line_size(i)
		var part := clampf(sweep * lines - i, 0.0, 1.0)
		if part > 0.0:
			var w := (ls.x + 6) * part
			box.draw_rect(Rect2(Vector2(l.position.x - 3, y + ls.y * 0.38), Vector2(w, ls.y * 0.6)), MARKER)
		y += ls.y + spacing


func revisions_left() -> int:
	return int(JobBoard.plan().revisions) - revisions


func _paint_buttons() -> void:
	_request.text = tr(&"REVIEW_REQUEST").format({"left": revisions_left(),
			"max": int(JobBoard.plan().revisions)})
	_request.disabled = _busy or revisions_left() <= 0 or marked_count() == 0
	_submit_button.disabled = _busy or (not tutorial_targets.is_empty() and revisions == 0)


func _revise() -> void:
	if _busy or revisions_left() <= 0 or marked_count() == 0:
		return
	if not tutorial_targets.is_empty() and not tutorial_marks_right():
		for f in fields:
			if f.marked:
				f.marked = false
				_paint(f)
				_boxes[f.id].queue_redraw()
		_paint_buttons()
		tutorial_missed.emit()
		return
	_busy = true
	_paint_buttons()
	await _progress(tr(&"REVIEW_REWRITING"), float(JobBoard.plan().loading_seconds), false)
	apply_revision()


func tutorial_marks_right() -> bool:
	var marked: Array = fields.filter(func(x: Dictionary) -> bool: return x.marked).map(
			func(x: Dictionary) -> String: return x.id)
	marked.sort()
	var want := tutorial_targets.duplicate()
	want.sort()
	return marked == want


func apply_revision() -> void:
	revisions += 1
	var ruin_chance: float = Balance.get_value("application.ruin_chance")[JobBoard.ai_plan]
	var any_ruined := false
	for f in fields:
		if not f.marked:
			continue
		f.marked = false
		if f.error != "":
			f.value = f.correct
			f.error = ""
			f.rule = ""
			f.fixed = true
			_flash(f)
		elif randf() < ruin_chance and builder.ruin(f):
			any_ruined = true
			_flash(f)
		else:
			_popup(_boxes[f.id], tr(&"REVIEW_NO_CHANGE"))
		_paint(f)
	_busy = false
	_paint_buttons()
	marks_changed.emit(0)
	if any_ruined:
		EventBus.narrate("ruined_field")
	elif revisions_left() <= 0 and not ApplicationBuilder.error_fields(fields).is_empty():
		EventBus.narrate("out_of_revisions")
	revised.emit()


func _flash(f: Dictionary) -> void:
	var t := create_tween()
	t.tween_method(_set_glow.bind(f), 1.0, 0.0, Balance.num("review.change_glow_seconds")).set_ease(Tween.EASE_IN)


func _set_glow(v: float, f: Dictionary) -> void:
	_glow[f.id] = v
	_paint(f)


func _popup(box: Control, text: String) -> void:
	var l := _label(text, 12, MUTED)
	l.name = "NoChange"
	_overlay_layer.add_child(l)
	l.reset_size()
	var r := Rect2(box.global_position - _overlay_layer.global_position, box.size)
	l.position = Vector2(clampf(r.end.x - l.size.x, 4, _overlay_layer.size.x - l.size.x - 4),
			maxf(4, r.position.y - l.size.y))
	var t := create_tween()
	t.tween_interval(Balance.num("review.popup_seconds"))
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)


func _submit() -> void:
	if _busy:
		return
	_busy = true
	_paint_buttons()
	for f in fields:
		f.marked = false
	await _progress(tr(&"REVIEW_UPLOADING"), float(JobBoard.plan().upload_seconds), true)
	submitted.emit(fields, revisions)


func _progress(title: String, seconds: float, upload: bool) -> void:
	var veil := ColorRect.new()
	veil.name = "Upload" if upload else "Rewriting"
	veil.color = Color(0.08, 0.1, 0.14, 0.4)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	var panel := PanelContainer.new()
	var st := UiKit.box(PAPER, 10)
	st.set_content_margin_all(24)
	st.shadow_color = Color(0, 0, 0, 0.16)
	st.shadow_size = 12
	panel.add_theme_stylebox_override(&"panel", st)
	veil.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	panel.add_child(col)
	col.add_child(_label(title, 16, INK, true))
	var bar := ProgressBar.new()
	bar.name = "UploadBar" if upload else "RewriteBar"
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(360, 8)
	col.add_child(bar)
	var pct := _label("0%", 12, MUTED)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(pct)
	bar.value_changed.connect(func(v: float) -> void: pct.text = "%d%%" % int(v))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var t := create_tween()
	t.tween_property(bar, "value", 99.0, seconds * 0.99)
	await t.finished
	if upload and randf() < Balance.num("review.upload_stall_chance"):
		await get_tree().create_timer(Balance.num("review.upload_stall_seconds")).timeout
	t = create_tween()
	t.tween_property(bar, "value", 100.0, seconds * 0.01 + 0.05)
	await t.finished
	await get_tree().create_timer(0.15).timeout
	if not upload:
		veil.queue_free()


func _give_up() -> void:
	if _busy:
		return
	abandoned.emit()


func go_back() -> bool:
	if _busy:
		return true
	if marked_count() > 0:
		for f in fields:
			f.marked = false
			_boxes[f.id].queue_redraw()
		_paint_buttons()
		marks_changed.emit(0)
		return true
	return false


func _label(text: String, font_size: int, color: Color, strong := false) -> Label:
	var l := UiKit.text(text, font_size, color, true)
	if strong:
		l.theme_type_variation = &"StrongLabel"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _icon(icon_name: String, tint: Color) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://assets/ui/icons/%s.svg" % icon_name)
	r.modulate = tint
	r.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r
