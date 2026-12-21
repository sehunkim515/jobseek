extends Node

signal mail_arrived(mail: Dictionary)
signal changed

const TEMPLATES_PATH := "res://data/mail_templates.json"
const PROMO_KINDS := ["ad_shop", "ad_ai", "newsletter"]
const PASS_KINDS := ["document_pass", "interview_pass", "phishing"]

var mails: Array[Dictionary] = []
var _data: Dictionary
var _last_template := {}
var _next_promo := {}
var _next_id := 1
var notify_mode := "all"
var _next_phish := 0


func _ready() -> void:
	_data = DataFile.json(TEMPLATES_PATH)
	GameState.month_changed.connect(_on_month)
	GameState.rent_settled.connect(_on_rent)
	GameState.arrears_paid.connect(func(amount: int) -> void: send("rent_paid", {"paid": GameState.format_money(amount)}))
	reset()


func reset() -> void:
	mails.clear()
	_last_template.clear()
	_next_id = 1
	for kind in PROMO_KINDS:
		_next_promo[kind] = _month_key() + _promo_gap()
	notify_mode = "all"
	_next_phish = Balance.integer("traps.phishing_start_year") * 12 + Balance.integer("traps.phishing_start_month")
	changed.emit()


func wants_toast(mail: Dictionary) -> bool:
	if notify_mode == "pass" and JobBoard.has_top_plan():
		return String(mail.kind) in PASS_KINDS
	return true


func unread_count() -> int:
	var n := 0
	for m in mails:
		if not m.read:
			n += 1
	return n


func mark_read(mail: Dictionary) -> void:
	if not mail.read:
		mail.read = true
		changed.emit()


func delete(mail: Dictionary) -> void:
	mails.erase(mail)
	changed.emit()


func render(kind: String, template: Dictionary, vars: Dictionary = {}) -> Dictionary:
	var info: Dictionary = _data.kinds[kind]
	var v := vars.duplicate()
	if not String(info.sender).contains("{") and kind != "newsletter":
		v["fallback_company"] = info.sender
	return {"sender": TextFill.fill(info.sender, v), "subject": TextFill.fill(template.subject, v),
			"body": TextFill.fill(template.body, v)}


func send(kind: String, vars: Dictionary = {}) -> Dictionary:
	var info: Dictionary = _data.kinds[kind]
	var pool: Array = _data.templates[kind]
	if vars.has("stage"):
		pool = pool.filter(func(t: Dictionary) -> bool: return not t.has("stage") or int(t.stage) == int(vars.stage))
	var i := randi() % pool.size()
	if pool.size() > 1 and i == _last_template.get(kind, -1):
		i = (i + 1) % pool.size()
	_last_template[kind] = i
	var mail := render(kind, pool[i], vars)
	if pool[i].has("link"):
		mail["link"] = pool[i].link
		mail["ending"] = pool[i].get("ending", "")
	mail.merge({
		"id": _next_id,
		"kind": kind,
		"category": info.category,
		"address": info.address,
		"year": GameState.year,
		"month": GameState.month,
		"read": false,
	})
	_next_id += 1
	mails.push_front(mail)
	_trim()
	mail_arrived.emit(mail)
	changed.emit()
	return mail


func send_letter(mail: Dictionary, _important := false) -> Dictionary:
	mail.merge({
		"id": _next_id,
		"category": "notice",
		"year": GameState.year,
		"month": GameState.month,
		"read": false,
	})
	_next_id += 1
	mails.push_front(mail)
	_trim()
	mail_arrived.emit(mail)
	changed.emit()
	return mail


func _trim() -> void:
	var limit := Balance.integer("mail.max_mails")
	while mails.size() > limit:
		var dropped := false
		for j in range(mails.size() - 1, -1, -1):
			if mails[j].category == "promo":
				mails.remove_at(j)
				dropped = true
				break
		if not dropped:
			return


func _on_rent(paid: bool, rent: int, arrears: int) -> void:
	if paid:
		return
	var left := GameState.months_to_evict() - arrears
	if left <= 0:
		return
	var stage := 3 if left <= 1 else (2 if arrears >= 2 else 1)
	send("rent_overdue", {"rent": GameState.format_money(rent), "arrears": arrears, "left": left, "stage": stage})


func _on_month(_year: int, _month: int, new_year: bool) -> void:
	if new_year:
		send("rent_raise", {"rent": GameState.format_money(GameState.rent),
				"old_rent": GameState.format_money(GameState.previous_rent)})
		send("birthday")
	var now := _month_key()
	if now >= _next_phish and not Demo.on():
		send("phishing")
		_next_phish = now + Balance.integer("traps.phishing_every_months") + randi_range(-1, 1)
	for kind in PROMO_KINDS:
		if now >= int(_next_promo[kind]):
			send(kind)
			_next_promo[kind] = now + _promo_gap()


func _promo_gap() -> int:
	return randi_range(Balance.integer("mail.promo_interval_months_min"), Balance.integer("mail.promo_interval_months_max"))


func _month_key() -> int:
	return GameState.year * 12 + GameState.month


func save_data() -> Dictionary:
	return {"mails": mails, "last_template": _last_template, "next_promo": _next_promo, "next_id": _next_id,
			"notify_mode": notify_mode, "next_phish": _next_phish}


func load_data(d: Dictionary) -> void:
	mails.assign(d.get("mails", []))
	_last_template = d.get("last_template", {})
	_next_promo = d.get("next_promo", {})
	_next_id = d.get("next_id", 1)
	notify_mode = d.get("notify_mode", "all")
	_next_phish = d.get("next_phish", _next_phish)
	changed.emit()
