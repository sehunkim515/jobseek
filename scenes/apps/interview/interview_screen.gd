extends Control

const Qte := preload("res://scenes/apps/interview/qte.gd")

const STAGE_BG := Color("17181b")
const TILE_BG := Color("2a2c31")
const PANEL_BG := Color("222327")
const BAR_BG := Color("101113")
const ACCENT := Color("5b7cfa")
const TEXT := Color(0.94, 0.95, 0.97)
const SUBTLE := Color(0.62, 0.65, 0.71)
const LEAVE := Color("e5484d")
const W := 1280.0
const STAGE := Rect2(16, 60, 856, 536)
const PANEL := Rect2(888, 60, 376, 536)
const PIP := Rect2(632, 440, 224, 140)

var _cam_vp: SubViewport
var _cam: Camera3D
var _subtitle: Label
var _caption_box: PanelContainer
var _answers: VBoxContainer
var _question: Label
var _wait: Label
var _timer_bar: ProgressBar
var _wave: Control
var _tile: Panel
var _clock: Label
var _qte_layer: Control
var _peek_button: Button
var _peeking := false
var _speaking := false
var _wave_t := 0.0
var _call_t := 0.0
var _bold: Font = preload("res://assets/ui/fonts/Pretendard-Bold.otf")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(&"no_toast")
	EventBus.guide("")
	_cam_vp = SubViewport.new()
	_cam_vp.size = Vector2i(960, 540)
	_cam_vp.world_3d = get_tree().root.find_world_3d()
	_cam_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cam = Camera3D.new()
	_cam.fov = Balance.num("interview.webcam_fov_deg")
	_cam_vp.add_child(_cam)
	add_child(_cam_vp)
	_cam.global_transform = Interview.lens
	_cam.current = true


func _process(delta: float) -> void:
	_wave_t += delta
	if _wave != null:
		_wave.queue_redraw()
	if _tile != null:
		_tile.queue_redraw()
	if _clock != null:
		_call_t += delta
		_clock.text = "%02d:%02d" % [int(_call_t) / 60, int(_call_t) % 60]


func _rect(r: Rect2, color: Color, radius := 0, parent: Node = self) -> Panel:
	var p := Panel.new()
	var st := UiKit.box(color, radius)
	p.add_theme_stylebox_override(&"panel", st)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


func _label(text: String, size: int, color := TEXT, bold := false) -> Label:
	var l := UiKit.text(text, size, color)
	if bold:
		l.add_theme_font_override(&"font", _bold)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _place(c: Control, pos: Vector2, size := Vector2.ZERO, parent: Node = self) -> Control:
	c.position = pos
	if size != Vector2.ZERO:
		c.size = size
	parent.add_child(c)
	return c


func _cam_view(r: Rect2, radius: int, parent: Node = self) -> Control:
	var frame := _rect(r, Color(0, 0, 0), radius, parent)
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var t := TextureRect.new()
	t.texture = _cam_vp.get_texture()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(t)
	return frame


func _name_plate(text: String, pos: Vector2, parent: Node) -> void:
	var plate := PanelContainer.new()
	var st := UiKit.box(Color(0, 0, 0, 0.55), 6)
	st.content_margin_left = 8
	st.content_margin_right = 10
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	plate.add_theme_stylebox_override(&"panel", st)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	plate.add_child(row)
	var mic := _icon("mic", 18, TEXT)
	row.add_child(mic)
	row.add_child(_label(text, 14))
	_place(plate, pos, Vector2.ZERO, parent)


func _icon(kind: String, side: float, color: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(side, side)
	c.size = Vector2(side, side)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: _draw_icon(c, kind, color))
	return c


