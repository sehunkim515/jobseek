extends CanvasLayer

signal closed

const LINES := [&"DISCLAIMER_LINE_1", &"DISCLAIMER_LINE_2", &"DISCLAIMER_LINE_3", &"DISCLAIMER_LINE_4",
		&"DISCLAIMER_LINE_5", &"DISCLAIMER_LINE_6"]
const BREAK_AFTER := [1, 4]
const PAUSE_BEFORE := 5

var _root: Control
var _done := false


func _ready() -> void:
	name = "Disclaimer"
	layer = 36
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	App.capture_mouse(false)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.OVERLAY
	add_child(_root)
	_root.add_child(UiKit.full_rect(Color(0, 0, 0, 1)))
	var box := UiKit.center_column(_root, 900.0)
	var step := Balance.num("disclaimer.line_seconds")
	var at := 0.0
	for i in LINES.size():
		if i == PAUSE_BEFORE:
			at += Balance.num("disclaimer.punchline_pause")
		var l := UiKit.label(LINES[i], 28, Color(0.92, 0.92, 0.95))
		l.modulate.a = 0.0
		box.add_child(l)
		if i in BREAK_AFTER:
			var br := Control.new()
			br.custom_minimum_size = Vector2(0, 18)
			box.add_child(br)
		var t := create_tween()
		t.tween_interval(at)
		t.tween_property(l, "modulate:a", 1.0, Balance.num("ending.line_fade_seconds"))
		at += step
	get_tree().create_timer(at + Balance.num("disclaimer.hold_seconds")).timeout.connect(_close)


func _close() -> void:
	if _done:
		return
	_done = true
	var t := create_tween()
	t.tween_property(_root, "modulate:a", 0.0, Balance.num("disclaimer.fade_seconds"))
	await t.finished
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if _done:
		return
	if (event is InputEventMouseButton or event is InputEventKey) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_close()
