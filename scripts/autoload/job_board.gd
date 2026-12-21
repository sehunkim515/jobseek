extends Node

signal plan_changed(id: String)
signal postings_changed
signal applications_changed
signal streak_changed(count: int)
signal work_started(job: Dictionary)
signal work_progress(ratio: float)
signal work_finished(job: Dictionary)

const WORDS_PATH := "res://data/job_words.json"

var postings: Array[Dictionary] = []
var applications: Array[Dictionary] = []
var rejection_count := 0
var real_rejection_count := 0
var pass_count := 0
var interview_count := 0
var replaced_count := 0
var part_time_count := 0
var shifts_left := 0
var ai_plan := "free"
var working: Dictionary = {}
var seen_notices := {}
var perfect_streak := 0
var fail_streak := 0
var recent_errors := {"keys": [], "picks": []}
var rule_data: Dictionary
var _work_left := 0.0
var _words: Dictionary
var _cities: Array
var _next_id := 1
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_words = DataFile.json(WORDS_PATH)
	_cities = DataFile.json(ProfileGenerator.WORDS_PATH).cities
	rule_data = ApplicationBuilder.load_rules()
	GameState.month_changed.connect(_on_month)
	reset()


func reset() -> void:
	recent_errors = {"keys": [], "picks": []}
	rng.seed = GameState.run_seed + 77
	postings.clear()
	applications.clear()
	rejection_count = 0
	real_rejection_count = 0
	interview_count = 0
	replaced_count = 0
	pass_count = 0
	part_time_count = 0
	shifts_left = Balance.integer("part_time.per_month")
	ai_plan = Balance.get_value("job_site.start_plan")
	working = {}
	_next_id = 1
	seen_notices.clear()
	perfect_streak = 0
	fail_streak = 0
	_fill_board()
	streak_changed.emit(0)


func in_tutorial() -> bool:
	return GameState.tutorial_step < 3


func plans() -> Array:
	return Balance.get_value("ai_plans")


func plan_rank(id: String) -> int:
	for i in plans().size():
		if plans()[i].id == id:
			return i
	return -1


func plan_state(id: String) -> String:
	var rank := plan_rank(id)
	var mine := plan_rank(ai_plan)
	if rank == mine:
		return "owned"
	if rank < mine:
		return "lower"
	return "buyable" if GameState.money >= int(plans()[rank].price) else "short"


func buy_plan(id: String) -> bool:
	if plan_state(id) != "buyable" or GameState.ended:
		return false
	GameState.add_money(-int(plans()[plan_rank(id)].price))
	ai_plan = id
	plan_changed.emit(id)
	EventBus.narrate("ai_ultra" if plan_rank(id) == plans().size() - 1 else "ai_plan")
	return true


func has_top_plan() -> bool:
	return plan_rank(ai_plan) == plans().size() - 1


func plan() -> Dictionary:
	for p in Balance.get_value("ai_plans"):
		if p.id == ai_plan:
			return p
	return Balance.get_value("ai_plans")[0]


func open_postings() -> Array[Dictionary]:
	if in_tutorial():
		return [postings[0]] as Array[Dictionary]
	var list := postings.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.deadline < b.deadline)
	var out: Array[Dictionary] = []
	out.assign(list.slice(0, int(plan().get("postings", list.size()))))
	return out


func can_filter() -> bool:
	return bool(plan().get("filter", false))


func months_left(posting: Dictionary) -> int:
	return posting.deadline - _now()


func error_count() -> int:
	if in_tutorial():
		return Balance.integer("application.tutorial_error_count")
	var p := plan()
	return rng.randi_range(int(p.errors_min), int(p.errors_max))


