extends Node

const DATA_PATH := "res://data/life_events.json"

var _events: Array = []
var _next_ok: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var parsed = DataFile.json(DATA_PATH)
	_events = parsed.events if parsed is Dictionary else []
	_rng.randomize()
	GameState.month_changed.connect(_on_month)


func reset() -> void:
	_next_ok.clear()


func event(id: String) -> Dictionary:
	for e in _events:
		if e.id == id:
			return e
	return {}


func ids() -> Array:
	return _events.map(func(e: Dictionary) -> String: return e.id)


func _on_month(_year: int, _month: int, _new_year: bool) -> void:
	_close_old_choices()
	if GameState.ended or JobBoard.in_tutorial():
		return
	if GameState.months_played() < Balance.integer("life_events.first_month"):
		return
	if _rng.randf() >= Balance.num("life_events.chance"):
		return
	var now := _month_key()
	var pool := _events.filter(func(e: Dictionary) -> bool: return now >= int(_next_ok.get(e.id, 0)))
	if pool.is_empty():
		return
	send(pool[_rng.randi() % pool.size()].id)


func send(id: String) -> Dictionary:
	var e := event(id)
	if e.is_empty():
		return {}
	_next_ok[id] = _month_key() + Balance.integer("life_events.cooldown_months")
	var vars := {"amount": GameState.format_money(_amount(id))}
	var mail := {
		"kind": "life_event",
		"event": id,
		"sender": e.sender,
		"address": e.address,
		"subject": TextFill.fill(e.subject, vars),
		"body": TextFill.fill(e.body, vars),
	}
	if e.has("choices"):
		mail["choices"] = e.choices.map(func(c: Dictionary) -> String: return TextFill.fill(c.label, vars))
		mail["chosen"] = -1
	else:
		mail["effect_text"] = _apply(effect(id, -1))
	return Mailbox.send_letter(mail, e.has("choices"))


func effect(id: String, choice: int) -> Dictionary:
	var all = Balance.get_value("life_events.effects").get(id, {})
	if all is Array:
		return all[choice] if choice >= 0 and choice < all.size() else {}
	return all


static func hint(eff: Dictionary, health: float) -> Dictionary:
	var h := float(eff.get("health", 0))
	if eff.get("condition", "") == "cold":
		h -= Balance.num("life_events.hint.cold_health")
	var m := float(eff.get("money", 0))
	return {
		"money": _arrows(m, Balance.num("life_events.hint.money_big")),
		"health": _arrows(h, Balance.num("life_events.hint.health_big")),
		"danger": h < 0.0 and health + h <= Balance.num("health.low_threshold"),
	}


static func _arrows(value: float, big: float) -> int:
	if is_zero_approx(value):
		return 0
	return int(signf(value)) * (2 if absf(value) >= big else 1)


func choose(mail: Dictionary, choice: int) -> void:
	if int(mail.get("chosen", 0)) >= 0 or GameState.ended:
		return
	var e := event(String(mail.event))
	mail["chosen"] = choice
	var vars := {"amount": GameState.format_money(_amount(String(mail.event)))}
	mail["reply"] = TextFill.fill(String(e.choices[choice].reply), vars)
	mail["effect_text"] = _apply(effect(String(mail.event), choice))
	Mailbox.changed.emit()


func _close_old_choices() -> void:
	var now := _month_key()
	for m in Mailbox.mails:
		if m.get("kind", "") == "life_event" and int(m.get("chosen", 0)) < 0 and int(m.year) * 12 + int(m.month) < now:
			choose(m, event(String(m.event)).choices.size() - 1)


func _amount(id: String) -> int:
	var all = Balance.get_value("life_events.effects").get(id, {})
	for eff in (all if all is Array else [all]):
		if eff.has("money"):
			return absi(int(eff.money))
	return 0


func _apply(eff: Dictionary) -> String:
	var parts: PackedStringArray = []
	if eff.has("money"):
		var m := int(eff.money)
		GameState.add_money(m)
		parts.append(("+" if m > 0 else "-") + GameState.format_money(absi(m)))
	if eff.has("health"):
		var h := float(eff.health)
		GameState.change_health(h)
		parts.append(tr(&"LIFE_EFFECT_HEALTH").format({"value": ("+%d" if h > 0 else "%d") % int(h)}))
	if eff.has("condition"):
		GameState.add_condition(String(eff.condition))
		parts.append(tr(StringName("STATUS_" + String(eff.condition).to_upper())))
	if eff.has("item"):
		Shop.gift(String(eff.item))
		parts.append(tr(&"LIFE_EFFECT_PARCEL").format({"item": tr(StringName("ITEM_" + String(eff.item).to_upper()))}))
	return "  ·  ".join(parts)


func _month_key() -> int:
	return GameState.year * 12 + GameState.month


func save_data() -> Dictionary:
	return {"next_ok": _next_ok}


func load_data(d: Dictionary) -> void:
	_next_ok = d.get("next_ok", {})
