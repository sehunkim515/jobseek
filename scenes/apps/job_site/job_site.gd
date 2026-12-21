extends Control

const REVIEW_SCRIPT := preload("res://scenes/apps/job_site/review.gd")
const BRAND := Color("1f3a68")
const INK := Color("1e2330")
const MUTED := Color("6b7280")
const COMPETITION_COLORS := {"low": Color(0.3, 0.68, 0.42), "normal": Color(0.92, 0.64, 0.2),
		"high": Color(0.88, 0.3, 0.28)}

var _page: Control
var _tab := "postings"
var _role := ""
var _posting: Dictionary = {}
var _review: Control
var _loading := false
var _work_layer: Control
var _work_bar: ProgressBar
var _body: Control
var _tab_buttons := {}
var _header: Control
var _search: LineEdit
var _query := ""


const BODY_FONT := preload("res://assets/ui/fonts/nanum_gothic/NanumGothic-Regular.ttf")
const HEAD_FONT := preload("res://assets/ui/fonts/nanum_gothic/NanumGothic-Bold.ttf")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.site_theme(BODY_FONT)
	var bg := ColorRect.new()
	bg.color = Color(0.95, 0.96, 0.98)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override(&"separation", 0)
	add_child(col)
	_header = _build_header()
	col.add_child(_header)
	_body = Control.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.clip_contents = true
	col.add_child(_body)
	_build_work_layer()
	JobBoard.postings_changed.connect(_refresh_board)
	JobBoard.work_started.connect(_on_work_started)
	JobBoard.work_progress.connect(func(r: float) -> void: _work_bar.value = r)
	JobBoard.work_finished.connect(_on_work_finished)
	_show_board()
	if not JobBoard.working.is_empty():
		_on_work_started(JobBoard.working)


func _build_header() -> Control:
	var bar := PanelContainer.new()
	var style := UiKit.box(Color(1, 1, 1), 0, 0, Color(0.86, 0.88, 0.92))
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 12
	style.content_margin_bottom = 0
	style.border_width_bottom = 1
	bar.add_theme_stylebox_override(&"panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 8)
	bar.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 24)
	col.add_child(top)
	var logo := _label(tr(&"APP_JOB_SITE"), 28, BRAND)
	logo.add_theme_constant_override(&"outline_size", 1)
	logo.add_theme_color_override(&"font_outline_color", BRAND)
	top.add_child(logo)
	var search := LineEdit.new()
	_search = search
	search.name = "Search"
	search.placeholder_text = "JOB_SEARCH_PLACEHOLDER"
	search.editable = JobBoard.can_filter()
	search.text_changed.connect(func(t: String) -> void:
		_query = t.strip_edges()
		if _posting.is_empty() and _review == null and not _loading:
			_show_board())
	JobBoard.plan_changed.connect(func(_id: String) -> void:
		search.editable = JobBoard.can_filter()
		_refresh_board())
	var box := UiKit.box(Color(1, 1, 1), 18, 2, BRAND)
	box.content_margin_left = 16
	search.add_theme_stylebox_override(&"read_only", box)
	var box_on := box.duplicate()
	search.add_theme_stylebox_override(&"normal", box_on)
	search.add_theme_stylebox_override(&"focus", box_on)
	search.add_theme_color_override(&"font_color", INK)
	search.add_theme_color_override(&"font_placeholder_color", MUTED)
	search.custom_minimum_size = Vector2(380, 36)
	search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(search)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 4)
	col.add_child(tabs)
	for pair in [["postings", "JOB_TAB_POSTINGS"], ["part_time", "JOB_TAB_PART_TIME"]]:
		var b := Button.new()
		b.text = pair[1]
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(120, 38)
		b.add_theme_font_size_override(&"font_size", 16)
		b.pressed.connect(_set_tab.bind(pair[0]))
		tabs.add_child(b)
		_tab_buttons[pair[0]] = b
	return bar


func _set_tab(tab: String) -> void:
	if JobBoard.in_tutorial() and tab != "postings":
		return
	_tab = tab
	_show_board()


