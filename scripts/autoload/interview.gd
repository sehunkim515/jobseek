extends Node

signal phase_changed(phase: int)
signal countdown(seconds_left: float)
signal trash_changed(left: int)

enum { IDLE, CALL, REVEAL, CLEAN, TALK }

const QUESTIONS_PATH := "res://data/interview_questions.json"
const LINES_PATH := "res://data/ai_interviewer_lines.json"
const QTE_KINDS := ["net", "mute", "knock", "freeze"]

var phase := IDLE
var app: Dictionary = {}
var time_left := 0.0
var trash_total := 0
var trash_left := 0
var lens := Transform3D()
var rng := RandomNumberGenerator.new()
var questions_data: Dictionary
var lines: Dictionary
var _queue: Array = []
var _delay := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	rng.randomize()
	questions_data = DataFile.json(QUESTIONS_PATH)
	lines = DataFile.json(LINES_PATH)
	GameState.month_changed.connect(_on_month)


func reset() -> void:
	phase = IDLE
	app = {}
	_queue.clear()
	trash_total = 0
	trash_left = 0


func active() -> bool:
	return phase != IDLE


func queue(a: Dictionary) -> void:
	if a in _queue or a == app:
		return
	_queue.append(a)
	if phase == IDLE:
		_delay = Balance.num("interview.start_delay_seconds")


func resume() -> void:
	var now := GameState.year * 12 + GameState.month
	for a in JobBoard.applications:
		if a.status == "passed" and int(a.interview_at) <= now:
			queue(a)


func debug_start() -> void:
	if phase != IDLE:
		return
	var a := {
		"company": GameState.companies.generate(), "role": "", "competition": ["low", "normal", "high"][rng.randi() % 3],
		"errors_left": 0, "revisions": 0, "streak_bonus": false, "violations": {}, "qualified": true,
		"major_match": true, "english_rule": false, "applied": GameState.year * 12 + GameState.month,
		"result_at": GameState.year * 12 + GameState.month, "tutorial": false, "status": "passed",
		"interview_at": GameState.year * 12 + GameState.month, "debug": true,
	}
	JobBoard.applications.append(a)
	_queue.erase(a)
	_start(a)


func _process(delta: float) -> void:
	if GameState.ended or GameState.collapsing:
		if phase != IDLE:
			_abort()
		return
	if phase == IDLE:
		if not _queue.is_empty() and App.in_room():
			_delay -= delta
			if _delay <= 0.0:
				_start(_queue.pop_front())
		return
	if phase != CALL and phase != CLEAN:
		return
	time_left -= delta
	countdown.emit(maxf(time_left, 0.0))
	if time_left > 0.0:
		return
	if phase == CALL:
		_no_show()
	else:
		_begin_talk()


func _start(a: Dictionary) -> void:
	app = a
	time_left = Balance.num("interview.sit_seconds")
	_set_phase(CALL)
	EventBus.narrate_now("interview_call")


func sat() -> void:
	if phase != CALL:
		return
	trash_total = rng.randi_range(Balance.integer("interview.trash_min"), Balance.integer("interview.trash_max"))
	trash_left = trash_total
	_set_phase(REVEAL)
	if trash_total >= Balance.integer("interview.messy_room_trash"):
		EventBus.narrate_now("messy_room")
	get_tree().create_timer(Balance.num("interview.reveal_seconds"), false).timeout.connect(_begin_clean)


func _begin_clean() -> void:
	if phase != REVEAL:
		return
	time_left = Balance.num("interview.clean_seconds")
	_set_phase(CLEAN)


func trash_cleared() -> void:
	trash_left = maxi(trash_left - 1, 0)
	trash_changed.emit(trash_left)
	if trash_left == 0 and phase == CLEAN:
		EventBus.narrate_now("interview_clean")
		get_tree().create_timer(0.5, false).timeout.connect(_begin_talk)


func _begin_talk() -> void:
	if phase != CLEAN:
		return
	_set_phase(TALK)


