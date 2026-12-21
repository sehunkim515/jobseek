extends Node

const PATH := "res://config/balance.json"

var data: Dictionary = {}


func _init() -> void:
	var parsed = DataFile.json(PATH)
	if parsed is Dictionary:
		data = parsed


func get_value(path: String) -> Variant:
	var cur: Variant = data
	for key in path.split("."):
		if typeof(cur) != TYPE_DICTIONARY or not (cur as Dictionary).has(key):
			push_error("Balance: missing " + path)
			return null
		cur = cur[key]
	return cur


func num(path: String) -> float:
	var v: Variant = get_value(path)
	return float(v) if v != null else 0.0


func integer(path: String) -> int:
	var v: Variant = get_value(path)
	return int(v) if v != null else 0