func _paint_tabs() -> void:
	for t in _tab_buttons:
		var b: Button = _tab_buttons[t]
		var on: bool = t == _tab
		var st := UiKit.box(Color(0, 0, 0, 0), 0, 0, BRAND)
		st.border_width_bottom = 3 if on else 0
		for s in [&"normal", &"hover", &"pressed"]:
			b.add_theme_stylebox_override(s, st)
		b.add_theme_color_override(&"font_color", BRAND if on else MUTED)
		b.disabled = JobBoard.in_tutorial() and t != "postings"


func _set_page(page: Control) -> void:
	if _page != null:
		_page.queue_free()
	_page = page
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.add_child(_page)


func _show_board() -> void:
	_posting = {}
	_review = null
	_review_mode(false)
	_paint_tabs()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	scroll.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 16)
	grid.add_theme_constant_override(&"v_separation", 16)
	margin.add_child(grid)
	if _tab == "postings":
		var open := JobBoard.open_postings()
		var filter := JobBoard.can_filter() and not JobBoard.in_tutorial()
		if not filter:
			_role = ""
			_query = ""
		if not JobBoard.in_tutorial():
			margin.remove_child(grid)
			var stack := VBoxContainer.new()
			stack.add_theme_constant_override(&"separation", 14)
			margin.add_child(stack)
			var found := _label(Lang.plural(tr(&"JOB_AI_FOUND").format({"count": open.size()})), 14, MUTED)
			found.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			stack.add_child(found)
			if filter:
				stack.add_child(_role_chips(open))
			stack.add_child(grid)
		if _role != "" and not open.any(func(p: Dictionary) -> bool: return p.role == _role):
			_role = ""
		for p in open:
			if (_role == "" or p.role == _role) and (_query == "" or String(p.company).contains(_query)
					or String(p.role).contains(_query)):
				grid.add_child(_posting_card(p))
	else:
		margin.remove_child(grid)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override(&"separation", 14)
		margin.add_child(stack)
		var left := _label(tr(&"JOB_SHIFTS_LEFT").format({"n": JobBoard.shifts_left, "max": Balance.integer("part_time.per_month")}), 14,
				MUTED if JobBoard.shifts_left > 0 else Color(0.85, 0.3, 0.25))
		left.name = "ShiftsLeft"
		left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		stack.add_child(left)
		stack.add_child(grid)
		for job in Balance.get_value("part_time_jobs"):
			grid.add_child(_job_card(job))
	_set_page(scroll)
	if JobBoard.in_tutorial():
		EventBus.guide("board")


func _role_chips(open: Array) -> Control:
	var counts := {}
	for p in open:
		counts[p.role] = counts.get(p.role, 0) + 1
	var roles := counts.keys()
	roles.sort()
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 8)
	flow.add_theme_constant_override(&"v_separation", 8)
	flow.add_child(_chip(tr(&"JOB_FILTER_ALL").format({"count": open.size()}), ""))
	for r in roles:
		flow.add_child(_chip(tr(&"JOB_FILTER_ROLE").format({"role": r, "count": counts[r]}), r))
	return flow


func _chip(text: String, role: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.add_theme_font_size_override(&"font_size", 14)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var on := role == _role
	for s in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var st := UiKit.box(BRAND if on else (Color("eef2f8") if s == &"hover" else Color(1, 1, 1)), 16, 1, BRAND if on else Color("d6dbe4"))
		UiKit.pad(st, 16, 4)
		b.add_theme_stylebox_override(s, st)
	for c in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color(1, 1, 1) if on else INK)
	b.pressed.connect(func() -> void:
		_role = role
		_show_board())
	return b


func _refresh_board() -> void:
	if _posting.is_empty() and _review == null and not _loading:
		_show_board()


func _card() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 128
	for s in [&"normal", &"hover", &"pressed", &"disabled"]:
		var st := UiKit.box(Color(1, 1, 1) if s != &"hover" else Color(0.96, 0.98, 1.0), 8, 0, Color(0.85, 0.87, 0.91) if s != &"hover" else BRAND)
		st.border_width_left = 1
		st.border_width_right = 1
		st.border_width_top = 1
		st.border_width_bottom = 1
		b.add_theme_stylebox_override(s, st)
	return b


