extends Control

signal subscribed

const BRAND := Color("7048e8")
const INK := Color("1e2330")
const MUTED := Color("6b7280")
const LINE := Color(0.87, 0.86, 0.93)

var _text: Dictionary
var _body: VBoxContainer
var _balance: Label
var _lines := {}


const BODY_FONT := preload("res://assets/ui/fonts/ibm_plex_kr/IBMPlexSansKR-Regular.ttf")
const HEAD_FONT := preload("res://assets/ui/fonts/ibm_plex_kr/IBMPlexSansKR-SemiBold.ttf")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.site_theme(BODY_FONT)
	_text = DataFile.json("res://data/ai_plan_text.json")
	for id in _text.cards:
		var pool: Array = _text.cards[id]
		_lines[id] = TextFill.fill(pool[randi() % pool.size()])
	var bg := ColorRect.new()
	bg.color = Color(0.97, 0.96, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override(&"separation", 0)
	add_child(col)
	col.add_child(_build_header())
	col.add_child(_build_banner())
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14 if side in ["top", "bottom"] else 22)
	col.add_child(margin)
	_body = VBoxContainer.new()
	margin.add_child(_body)
	GameState.money_changed.connect(func(_m: int) -> void: _paint())
	JobBoard.plan_changed.connect(func(_id: String) -> void: _paint())
	_paint()
	if not GameState.ai_intro_seen:
		_show_welcome()
	elif _tutorial_pending():
		EventBus.guide("ai_plan")


func _tutorial_pending() -> bool:
	return JobBoard.in_tutorial() and not GameState.ai_subscribed


func _show_welcome() -> void:
	var veil := ColorRect.new()
	veil.name = "Welcome"
	veil.color = Color(0.97, 0.96, 1.0, 0.97)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(veil)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(860, 0)
	var st := UiKit.box(Color(1, 1, 1), 16)
	st.shadow_color = Color(0.3, 0.2, 0.6, 0.15)
	st.shadow_size = 18
	card.add_theme_stylebox_override(&"panel", st)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 0)
	card.add_child(col)
	var hero := PanelContainer.new()
	var hs := UiKit.box(BRAND)
	hs.content_margin_left = 36
	hs.content_margin_right = 36
	hs.content_margin_top = 30
	hs.content_margin_bottom = 26
	hs.corner_radius_top_left = 16
	hs.corner_radius_top_right = 16
	hero.add_theme_stylebox_override(&"panel", hs)
	col.add_child(hero)
	var hero_col := VBoxContainer.new()
	hero_col.add_theme_constant_override(&"separation", 8)
	hero.add_child(hero_col)
	hero_col.add_child(_label(tr(&"AI_WELCOME_TITLE"), 30, Color(1, 1, 1)))
	hero_col.add_child(_label(tr(&"AI_WELCOME_SUB"), 16, Color(0.88, 0.85, 1.0)))
	var body := MarginContainer.new()
	for side in ["left", "right"]:
		body.add_theme_constant_override("margin_" + side, 36)
	body.add_theme_constant_override(&"margin_top", 28)
	body.add_theme_constant_override(&"margin_bottom", 28)
	col.add_child(body)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override(&"separation", 26)
	body.add_child(inner)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 24)
	inner.add_child(row)
	for i in 3:
		row.add_child(_welcome_block(i + 1))
	var start := Button.new()
	start.name = "WelcomeStart"
	start.text = "AI_WELCOME_START"
	start.focus_mode = Control.FOCUS_NONE
	start.custom_minimum_size = Vector2(220, 48)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.add_theme_font_size_override(&"font_size", 17)
	for s in [&"normal", &"hover", &"pressed"]:
		var bs := UiKit.box(BRAND if s != &"hover" else BRAND.lightened(0.1), 24)
		start.add_theme_stylebox_override(s, bs)
	for c in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		start.add_theme_color_override(c, Color(1, 1, 1))
	start.pressed.connect(func() -> void:
		GameState.ai_intro_seen = true
		veil.queue_free()
		if _tutorial_pending():
			EventBus.guide("ai_plan"))
	inner.add_child(start)


