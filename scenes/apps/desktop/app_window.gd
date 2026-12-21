extends PanelContainer

signal closed

@onready var title: Label = %Title
@onready var content: Control = %Content

var _app: Node = null


func _ready() -> void:
	%Close.pressed.connect(closed.emit)


func setup(title_key: StringName, app: Node) -> void:
	title.text = title_key
	_app = app
	content.add_child(app)
	_pop_in.call_deferred()


func _pop_in() -> void:
	pivot_offset = size / 2.0
	var s := Balance.num("ui.window_open_scale")
	scale = Vector2(s, s)
	modulate.a = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2.ONE, Balance.num("ui.window_open_seconds"))
	t.tween_property(self, "modulate:a", 1.0, Balance.num("ui.window_open_seconds"))


func close_animated() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	propagate_call(&"set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	pivot_offset = size / 2.0
	var s := Balance.num("ui.window_open_scale")
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(self, "scale", Vector2(s, s), Balance.num("ui.window_close_seconds"))
	t.tween_property(self, "modulate:a", 0.0, Balance.num("ui.window_close_seconds"))
	t.chain().tween_callback(queue_free)


func go_back() -> bool:
	return _app != null and _app.has_method(&"go_back") and _app.go_back()


func set_maximized(on: bool) -> void:
	if on:
		anchor_left = 0.0
		anchor_top = 0.0
		anchor_right = 1.0
		anchor_bottom = 1.0
		offset_left = 6.0
		offset_top = 6.0
		offset_right = -6.0
		offset_bottom = -48.0
	else:
		anchor_left = 0.5
		anchor_top = 0.5
		anchor_right = 0.5
		anchor_bottom = 0.5
		offset_left = -500.0
		offset_top = -300.0
		offset_right = 500.0
		offset_bottom = 290.0