func _fill_card(b: Button, rows: Array) -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 4)
	b.add_child(col)
	for r in rows:
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(r)


func _posting_card(p: Dictionary) -> Button:
	var b := _card()
	b.custom_minimum_size.y = 136
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 16)
	b.add_child(row)
	var logo := CompanyLogo.rect(p.company, 56)
	logo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(logo)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 2)
	row.add_child(col)
	var company := _label(p.company, 14, MUTED)
	company.clip_text = true
	col.add_child(company)
	var role := _label(p.role, 20, INK)
	role.add_theme_font_override(&"font", _bold())
	col.add_child(role)
	var pitch := _label(p.satire, 14, MUTED)
	pitch.clip_text = true
	pitch.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(pitch)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	col.add_child(gap)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 6)
	col.add_child(foot)
	var deadline := _label(Lang.plural(tr(&"JOB_DEADLINE_FORMAT").format({"months": JobBoard.months_left(p)})), 14, INK)
	if p.applied:
		deadline.text = tr(&"JOB_APPLIED")
		deadline.add_theme_color_override(&"font_color", MUTED)
	deadline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(deadline)
	if JobBoard.major_matches(p):
		foot.add_child(_major_chip())
	foot.add_child(_scam_badge() if p.get("scam", false) else _badge(p.competition))
	for c in row.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(_show_detail.bind(p))
	return b


func _bold() -> Font:
	return HEAD_FONT


func _major_chip() -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(Color("e8f5ec"), 10, 1, Color("9fd4b0"))
	UiKit.pad(st, 10, 2)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_child(_label(tr(&"JOB_MAJOR_MATCH"), 12, Color("1f7a3d")))
	return panel


func _badge(competition: String) -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(COMPETITION_COLORS[competition], 10)
	UiKit.pad(st, 10, 2)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(tr("JOB_COMPETITION_" + competition.to_upper()), 12, Color(1, 1, 1))
	panel.add_child(l)
	return panel


func _scam_badge() -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(Color(0.86, 0.12, 0.12), 10)
	UiKit.pad(st, 10, 2)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_label(tr(&"JOB_SCAM_BADGE"), 12, Color(1, 1, 1)))
	return panel


func _confirm_scam(buttons: HBoxContainer) -> void:
	for c in buttons.get_children():
		c.queue_free()
	buttons.add_child(_label(tr(&"JOB_SCAM_CONFIRM"), 18, INK))
	var yes := Button.new()
	yes.name = "ScamYes"
	yes.text = "JOB_SCAM_YES"
	yes.focus_mode = Control.FOCUS_NONE
	yes.custom_minimum_size = Vector2(140, 50)
	yes.pressed.connect(func() -> void: GameState.trigger_ending(GameState.ENDING_MISSING))
	buttons.add_child(yes)
	var no := Button.new()
	no.text = "JOB_SCAM_NO"
	no.focus_mode = Control.FOCUS_NONE
	no.custom_minimum_size = Vector2(120, 50)
	no.pressed.connect(_show_detail.bind(_posting))
	buttons.add_child(no)


func _job_card(job: Dictionary) -> Button:
	var b := _card()
	var stats := tr(&"JOB_WORK_STATS").format({"seconds": int(job.seconds),
			"pay": GameState.format_money(int(job.pay)), "health": int(job.health)})
	_fill_card(b, [_label(tr("PT_" + String(job.id).to_upper()), 16, INK), _label(stats, 14, MUTED),
			_label(tr(&"JOB_WORK_NOW"), 14, BRAND)])
	b.pressed.connect(JobBoard.start_work.bind(job))
	b.disabled = JobBoard.shifts_left <= 0
	if b.disabled:
		b.modulate.a = 0.45
	return b