func _welcome_block(n: int) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 10)
	var badge := PanelContainer.new()
	var bs := UiKit.box(Color(0.93, 0.9, 1.0), 18)
	UiKit.pad(bs, 12, 4)
	badge.add_theme_stylebox_override(&"panel", bs)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_child(_label(tr(StringName("AI_WELCOME_%d_HEAD" % n)), 14, BRAND))
	col.add_child(badge)
	var text := _label(tr(StringName("AI_WELCOME_%d_BODY" % n)), 16, INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 240
	text.add_theme_constant_override(&"line_spacing", 6)
	col.add_child(text)
	return col


func _build_header() -> Control:
	var bar := PanelContainer.new()
	var st := UiKit.box(Color(1, 1, 1), 0, 0, LINE)
	UiKit.pad(st, 24, 12)
	st.border_width_bottom = 1
	bar.add_theme_stylebox_override(&"panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	bar.add_child(row)
	var logo := _label(tr(&"APP_AI_PLAN"), 28, BRAND)
	logo.add_theme_constant_override(&"outline_size", 1)
	logo.add_theme_color_override(&"font_outline_color", BRAND)
	row.add_child(logo)
	var tag := _label(tr(&"AI_PLAN_TAGLINE"), 14, MUTED)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	_balance = _label("", 16, INK)
	_balance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_balance)
	return bar


func _build_banner() -> Control:
	var panel := PanelContainer.new()
	panel.name = "Banner"
	var st := UiKit.box(BRAND)
	UiKit.pad(st, 24, 10)
	panel.add_theme_stylebox_override(&"panel", st)
	var banners: Array = _text.banners
	var l := _label(TextFill.fill(banners[randi() % banners.size()]), 20, Color(1, 1, 1))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(l)
	return panel


func _paint() -> void:
	_balance.text = tr(&"SHOP_BALANCE").format({"money": GameState.format_money(GameState.money)})
	for c in _body.get_children():
		c.queue_free()
	if JobBoard.has_top_plan():
		var done := _label(tr(&"AI_PLAN_ALL_BOUGHT"), 20, INK)
		done.name = "AllBought"
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		done.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_body.add_child(done)
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(row)
	for p in JobBoard.plans():
		row.add_child(_card(p))


func _card(p: Dictionary) -> Control:
	var state := JobBoard.plan_state(p.id)
	if JobBoard.in_tutorial() and p.id != "free":
		state = "locked"
	elif _tutorial_pending():
		state = "start"
	var top: bool = JobBoard.plan_rank(p.id) == JobBoard.plans().size() - 1
	var panel := PanelContainer.new()
	panel.name = "Plan_" + p.id
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := UiKit.box(Color(1, 1, 1) if state != "lower" else Color(0.95, 0.95, 0.96), 10, 3 if state == "owned" else 1, BRAND if state == "owned" or top else LINE)
	st.set_content_margin_all(14)
	panel.add_theme_stylebox_override(&"panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 3)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var name_label := _label(tr(StringName("AI_PLAN_" + String(p.id).to_upper())), 24, BRAND if top else INK)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	if state == "owned":
		head.add_child(_badge(tr(&"AI_PLAN_IN_USE")))
	col.add_child(_label(GameState.format_money(int(p.price)), 20, INK))
	if int(p.price) > 0:
		col.add_child(_label(tr(&"AI_PLAN_ONE_TIME"), 12, MUTED))
	else:
		col.add_child(_label(" ", 12, MUTED))
	var line := _label(_lines.get(p.id, ""), 14, MUTED)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.y = 0
	col.add_child(line)
	var sep := ColorRect.new()
	sep.color = LINE
	sep.custom_minimum_size.y = 1
	col.add_child(sep)
	var rows := [
		Lang.plural(tr(&"AI_PLAN_ROW_ERRORS").format({"min": int(p.errors_min), "max": int(p.errors_max)})),
		Lang.plural(tr(&"AI_PLAN_ROW_REVISIONS").format({"n": int(p.revisions)})),
		tr(&"AI_PLAN_ROW_SPEED").format({"s": str(float(p.loading_seconds)).trim_suffix(".0")}),
		Lang.plural(tr(&"AI_PLAN_ROW_POSTINGS").format({"n": int(p.postings)})),
	]
	if bool(p.filter):
		rows.append(tr(&"AI_PLAN_ROW_FILTER"))
	if top:
		rows.append(tr(&"AI_PLAN_ROW_MAIL"))
	for r in rows:
		var rr := HBoxContainer.new()
		rr.add_theme_constant_override(&"separation", 8)
		rr.add_child(_label("✓", 14, BRAND))
		rr.add_child(_label(r, 14, INK))
		col.add_child(rr)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var b := Button.new()
	b.name = "Buy"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override(&"font_size", 16)
	b.text = {"owned": "AI_PLAN_IN_USE", "lower": "AI_PLAN_LOWER", "short": "AI_PLAN_SHORT", "buyable": "AI_PLAN_BUY",
			"start": "AI_PLAN_START_FREE", "locked": "AI_PLAN_BUY"}[state]
	b.disabled = state != "buyable" and state != "start"
	for s in [&"normal", &"hover", &"pressed", &"disabled"]:
		var bs := UiKit.box(BRAND if s != &"disabled" else Color(0.82, 0.81, 0.86))
		if s == &"hover":
			bs.bg_color = BRAND.lightened(0.12)
		bs.set_corner_radius_all(8)
		b.add_theme_stylebox_override(s, bs)
	b.add_theme_color_override(&"font_color", Color(1, 1, 1))
	b.add_theme_color_override(&"font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override(&"font_disabled_color", Color(1, 1, 1))
	if state == "start":
		b.pressed.connect(_on_start_free)
	else:
		b.pressed.connect(_on_buy.bind(p.id))
	col.add_child(b)
	return panel


func _on_start_free() -> void:
	GameState.ai_subscribed = true
	_paint()
	_toast(tr(&"AI_PLAN_SUBSCRIBED").format({"plan": tr(&"AI_PLAN_FREE")}))
	subscribed.emit()
	EventBus.guide("desktop_job")


func _on_buy(id: String) -> void:
	if JobBoard.buy_plan(id):
		_toast(tr(&"AI_PLAN_BOUGHT").format({"plan": tr(StringName("AI_PLAN_" + id.to_upper()))}))


func _badge(text: String) -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(BRAND, 10)
	UiKit.pad(st, 10, 2)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_child(_label(text, 14, Color(1, 1, 1)))
	return panel


func _toast(text: String) -> void:
	var panel := PanelContainer.new()
	var st := UiKit.box(Color(0.1, 0.12, 0.18, 0.9), 10)
	st.set_content_margin_all(16)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.add_child(_label(text, 20, Color(1, 1, 1)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40)
	var t := create_tween()
	t.tween_interval(Balance.num("ui.desktop_toast_seconds"))
	t.tween_property(panel, "modulate:a", 0.0, Balance.num("ui.notice_fade_seconds"))
	t.tween_callback(panel.queue_free)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := UiKit.text(text, font_size, color)
	if font_size >= 20:
		l.add_theme_font_override(&"font", HEAD_FONT)
	return l
