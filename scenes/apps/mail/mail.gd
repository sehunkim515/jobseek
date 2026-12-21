extends Control

const INK := Color("1e2330")
const MUTED := Color("6b7280")
const UNREAD_DOT := Color(0.9, 0.22, 0.2)
const SELECTED := Color("eceef2")
const FILTERS := {"all": [], "job": ["result", "schedule", "rule"], "life": ["notice"], "promo": ["promo"]}
const TAG_COLORS := {"job": Color(0.2, 0.45, 0.88), "life": Color(0.3, 0.62, 0.42), "promo": Color(0.6, 0.62, 0.66)}
const HINT_UP := Color(0.3, 0.62, 0.42)
const HINT_DOWN := Color(0.45, 0.48, 0.55)
const HINT_DANGER := Color(0.85, 0.2, 0.18)

var _list: VBoxContainer
var _subject: Label
var _meta: Label
var _body: Label
var _pay_row: HBoxContainer
var _pay: Button
var _pay_note: Label
var _delete: Button
var _empty: Label
var _open: Dictionary = {}
var _bold: FontVariation
var _filter := "all"
var _chips := {}
var _sort: Button
var _link: Button
var _choice_row: HBoxContainer
var _reply: Label
var _effect: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bold = FontVariation.new()
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.9
	var bg := ColorRect.new()
	bg.color = Color(1, 1, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var split := HBoxContainer.new()
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override(&"separation", 0)
	add_child(split)
	split.add_child(_build_list_side())
	var rule := ColorRect.new()
	rule.color = Color(0.85, 0.86, 0.89)
	rule.custom_minimum_size.x = 1
	split.add_child(rule)
	split.add_child(_build_read_side())
	Mailbox.changed.connect(_refresh)
	_refresh()


func _build_list_side() -> Control:
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 380
	side.clip_contents = true
	var style := UiKit.box(Color(0.96, 0.96, 0.97))
	side.add_theme_stylebox_override(&"panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 0)
	side.add_child(col)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override(&"separation", 6)
	var chip_margin := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		chip_margin.add_theme_constant_override("margin_" + s, 8)
	var chip_col := VBoxContainer.new()
	chip_col.add_theme_constant_override(&"separation", 6)
	chip_margin.add_child(chip_col)
	_sort = Button.new()
	_sort.name = "AiSort"
	_sort.focus_mode = Control.FOCUS_NONE
	_sort.custom_minimum_size = Vector2(0, 30)
	_sort.add_theme_font_size_override(&"font_size", 13)
	_sort.pressed.connect(func() -> void:
		Mailbox.notify_mode = "all" if Mailbox.notify_mode == "pass" else "pass"
		_paint_sort())
	chip_col.add_child(_sort)
	chip_col.add_child(chips)
	JobBoard.plan_changed.connect(func(_id: String) -> void: _paint_sort())
	_paint_sort()
	col.add_child(chip_margin)
	for id in FILTERS:
		var chip := Button.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(0, 30)
		chip.add_theme_font_size_override(&"font_size", 14)
		chip.pressed.connect(_set_filter.bind(id))
		chips.add_child(chip)
		_chips[id] = chip
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 0)
	scroll.add_child(_list)
	return side


func _build_read_side() -> Control:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	margin.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	_subject = _label("", 20, INK)
	_subject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_subject)
	_delete = Button.new()
	_delete.text = "MAIL_DELETE"
	_delete.focus_mode = Control.FOCUS_NONE
	_delete.custom_minimum_size = Vector2(84, 36)
	_delete.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_delete.pressed.connect(_delete_open)
	top.add_child(_delete)
	_meta = _label("", 16, MUTED)
	col.add_child(_meta)
	var rule := ColorRect.new()
	rule.color = Color(0.88, 0.89, 0.92)
	rule.custom_minimum_size.y = 1
	col.add_child(rule)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_body = _label("", 16, INK)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(_body)
	_link = Button.new()
	_link.name = "MailLink"
	_link.flat = true
	_link.focus_mode = Control.FOCUS_NONE
	_link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_link.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_link.add_theme_font_size_override(&"font_size", 17)
	for c in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_link.add_theme_color_override(c, Color(0.1, 0.35, 0.85))
	_link.pressed.connect(_follow_link)
	col.add_child(_link)
	_choice_row = HBoxContainer.new()
	_choice_row.name = "LifeChoices"
	_choice_row.add_theme_constant_override(&"separation", 12)
	col.add_child(_choice_row)
	_reply = _label("", 16, INK)
	_reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_reply)
	_effect = _label("", 16, MUTED)
	col.add_child(_effect)
	_pay_row = HBoxContainer.new()
	_pay_row.add_theme_constant_override(&"separation", 16)
	col.add_child(_pay_row)
	_pay = Button.new()
	_pay.name = "PayArrears"
	_pay.text = "MAIL_PAY_ARREARS"
	_pay.focus_mode = Control.FOCUS_NONE
	_pay.custom_minimum_size = Vector2(200, 44)
	_pay.pressed.connect(func() -> void: GameState.pay_arrears())
	_pay_row.add_child(_pay)
	_pay_note = _label("", 16, MUTED)
	_pay_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pay_row.add_child(_pay_note)
	GameState.money_changed.connect(func(_m: int) -> void: _paint_pay())
	GameState.arrears_paid.connect(func(_a: int) -> void: _paint_pay())
	_empty = _label(tr(&"MAIL_EMPTY"), 16, MUTED)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_empty)
	return margin


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	for mail in Mailbox.mails:
		if _filter == "all" or mail.category in FILTERS[_filter]:
			_list.add_child(_row(mail))
	_paint_chips()
	if not _open.is_empty() and _open not in Mailbox.mails:
		_open = {}
	_show_open()