func _show_detail(p: Dictionary) -> void:
	_posting = p
	_review_mode(false)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	margin.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 14)
	head.add_child(CompanyLogo.rect(p.company, 64))
	var title := _label(p.company, 28, INK)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	if JobBoard.major_matches(p):
		head.add_child(_major_chip())
	var chip := _scam_badge() if p.get("scam", false) else _badge(p.competition)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)
	col.add_child(head)
	col.add_child(_label(tr(&"JOB_DETAIL_ROLE").format({"role": p.role}), 16, INK))
	col.add_child(_label(Lang.plural(tr(&"JOB_DEADLINE_FORMAT").format({"months": JobBoard.months_left(p)})), 16, MUTED))
	col.add_child(_label(p.satire, 16, INK))
	if not p.get("notices", []).is_empty():
		col.add_child(_notices(p.notices))
	var info := GridContainer.new()
	info.columns = 2
	info.add_theme_constant_override(&"h_separation", 28)
	info.add_theme_constant_override(&"v_separation", 6)
	var reqs := PackedStringArray()
	for req in p.requirements:
		reqs.append(JobBoard.requirement_text(req))
	for pair in [["JOB_INFO_WORK_TYPE", p.work_type], ["JOB_INFO_HEADCOUNT", p.headcount],
			["JOB_INFO_LOCATION", p.location], ["JOB_INFO_REQUIREMENTS", ", ".join(reqs)],
			["JOB_INFO_MAJORS", " · ".join(PackedStringArray(JobBoard.preferred_majors(p.role)))],
			["JOB_INFO_KEYWORDS", " · ".join(PackedStringArray(p.keywords))]]:
		info.add_child(_label(tr(pair[0]), 16, MUTED))
		info.add_child(_label(pair[1] if String(pair[1]) != "" else tr(&"JOB_INFO_EMPTY"), 16, INK))
	col.add_child(info)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 12)
	col.add_child(buttons)
	var apply := Button.new()
	apply.name = "ApplyButton"
	apply.text = "JOB_APPLIED" if p.applied else "JOB_APPLY"
	apply.disabled = p.applied
	apply.focus_mode = Control.FOCUS_NONE
	apply.custom_minimum_size = Vector2(180, 50)
	apply.add_theme_font_size_override(&"font_size", 20)
	if p.get("scam", false):
		apply.pressed.connect(_confirm_scam.bind(buttons))
	else:
		apply.pressed.connect(_start_application)
	buttons.add_child(apply)
	var back := Button.new()
	back.text = "JOB_BACK_TO_LIST"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(120, 50)
	back.pressed.connect(_show_board)
	buttons.add_child(back)
	_set_page(margin)


func _start_application() -> void:
	_loading = true
	var center := CenterContainer.new()
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 16)
	center.add_child(col)
	col.add_child(_label(tr(&"JOB_LOADING"), 20, INK))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 18)
	bar.show_percentage = false
	bar.max_value = 1.0
	col.add_child(bar)
	_set_page(center)
	var t := create_tween()
	t.tween_property(bar, "value", 1.0, float(JobBoard.plan().loading_seconds))
	await t.finished
	_loading = false
	if _posting.is_empty():
		return
	_open_review()


const TUTORIAL_ERRORS := [["age", "H"], ["gpa", "F"]]


func _open_review() -> void:
	var builder := ApplicationBuilder.new()
	var tutorial := JobBoard.in_tutorial()
	var notices: Array = _posting.get("notices", [])
	var fields := builder.build(GameState.profile, _posting, GameState.age(), JobBoard.error_count(),
			TUTORIAL_ERRORS if tutorial else [], notices, GameState.year)
	_review = REVIEW_SCRIPT.new()
	_review.setup(_posting, fields, builder)
	_review.can_give_up = not tutorial
	_review.submitted.connect(_on_submitted)
	_review.abandoned.connect(_on_abandoned)
	_review.marks_changed.connect(_guide_review.unbind(1))
	_review.revised.connect(_on_revised)
	if tutorial:
		_review.tutorial_targets = TUTORIAL_ERRORS.map(func(e: Array) -> String: return e[0])
		_review.tutorial_missed.connect(func() -> void: EventBus.guide("review_wrong"))
	_review_mode(true)
	_set_page(_review)
	if tutorial:
		EventBus.guide("review_compare")
		get_tree().create_timer(Balance.num("tutorial.compare_seconds")).timeout.connect(_guide_review)


