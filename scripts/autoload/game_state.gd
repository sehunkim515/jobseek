extends Node

signal money_changed(money: int)
signal health_changed(health: float)
signal month_changed(year: int, month: int, new_year: bool)
signal rent_settled(paid: bool, rent: int, arrears: int)
signal arrears_paid(amount: int)
signal collapsed(count: int)
signal ending_reached(ending_id: int)
signal status_changed

const ENDING_AI_REPLACED := 1
const ENDING_HEALTH := 2
const ENDING_EVICTED := 3
const ENDING_PHISHING := 4
const ENDING_MISSING := 5
const ENDING_GAP_YEARS := 6

var year: int
var month: int
var money: int
var health: float
var rent: int
var previous_rent: int
var arrears: int
var owed_rent := 0
var rent_narrated := false
var collapse_count: int
var ended := false
var collapsing := false
var run_seed: int
var companies: CompanyNameGenerator
var profile: Dictionary
var tutorial_step := 0
var profile_seen := false
var intro_seen := false
var ai_intro_seen := false
var ai_subscribed := false
var conditions: Array[String] = []
var effects: Array = []
var ramen_streak := 0
var infinite := false
var speed := false
var ending_variant := ""
var hired_company := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	new_game()


func new_game() -> void:
	year = Balance.integer("time.start_year")
	month = Balance.integer("time.start_month")
	ending_variant = ""
	money = Balance.integer("money.start")
	health = Balance.num("health.max")
	rent = Balance.integer("money.rent")
	previous_rent = rent
	arrears = 0
	owed_rent = 0
	rent_narrated = false
	collapse_count = 0
	ended = false
	collapsing = false
	tutorial_step = 0
	profile_seen = false
	intro_seen = false
	ai_intro_seen = false
	ai_subscribed = false
	conditions.clear()
	effects.clear()
	ramen_streak = 0
	infinite = false
	speed = false
	hired_company = ""
	run_seed = Demo.SEED if Demo.on() else randi()
	_rng.seed = run_seed
	companies = CompanyNameGenerator.new(run_seed)
	profile = ProfileGenerator.new(run_seed).generate(companies)


func limit_age() -> int:
	return Balance.integer("speed_mode.limit_age" if speed else "time.limit_age")


func birth_year() -> int:
	return Balance.integer("time.birth_year")


func age() -> int:
	return year - Balance.integer("time.birth_year")


func is_low_health() -> bool:
	return health <= Balance.num("health.low_threshold")


func drain_multiplier() -> float:
	var m := 1.0
	if has_condition("cold"):
		m *= Balance.num("status.cold_drain_multiplier")
	for e in effects:
		m *= float(e.multiplier)
	return m * Study.drain_multiplier()


func has_condition(id: String) -> bool:
	return id in conditions


func add_condition(id: String) -> void:
	if id not in conditions:
		conditions.append(id)
		status_changed.emit()


func cure(id: String) -> bool:
	if id not in conditions:
		return false
	conditions.erase(id)
	status_changed.emit()
	return true


func use_item(item: Dictionary) -> Dictionary:
	var out := {"heal": 0, "cured": "", "heartburn": false}
	if item.category == "food":
		ramen_streak = ramen_streak + 1 if item.id == "cup_ramen" else 0
		if item.id == "cup_ramen":
			Achievements.add("ramen")
		if ramen_streak >= Balance.integer("status.ramen_streak") and not has_condition("heartburn"):
			add_condition("heartburn")
			out.heartburn = true
	var heal := float(item.get("heal", 0))
	if item.category == "food" and has_condition("heartburn") and not out.heartburn:
		heal *= Balance.num("status.heartburn_heal_multiplier")
	if heal > 0.0:
		out.heal = roundi(heal)
		change_health(heal)
	if item.has("drain_multiplier"):
		effects = effects.filter(func(e: Dictionary) -> bool: return e.item != item.id)
		effects.append({"item": item.id, "multiplier": float(item.drain_multiplier), "months": int(item.effect_months)})
		status_changed.emit()
	if item.has("cures") and cure(item.cures):
		out.cured = item.cures
	return out


func _tick_status() -> void:
	var before := effects.size()
	for e in effects:
		e.months -= 1
	effects = effects.filter(func(e: Dictionary) -> bool: return e.months > 0)
	var changed := effects.size() != before
	if not has_condition("cold"):
		var chance := Balance.num("status.cold_chance_low_health") if is_low_health() else Balance.num("status.cold_chance")
		if _rng.randf() < chance:
			conditions.append("cold")
			changed = true
			EventBus.show_notice(&"STATUS_GOT_COLD")
	if changed:
		status_changed.emit()