func _draw_icon(c: Control, kind: String, color: Color) -> void:
	var s := c.size.x / 24.0
	var o := Vector2.ZERO
	match kind:
		"mic":
			c.draw_rect(Rect2(o + Vector2(9, 3) * s, Vector2(6, 11) * s), color)
			c.draw_circle(o + Vector2(12, 3.5) * s, 3 * s, color)
			c.draw_circle(o + Vector2(12, 13.5) * s, 3 * s, color)
			c.draw_arc(o + Vector2(12, 12) * s, 6 * s, 0.2, PI - 0.2, 12, color, 1.6 * s)
			c.draw_line(o + Vector2(12, 18) * s, o + Vector2(12, 21) * s, color, 1.6 * s)
			c.draw_line(o + Vector2(8.5, 21) * s, o + Vector2(15.5, 21) * s, color, 1.6 * s)
		"cam":
			c.draw_rect(Rect2(o + Vector2(3, 7) * s, Vector2(12, 10) * s), color)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(15, 11) * s, o + Vector2(21, 7.5) * s,
					o + Vector2(21, 16.5) * s, o + Vector2(15, 13) * s]), color)
		"share":
			c.draw_rect(Rect2(o + Vector2(3, 5) * s, Vector2(18, 12) * s), color, false, 1.6 * s)
			c.draw_line(o + Vector2(12, 14) * s, o + Vector2(12, 8) * s, color, 1.6 * s)
			c.draw_polyline(PackedVector2Array([o + Vector2(9, 10.5) * s, o + Vector2(12, 7.5) * s,
					o + Vector2(15, 10.5) * s]), color, 1.6 * s)
			c.draw_line(o + Vector2(8, 20) * s, o + Vector2(16, 20) * s, color, 1.6 * s)
		"react":
			c.draw_arc(o + Vector2(12, 12) * s, 8.5 * s, 0, TAU, 24, color, 1.6 * s)
			c.draw_circle(o + Vector2(9, 10) * s, 1.2 * s, color)
			c.draw_circle(o + Vector2(15, 10) * s, 1.2 * s, color)
			c.draw_arc(o + Vector2(12, 12.5) * s, 4 * s, 0.4, PI - 0.4, 10, color, 1.6 * s)
		"hand":
			for i in 4:
				var x := 7.5 + i * 3.0
				var top := 5.0 + absf(i - 1.5) * 1.3
				c.draw_line(o + Vector2(x, top) * s, o + Vector2(x, 13) * s, color, 1.6 * s)
				c.draw_circle(o + Vector2(x, top) * s, 0.8 * s, color)
			c.draw_line(o + Vector2(4.5, 11.5) * s, o + Vector2(7.5, 15) * s, color, 1.6 * s)
			c.draw_arc(o + Vector2(12, 15) * s, 4.5 * s, 0.0, PI, 12, color, 1.6 * s)
			c.draw_line(o + Vector2(16.5, 13) * s, o + Vector2(16.5, 15) * s, color, 1.6 * s)
		"more":
			for i in 3:
				c.draw_circle(o + Vector2(6 + i * 6, 12) * s, 1.8 * s, color)
		"cc":
			c.draw_rect(Rect2(o + Vector2(3, 6) * s, Vector2(18, 12) * s), color, false, 1.6 * s)
			c.draw_arc(o + Vector2(9.5, 12) * s, 2.6 * s, 0.8, TAU - 0.8, 10, color, 1.4 * s)
			c.draw_arc(o + Vector2(15.5, 12) * s, 2.6 * s, 0.8, TAU - 0.8, 10, color, 1.4 * s)


func _round_button(kind: String, center: Vector2, on := true) -> void:
	var r := _rect(Rect2(center - Vector2(22, 22), Vector2(44, 44)), Color("34363c") if on else Color("e8eaed"), 22)
	var ic := _icon(kind, 24, TEXT if on else Color("202124"))
	ic.position = Vector2(10, 10)
	r.add_child(ic)


func _top_bar(title: String, show_clock: bool) -> void:
	_rect(Rect2(0, 0, W, 48), BAR_BG)
	var badge := _rect(Rect2(16, 12, 24, 24), ACCENT, 6)
	var dot := _icon("cam", 16, Color(1, 1, 1))
	dot.position = Vector2(4, 4)
	badge.add_child(dot)
	_place(_label(tr(&"MEET_APP"), 16, TEXT, true), Vector2(48, 13))
	_rect(Rect2(122, 16, 1, 16), Color(1, 1, 1, 0.18))
	_place(_label(title, 15, SUBTLE), Vector2(136, 14))
	if show_clock:
		_place(_label("●", 12, LEAVE), Vector2(1006, 16))
		_place(_label(tr(&"MEET_REC"), 14, TEXT), Vector2(1022, 14))
		_clock = _label("00:00", 14, TEXT)
		_place(_clock, Vector2(1090, 14))
		_place(_label(tr(&"MEET_PEOPLE"), 14, SUBTLE), Vector2(1160, 14))