func _row(mail: Dictionary) -> Control:
	var row := Button.new()
	row.flat = true
	row.focus_mode = Control.FOCUS_NONE
	row.custom_minimum_size = Vector2(0, 66)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := UiKit.box(SELECTED if mail == _open else Color(0, 0, 0, 0), 0, 0, Color(0.88, 0.89, 0.92))
	style.border_width_bottom = 1
	for s in [&"normal", &"hover", &"pressed"]:
		row.add_theme_stylebox_override(s, style)
	row.pressed.connect(_open_mail.bind(mail))
	var dot := ColorRect.new()
	dot.color = UNREAD_DOT
	dot.size = Vector2(8, 8)
	dot.position = Vector2(12, 18)
	dot.visible = not mail.read
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 26
	box.offset_right = -14
	box.offset_top = 8
	box.add_theme_constant_override(&"separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 8)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	line.add_child(_tag(_group(mail)))
	var sender := _label("%s  ·  %s" % [mail.sender, _date(mail)], 14, MUTED)
	sender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ellipsis(sender)
	line.add_child(sender)
	var subject := _label(mail.subject, 16, INK)
	_ellipsis(subject)
	if not mail.read:
		subject.add_theme_font_override(&"font", _bold)
	box.add_child(subject)
	return row


func _group(mail: Dictionary) -> String:
	for id in FILTERS:
		if mail.category in FILTERS[id]:
			return id
	return "life"


func _tag(group: String) -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(TAG_COLORS[group], 4)
	st.content_margin_left = 6
	st.content_margin_right = 6
	panel.add_theme_stylebox_override(&"panel", st)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size.x = 42
	var l := _label(tr("MAIL_FILTER_" + group.to_upper()), 12, Color(1, 1, 1))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(l)
	return panel


func _set_filter(id: String) -> void:
	_filter = id
	_refresh()


func _paint_chips() -> void:
	for id in _chips:
		var unread := 0
		for m in Mailbox.mails:
			if not m.read and (id == "all" or m.category in FILTERS[id]):
				unread += 1
		var chip: Button = _chips[id]
		var chip_name := tr("MAIL_FILTER_" + id.to_upper())
		chip.text = chip_name if unread == 0 else "%s %d" % [chip_name, unread]
		var on: bool = id == _filter
		var st := UiKit.box(Color(0.2, 0.3, 0.5) if on else Color(1, 1, 1), 15, 1, Color(0.2, 0.3, 0.5) if on else Color(0.82, 0.84, 0.88))
		st.content_margin_left = 12
		st.content_margin_right = 12
		for s in [&"normal", &"hover", &"pressed"]:
			chip.add_theme_stylebox_override(s, st)
		for c in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
			chip.add_theme_color_override(c, Color(1, 1, 1) if on else INK)


func _open_mail(mail: Dictionary) -> void:
	_open = mail
	Mailbox.mark_read(mail)
	_refresh()


func _show_open() -> void:
	var has := not _open.is_empty()
	_subject.visible = has
	_meta.visible = has
	_body.visible = has
	_delete.visible = has
	_empty.visible = not has
	_link.visible = has and _open.has("link")
	if _link.visible:
		_link.text = "▶ " + String(_open.link)
	if has:
		_subject.text = _open.subject
		_meta.text = "%s <%s>  ·  %s" % [_open.sender, Lang.address(_open.address), _date(_open)]
		_body.text = _open.body
	_paint_pay()
	_paint_life()


func _paint_life() -> void:
	if _choice_row == null:
		return
	for c in _choice_row.get_children():
		c.queue_free()
	var life: bool = not _open.is_empty() and _open.get("kind", "") == "life_event"
	var open_choice: bool = life and _open.has("choices") and int(_open.get("chosen", 0)) < 0
	_choice_row.visible = open_choice
	if open_choice:
		for i in _open.choices.size():
			var cell := VBoxContainer.new()
			cell.add_theme_constant_override(&"separation", 6)
			var b := Button.new()
			b.text = String(_open.choices[i])
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(160, 44)
			var mail := _open
			b.pressed.connect(func() -> void: LifeEvents.choose(mail, i))
			cell.add_child(b)
			var hint := LifeEvents.hint(LifeEvents.effect(String(_open.event), i), GameState.health)
			if hint.danger:
				for c in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
					b.add_theme_color_override(c, HINT_DANGER)
			cell.add_child(_hint_row(hint))
			_choice_row.add_child(cell)
	_reply.visible = life and String(_open.get("reply", "")) != ""
	_reply.text = "→ " + String(_open.get("reply", "")) if _reply.visible else ""
	_effect.visible = life and String(_open.get("effect_text", "")) != ""
	_effect.text = String(_open.get("effect_text", ""))


func _hint_row(hint: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.name = "Hint"
	row.add_theme_constant_override(&"separation", 6)
	row.custom_minimum_size.y = 22
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key in ["health", "money"]:
		var n: int = hint[key]
		if n == 0:
			continue
		var danger: bool = key == "health" and hint.danger
		var text := tr(&"LIFE_HINT_HEALTH" if key == "health" else &"LIFE_HINT_MONEY") + " " + ("▲" if n > 0 else "▼").repeat(absi(n))
		if danger:
			text += " !"
		var pill := PanelContainer.new()
		var st := UiKit.box(HINT_DANGER if danger else (HINT_UP if n > 0 else HINT_DOWN), 4)
		st.content_margin_left = 7
		st.content_margin_right = 7
		pill.add_theme_stylebox_override(&"panel", st)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := _label(text, 13, Color(1, 1, 1))
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if danger:
			l.add_theme_font_override(&"font", _bold)
		pill.add_child(l)
		row.add_child(pill)
	return row


func _paint_pay() -> void:
	if _pay_row == null:
		return
	_pay_row.visible = not _open.is_empty() and _open.kind == "rent_overdue"
	if not _pay_row.visible:
		return
	var due := GameState.arrears > 0
	_pay.text = tr(&"MAIL_PAY_ARREARS") if due else tr(&"MAIL_PAY_DONE")
	_pay.disabled = not GameState.can_pay_arrears()
	if not due:
		_pay_note.text = ""
	elif GameState.can_pay_arrears():
		_pay_note.text = tr(&"MAIL_PAY_TOTAL").format({"amount": GameState.format_money(GameState.owed_rent)})
	else:
		_pay_note.text = tr(&"MAIL_PAY_SHORT")
	_pay_note.add_theme_color_override(&"font_color", MUTED if GameState.can_pay_arrears() or not due else Color(0.8, 0.2, 0.15))


func _paint_sort() -> void:
	_sort.visible = JobBoard.has_top_plan()
	_sort.text = tr(&"MAIL_AI_SORT_ON") if Mailbox.notify_mode == "pass" else tr(&"MAIL_AI_SORT_OFF")


func _follow_link() -> void:
	GameState.ending_variant = _open.get("ending", "")
	GameState.add_money(-GameState.money)
	GameState.trigger_ending(GameState.ENDING_PHISHING)


func _delete_open() -> void:
	if not _open.is_empty():
		var mail := _open
		_open = {}
		Mailbox.delete(mail)


func _ellipsis(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = 1


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := UiKit.text(text, font_size, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _date(mail: Dictionary) -> String:
	return tr(&"MAIL_DATE_FORMAT").format({"year": int(mail.year), "month": int(mail.month), "mm": "%02d" % int(mail.month)})
