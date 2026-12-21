extends "res://scripts/interactable.gd"

const LINES_PATH := "res://data/prop_lines.json"

@export var lines_id := "bed"

static var _all_lines: Dictionary = {}

var _last := -1


func interact(_player: Node) -> void:
	if _all_lines.is_empty():
		var parsed = DataFile.json(LINES_PATH)
		if typeof(parsed) == TYPE_DICTIONARY:
			_all_lines = parsed
	var pool: Array = _all_lines.get(_pool_id(), [])
	if pool.is_empty():
		push_error("notice_prop: no lines for " + lines_id)
		return
	var i := randi() % pool.size()
	if pool.size() > 1 and i == _last:
		i = (i + 1) % pool.size()
	_last = i
	EventBus.show_notice(TextFill.fill(pool[i]))


func _pool_id() -> String:
	if not _all_lines.has(lines_id + "_day"):
		return lines_id
	var w: Node = get_tree().current_scene.get_node_or_null(^"Weather")
	if w == null:
		return lines_id + "_day"
	if float(w.rain) > 0.5:
		return lines_id + "_rain"
	return lines_id + ("_night" if float(w.night) > 0.4 else "_day")