func reveal() -> void:
	var a := Interview.app
	_rect(Rect2(0, 0, W, 720), Color("f6f7f9"))
	_top_bar(tr(&"MEET_TITLE").format({"company": a.company}), false)
	var preview := Rect2(96, 112, 704, 396)
	_cam_view(preview, 14)
	_name_plate(tr(&"INTERVIEW_ME"), preview.position + Vector2(14, preview.size.y - 40), self)
	_round_button("mic", Vector2(preview.get_center().x - 34, preview.end.y - 36))
	_round_button("cam", Vector2(preview.get_center().x + 34, preview.end.y - 36))
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 14)
	_place(col, Vector2(848, 170), Vector2(360, 300))
	var logo := CompanyLogo.rect(a.company, 64)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(logo)
	var title := _label(tr(&"MEET_TITLE").format({"company": a.company}), 24, Color("1f2329"), true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	col.add_child(_label(tr(&"INTERVIEW_SCAN"), 16, Color("5f6670")))
	if not is_inside_tree():
		return
	await get_tree().create_timer(Balance.num("interview.reveal_seconds") * 0.45, false).timeout
	var pill := PanelContainer.new()
	var st := UiKit.box(Color("fde8e8"), 10, 1, Color("f3b4b4"))
	st.set_content_margin_all(14)
	pill.add_theme_stylebox_override(&"panel", st)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.add_child(_label(tr(&"INTERVIEW_TRASH_COUNT").format({"n": Interview.trash_total}), 30, Color("c4262e"), true))
	col.add_child(pill)


func talk() -> void:
	var a := Interview.app
	_rect(Rect2(0, 0, W, 720), STAGE_BG)
	_top_bar(tr(&"MEET_TITLE").format({"company": a.company}), true)
	_tile = _rect(STAGE, TILE_BG, 14)
	_tile.draw.connect(_draw_tile_outline)
	var c := STAGE.size / 2.0
	_rect(Rect2(c - Vector2(78, 120), Vector2(156, 156)), Color(1, 1, 1), 78, _tile)
	_place(CompanyLogo.rect(a.company, 112), c - Vector2(56, 98), Vector2.ZERO, _tile)
	var name_label := _label(a.company, 22, TEXT, true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(name_label, Vector2(0, c.y + 50), Vector2(STAGE.size.x, 30), _tile)
	_wave = Control.new()
	_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wave.draw.connect(_draw_wave)
	_place(_wave, Vector2(c.x - 90, c.y + 88), Vector2(180, 36), _tile)
	_name_plate(tr(&"INTERVIEW_TAG").format({"company": a.company, "version": Interview.version_text()}),
			Vector2(14, STAGE.size.y - 40), _tile)
	_cam_view(PIP, 10)
	_name_plate(tr(&"INTERVIEW_ME"), PIP.position + Vector2(8, PIP.size.y - 34), self)
	_caption_box = PanelContainer.new()
	var cst := UiKit.box(Color(0, 0, 0, 0.72), 8)
	cst.content_margin_left = 16
	cst.content_margin_right = 16
	cst.content_margin_top = 10
	cst.content_margin_bottom = 12
	_caption_box.add_theme_stylebox_override(&"panel", cst)
	_caption_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := VBoxContainer.new()
	cap.add_theme_constant_override(&"separation", 2)
	_caption_box.add_child(cap)
	cap.add_child(_label(tr(&"MEET_SPEAKER"), 13, Color("9fb4ff"), true))
	_subtitle = _label("", 20)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.custom_minimum_size.x = 500
	cap.add_child(_subtitle)
	_place(_caption_box, Vector2(STAGE.position.x + 24, PIP.position.y + 8))
	_caption_box.hide()
	_build_panel()
	_build_controls(a)
	_qte_layer = Control.new()
	_qte_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_qte_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_qte_layer)
	_run.call_deferred(a)


func _build_panel() -> void:
	var panel := _rect(PANEL, PANEL_BG, 14)
	_place(_label(tr(&"MEET_ANSWERS"), 16, TEXT, true), Vector2(20, 18), Vector2.ZERO, panel)
	_rect(Rect2(0, 52, PANEL.size.x, 1), Color(1, 1, 1, 0.08), 0, panel)
	_question = _label("", 16, TEXT)
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_question, Vector2(20, 70), Vector2(PANEL.size.x - 40, 0), panel)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.max_value = 1.0
	var bg := UiKit.box(Color(1, 1, 1, 0.1), 3)
	var fill := UiKit.box(ACCENT, 3)
	_timer_bar.add_theme_stylebox_override(&"background", bg)
	_timer_bar.add_theme_stylebox_override(&"fill", fill)
	_timer_bar.hide()
	_place(_timer_bar, Vector2(20, 160), Vector2(PANEL.size.x - 40, 6), panel)
	_answers = VBoxContainer.new()
	_answers.add_theme_constant_override(&"separation", 10)
	_place(_answers, Vector2(20, 182), Vector2(PANEL.size.x - 40, 330), panel)
	_wait = _label(tr(&"MEET_WAIT"), 15, SUBTLE)
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_wait, Vector2(0, PANEL.size.y / 2.0 - 10), Vector2(PANEL.size.x, 24), panel)