func _review_mode(on: bool) -> void:
	if _header != null:
		_header.visible = not on
	var n: Node = get_parent()
	while n != null and not n.has_method(&"set_maximized"):
		n = n.get_parent()
	if n != null:
		n.set_maximized(on)


func _guide_review() -> void:
	if not JobBoard.in_tutorial() or _review == null or _review.revisions > 0:
		return
	EventBus.guide("review_request" if _review.tutorial_marks_right() else "review_mark")


func _on_revised() -> void:
	if JobBoard.in_tutorial() and _review != null:
		EventBus.guide("review_submit")


func _on_submitted(fields: Array, revisions: int) -> void:
	var tutorial := JobBoard.in_tutorial()
	JobBoard.submit(_posting, fields, revisions)
	if tutorial:
		EventBus.guide("")
	_show_board()
	_show_sent()


func _on_abandoned() -> void:
	JobBoard.give_up()
	_show_board()


func _notices(ids: Array) -> Control:
	var box := PanelContainer.new()
	box.name = "Notices"
	var st := UiKit.box(Color("fff7e0"), 10)
	st.set_content_margin_all(16)
	box.add_theme_stylebox_override(&"panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	box.add_child(col)
	col.add_child(_label(tr(&"REVIEW_NOTICES"), 16, Color("8a5a00")))
	for id in ids:
		var r: Dictionary = JobBoard.rule(id)
		var l := _label("%s · %s" % [r.title, r.text], 14, INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
	return box


func _show_sent() -> void:
	var note := _label(tr(&"JOB_SENT"), 20, Color(1, 1, 1))
	var panel := PanelContainer.new()
	var st := UiKit.box(Color("1f7a3d"), 10)
	UiKit.pad(st, 28, 14)
	st.shadow_color = Color(0, 0, 0, 0.25)
	st.shadow_size = 8
	panel.add_theme_stylebox_override(&"panel", st)
	note.add_theme_color_override(&"font_color", Color(1, 1, 1))
	panel.add_child(note)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 30)
	var t := create_tween()
	t.tween_interval(Balance.num("ui.desktop_toast_seconds"))
	t.tween_property(panel, "modulate:a", 0.0, Balance.num("ui.notice_fade_seconds"))
	t.tween_callback(panel.queue_free)


func _build_work_layer() -> void:
	_work_layer = Control.new()
	_work_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_work_layer)
	_work_layer.add_child(UiKit.full_rect(Color(0.02, 0.02, 0.04, 0.86)))
	var box := UiKit.center_column(_work_layer, 420.0)
	box.add_child(UiKit.label("JOB_WORKING", 28))
	_work_bar = ProgressBar.new()
	_work_bar.max_value = 1.0
	_work_bar.show_percentage = false
	_work_bar.custom_minimum_size = Vector2(420, 20)
	box.add_child(_work_bar)
	_work_layer.hide()


func _on_work_started(_job: Dictionary) -> void:
	_work_bar.value = 0.0
	_work_layer.show()


func _on_work_finished(_job: Dictionary) -> void:
	_work_layer.hide()
	if _tab == "part_time":
		_show_board()


func go_back() -> bool:
	if _work_layer.visible or _loading:
		return true
	if _review != null:
		if _review.go_back():
			return true
		_review = null
		_show_detail(_posting)
		if JobBoard.in_tutorial():
			EventBus.guide("board")
		return true
	if not _posting.is_empty():
		_show_board()
		return true
	if _tab != "postings":
		_tab = "postings"
		_show_board()
		return true
	return false


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := UiKit.text(text, font_size, color)
	if font_size >= 20:
		l.add_theme_font_override(&"font", HEAD_FONT)
	return l
