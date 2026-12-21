extends Control

const INK := Color("1e2330")
const MUTED := Color("6b7280")
const ACCENT := Color("e2445c")
const OK := Color("2f8f5b")

var _now_box: PanelContainer
var _now_label: Label
var _list: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("f4f5f8")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	scroll.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 12)
	margin.add_child(col)
	var head := _label(Study._data.get("site", ""), 26, ACCENT)
	col.add_child(head)
	_now_box = _card(Color("fff1f3"))
	_now_label = _label("", 17, INK)
	_now_box.add_child(_now_label)
	col.add_child(_now_box)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 10)
	col.add_child(_list)
	Study.changed.connect(_paint)
	GameState.money_changed.connect(func(_m: int) -> void: _paint())
	_paint()


func _paint() -> void:
	if Study.studying():
		_now_label.text = Lang.plural(tr(&"STUDY_NOW").format({"cert": Study.course(Study.current).name, "months": Study.months_left}))
	else:
		_now_label.text = tr(&"STUDY_NONE")
	for c in _list.get_children():
		c.queue_free()
	for c in Study.courses():
		_list.add_child(_course_card(c))


func _course_card(c: Dictionary) -> Control:
	var card := _card(Color(1, 1, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	card.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 4)
	row.add_child(text)
	text.add_child(_label(c.name, 19, INK))
	var desc := _label(c.desc, 15, MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(desc)
	var n := Study.numbers(c.id)
	text.add_child(_label(Lang.plural(tr(&"STUDY_INFO").format({"months": int(n.months), "cost": GameState.format_money(int(n.cost)),
			"rate": roundi(float(n.pass_rate) * 100.0)})), 15, ACCENT))
	var b := Button.new()
	b.name = "Enroll_" + String(c.id)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(120, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if c.id in Study.earned:
		b.text = tr(&"STUDY_HAVE")
		b.disabled = true
		b.add_theme_color_override(&"font_disabled_color", OK)
	elif Study.current == c.id:
		b.text = tr(&"STUDY_BUSY")
		b.disabled = true
	elif Study.capped():
		b.text = tr(&"STUDY_MAX")
		b.disabled = true
	else:
		b.text = tr(&"STUDY_ENROLL")
		b.disabled = not Study.can_enroll(c.id)
		var id: String = c.id
		b.pressed.connect(func() -> void: Study.enroll(id))
	row.add_child(b)
	return card


func _card(color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var st := UiKit.box(color, 10, 1, Color("e3e6ec"))
	st.set_content_margin_all(16)
	p.add_theme_stylebox_override(&"panel", st)
	return p


func _label(text: String, size: int, color: Color) -> Label:
	return UiKit.text(text, size, color)
