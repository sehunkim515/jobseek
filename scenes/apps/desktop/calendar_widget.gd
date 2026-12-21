extends Control

const GLYPH_W := 30.0
const AGE_BASE := Color(0.85, 0.87, 0.92)
const AGE_FULL := Color(1.0, 0.3, 0.26)
const BLINK := Color(1.0, 0.2, 0.18)

var _lines: VBoxContainer
var _date: Label
var _age: Label
var _blink: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines = VBoxContainer.new()
	_lines.position = Vector2(GLYPH_W + 14.0, 2.0)
	_lines.add_theme_constant_override(&"separation", -4)
	add_child(_lines)
	_date = _line(15)
	_age = _line(14)
	resized.connect(_center_lines)
	GameState.month_changed.connect(_on_month_changed)
	_refresh()


func _line(font_size: int) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override(&"font_size", font_size)
	l.add_theme_color_override(&"font_color", AGE_BASE)
	_lines.add_child(l)
	return l


func _refresh() -> void:
	_date.text = tr(&"DATE_FORMAT").format({"year": GameState.year, "month": GameState.month})
	_age.text = tr(&"AGE_FORMAT").format({"age": GameState.age()})
	_age.add_theme_color_override(&"font_color", _age_color())
	_center_lines.call_deferred()


func _center_lines() -> void:
	var h := _lines.get_combined_minimum_size().y
	_lines.position.y = roundf((size.y - h) * 0.5)
	_lines.pivot_offset = Vector2(0, h * 0.5)


func _age_color() -> Color:
	var from := Balance.num("time.age_color_darkens_from")
	var full := Balance.num("time.age_color_full_at")
	var t := clampf((GameState.age() - from + 1.0) / (full - from + 1.0), 0.0, 1.0)
	return AGE_BASE.lerp(AGE_FULL, t) if GameState.age() >= from else AGE_BASE


func _on_month_changed(_year: int, _month: int, new_year: bool) -> void:
	var half := Balance.num("ui.month_flip_seconds") * 0.5
	var t := create_tween()
	t.tween_property(_lines, "scale:y", 0.0, half)
	t.tween_callback(_refresh)
	t.tween_property(_lines, "scale:y", 1.0, half)
	if new_year:
		t.tween_callback(_blink_age)


func _blink_age() -> void:
	if _blink != null and _blink.is_valid():
		_blink.kill()
	var base := _age_color()
	var step := Balance.num("ui.age_blink_seconds")
	_blink = create_tween()
	for i in Balance.integer("ui.age_blink_times"):
		_blink.tween_callback(_age.add_theme_color_override.bind(&"font_color", BLINK))
		_blink.tween_interval(step)
		_blink.tween_callback(_age.add_theme_color_override.bind(&"font_color", base))
		_blink.tween_interval(step)


func _draw() -> void:
	var r := Rect2(Vector2(4, (size.y - 26.0) * 0.5), Vector2(GLYPH_W - 4.0, 26))
	draw_rect(r, Color(0.95, 0.95, 0.97), true)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 8)), Color(0.86, 0.3, 0.28), true)
	for i in 2:
		draw_line(Vector2(r.position.x + 7 + i * 12, r.position.y - 3), Vector2(r.position.x + 7 + i * 12, r.position.y + 3),
				Color(0.3, 0.3, 0.35), 2.0)