func _build_controls(a: Dictionary) -> void:
	_rect(Rect2(0, 608, W, 112), STAGE_BG)
	var code := "%03d-%04d-%03d" % [absi(hash(a.company)) % 1000, absi(hash(a.company + "x")) % 10000,
			absi(hash(a.company + "y")) % 1000]
	_place(_label(tr(&"MEET_CODE").format({"code": code}), 14, SUBTLE), Vector2(24, 650))
	var x := W / 2.0 - 150.0
	for kind in ["mic", "cam", "cc", "react", "hand", "share", "more"]:
		_round_button(kind, Vector2(x, 660))
		x += 56.0
	var leave := _rect(Rect2(x - 8, 638, 92, 44), LEAVE, 22)
	var l := _label(tr(&"MEET_LEAVE"), 15, Color(1, 1, 1), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(l, Vector2.ZERO, Vector2(92, 44), leave)
	_build_peek(a)


func _build_peek(a: Dictionary) -> void:
	var clip := Control.new()
	clip.position = STAGE.position
	clip.size = STAGE.size
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	var down_y := STAGE.size.y + 44
	var sheet := _rect(Rect2(150, down_y, 420, 520), Color("fbfbf8"), 6, clip)
	var st: StyleBoxFlat = sheet.get_theme_stylebox(&"panel")
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 18
	sheet.rotation_degrees = -2.5
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 10)
	_place(col, Vector2(30, 26), Vector2(360, 0), sheet)
	var title := _label(tr(&"REVIEW_DOC_TITLE"), 22, Color("1f2329"), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var line := ColorRect.new()
	line.color = Color("1f2329")
	line.custom_minimum_size = Vector2(0, 2)
	col.add_child(line)
	var p: Dictionary = GameState.profile
	var uni: Dictionary = p.get("university", {})
	var rows := [
		["REVIEW_SECTION_POSTING", a.company if String(a.get("role", "")) == "" else "%s · %s" % [a.company, a.role]],
		["PROFILE_NAME", String(p.get("name", ""))],
		["PROFILE_UNIVERSITY", String(uni.get("name", ""))],
		["PROFILE_MAJOR", String(uni.get("major", ""))],
		["PROFILE_GPA", tr(&"PROFILE_GPA_FORMAT").format({"gpa": "%.2f" % float(uni.get("gpa", 0.0)),
				"max": "%.1f" % float(uni.get("gpa_max", 4.5))})],
	]
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		var k := _label(tr(StringName(r[0])), 14, Color("6b7280"))
		k.custom_minimum_size.x = 80
		row.add_child(k)
		var v := _label(r[1], 16, Color("1f2329"), true)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		col.add_child(row)
	var up_y := STAGE.size.y * 0.5
	var b := Button.new()
	b.text = tr(&"MEET_PEEK")
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override(&"font_size", 15)
	for s in [[&"normal", Color("34363c")], [&"hover", Color("40434a")], [&"pressed", Color("2b2d32")]]:
		var bs := UiKit.box(s[1], 22)
		bs.content_margin_left = 18
		bs.content_margin_right = 18
		b.add_theme_stylebox_override(s[0], bs)
	for c in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		b.add_theme_color_override(c, TEXT)
	b.position = Vector2(1040, 638)
	b.size = Vector2(200, 44)
	add_child(b)
	_peek_button = b
	var tw: Array = [null]
	b.pressed.connect(func() -> void:
		_peeking = not _peeking
		var on := _peeking
		b.add_theme_color_override(&"font_color", ACCENT if on else TEXT)
		if tw[0] != null:
			tw[0].kill()
		tw[0] = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw[0].tween_property(sheet, ^"position:y", up_y if on else down_y, 0.25))


func _run(a: Dictionary) -> void:
	var questions := Interview.build_questions(a)
	var plan := Interview.qte_plan()
	var wrong := 0
	var failed := 0
	await _say(Interview.line("start"))
	for i in questions.size():
		if plan.has(i):
			if not await _qte(plan[i]):
				failed += 1
		elif i > 0:
			await _say(Interview.line("between"))
		if not await _ask(questions[i]):
			wrong += 1
	await _say(Interview.line("end"))
	if not is_inside_tree():
		return
	await get_tree().create_timer(0.8, false).timeout
	Interview.finish(wrong, failed)


func _say(text: String) -> void:
	_speaking = true
	_caption_box.show()
	_subtitle.text = text
	_subtitle.visible_ratio = 0.0
	var cps := Balance.num("interview.chars_per_second")
	var t := 0.0
	while t * cps < text.length():
		if not is_inside_tree():
			return
		await get_tree().process_frame
		t += get_process_delta_time()
		_subtitle.visible_ratio = t * cps / text.length()
	_subtitle.visible_ratio = 1.0
	_speaking = false
	if not is_inside_tree():
		return
	await get_tree().create_timer(Balance.num("interview.line_hold_seconds"), false).timeout


func _ask(q: Dictionary) -> bool:
	await _say(q.question)
	_wait.hide()
	_question.text = q.question
	var picked := [-1]
	for i in q.answers.size():
		_answers.add_child(_answer_card(q.answers[i].text, func() -> void: picked[0] = i))
	var limit := Balance.num("interview.answer_seconds")
	var left := limit
	_timer_bar.show()
	while picked[0] < 0 and left > 0.0:
		if not is_inside_tree():
			return false
		await get_tree().process_frame
		left -= get_process_delta_time()
		_timer_bar.value = left / limit
	_timer_bar.hide()
	_question.text = ""
	for c in _answers.get_children():
		c.queue_free()
	_wait.show()
	if picked[0] < 0:
		await _say(Interview.line("timeout"))
		return false
	return bool(q.answers[picked[0]].correct)


func _answer_card(text: String, on_pick: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(PANEL.size.x - 40, 58)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in [&"normal", &"disabled", &"hover", &"pressed"]:
		var rest: bool = s == &"normal" or s == &"disabled"
		var st := UiKit.box(Color("2e3036") if rest else Color("343a52"), 10, 0 if rest else 1, ACCENT)
		b.add_theme_stylebox_override(s, st)
	var l := _label(text, 16, TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	b.add_child(l)
	l.resized.connect(func() -> void: b.custom_minimum_size.y = maxf(58.0, l.get_minimum_size().y + 24.0))
	b.pressed.connect(on_pick)
	return b


func _qte(kind: String) -> bool:
	var q := Qte.new()
	q.kind = kind
	q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_qte_layer.add_child(q)
	_caption_box.hide()
	var ok: bool = await q.done
	q.queue_free()
	await _say(Interview.line(("qte_ok_" if ok else "qte_fail_") + kind))
	return ok


func _draw_tile_outline() -> void:
	if _speaking:
		var a := 0.65 + 0.35 * sin(_wave_t * 6.0)
		_tile.draw_style_box(_outline(Color(ACCENT, a)), Rect2(Vector2.ZERO, _tile.size))


func _outline(color: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.draw_center = false
	st.set_border_width_all(3)
	st.border_color = color
	st.set_corner_radius_all(14)
	return st


func _draw_wave() -> void:
	var n := 18
	var w := _wave.size.x / n
	for i in n:
		var h := 4.0
		if _speaking:
			h = 6.0 + absf(sin(_wave_t * 9.0 + i * 0.7) * cos(_wave_t * 4.3 + i * 1.3)) * 28.0
		_wave.draw_rect(Rect2(i * w + 2, (_wave.size.y - h) / 2.0, w - 4, h), Color(0.62, 0.72, 1.0, 0.9))
