extends CanvasLayer

signal finished
signal slept

var _black: ColorRect
var _box: VBoxContainer
var _message: Label
var _warn: Label


func _ready() -> void:
	layer = 25
	_black = UiKit.full_rect(Color(0, 0, 0, 0))
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_box = UiKit.center_column(self, 900.0)
	_box.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message = UiKit.label("", 28, Color(1, 0.95, 0.85))
	_message.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	_message.add_theme_constant_override(&"outline_size", 8)
	_box.add_child(_message)
	_warn = UiKit.label("COLLAPSE_3_WARN", 56, Color(0.95, 0.12, 0.1))
	_warn.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_warn.add_theme_constant_override(&"outline_size", 10)
	_box.add_child(_warn)
	_box.hide()
	UiKit.use_overlay(self)


func play_sleep(on_black: Callable) -> void:
	var fade := Balance.num("sleep.fade_seconds")
	var t := create_tween()
	t.tween_property(_black, "color:a", 1.0, fade)
	await t.finished
	on_black.call()
	if GameState.ended:
		return
	_message.text = tr(&"DATE_FORMAT").format({"year": GameState.year, "month": GameState.month})
	_warn.hide()
	_box.modulate.a = 0.0
	_box.show()
	var df := Balance.num("sleep.date_fade_seconds")
	t = create_tween()
	t.tween_property(_box, "modulate:a", 1.0, df)
	t.tween_interval(maxf(Balance.num("sleep.black_seconds") - df * 2.0, 0.0))
	t.tween_property(_box, "modulate:a", 0.0, df)
	await t.finished
	_box.hide()
	t = create_tween()
	t.tween_property(_black, "color:a", 0.0, fade)
	await t.finished
	slept.emit()


func play(count: int, on_black: Callable) -> void:
	var fade := Balance.num("ui.collapse_fade_seconds")
	var t := create_tween()
	t.tween_property(_black, "color:a", 1.0, fade)
	await t.finished
	on_black.call()
	if GameState.ended:
		return
	await get_tree().create_timer(Balance.num("ui.collapse_black_seconds")).timeout
	_message.text = "COLLAPSE_%d" % count
	_warn.visible = count >= 3
	_box.modulate.a = 1.0
	_box.show()
	t = create_tween()
	t.tween_property(_black, "color:a", 0.0, fade)
	t.tween_interval(Balance.num("ui.collapse_message_seconds"))
	t.tween_property(_box, "modulate:a", 0.0, Balance.num("ui.notice_fade_seconds"))
	t.tween_callback(_box.hide)
	t.tween_callback(finished.emit)
