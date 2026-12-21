extends Control

signal done(ok: bool)

const ARROWS := ["←", "↑", "→", "↓"]
const CARD_BG := Color("1f2024")
const CARD_LINE := Color(1, 1, 1, 0.08)
const ACCENT := Color("5b7cfa")
const DANGER := Color("e5484d")
const GOOD := Color("30a46c")
const TEXT := Color(0.94, 0.95, 0.97)
const SUBTLE := Color(0.62, 0.65, 0.71)
const CARD := Rect2(390, 200, 500, 300)

var kind := "net"
var _limit := 3.0
var _left := 3.0
var _finished := false
var _card: Panel
var _countdown: Control
var _info: Label
var _clicks := 0
var _needed := 0
var _blink: Control
var _blink_t := 0.0
var _knock_pos := 0.0
var _knock_dir := 1.0
var _zone := Vector2(0.4, 0.6)
var _track: Control
var _order: Array = []
var _step := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_limit = Balance.num("interview.qte_seconds." + kind)
	_left = _limit
	if kind == "mute":
		_build_mute()
		return
	_card = Panel.new()
	_card.position = CARD.position
	_card.size = CARD.size
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := _box(CARD_BG, 16)
	st.set_border_width_all(1)
	st.border_color = CARD_LINE
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 24
	_card.add_theme_stylebox_override(&"panel", st)
	add_child(_card)
	var badge := _round(Vector2(CARD.size.x / 2.0 - 28, 26), 56, Color(DANGER, 0.16), _card)
	var icon := _glyph({"net": "wifi_off", "knock": "door", "freeze": "frozen"}.get(kind, "wifi_off"), 30, DANGER)
	icon.position = Vector2(13, 13)
	badge.add_child(icon)
	var title := _label(tr(StringName("QTE_" + kind.to_upper())), 20, TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.position = Vector2(30, 94)
	title.size = Vector2(CARD.size.x - 60, 30)
	_card.add_child(title)
	_info = _label("", 15, SUBTLE)
	_info.position = Vector2(30, 128)
	_info.size = Vector2(CARD.size.x - 60, 24)
	_card.add_child(_info)
	match kind:
		"net":
			_needed = Balance.integer("interview.net_clicks")
			_track = Control.new()
			_track.position = Vector2(CARD.size.x / 2.0 - 70, 158)
			_track.size = Vector2(140, 52)
			_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_track.draw.connect(_draw_signal)
			_card.add_child(_track)
			var b := _pill(tr(&"QTE_NET_BUTTON"), Vector2(CARD.size.x / 2.0 - 90, 226), Vector2(180, 46), ACCENT)
			b.pressed.connect(func() -> void:
				_clicks += 1
				_track.queue_redraw()
				_info.text = "%d / %d" % [_clicks, _needed]
				if _clicks >= _needed:
					_end(true))
			_info.text = "0 / %d" % _needed
		"knock":
			var w := Balance.num("interview.knock_zone")
			var c := randf_range(0.25, 0.75)
			_zone = Vector2(c - w / 2.0, c + w / 2.0)
			_track = Control.new()
			_track.position = Vector2(50, 170)
			_track.size = Vector2(CARD.size.x - 100, 30)
			_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_track.draw.connect(_draw_meter)
			_card.add_child(_track)
			var b := _pill(tr(&"QTE_KNOCK_BUTTON"), Vector2(CARD.size.x / 2.0 - 90, 226), Vector2(180, 46), ACCENT)
			b.pressed.connect(func() -> void: _end(_knock_pos >= _zone.x and _knock_pos <= _zone.y))
		_:
			for i in Balance.integer("interview.freeze_arrows"):
				_order.append(randi() % 4)
			_track = Control.new()
			var n := _order.size()
			_track.size = Vector2(n * 64 - 8, 64)
			_track.position = Vector2((CARD.size.x - _track.size.x) / 2.0, 168)
			_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_track.draw.connect(_draw_keys)
			_card.add_child(_track)
	_countdown = Control.new()
	_countdown.position = Vector2(16, CARD.size.y - 10)
	_countdown.size = Vector2(CARD.size.x - 32, 4)
	_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown.draw.connect(_draw_countdown)
	_card.add_child(_countdown)


func _build_mute() -> void:
	var toast := PanelContainer.new()
	var st := _box(CARD_BG, 20)
	st.set_border_width_all(1)
	st.border_color = Color(DANGER, 0.5)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 9
	st.content_margin_bottom = 9
	toast.add_theme_stylebox_override(&"panel", st)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	toast.add_child(row)
	var ic := _glyph("mic_off", 20, DANGER)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	row.add_child(_label(tr(&"QTE_MUTE"), 17, TEXT))
	add_child(toast)
	toast.reset_size()
	toast.position = Vector2(640 - toast.get_combined_minimum_size().x / 2.0, 92)
	_blink = Control.new()
	_blink.size = Vector2(84, 84)
	_blink.position = Vector2(randf_range(120, 1080), randf_range(220, 520))
	_blink.mouse_filter = Control.MOUSE_FILTER_STOP
	_blink.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_blink.draw.connect(_draw_mic_button)
	_blink.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_end(true))
	add_child(_blink)
	var cap := _label(tr(&"QTE_MUTE_BUTTON"), 14, TEXT)
	cap.position = _blink.position + Vector2(-28, 88)
	cap.size = Vector2(140, 20)
	cap.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	cap.add_theme_constant_override(&"outline_size", 8)
	add_child(cap)