func next_rent() -> Dictionary:
	var y := year + (1 if month == 12 else 0)
	var m := 1 if month == 12 else month + 1
	var amount := rent if month != 12 else roundi(rent * (1.0 + Balance.num("money.rent_raise_rate")))
	return {"year": y, "month": m, "amount": amount}


func can_pay_arrears() -> bool:
	return arrears > 0 and money >= owed_rent


func pay_arrears() -> bool:
	if not can_pay_arrears() or ended:
		return false
	var amount := owed_rent
	add_money(-amount)
	arrears = 0
	owed_rent = 0
	arrears_paid.emit(amount)
	return true


func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)


func change_health(amount: float) -> void:
	set_health(health + amount)


func set_health(value: float) -> void:
	if ended:
		return
	health = clampf(value, 0.0, Balance.num("health.max"))
	health_changed.emit(health)
	if health <= 0.0 and not collapsing:
		_collapse()


func desktop_guide() -> String:
	if not profile_seen:
		return "desktop"
	return "desktop_job" if ai_subscribed else "desktop_ai"


func months_played() -> int:
	return (year - Balance.integer("time.start_year")) * 12 + month - Balance.integer("time.start_month")


func in_early_months() -> bool:
	return months_played() < Balance.integer("time.early_months")


func months_to_evict() -> int:
	return Balance.integer("arrears.early_months_to_evict" if in_early_months() else "arrears.consecutive_months_to_evict")


func advance_month() -> void:
	if ended:
		return
	month += 1
	var new_year := month > 12
	if new_year:
		month = 1
		year += 1
		previous_rent = rent
		rent = roundi(rent * (1.0 + Balance.num("money.rent_raise_rate")))
	if not infinite and year * 12 + month >= (birth_year() + limit_age() + 1) * 12 + 1:
		_end(ENDING_GAP_YEARS)
		return
	var paid := money >= rent
	if paid:
		add_money(-rent)
		arrears = 0
		owed_rent = 0
		if not rent_narrated:
			rent_narrated = true
			EventBus.narrate_now("rent_first")
	else:
		arrears += 1
		owed_rent += rent
	rent_settled.emit(paid, rent, arrears)
	if arrears >= months_to_evict():
		_end(ENDING_EVICTED)
		return
	_tick_status()
	month_changed.emit(year, month, new_year)


func finish_collapse() -> void:
	add_money(-Balance.integer("money.hospital_fee"))
	advance_month()
	if ended:
		return
	collapsing = false
	set_health(Balance.num("health.after_collapse"))


func trigger_ending(ending_id: int) -> void:
	_end(ending_id)


func _collapse() -> void:
	collapsing = true
	collapse_count += 1
	if collapse_count >= Balance.integer("health.collapse_ending_count"):
		_end(ENDING_HEALTH)
	else:
		collapsed.emit(collapse_count)


func _end(ending_id: int) -> void:
	if ended:
		return
	ended = true
	if Demo.on():
		Demo.show_wall()
		return
	ending_reached.emit(ending_id)


static func format_money(amount: int) -> String:
	var cents := roundi(absi(amount) * 100.0 / Lang.won_per_unit())
	@warning_ignore("integer_division")
	var digits := str(cents / 100)
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	if cents % 100 != 0:
		out += ".%02d" % (cents % 100)
	var sign := "-" if amount < 0 else ""
	return sign + TranslationServer.translate(&"MONEY_FORMAT").format({"amount": out})


const SAVED := ["year", "month", "money", "health", "rent", "previous_rent", "arrears", "owed_rent",
		"rent_narrated", "collapse_count", "run_seed", "profile", "tutorial_step", "profile_seen", "intro_seen", "ai_intro_seen", "ai_subscribed", "effects",
		"ramen_streak", "infinite", "hired_company", "speed"]


func save_data() -> Dictionary:
	var d := {}
	for k in SAVED:
		d[k] = get(k)
	d.conditions = Array(conditions)
	d.rng = _rng.state
	d.companies_rng = companies.rng.state
	d.companies_used = companies.get("_used")
	return d


func load_data(d: Dictionary) -> void:
	for k in SAVED:
		if d.has(k):
			set(k, d[k])
	conditions.assign(d.get("conditions", []))
	ended = false
	collapsing = false
	_rng.seed = run_seed
	_rng.state = d.get("rng", _rng.state)
	companies = CompanyNameGenerator.new(run_seed)
	companies.rng.state = d.get("companies_rng", companies.rng.state)
	companies.set("_used", d.get("companies_used", {}))
	money_changed.emit(money)
	health_changed.emit(health)
	status_changed.emit()