func finish(wrong: int, qte_failed: int) -> void:
	if phase != TALK:
		return
	var trash_cost := mini(trash_left * Balance.integer("interview.trash_penalty"), Balance.integer("interview.trash_penalty_max"))
	var wrong_cost := wrong * Balance.integer("interview.wrong_answer_penalty")
	var qte_cost := qte_failed * Balance.integer("interview.qte_fail_penalty")
	var score := score_of(trash_left, wrong, qte_failed, JobBoard.interview_count)
	var bar: Array = Balance.get_value("interview.pass_bar")[app.competition]
	var passed := score >= rng.randi_range(int(bar[0]), int(bar[1]))
	var reason := "luck"
	var worst := 0
	for pair in [["trash", trash_cost], ["answers", wrong_cost], ["network", qte_cost]]:
		if pair[1] > worst:
			worst = pair[1]
			reason = pair[0]
	_record(passed, reason, score)
	Achievements.add("interviews")
	if trash_left == 0:
		Achievements.add("clean_interviews")
	GameState.change_health(-Balance.num("interview.health_cost"))
	EventBus.show_notice(tr(&"INTERVIEW_OVER"))
	EventBus.narrate_now("interview_done")
	_end()
	if Demo.on():
		Demo.show_wall(Demo.WALL_DELAY)


static func score_of(trash_left: int, wrong: int, qte_failed: int, interviews_before: int) -> int:
	var trash_cost := mini(trash_left * Balance.integer("interview.trash_penalty"), Balance.integer("interview.trash_penalty_max"))
	var experience := mini(interviews_before * Balance.integer("interview.experience_per_interview"),
			Balance.integer("interview.experience_max"))
	return Balance.integer("interview.start_score") + experience - trash_cost \
			- wrong * Balance.integer("interview.wrong_answer_penalty") - qte_failed * Balance.integer("interview.qte_fail_penalty")


func _no_show() -> void:
	if Demo.on():
		var again := app
		EventBus.show_notice(tr(&"INTERVIEW_NO_SHOW"))
		_end()
		queue(again)
		return
	_record(false, "no_show", 0)
	EventBus.show_notice(tr(&"INTERVIEW_NO_SHOW"))
	_end()


func _abort() -> void:
	_record(false, "no_show", 0)
	_end()


func _record(passed: bool, reason: String, score: int) -> void:
	app.status = "interviewed"
	app.interview_passed = passed
	app.interview_reason = reason
	app.interview_score = score
	app.interview_result_at = GameState.year * 12 + GameState.month + Balance.integer("interview.result_after_months")
	JobBoard.interview_count += 1
	JobBoard.applications_changed.emit()


func _end() -> void:
	app = {}
	trash_total = 0
	trash_left = 0
	_set_phase(IDLE)
	_delay = Balance.num("interview.start_delay_seconds")


func _set_phase(p: int) -> void:
	phase = p
	phase_changed.emit(p)


func _on_month(_y: int, _m: int, _n: bool) -> void:
	var now := GameState.year * 12 + GameState.month
	for a in JobBoard.applications:
		if a.status == "interviewed" and int(a.interview_result_at) <= now:
			if a.interview_passed:
				a.status = "hired"
				a.hire_at = now + Balance.integer("interview.hire_after_months")
				Mailbox.send("interview_pass", {"company": a.company})
			else:
				a.status = "interview_failed"
				var mail := Mailbox.send("interview_fail", {"company": a.company})
				var reason := tr(StringName("INTERVIEW_REASON_" + String(a.interview_reason).to_upper()))
				var sign_at := String(mail.body).rfind("\n\n")
				mail.body = String(mail.body).insert(sign_at, "\n\n" + reason) if sign_at >= 0 else mail.body + "\n\n" + reason
				EventBus.narrate("interview_fail")
		elif a.status == "hired" and int(a.hire_at) <= now:
			a.status = "replaced"
			GameState.hired_company = a.company
			JobBoard.replaced_count += 1
			if GameState.infinite:
				EventBus.show_notice(tr(&"ENDING_1_AGAIN").format({"n": JobBoard.replaced_count}))
			else:
				GameState.trigger_ending(1)
				return