func _process(delta: float) -> void:
	if _finished:
		return
	_left -= delta
	_blink_t += delta
	if _countdown != null:
		_countdown.queue_redraw()
	if kind == "mute" and _blink != null:
		_blink.queue_redraw()
	if kind == "freeze":
		_read_keys()
	if kind == "knock":
		_knock_pos += _knock_dir * delta * Balance.num("interview.knock_speed")
		if _knock_pos > 1.0 or _knock_pos < 0.0:
			_knock_dir = -_knock_dir
			_knock_pos = clampf(_knock_pos, 0.0, 1.0)
		_track.queue_redraw()
	if _left <= 0.0:
		_end(false)


func _end(ok: bool) -> void:
	if _finished:
		return
	_finished = true
	done.emit(ok)


func _read_keys() -> void:
	var keys := [[&"ui_left", &"move_left"], [&"ui_up", &"move_forward"], [&"ui_right", &"move_right"], [&"ui_down", &"move_back"]]
	for k in 4:
		if Input.is_action_just_pressed(keys[k][0]) or Input.is_action_just_pressed(keys[k][1]):
			if _order[_step] == k:
				_step += 1
				if _step >= _order.size():
					_end(true)
			else:
				_step = 0
			_track.queue_redraw()
			return


func _frac() -> float:
	return clampf(_left / _limit, 0.0, 1.0)


func _draw_countdown() -> void:
	var s := _countdown.size
	_countdown.draw_style_box(_box(Color(1, 1, 1, 0.08), 2), Rect2(Vector2.ZERO, s))
	var f := _frac()
	_countdown.draw_style_box(_box(DANGER if f < 0.35 else ACCENT, 2), Rect2(0, 0, maxf(4.0, s.x * f), s.y))


func _draw_signal() -> void:
	var lit := int(floor(5.0 * _clicks / maxf(1.0, _needed)))
	for i in 5:
		var h := 12.0 + i * 10.0
		var r := Rect2(i * 28 + 4, _track.size.y - h, 18, h)
		_track.draw_style_box(_box(ACCENT if i < lit else Color(1, 1, 1, 0.12), 4), r)


func _draw_meter() -> void:
	var s := _track.size
	var y := s.y / 2.0 - 7
	_track.draw_style_box(_box(Color(1, 1, 1, 0.08), 7), Rect2(0, y, s.x, 14))
	_track.draw_style_box(_box(Color(GOOD, 0.85), 7), Rect2(s.x * _zone.x, y, s.x * (_zone.y - _zone.x), 14))
	var x := s.x * _knock_pos
	var inside := _knock_pos >= _zone.x and _knock_pos <= _zone.y
	_track.draw_circle(Vector2(x, s.y / 2.0), 13, Color(1, 1, 1, 0.25 if inside else 0.12))
	_track.draw_circle(Vector2(x, s.y / 2.0), 8, Color(1, 1, 1))


func _draw_keys() -> void:
	var font := get_theme_default_font()
	for j in _order.size():
		var r := Rect2(j * 64, 0, 56, 56)
		var finished := j < _step
		var current := j == _step
		var fill := Color(GOOD, 0.9) if finished else (Color(0.95, 0.95, 0.97) if current else Color(1, 1, 1, 0.1))
		_track.draw_style_box(_box(Color(0, 0, 0, 0.35), 10), Rect2(r.position + Vector2(0, 4), r.size))
		_track.draw_style_box(_box(fill, 10), r)
		if current:
			var ring := _box(Color(0, 0, 0, 0), 13)
			ring.draw_center = false
			ring.set_border_width_all(3)
			ring.border_color = ACCENT
			_track.draw_style_box(ring, r.grow(4))
		var ink := Color("1f2024") if current else (TEXT if finished else SUBTLE)
		_track.draw_string(font, Vector2(r.position.x, r.position.y + 39), ARROWS[_order[j]] as String,
				HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, ink)


