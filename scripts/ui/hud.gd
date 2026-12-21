extends CanvasLayer

@onready var prompt: Label = %Prompt
var _hold_bar: ProgressBar
var _banner: Label
@onready var notice: Label = %Notice
@onready var health_bar: ProgressBar = %HealthBar
@onready var hint: Label = %Hint

var _focus: Interactable = null
var _notice_text := ""
var _notice_tween: Tween
var _status_row: HBoxContainer
var _card: PanelContainer
var _hp_value: Label
var _date_card: PanelContainer
var _date_label: Label
const CARD_BG := Color(0.05, 0.06, 0.09, 0.72)
const CARD_LINE := Color(1, 1, 1, 0.12)
const INK_MUTED := Color(0.72, 0.74, 0.8)
const HP_OK := Color(0.45, 0.85, 0.6)
const HP_LOW := Color(0.95, 0.35, 0.3)
var _desktop := false
const DESKTOP_LAYER := 12
const TASKBAR_H := 48.0
@onready var _room_layer := layer
@onready var _health: Control = $Health
@onready var _crosshair: Control = $Crosshair


func _ready() -> void:
	prompt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	notice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	prompt.hide()
	notice.hide()
	hint.hide()
	EventBus.notice_requested.connect(show_notice)
	_build_cards()
	health_bar.max_value = Balance.num("health.max")
	GameState.health_changed.connect(_on_health)
	_on_health(GameState.health)
	_status_row = HBoxContainer.new()
	_status_row.name = "Status"
	_status_row.position = Vector2(24, 54)
	_status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_row.add_theme_constant_override(&"separation", 6)
	add_child(_status_row)
	GameState.status_changed.connect(_paint_status)
	GameState.month_changed.connect(func(_y: int, _m: int, _n: bool) -> void:
		_paint_status()
		_flip_date())
	_paint_status()
	_paint_date()
	Interview.phase_changed.connect(func(_p: int) -> void: _place())
	UiKit.use_overlay(self)


static func card_style(line := CARD_LINE) -> StyleBoxFlat:
	var st := UiKit.box(CARD_BG, 10, 1, line)
	UiKit.pad(st, 12, 8)
	return st


func _build_cards() -> void:
	_card = PanelContainer.new()
	_card.name = "HealthCard"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override(&"panel", card_style())
	add_child(_card)
	move_child(_card, _health.get_index())
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 5)
	_card.add_child(col)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var cap := Label.new()
	cap.text = "HP"
	cap.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cap.add_theme_font_size_override(&"font_size", 12)
	cap.add_theme_color_override(&"font_color", INK_MUTED)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(cap)
	_hp_value = Label.new()
	_hp_value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hp_value.add_theme_font_size_override(&"font_size", 15)
	top.add_child(_hp_value)
	remove_child(_health)
	_health.position = Vector2.ZERO
	col.add_child(_health)
	_health.get_node("HealthLabel").hide()
	health_bar.custom_minimum_size = Vector2(210, 7)
	var bg := UiKit.box(Color(1, 1, 1, 0.1), 4)
	health_bar.add_theme_stylebox_override(&"background", bg)
	var fill := UiKit.box(HP_OK, 4)
	health_bar.add_theme_stylebox_override(&"fill", fill)
	_health = _card
	_date_card = PanelContainer.new()
	_date_card.name = "DateCard"
	_date_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_date_card.add_theme_stylebox_override(&"panel", card_style())
	add_child(_date_card)
	_date_label = Label.new()
	_date_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_date_label.add_theme_font_size_override(&"font_size", 15)
	_date_card.add_child(_date_label)


func _paint_date() -> void:
	_date_label.text = "%s  ·  %s" % [tr(&"DATE_FORMAT").format({"year": GameState.year, "month": GameState.month}),
			tr(&"AGE_FORMAT").format({"age": GameState.age()})]
	_date_card.reset_size()
	_place()


func _flip_date() -> void:
	var half := Balance.num("ui.date_flip_seconds") * 0.5
	_date_card.pivot_offset = _date_card.size / 2.0
	var t := _date_card.create_tween()
	t.tween_property(_date_card, "scale:y", 0.0, half).set_ease(Tween.EASE_IN)
	t.tween_callback(_paint_date)
	t.tween_callback(func() -> void:
		_date_card.pivot_offset = _date_card.size / 2.0
		_date_card.modulate = Color(1.6, 1.5, 1.1))
	t.tween_property(_date_card, "scale:y", 1.0, half).set_ease(Tween.EASE_OUT)
	t.tween_property(_date_card, "modulate", Color.WHITE, half * 3.0)


func _paint_status() -> void:
	for c in _status_row.get_children():
		c.queue_free()
	for id in GameState.conditions:
		_status_row.add_child(_chip(tr(StringName("STATUS_" + id.to_upper())), HP_LOW))
	for e in GameState.effects:
		var text := Lang.plural(tr(&"STATUS_EFFECT_FORMAT").format({"item": tr(StringName("ITEM_" + String(e.item).to_upper())), "months": e.months}))
		_status_row.add_child(_chip(text, Color(0.45, 0.65, 1.0)))
	if Study.studying():
		_status_row.add_child(_chip(Lang.plural(tr(&"STATUS_STUDY").format({"months": Study.months_left})), Color(0.9, 0.35, 0.45)))