func submit(posting: Dictionary, fields: Array, revisions: int) -> Dictionary:
	var left := ApplicationBuilder.error_fields(fields)
	var broken := ApplicationBuilder.violations(fields, posting, posting.get("notices", []))
	var qualified := is_qualified(posting)
	var perfect := left.is_empty() and broken.is_empty() and qualified and not in_tutorial()
	var bonus := perfect_streak >= Balance.integer("application.perfect_streak_from")
	var app := {
		"company": posting.company,
		"role": posting.role,
		"competition": posting.competition,
		"errors_left": left.size(),
		"revisions": revisions,
		"streak_bonus": bonus,
		"cert_bonus": Study.bonus(),
		"violations": broken,
		"qualified": qualified,
		"major_match": major_matches(posting),
		"english_rule": not qualified and misses_english_notice(posting),
		"applied": _now(),
		"result_at": _now() + Balance.integer("application.result_after_months"),
		"tutorial": in_tutorial(),
		"status": "pending",
		"interview_at": -1,
	}
	applications.append(app)
	posting.applied = true
	if not app.tutorial:
		perfect_streak = perfect_streak + 1 if perfect else 0
		streak_changed.emit(perfect_streak)
		Achievements.add("applications")
		if perfect:
			Achievements.add("perfect_applications")
	if not qualified:
		EventBus.narrate("unqualified")
	elif left.any(func(f: Dictionary) -> bool: return f.id == "school" and f.error == "A"):
		EventBus.narrate("missed_error_school")
	elif left.any(func(f: Dictionary) -> bool: return f.id == "company"):
		EventBus.narrate("missed_error_company")
	elif not left.is_empty():
		EventBus.narrate("missed_error")
	elif perfect and perfect_streak == Balance.integer("application.perfect_streak_from"):
		EventBus.narrate("perfect_streak")
	elif perfect and revisions == 1:
		EventBus.narrate("one_revision_perfect")
	elif perfect:
		EventBus.narrate("perfect")
	if in_tutorial():
		GameState.tutorial_step = 3
	applications_changed.emit()
	postings_changed.emit()
	return app


func give_up() -> void:
	EventBus.narrate("give_up")


static func pass_chance(app: Dictionary, age: int) -> float:
	var c: float = Balance.get_value("application.base_pass_chance")[app.competition]
	c -= app.errors_left * Balance.num("application.penalty_per_error")
	c -= age_penalty(age)
	if app.get("streak_bonus", false):
		c += Balance.num("application.perfect_streak_bonus")
	c += mini(int(app.get("fail_streak", 0)), Balance.integer("application.fail_streak_max")) * Balance.num("application.fail_streak_bonus")
	c += float(app.get("cert_bonus", 0.0))
	if app.has("major_match"):
		c += Balance.num("application.major_match_bonus") if app.major_match else -Balance.num("application.major_mismatch_penalty")
	return maxf(c, Balance.num("application.min_chance"))


func preferred_majors(role: String) -> Array:
	return _words.get("role_majors", {}).get(role, [])


func major_matches(posting: Dictionary) -> bool:
	return String(GameState.profile.get("university", {}).get("major", "")) in preferred_majors(posting.role)


static func age_penalty(age: int) -> float:
	var total := 0.0
	for band in Balance.get_value("application.age_penalty"):
		var years := clampi(age - int(band.from_age) + 1, 0, int(band.to_age) - int(band.from_age) + 1)
		total += years * float(band.per_year)
	return total


static func meets(req: Dictionary, profile: Dictionary) -> bool:
	match req.type:
		"master":
			return false
		"english":
			return int(profile.english_score) >= int(req.value)
		"experience":
			var months := 0
			for it in profile.internships:
				months += int(it.months)
			return months >= int(req.value) * 12
	return true


func misses_english_notice(posting: Dictionary) -> bool:
	if "english_700" not in posting.get("notices", []):
		return false
	for req in posting.requirements:
		if req.type == "english" and int(req.value) >= Balance.integer("notices.english_min") \
				and not meets(req, GameState.profile):
			return true
	return false


func is_qualified(posting: Dictionary) -> bool:
	for req in posting.requirements:
		if not meets(req, GameState.profile):
			return false
	return true


static func requirement_text(req: Dictionary) -> String:
	match req.type:
		"master":
			return TranslationServer.translate("JOB_REQ_MASTER")
		"english":
			return TranslationServer.translate("JOB_REQ_ENGLISH").format({"score": int(req.value)})
		"experience":
			return TranslationServer.translate("JOB_REQ_EXPERIENCE").format({"years": int(req.value)})
		"newcomer":
			return TranslationServer.translate("JOB_REQ_NEWCOMER")
	return TranslationServer.translate("JOB_REQ_BACHELOR")