func _draw_mic_button() -> void:
	var c := _blink.size / 2.0
	var pulse := 0.5 + 0.5 * sin(_blink_t * 9.0)
	_blink.draw_circle(c, 30 + 8 * pulse, Color(DANGER, 0.18 * (1.0 - pulse) + 0.06))
	_blink.draw_circle(c, 28, DANGER)
	_blink.draw_arc(c, 36, -PI / 2.0, -PI / 2.0 + TAU * _frac(), 48, Color(1, 1, 1, 0.85), 3.0, true)
	_draw_glyph(_blink, "mic_off", c - Vector2(14, 14), 28, Color(1, 1, 1))


func _glyph(glyph: String, side: float, color: Color) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(side, side)
	c.size = Vector2(side, side)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: _draw_glyph(c, glyph, Vector2.ZERO, side, color))
	return c


func _draw_glyph(c: CanvasItem, glyph: String, o: Vector2, side: float, color: Color) -> void:
	var s := side / 24.0
	var w := 2.0 * s
	match glyph:
		"wifi_off":
			c.draw_arc(o + Vector2(12, 20) * s, 15 * s, -PI * 0.78, -PI * 0.22, 16, color, w, true)
			c.draw_arc(o + Vector2(12, 20) * s, 10 * s, -PI * 0.76, -PI * 0.24, 12, color, w, true)
			c.draw_arc(o + Vector2(12, 20) * s, 5 * s, -PI * 0.74, -PI * 0.26, 8, color, w, true)
			c.draw_circle(o + Vector2(12, 20) * s, 1.6 * s, color)
			c.draw_line(o + Vector2(3, 3) * s, o + Vector2(21, 21) * s, color, w, true)
		"mic_off":
			c.draw_rect(Rect2(o + Vector2(9, 3) * s, Vector2(6, 11) * s), color)
			c.draw_circle(o + Vector2(12, 3.5) * s, 3 * s, color)
			c.draw_circle(o + Vector2(12, 13.5) * s, 3 * s, color)
			c.draw_arc(o + Vector2(12, 12) * s, 6 * s, 0.2, PI - 0.2, 12, color, w)
			c.draw_line(o + Vector2(12, 18) * s, o + Vector2(12, 21) * s, color, w)
			c.draw_line(o + Vector2(3, 3) * s, o + Vector2(21, 21) * s, color, w, true)
		"door":
			c.draw_rect(Rect2(o + Vector2(6, 3) * s, Vector2(12, 18) * s), color, false, w)
			c.draw_circle(o + Vector2(15, 12.5) * s, 1.4 * s, color)
			c.draw_line(o + Vector2(2, 21) * s, o + Vector2(22, 21) * s, color, w)
		_:
			c.draw_rect(Rect2(o + Vector2(3, 5) * s, Vector2(18, 13) * s), color, false, w)
			c.draw_line(o + Vector2(8, 21) * s, o + Vector2(16, 21) * s, color, w)
			c.draw_rect(Rect2(o + Vector2(9, 8.5) * s, Vector2(2, 6) * s), color)
			c.draw_rect(Rect2(o + Vector2(13, 8.5) * s, Vector2(2, 6) * s), color)


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var b := UiKit.box(color, radius)
	b.anti_aliasing = true
	return b


func _round(pos: Vector2, side: float, color: Color, parent: Control) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(side, side)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel", _box(color, int(side / 2.0)))
	parent.add_child(p)
	return p


func _label(text: String, font_size: int, color := TEXT) -> Label:
	var l := UiKit.text(text, font_size, color, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _pill(text: String, pos: Vector2, button_size: Vector2, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = button_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override(&"font_size", 17)
	for state in [["normal", color], ["hover", color.lightened(0.12)], ["pressed", color.darkened(0.15)]]:
		b.add_theme_stylebox_override(StringName(state[0]), _box(state[1], int(button_size.y / 2.0)))
	for c in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		b.add_theme_color_override(c, Color(1, 1, 1))
	_card.add_child(b)
	return b
