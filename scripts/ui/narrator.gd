extends CanvasLayer

signal queue_finished

const LINES_PATH := "res://data/narrator_lines.json"

var _lines: Dictionary
var _last_line := {}
var _last_time := {}
var _queue: Array[String] = []
var _panel: PanelContainer
var _label: Label
var _typing := false
var _shown_at := 0.0
var _chars := 0.0
var _was_low_health := false
var _priority: Dictionary
var _pending: Array[String] = []
var _flush_queued := false
var _spoken_month := -1
var held := false
var _guiding := false


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_lines = DataFile.json(LINES_PATH)
	_priority = _lines.get("_priority", {})
	_build_box()
	EventBus.narration_requested.connect(say)
	EventBus.guide_requested.connect(guide)
	EventBus.narration_now_requested.connect(_speak_now)
	GameState.health_changed.connect(_on_health)
	GameState.month_changed.connect(_on_month)
	GameState.rent_settled.connect(_on_rent)
	_was_low_health = GameState.is_low_health()


func _build_box() -> void:
	_panel = PanelContainer.new()
	var style := UiKit.box(Color(0.05, 0.06, 0.09, 0.72), 10)
	UiKit.pad(style, 26, 14)
	_panel.add_theme_stylebox_override(&"panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.theme = UiKit.OVERLAY
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -420.0
	_panel.offset_right = 420.0
	_panel.offset_top = -132.0
	_panel.offset_bottom = -58.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label = Label.new()
	_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_color_override(&"font_color", Color(0.97, 0.95, 0.9))
	_panel.add_child(_label)
	_panel.hide()


func is_busy() -> bool:
	return _panel.visible or not _queue.is_empty()


func say(kind: String) -> void:
	if not _lines.has(kind) or kind.begins_with("_"):
		push_warning("narrator: no lines for " + kind)
		return
	if _cooled_down(kind) and kind not in _pending:
		_pending.append(kind)
	if not _flush_queued:
		_flush_queued = true
		_flush.call_deferred()


func guide(step: String) -> void:
	var steps: Dictionary = _lines.get("tutorial", {})
	if step == "":
		if _guiding:
			_guiding = false
			_panel.hide()
		return
	if not steps.has(step):
		push_warning("narrator: no tutorial step " + step)
		return
	var line := TextFill.fill(steps[step])
	if _guiding and WordKeep.plain(_label.text) == line:
		return
	_guiding = true
	_queue.clear()
	_label.text = line
	_plain_len = maxi(line.length(), 1)
	_label.visible_ratio = 0.0
	_chars = 0.0
	_typing = true
	_panel.show()


func release_after_sleep() -> void:
	held = false
	_pending.clear()
	_spoken_month = GameState.year * 12 + GameState.month
	_speak("sleep_wake")


func _speak_now(kind: String) -> void:
	if not held:
		_speak(kind)


func release_after_collapse() -> void:
	held = false
	say("after_collapse")


func _cooled_down(kind: String) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	return not _last_time.has(kind) or now - float(_last_time[kind]) >= Balance.num("narrator.same_kind_cooldown_seconds")


func _flush() -> void:
	_flush_queued = false
	if held or _pending.is_empty():
		return
	var month_key := GameState.year * 12 + GameState.month
	if month_key == _spoken_month:
		_pending.clear()
		return
	var best := _pending[0]
	for kind in _pending:
		if int(_priority.get(kind, 0)) > int(_priority.get(best, 0)):
			best = kind
	_pending.clear()
	_spoken_month = month_key
	_speak(best)


func _speak(kind: String) -> void:
	if _guiding:
		_guiding = false
		_panel.hide()
	var pool: Array = _lines[kind]
	_last_time[kind] = Time.get_ticks_msec() / 1000.0
	var i := randi() % pool.size()
	if pool.size() > 1 and i == _last_line.get(kind, -1):
		i = (i + 1) % pool.size()
	_last_line[kind] = i
	_queue.append(TextFill.fill(pool[i]))
	if not _panel.visible:
		_next()


var _plain_len := 1


func _next() -> void:
	if _queue.is_empty():
		_panel.hide()
		queue_finished.emit()
		return
	_label.text = _queue.pop_front()
	_plain_len = maxi(_label.text.length(), 1)
	_label.visible_ratio = 0.0
	_chars = 0.0
	_typing = true
	_panel.show()


func _process(delta: float) -> void:
	if not _panel.visible:
		return
	if _typing:
		_chars += delta * Balance.num("narrator.chars_per_second")
		_label.visible_ratio = _chars / _plain_len
		if _chars >= _plain_len:
			_finish_typing()
	elif not _guiding and Time.get_ticks_msec() / 1000.0 - _shown_at >= Balance.num("narrator.hold_seconds"):
		_next()


func _finish_typing() -> void:
	_typing = false
	_label.visible_characters = -1
	_shown_at = Time.get_ticks_msec() / 1000.0


func _input(event: InputEvent) -> void:
	if _guiding or not _panel.visible or not (event is InputEventMouseButton) or not event.pressed \
			or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var captured := App.mouse_captured
	if not captured and not _panel.get_global_rect().has_point(event.position):
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_typing()
	else:
		_next()


func _on_health(_value: float) -> void:
	var low := GameState.is_low_health()
	if low and not _was_low_health and not GameState.collapsing:
		say("low_health")
	_was_low_health = low


func _on_month(_year: int, _month: int, new_year: bool) -> void:
	if GameState.is_low_health():
		say("low_health")
	if new_year:
		say("rent_raise")
		match GameState.age():
			30:
				say("age_30")
			35:
				say("age_35")
			_:
				say("birthday")
	if GameState.money < GameState.rent:
		say("low_money")


func _on_rent(paid: bool, _rent: int, _arrears: int) -> void:
	if not paid:
		say("low_money")