func _requirements(notices: Array, force_ok: bool) -> Array:
	var p: Dictionary = GameState.profile
	var score: int = int(p.get("english_score", 0))
	var degree := {"type": "bachelor", "value": 0}
	var second := {"type": "newcomer", "value": 0}
	if not force_ok and rng.randf() < Balance.num("postings.ineligible_ratio"):
		var ways := ["master", "experience"]
		if score + 50 <= 990:
			ways.append("english")
			ways.append("english")
		match ways[rng.randi() % ways.size()]:
			"master":
				degree = {"type": "master", "value": 0}
			"experience":
				second = {"type": "experience", "value": rng.randi_range(2, 5)}
			"english":
				second = {"type": "english", "value": mini(990, (score / 50 + 1 + rng.randi_range(0, 2)) * 50)}
	elif rng.randf() < 0.5 and score >= 550:
		second = {"type": "english", "value": maxi(500, (score / 50 - rng.randi_range(0, 2)) * 50)}
	var reqs := [degree, second]
	if "english_700" in notices:
		var floor_score := Balance.integer("notices.english_min")
		if second.type == "english":
			second.value = maxi(int(second.value), floor_score)
		else:
			reqs.append({"type": "english", "value": floor_score})
	return reqs


func rule(id: String) -> Dictionary:
	return rule_data.get(id, {})


func _notices(company: String) -> Array:
	var year := GameState.year
	if _next_id == 1 or year < Balance.integer("notices.start_year") or rng.randf() >= Balance.num("notices.chance"):
		return []
	var count := 1
	if year >= Balance.integer("notices.two_from_year") and rng.randf() < Balance.num("notices.two_chance"):
		count = 2
	var pool: Array = rule_data.keys().filter(func(id: String) -> bool:
		return id != "tools_required" or ApplicationBuilder.needs_tools({"company": company}))
	var out := []
	for i in count:
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


func _announce(notices: Array) -> void:
	for id in notices:
		if seen_notices.has(id):
			continue
		seen_notices[id] = true
		var news: Array = rule(id).news
		var pick: Dictionary = news[rng.randi() % news.size()]
		Mailbox.send("rule_news", {"subject": pick.subject, "body": pick.body})
		EventBus.narrate("first_rule" if seen_notices.size() == 1 else "new_rule")


func start_work(job: Dictionary) -> void:
	if not working.is_empty() or shifts_left <= 0:
		return
	shifts_left -= 1
	working = job
	_work_left = float(job.seconds)
	work_started.emit(job)


func _process(delta: float) -> void:
	if working.is_empty() or not App.in_room():
		return
	_work_left -= delta
	work_progress.emit(clampf(1.0 - _work_left / float(working.seconds), 0.0, 1.0))
	if _work_left <= 0.0:
		var job := working
		working = {}
		GameState.add_money(int(job.pay))
		part_time_count += 1
		if part_time_count == 1:
			EventBus.narrate("first_part_time")
		GameState.change_health(float(job.health))
		work_finished.emit(job)


func _on_month(_year: int, _month: int, _new_year: bool) -> void:
	shifts_left = Balance.integer("part_time.per_month")
	var now := _now()
	for app in applications:
		if app.status == "pending" and app.result_at <= now:
			_settle(app)
		elif app.status == "passed" and app.interview_at == now:
			Mailbox.send("interview_schedule", {"company": app.company, "year": GameState.year, "month": GameState.month})
			Interview.queue(app)
	postings = postings.filter(func(p: Dictionary) -> bool: return p.deadline > now)
	_fill_board()
	applications_changed.emit()


func _settle(app: Dictionary) -> void:
	var passed := false
	if not app.tutorial and app.qualified and app.violations.is_empty():
		app.fail_streak = fail_streak
		passed = rng.randf() < pass_chance(app, GameState.age())
	if Demo.on() and not app.tutorial:
		passed = Demo.document_passes(app)
	if not app.tutorial:
		fail_streak = 0 if passed else fail_streak + 1
	if passed:
		app.status = "passed"
		app.interview_at = _now() + Balance.integer("application.interview_after_months")
		pass_count += 1
		Achievements.add("document_passes")
		var at: int = app.interview_at
		Mailbox.send("document_pass", {"company": app.company, "interview_date": tr(&"INTERVIEW_DATE_FORMAT").format(
				{"year": (at - 1) / 12, "month": (at - 1) % 12 + 1})})
		EventBus.narrate("document_pass")
		return
	app.status = "rejected"
	rejection_count += 1
	if app.tutorial:
		Mailbox.send("document_fail", {"company": app.company})
		EventBus.narrate("tutorial_rejection")
		return
	real_rejection_count += 1
	Achievements.add("document_fails")
	if not app.qualified and app.get("english_rule", false):
		Mailbox.send("document_fail_rule", {"company": app.company, "reason": _fail_reason("english_700", 1)})
	elif not app.qualified:
		Mailbox.send("document_fail_unqualified", {"company": app.company})
	elif not app.violations.is_empty():
		var id: String = app.violations.keys()[0]
		Mailbox.send("document_fail_rule", {"company": app.company, "reason": _fail_reason(id, app.violations[id])})
		EventBus.narrate("rule_fail")
	else:
		Mailbox.send("document_fail", {"company": app.company})
	if rejection_count in Balance.get_value("application.rejection_milestones"):
		EventBus.narrate("rejection_%d" % rejection_count)
	else:
		EventBus.narrate("rejection")


