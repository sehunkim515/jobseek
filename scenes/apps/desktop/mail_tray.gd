extends Control

signal pressed

var _count := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Mailbox.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_count = Mailbox.unread_count()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	var c := size * 0.5
	var r := Rect2(c - Vector2(13, 9), Vector2(26, 18))
	var w := Color(0.88, 0.9, 0.95)
	draw_rect(r, w, false, 2.0)
	draw_polyline(PackedVector2Array([r.position, c + Vector2(0, 1), Vector2(r.end.x, r.position.y)]), w, 2.0)
	if _count > 0:
		var b := c + Vector2(13, -9)
		draw_circle(b, 9.0, Color(0.9, 0.22, 0.2))
		var text := str(_count) if _count < 100 else "99"
		var font := get_theme_default_font()
		var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		draw_string(font, b + Vector2(-ts.x * 0.5, 4.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1))