func _chip(text: String, color: Color) -> Control:
	var panel := PanelContainer.new()
	var st := card_style(Color(color.r, color.g, color.b, 0.45))
	st.set_corner_radius_all(8)
	st.content_margin_left = 9
	st.content_margin_right = 10
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	panel.add_theme_stylebox_override(&"panel", st)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 6)
	panel.add_child(row)
	var dot := Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.custom_minimum_size = Vector2(7, 7)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ds := UiKit.box(color, 4)
	dot.add_theme_stylebox_override(&"panel", ds)
	row.add_child(dot)
	var l := Label.new()
	l.text = text
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override(&"font_size", 13)
	row.add_child(l)
	return panel


func _on_health(value: float) -> void:
	health_bar.value = value
	var low := GameState.is_low_health()
	var fill: StyleBoxFlat = health_bar.get_theme_stylebox(&"fill")
	fill.bg_color = HP_LOW if low else HP_OK
	_hp_value.text = "%d" % roundi(value)
	_hp_value.add_theme_color_override(&"font_color", HP_LOW if low else Color(0.95, 0.96, 0.98))


func set_desktop_mode(on: bool) -> void:
	_desktop = on
	layer = DESKTOP_LAYER if on else _room_layer
	_crosshair.visible = not on
	_date_card.visible = not on
	hint.visible = not on and hint.text != ""
	_refresh_prompt()
	_place()


func _place() -> void:
	var view := get_viewport().get_visible_rect().size
	if _desktop:
		var mid := view.y - TASKBAR_H * view.y / 720.0 * 0.5
		var hs := _health.size.max(_health.get_combined_minimum_size())
		_health.position = Vector2(view.x * 0.5 - 250.0, mid - hs.y * 0.5)
		_status_row.position = Vector2(view.x * 0.5 + 20.0, mid - _status_row.get_combined_minimum_size().y * 0.5)
	else:
		_health.position = Vector2(24, 20)
		_status_row.position = Vector2(24, 78)
	var in_call := _desktop and Interview.phase == Interview.TALK
	_health.visible = not in_call
	_status_row.visible = not in_call
	var ds := _date_card.get_combined_minimum_size()
	_date_card.position = Vector2(view.x - 24.0 - ds.x, view.y - 20.0 - ds.y)


func show_hint(key: StringName) -> void:
	hint.text = key
	hint.visible = key != &"" and not _desktop


func set_focus(target: Interactable) -> void:
	_focus = target
	_refresh_prompt()


func show_notice(text: String) -> void:
	_notice_text = text
	notice.text = tr(text)
	notice.show()
	notice.modulate.a = 1.0
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(Balance.num("ui.notice_seconds"))
	_notice_tween.tween_property(notice, "modulate:a", 0.0, Balance.num("ui.notice_fade_seconds"))
	_notice_tween.tween_callback(notice.hide)


func set_banner(text: String) -> void:
	if _banner == null:
		_banner = Label.new()
		_banner.add_theme_font_size_override(&"font_size", 30)
		_banner.add_theme_color_override(&"font_color", Color(1, 0.88, 0.5))
		_banner.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
		_banner.add_theme_constant_override(&"outline_size", 8)
		_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_banner.offset_left = -500
		_banner.offset_right = 500
		_banner.offset_top = 70
		_banner.offset_bottom = 120
		_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prompt.get_parent().add_child(_banner)
	_banner.text = text
	_banner.visible = text != ""


func set_hold_progress(ratio: float) -> void:
	if _hold_bar == null:
		_hold_bar = ProgressBar.new()
		_hold_bar.show_percentage = false
		_hold_bar.max_value = 1.0
		_hold_bar.custom_minimum_size = Vector2(120, 8)
		_hold_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_hold_bar.offset_top = 28
		_hold_bar.offset_bottom = 36
		_hold_bar.offset_left = -60
		_hold_bar.offset_right = 60
		_hold_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := UiKit.box(Color(1, 1, 1, 0.9), 4)
		var bg := UiKit.box(Color(0, 0, 0, 0.45), 4)
		_hold_bar.add_theme_stylebox_override(&"fill", fill)
		_hold_bar.add_theme_stylebox_override(&"background", bg)
		prompt.get_parent().add_child(_hold_bar)
	_hold_bar.value = ratio
	_hold_bar.visible = ratio > 0.0


func _refresh_prompt() -> void:
	if _desktop:
		prompt.hide()
		return
	if _focus == null or not is_instance_valid(_focus):
		prompt.hide()
		return
	prompt.text = tr(&"PROMPT_FORMAT").format({"action": tr(_focus.action_key)})
	var head: String = _focus.title()
	if head != "":
		prompt.text = head + "
" + prompt.text
	prompt.show()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_prompt()
		if _notice_text != "":
			notice.text = tr(_notice_text)