func _fail_reason(id: String, count: int) -> String:
	var pool: Array = rule(id).fail
	return TextFill.fill(pool[rng.randi() % pool.size()], {"count": count})


func _fill_board() -> void:
	var want := rng.randi_range(Balance.integer("postings.per_month_min"), Balance.integer("postings.per_month_max"))
	var open := postings.filter(func(p: Dictionary) -> bool: return not p.applied).size()
	while open < want:
		postings.append(_new_posting())
		open += 1
	postings_changed.emit()


func _new_posting() -> Dictionary:
	if _now() >= Balance.integer("traps.scam_posting_start_year") * 12 + 1 and _next_id > 1 \
			and rng.randf() < Balance.num("traps.scam_posting_ratio"):
		return _scam_posting()
	var competition: String = _words.competition[rng.randi() % _words.competition.size()]
	var kws: Array = _words.keywords.duplicate()
	var keywords := []
	for i in 2:
		keywords.append(kws.pop_at(rng.randi() % kws.size()))
	var company := GameState.companies.generate()
	var notices := _notices(company)
	var p := {
		"id": _next_id,
		"company": company,
		"role": _words.roles[rng.randi() % _words.roles.size()],
		"competition": competition,
		"satire": TextFill.fill(_words.satire[rng.randi() % _words.satire.size()]),
		"work_type": _words.work_types[rng.randi() % _words.work_types.size()],
		"headcount": _words.headcounts[rng.randi() % _words.headcounts.size()],
		"location": _cities[rng.randi() % _cities.size()],
		"keywords": keywords,
		"requirements": _requirements(notices, _next_id == 1),
		"notices": notices,
		"deadline": _now() + rng.randi_range(Balance.integer("postings.deadline_months_min"),
				Balance.integer("postings.deadline_months_max")),
		"applied": false,
	}
	_next_id += 1
	_announce(notices)
	return p


func _scam_posting() -> Dictionary:
	var s: Dictionary = _words.scam
	var p := {
		"id": _next_id,
		"company": s.companies[rng.randi() % s.companies.size()],
		"role": s.roles[rng.randi() % s.roles.size()],
		"competition": "low",
		"satire": s.satire[rng.randi() % s.satire.size()],
		"work_type": "", "headcount": "", "location": "",
		"keywords": [], "requirements": [], "notices": [],
		"deadline": _now() + 1,
		"applied": false,
		"scam": true,
	}
	_next_id += 1
	return p


func _now() -> int:
	return GameState.year * 12 + GameState.month


const SAVED := ["applications", "rejection_count", "real_rejection_count", "pass_count", "part_time_count", "shifts_left",
		"interview_count", "replaced_count", "ai_plan", "working", "seen_notices", "perfect_streak", "fail_streak", "recent_errors", "_work_left", "_next_id"]


func save_data() -> Dictionary:
	var d := {"postings": postings, "rng": rng.state}
	for k in SAVED:
		d[k] = get(k)
	return d


func load_data(d: Dictionary) -> void:
	for k in SAVED:
		if d.has(k):
			set(k, d[k])
	postings.assign(d.get("postings", []))
	applications.assign(d.get("applications", []))
	rng.seed = GameState.run_seed + 77
	rng.state = d.get("rng", rng.state)
	postings_changed.emit()
	applications_changed.emit()
	plan_changed.emit(ai_plan)
	streak_changed.emit(perfect_streak)
