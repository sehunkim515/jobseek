extends Node

signal changed

const DATA_PATH := "res://data/certificates.json"

var _data: Dictionary = {}
var current := ""
var months_left := 0
var earned: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var parsed = DataFile.json(DATA_PATH)
	_data = parsed if parsed is Dictionary else {}
	_rng.randomize()
	GameState.month_changed.connect(_on_month)


func reset() -> void:
	current = ""
	months_left = 0
	earned.clear()
	changed.emit()


func courses() -> Array:
	return _data.get("courses", [])


func course(id: String) -> Dictionary:
	for c in courses():
		if c.id == id:
			return c
	return {}


func numbers(id: String) -> Dictionary:
	return Balance.get_value("study.courses").get(id, {})


func studying() -> bool:
	return current != ""


func can_enroll(id: String) -> bool:
	return not studying() and not id in earned and not capped() and GameState.money >= int(numbers(id).get("cost", 0)) \
			and not GameState.ended


func enroll(id: String) -> bool:
	if not can_enroll(id):
		return false
	GameState.add_money(-int(numbers(id).cost))
	current = id
	months_left = int(numbers(id).months)
	changed.emit()
	GameState.status_changed.emit()
	return true


func bonus() -> float:
	var b := 0.0
	for id in earned:
		b += float(numbers(id).get("bonus", 0.0))
	return minf(b, Balance.num("study.bonus_cap"))


func capped() -> bool:
	return bonus() >= Balance.num("study.bonus_cap") - 0.0001


func drain_multiplier() -> float:
	return Balance.num("study.drain_multiplier") if studying() else 1.0


func _on_month(_year: int, _month: int, _new_year: bool) -> void:
	if not studying() or GameState.ended:
		return
	months_left -= 1
	if months_left <= 0:
		_exam()
	changed.emit()


func _exam() -> void:
	var id := current
	current = ""
	months_left = 0
	var passed := _rng.randf() < float(numbers(id).pass_rate)
	var name: String = course(id).name
	if passed:
		earned.append(id)
		var certs: Array = GameState.profile.get("certificates", [])
		if not name in certs:
			certs.append(name)
			GameState.profile["certificates"] = certs
	var texts: Dictionary = _data.mail["pass" if passed else "fail"]
	var vars := {"cert": name}
	Mailbox.send_letter({
		"kind": "study_result",
		"sender": _data.sender,
		"address": _data.address,
		"subject": TextFill.fill(texts.subject, vars),
		"body": TextFill.fill(texts.body, vars),
	}, true)
	EventBus.narrate("cert_pass" if passed else "cert_fail")
	GameState.status_changed.emit()


func save_data() -> Dictionary:
	return {"current": current, "months_left": months_left, "earned": earned}


func load_data(d: Dictionary) -> void:
	current = d.get("current", "")
	months_left = d.get("months_left", 0)
	earned = d.get("earned", [])
	changed.emit()
