extends CanvasLayer

const TEXT_PATH := "res://data/endings.json"

var _root: Control
var _black: ColorRect
var _box: VBoxContainer
var _texts: Dictionary


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_texts = DataFile.json(TEXT_PATH)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.theme = UiKit.OVERLAY
	_black = UiKit.full_rect(Color(0, 0, 0, 1))
	_root.add_child(_black)
	_box = UiKit.center_column(_root, 900.0)
	_root.hide()
	GameState.ending_reached.connect(show_ending)


func show_ending(ending_id: int) -> void:
	get_tree().paused = true
	App.capture_mouse(false)
	_root.show()
	_black.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_black, "modulate:a", 1.0, Balance.num("ending.fade_seconds"))
	await t.finished
	var vars := {"age": GameState.age(), "applications": JobBoard.applications.size(), "interviews": JobBoard.interview_count}
	var entry = _texts.get(str(ending_id), [[]])
	var lines: Array
	if entry is Dictionary:
		lines = entry.get(GameState.ending_variant, entry.values()[randi() % entry.size()])
	else:
		lines = entry[randi() % entry.size()]
	for line in lines:
		_add(UiKit.label(TextFill.fill(line, vars), 28, Color(0.92, 0.92, 0.95)))
		await get_tree().create_timer(Balance.num("ending.line_seconds")).timeout
	_box.add_child(_gap(30))
	_add(UiKit.label("ENDING_%d" % ending_id, 44))
	var record := UiKit.label(Lang.plural(tr(&"ENDING_RECORD").format(vars)), 16, Color(0.6, 0.6, 0.65))
	record.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add(record)
	var best := SaveGame.best_score()
	var score := RunScore.total(RunScore.parts(ending_id))
	var is_new := SaveGame.record_score(score)
	_box.add_child(_gap(10))
	var score_label := UiKit.label(tr(&"ENDING_SCORE").format({"score": _num(score)}), 34, Color(1.0, 0.85, 0.4))
	score_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add(score_label)
	var best_text := tr(&"ENDING_NEW_BEST") if is_new else tr(&"ENDING_BEST").format({"score": _num(best)})
	var best_label := UiKit.label(best_text, 16, Color(1.0, 0.85, 0.4) if is_new else Color(0.6, 0.6, 0.65))
	best_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_add(best_label)
	var rank := SaveGame.add_record(record_of(ending_id, score)) if ending_id == GameState.ENDING_AI_REPLACED else 0
	if rank > 0:
		var rank_label := UiKit.label(tr(&"ENDING_RANK").format({"rank": rank}), 16, Color(0.6, 0.6, 0.65))
		rank_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_add(rank_label)
	_box.add_child(_gap(20))
	if ending_id == GameState.ENDING_AI_REPLACED:
		_add_button("ENDING_INFINITE", App.start_new.bind(true))
	else:
		_add_button("ENDING_RETRY", App.restart)
	_add_button("ENDING_TO_TITLE", App.to_title)


static func record_of(ending_id: int, score: int) -> Dictionary:
	var uni: Dictionary = GameState.profile.get("university", {})
	return {"name": GameState.profile.get("name", ""), "school": uni.get("name", ""), "major": uni.get("major", ""),
			"age": GameState.age(), "ending": ending_id, "company": GameState.hired_company, "score": score,
			"infinite": GameState.infinite, "speed": GameState.speed}


func _add(c: Control) -> void:
	c.modulate.a = 0.0
	_box.add_child(c)
	create_tween().tween_property(c, "modulate:a", 1.0, Balance.num("ending.line_fade_seconds"))


func _add_button(key: String, action: Callable) -> void:
	var b := UiKit.button(key)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(action)
	_add(b)


func _num(n: int) -> String:
	return UiKit.num(n)


func _gap(h: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	return g