func build_questions(a: Dictionary) -> Array:
	var by_stage := {"open": [], "middle": [], "close": []}
	for q in questions_data.questions:
		by_stage[q.get("stage", "middle")].append(q)
	for k in by_stage:
		_shuffle(by_stage[k])
	var total := Balance.integer("interview.questions")
	var middle: Array = []
	for i in maxi(total - 4, 0):
		middle.append(by_stage.middle[i].duplicate(true))
	middle.insert(rng.randi_range(0, middle.size()), _check_question(a))
	middle.insert(rng.randi_range(0, middle.size()), personal_question())
	var out: Array = [by_stage.open[0].duplicate(true)]
	out.append_array(middle)
	out.append(by_stage.close[0].duplicate(true))
	for q in out:
		_shuffle(q.answers)
	return out


func personal_question(kind := "") -> Dictionary:
	var all: Dictionary = questions_data.personal
	if kind == "":
		var fits := personal_kinds()
		kind = fits[rng.randi() % fits.size()] if not fits.is_empty() else "photo"
	var vars := personal_vars()
	var q: Dictionary = all[kind].duplicate(true)
	q.question = TextFill.fill(q.question, vars)
	for ans in q.answers:
		ans.text = TextFill.fill(ans.text, vars)
	q["personal"] = kind
	return q


func personal_kinds() -> Array:
	var t: Dictionary = Balance.get_value("interview.personal")
	var out: Array = []
	if GameState.months_played() >= int(t.long_search_months):
		out.append("long_search")
	if JobBoard.real_rejection_count >= int(t.many_rejections):
		out.append("many_rejections")
	if GameState.age() >= int(t.age):
		out.append("age")
	if not Study.earned.is_empty():
		out.append("certificate")
	if not GameState.profile.get("part_times", []).is_empty():
		out.append("part_time")
	if GameState.health <= float(t.tired_health):
		out.append("tired")
	if JobBoard.interview_count >= int(t.interviews_before):
		out.append("interviews_before")
	return out


func personal_vars() -> Dictionary:
	var v := {"months": GameState.months_played()}
	if not Study.earned.is_empty():
		v["cert"] = Study.course(String(Study.earned.back())).name
	var parts: Array = GameState.profile.get("part_times", [])
	if not parts.is_empty():
		v["part_time"] = parts[0].name
	return v


func _check_question(a: Dictionary) -> Dictionary:
	var checks: Dictionary = questions_data.check
	var kinds: Array = checks.keys()
	var kind: String = kinds[rng.randi() % kinds.size()]
	var c: Dictionary = checks[kind]
	var right: String
	var wrong: String
	match kind:
		"company":
			right = a.company
			wrong = GameState.companies.make_typo(a.company)
		"school":
			right = GameState.profile.university.name
			wrong = GameState.companies.make_typo(right)
		_:
			var gpa: float = GameState.profile.university.gpa
			right = "%.2f" % gpa
			wrong = "%.2f" % clampf(gpa + (0.3 if gpa < 4.0 else -0.4), 0.0, 4.5)
	var silly: Array = c.silly
	var vars := {"company": a.company}
	return {
		"question": TextFill.fill(c.question, vars),
		"answers": [
			{"text": TextFill.fill(c.answer, vars.merged({"value": right})), "correct": true},
			{"text": TextFill.fill(c.answer, vars.merged({"value": wrong})), "correct": false},
			{"text": TextFill.fill(silly[rng.randi() % silly.size()], vars), "correct": false},
		],
	}


func qte_plan() -> Dictionary:
	var count := rng.randi_range(Balance.integer("interview.qte_min"), Balance.integer("interview.qte_max"))
	var gaps: Array = range(Balance.integer("interview.questions"))
	_shuffle(gaps)
	var kinds: Array = QTE_KINDS.duplicate()
	_shuffle(kinds)
	var plan := {}
	for i in mini(count, gaps.size()):
		plan[gaps[i]] = kinds[i]
	return plan


func line(kind: String) -> String:
	var pool: Array = lines.get(kind, [""])
	return pool[rng.randi() % pool.size()]


func version_text() -> String:
	return "v%d.%d.%d" % [rng.randi_range(1, 9), rng.randi_range(0, 19), rng.randi_range(0, 99)]


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t
