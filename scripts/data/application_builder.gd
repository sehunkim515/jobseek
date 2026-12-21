class_name ApplicationBuilder
extends RefCounted

const WORDS_PATH := "res://data/job_words.json"
const LETTER_PATH := "res://data/cover_letter_lines.json"
const PROFILE_WORDS_PATH := "res://data/profile_words.json"
const RULES_PATH := "res://data/hiring_rules.json"
const RUIN_PATH := "res://data/ai_ruin_patterns.json"
const OBVIOUS_PATH := "res://data/obvious_errors.json"
const RECENT_KEYS := 14
const RECENT_PICKS := 40
const PHOTO := "[photo]"
const VIOLATION_RULES := ["blind", "no_ai_word", "keyword", "tools_required", "photo", "email_required",
		"duty_required"]

var rng := RandomNumberGenerator.new()
var words: Dictionary
var letter: Dictionary
var profile_words: Dictionary
var rule_data: Dictionary
var ruin_data: Dictionary
var obvious: Dictionary
var _other_companies := CompanyNameGenerator.new()
var _rules: Array = []
var _vars := {}
var _age_now := 0
var _profile: Dictionary


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
		_other_companies = CompanyNameGenerator.new(seed_value + 1)
	else:
		rng.randomize()
	words = DataFile.json(WORDS_PATH)
	letter = DataFile.json(LETTER_PATH)
	profile_words = DataFile.json(PROFILE_WORDS_PATH)
	rule_data = load_rules()
	ruin_data = DataFile.json(RUIN_PATH)
	obvious = DataFile.json(OBVIOUS_PATH)


func build(profile: Dictionary, posting: Dictionary, age: int, error_count: int,
		forced_errors: Array = [], rules: Array = [], year: int = 0) -> Array[Dictionary]:
	var fields: Array[Dictionary] = []
	_rules = rules
	_age_now = age
	_profile = profile
	var allowed := allowed_types(year)
	_fill(fields, profile, posting, age)
	if not forced_errors.is_empty():
		for fe in forced_errors:
			_break(_field(fields, fe[0]), fe[1], profile, posting, age)
		return fields
	var candidates := []
	for f in fields:
		for t in _types_for(f, profile):
			if t in allowed:
				candidates.append([f.id, t])
	_shuffle(candidates)
	var recent_keys: Array = JobBoard.recent_errors.keys
	var fresh := candidates.filter(func(c: Array) -> bool: return _key(c) not in recent_keys)
	var stale := candidates.filter(func(c: Array) -> bool: return _key(c) in recent_keys)
	stale.sort_custom(func(a: Array, b: Array) -> bool: return recent_keys.find(_key(a)) < recent_keys.find(_key(b)))
	candidates = _by_type(fresh + stale)
	var first := []
	for r in rules:
		if r in VIOLATION_RULES and rng.randf() < Balance.num("notices.violation_chance"):
			var target := _violation_field(fields, r, posting)
			if target != "":
				first.append([target, "R:" + r])
	var used := {}
	for c in first + candidates:
		if error_count <= 0:
			break
		if used.has(c[0]):
			continue
		var f := _field(fields, c[0])
		if String(c[1]).begins_with("R:"):
			_violate(f, String(c[1]).substr(2))
		else:
			_break(f, c[1], profile, posting, age)
		if f.error != "":
			used[c[0]] = true
			error_count -= 1
			_remember(JobBoard.recent_errors.keys, _key(c), RECENT_KEYS)
	return fields


func _by_type(list: Array) -> Array:
	var groups := {}
	for c in list:
		if not groups.has(c[1]):
			groups[c[1]] = []
		groups[c[1]].append(c)
	var order := groups.keys()
	_shuffle(order)
	var out := []
	while out.size() < list.size():
		for t in order:
			if not groups[t].is_empty():
				out.append(groups[t].pop_front())
	return out


static func _key(c: Array) -> String:
	var id: String = c[0]
	if id.begins_with("intern_") or id.begins_with("part_") or id.begins_with("cover_"):
		id = id.get_slice("_", 0)
	return "%s:%s" % [id, c[1]]


static func _remember(list: Array, item: Variant, keep: int) -> void:
	list.erase(item)
	list.append(item)
	while list.size() > keep:
		list.pop_front()


static func allowed_types(year: int) -> Array:
	var out := []
	for tier in Balance.get_value("application.error_tiers"):
		if year == 0 or year >= int(tier.from_year):
			out.append_array(tier.types)
	return out


static func error_fields(fields: Array) -> Array:
	return fields.filter(func(f: Dictionary) -> bool: return f.error != "")


static func load_rules() -> Dictionary:
	var out := {}
	for r in DataFile.json(RULES_PATH).rules:
		out[r.id] = r
	return out


func _field(fields: Array, id: String) -> Dictionary:
	for f in fields:
		if f.id == id:
			return f
	push_error("application_builder: no field " + id)
	return {}


func _add(fields: Array, id: String, section: String, label: String, correct: String, trap := false) -> void:
	fields.append({"id": id, "section": section, "label": label, "correct": correct, "value": correct,
			"profile": correct, "error": "", "trap": trap, "fixed": false, "marked": false, "rule": "",
			"duty": ""})


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: Variant = list[i]
		list[i] = list[j]
		list[j] = tmp


func _fill(fields: Array, p: Dictionary, posting: Dictionary, age: int) -> void:
	_add(fields, "company", "posting", "APP_FIELD_COMPANY", posting.company)
	_add(fields, "role", "posting", "APP_FIELD_ROLE", posting.role)
	if "photo" in _rules:
		_add(fields, "photo", "personal", "APP_FIELD_PHOTO", PHOTO)
		fields[-1].profile = ""
	_add(fields, "name", "personal", "PROFILE_NAME", p.name)
	_add(fields, "birth", "personal", "PROFILE_BIRTH", _birth(p.birth.year, p.birth.month, p.birth.day))
	_add(fields, "age", "personal", "PROFILE_AGE", tr_key("APP_PRIVATE") if "blind" in _rules else _age(age))
	fields[-1].profile = _age(age)
	_add(fields, "phone", "personal", "PROFILE_PHONE", p.phone)
	_add(fields, "email", "personal", "PROFILE_EMAIL", p.email)
	var uni: Dictionary = p.university
	_add(fields, "school", "education", "PROFILE_UNIVERSITY", uni.name)
	_add(fields, "period", "education", "APP_FIELD_PERIOD", _period(uni.admitted, uni.graduated))
	_add(fields, "major", "education", "PROFILE_MAJOR", uni.major)
	_add(fields, "gpa", "education", "PROFILE_GPA", _gpa(uni.gpa, uni.gpa_max))
	for i in p.internships.size():
		var it: Dictionary = p.internships[i]
		_add(fields, "intern_%d" % i, "career", "PROFILE_INTERN", _intern(it.company, it.role, it.start, it.end, _months(it.months)))
		_with_duty(fields[-1], it.duty)
	for i in p.part_times.size():
		var pt: Dictionary = p.part_times[i]
		_add(fields, "part_%d" % i, "career", "PROFILE_PART_TIME", _part(pt.name, pt.start, pt.end, _months(pt.months)))
		_with_duty(fields[-1], pt.duty)
	_add(fields, "club", "activities", "PROFILE_CLUB", "%s · %s" % [p.club.name, p.club.role], true)
	_add(fields, "contest", "activities", "PROFILE_CONTEST",
			"%s · %s" % [p.contest.name, p.contest.award] if not p.contest.is_empty() else tr_key("PROFILE_NONE"))
	_add(fields, "volunteer", "activities", "PROFILE_VOLUNTEER", _hours(p.volunteer_hours))
	_add(fields, "overseas", "activities", "PROFILE_OVERSEAS", p.overseas if p.overseas != "" else tr_key("PROFILE_NONE"))
	_add(fields, "certificates", "skills", "PROFILE_CERTIFICATES", ", ".join(PackedStringArray(p.certificates)))
	_add(fields, "english", "skills", "PROFILE_ENGLISH", _score(p.english_score))
	_add(fields, "tools", "skills", "PROFILE_TOOLS", ", ".join(PackedStringArray(p.tools)))
	_add(fields, "specialty", "skills", "PROFILE_SPECIALTY", p.specialty, true)
	var vars := {"company": posting.company, "role": posting.role, "name": p.name, "major": uni.major,
			"club": p.club.name, "club_role": p.club.role, "tool": p.tools[0],
			"part_time": p.part_times[0].name if not p.part_times.is_empty() else p.club.name,
			"other_company": _other_companies.generate()}
	var normal: Array = letter.normal.duplicate()
	if p.part_times.is_empty():
		normal = normal.filter(func(s: String) -> bool: return not s.contains("{part_time}"))
	var count := rng.randi_range(Balance.integer("application.cover_letter_sentences_min"),
			Balance.integer("application.cover_letter_sentences_max"))
	var lines: Array = [normal[0]]
	var rest: Array = normal.slice(1)
	for i in count - 1:
		lines.append(rest.pop_at(rng.randi() % rest.size()))
	for i in lines.size():
		_add(fields, "cover_%d" % i, "cover", "", TextFill.fill(lines[i], vars))
		fields[-1].profile = ""
	if "keyword" in _rules:
		var kws: Array = posting.get("keywords", [])
		var kw: String = kws[rng.randi() % kws.size()] if not kws.is_empty() else ""
		_add(fields, "cover_end", "cover", "", TextFill.fill(letter.keyword_line, {"keyword": kw}))
		fields[-1].profile = ""
	_vars = vars


func _with_duty(f: Dictionary, duty: String) -> void:
	if "duty_required" not in _rules:
		return
	f.duty = duty
	f.correct += " · " + duty
	f.value = f.correct


func _types_for(f: Dictionary, p: Dictionary) -> Array:
	var id: String = f.id
	if id.begins_with("intern_"):
		return ["A", "C", "D"]
	if id.begins_with("part_"):
		return ["A", "D"]
	if id.begins_with("cover_"):
		return [] if id == "cover_0" or id == "cover_end" else ["K"]
	match id:
		"company":
			return ["C", "G"]
		"role":
			return ["C", "D"]
		"name":
			return ["B", "D"]
		"birth":
			return ["I", "F"]
		"age":
			return [] if "blind" in _rules else ["H", "F"]
		"phone":
			return ["J", "D"]
		"email":
			return ["J"]
		"school":
			return ["A", "B", "D", "G"]
		"period":
			return ["F", "I"]
		"major":
			return ["B", "D", "G"]
		"gpa":
			return ["F"]
		"club":
			return ["B", "D"]
		"contest":
			return [] if p.contest.is_empty() else ["A", "D"]
		"volunteer":
			return ["F"]
		"overseas":
			return ["B", "D"]
		"certificates":
			return ["E", "D"]
		"english":
			return ["F"]
		"tools":
			return ["E"]
		"specialty":
			return ["B", "D"]
	return []


func _break(f: Dictionary, type: String, p: Dictionary, posting: Dictionary, age: int) -> void:
	var v := _wrong_value(f, type, p, posting, age)
	if v == "":
		return
	if f.duty != "":
		v += " · " + f.duty
	if v == f.correct:
		return
	f.value = v
	f.error = type


func _wrong_value(f: Dictionary, type: String, p: Dictionary, posting: Dictionary, age: int) -> String:
	var uni: Dictionary = p.university
	var id: String = f.id
	if id.begins_with("intern_"):
		var it: Dictionary = p.internships[int(id.get_slice("_", 1))]
		match type:
			"A":
				return _intern(it.company, it.role, it.start, it.end, _wrong_length(it.months))
			"C":
				return _intern(_other_companies.generate(), it.role, it.start, it.end, _months(it.months))
			"D":
				if rng.randf() < 0.5:
					return _intern(it.company, _vary(obvious.placeholders.intern_role), it.start, it.end, _months(it.months))
				return _intern(_vary(obvious.placeholders.company), it.role, it.start, it.end, _months(it.months))
	if id.begins_with("part_"):
		var pt: Dictionary = p.part_times[int(id.get_slice("_", 1))]
		if type == "D":
			return _part(_vary(obvious.placeholders.part), pt.start, pt.end, _months(pt.months))
		return _part(pt.name, pt.start, pt.end, _wrong_length(pt.months))
	if id.begins_with("cover_"):
		var pool: Array = (letter.weird as Array).filter(func(s: String) -> bool:
			return not posting.get("keywords", []).any(func(k: String) -> bool: return s.contains(k)))
		return TextFill.fill(_pick(pool), _vars)
	match id:
		"company":
			return _other_companies.generate() if type == "C" else _other_companies.make_typo(posting.company)
		"role":
			if type == "D":
				return _vary(obvious.placeholders.role)
			return _pick_other(words.roles, posting.role)
		"name":
			if type == "D":
				return _vary(obvious.placeholders.name)
			for i in 50:
				var n: String = _pick(profile_words.surnames).ko + _pick(profile_words.given_names).ko
				if n != p.name:
					return n
		"birth":
			if type == "F":
				match rng.randi() % 3:
					0:
						return _birth(p.birth.year, int(_vary(obvious.birth_months)), p.birth.day)
					1:
						return _birth(p.birth.year, p.birth.month, int(_vary(obvious.birth_days)))
					_:
						return _birth(GameState.year + int(_vary(obvious.birth_years_ahead)), p.birth.month, p.birth.day)
			var y: int = p.birth.year + (rng.randi_range(1, 3) * (1 if rng.randf() < 0.5 else -1))
			return _birth(y, p.birth.month, p.birth.day)
		"age":
			if type == "H":
				return _age(age - rng.randi_range(Balance.integer("application.old_age_years_min"),
						Balance.integer("application.old_age_years_max")))
			return _age(int(_vary(obvious.ages)))
		"phone":
			if type == "D":
				return _vary(obvious.placeholders.phone)
			return _change_char(p.phone, "0123456789")
		"email":
			return _change_char(p.email.get_slice("@", 0), "abcdefghijklmnopqrstuvwxyz") + "@" + p.email.get_slice("@", 1)
		"school":
			match type:
				"A":
					return uni.name.trim_suffix(profile_words.university_suffix) + _vary(obvious.school_levels)
				"B":
					return _pick_other(profile_words.school_prefixes, uni.name.trim_suffix(profile_words.university_suffix)) \
							+ profile_words.university_suffix
				"D":
					return _vary(obvious.placeholders.school)
				"G":
					return _other_companies.make_typo(uni.name)
		"period":
			if type == "I":
				var shift := 12 if rng.randf() < 0.5 else -12
				return _period(uni.admitted, uni.graduated + shift)
			match String(_vary(["p2099", "p_reverse", "p_childhood", "p_far"])):
				"p2099":
					return _period(uni.admitted, ProfileGenerator.ym(2099, ProfileGenerator.ym_month(uni.graduated)))
				"p_reverse":
					return _period(uni.admitted, uni.admitted - 24)
				"p_childhood":
					var before := ProfileGenerator.ym(p.birth.year - rng.randi_range(2, 9), ProfileGenerator.ym_month(uni.admitted))
					return _period(before, before + 48)
				_:
					return _period(uni.admitted, ProfileGenerator.ym(2999 + rng.randi_range(0, 900), ProfileGenerator.ym_month(uni.graduated)))
		"major":
			match type:
				"B":
					var majors := (profile_words.majors as Array).map(func(m: Dictionary) -> String: return m.name)
					return _pick_other(majors, uni.major)
				"D":
					return _vary(obvious.placeholders.major)
				"G":
					return _other_companies.make_typo(uni.major)
		"gpa":
			return _gpa(float(_vary(obvious.gpa_values)), uni.gpa_max)
		"club":
			if type == "D":
				return "%s · %s" % [_vary(obvious.placeholders.club), p.club.role]
			return "%s · %s" % [_pick(words.other_clubs), p.club.role]
		"contest":
			if type == "D":
				return _vary(obvious.placeholders.contest)
			return "%s · %s" % [p.contest.name, String(_vary(obvious.contest_levels)).format({"award": p.contest.award})]
		"volunteer":
			return _hours(int(_vary(obvious.volunteer_hours)))
		"overseas":
			if type == "D":
				return _vary(obvious.placeholders.overseas)
			return _pick(words.other_overseas)
		"certificates":
			if type == "D":
				return _vary(obvious.placeholders.certificates)
			return ", ".join(PackedStringArray(p.certificates + [_pick(words.hallucinated_certificates)]))
		"english":
			return _score(int(_vary(obvious.english_scores)))
		"tools":
			return ", ".join(PackedStringArray(p.tools + [_pick(words.hallucinated_tools)]))
		"specialty":
			if type == "D":
				return _vary(obvious.placeholders.specialty)
			return _pick(words.other_specialties)
	return ""


func _wrong_length(months: int) -> String:
	var fm: Dictionary = _vary(obvious.length_formats)
	return String(fm.text).format({"n": months * int(fm.mult)})


func _vary(list: Array) -> Variant:
	var picks: Array = JobBoard.recent_errors.picks
	var fresh := list.filter(func(v: Variant) -> bool: return str(v) not in picks)
	var v: Variant = _pick(fresh if not fresh.is_empty() else list)
	_remember(picks, str(v), RECENT_PICKS)
	return v


func ruin(f: Dictionary) -> bool:
	var id: String = f.id
	var kind := id
	if id.begins_with("intern_"):
		kind = "intern"
	elif id.begins_with("part_"):
		kind = "part"
	elif id.begins_with("cover_"):
		kind = "cover"
	if kind == "photo":
		if f.value == "":
			return false
		f.value = ""
		f.error = "X"
		return true
	var pool: Array = ruin_data.get(kind, [])
	if pool.is_empty():
		return false
	for attempt in 8:
		var v := _ruined_value(f, kind, _pick(pool))
		if v != "" and v != f.value and v != f.correct:
			f.value = v
			f.error = "X"
			return true
	return false


func _ruined_value(f: Dictionary, kind: String, pattern: String) -> String:
	var p := _profile
	var v: String
	match kind:
		"cover":
			v = TextFill.fill(pattern, _vars)
		"intern":
			var it: Dictionary = p.internships[int(String(f.id).get_slice("_", 1))]
			v = _intern(it.company, pattern.format({"x": it.role}), it.start, it.end, _months(it.months))
		"part":
			var pt: Dictionary = p.part_times[int(String(f.id).get_slice("_", 1))]
			v = _part(pattern.format({"x": pt.name}), pt.start, pt.end, _months(pt.months))
		"club":
			v = "%s · %s" % [p.club.name, pattern.format({"x": p.club.role})]
		_:
			v = pattern.format({"x": f.value})
	if f.duty != "" and kind in ["intern", "part"]:
		v += " · " + f.duty
	return v


func _violation_field(fields: Array, rule: String, posting: Dictionary) -> String:
	match rule:
		"blind":
			return "age"
		"email_required":
			return "email"
		"photo":
			return "photo"
		"keyword":
			return "cover_end"
		"tools_required":
			return "tools" if needs_tools(posting) else ""
		"no_ai_word":
			var covers := fields.filter(func(f: Dictionary) -> bool:
				return f.section == "cover" and f.id != "cover_0" and f.id != "cover_end")
			return covers[rng.randi() % covers.size()].id if not covers.is_empty() else ""
		"duty_required":
			var careers := fields.filter(func(f: Dictionary) -> bool: return f.duty != "")
			return careers[rng.randi() % careers.size()].id if not careers.is_empty() else ""
	return ""


func _violate(f: Dictionary, rule: String) -> void:
	var v := ""
	match rule:
		"blind":
			v = _age(_age_now)
		"no_ai_word":
			v = TextFill.fill(_pick(letter.ai_lines), _vars)
		"keyword":
			v = letter.keyword_missing
		"duty_required":
			v = String(f.correct).trim_suffix(" · " + f.duty)
	if v == f.correct:
		return
	f.value = v
	f.error = "R"
	f.rule = rule


static func violations(fields: Array, posting: Dictionary, rules: Array) -> Dictionary:
	var out := {}
	var covers := fields.filter(func(f: Dictionary) -> bool: return f.section == "cover")
	for f in fields:
		match f.id:
			"age":
				if "blind" in rules and f.value != tr_key("APP_PRIVATE"):
					out.blind = 1
			"email":
				if "email_required" in rules and f.value == "":
					out.email_required = 1
			"photo":
				if "photo" in rules and f.value == "":
					out.photo = 1
			"tools":
				if "tools_required" in rules and f.value == "" and needs_tools(posting):
					out.tools_required = 1
		if "duty_required" in rules and f.duty != "" and not String(f.value).contains(f.duty):
			out.duty_required = 1
	if "no_ai_word" in rules:
		var n := 0
		for f in covers:
			n += String(f.value).count("AI")
		if n > 0:
			out.no_ai_word = n
	if "keyword" in rules:
		var found := false
		for f in covers:
			for kw in posting.get("keywords", []):
				found = found or String(f.value).contains(kw)
		if not found:
			out.keyword = 1
	return out


static func needs_tools(posting: Dictionary) -> bool:
	for w in load_rules().tools_required.company_words:
		if String(posting.company).contains(w):
			return true
	return false


static func tr_key(key: String) -> String:
	return TranslationServer.translate(key)


func _birth(y: int, m: int, d: int) -> String:
	return tr_key("PROFILE_BIRTH_FORMAT").format({"year": y, "month": m, "day": d})


func _age(a: int) -> String:
	return tr_key("PROFILE_AGE_FORMAT").format({"age": a})


func _ym(index: int) -> String:
	return tr_key("PROFILE_YM_FORMAT").format({"year": ProfileGenerator.ym_year(index),
			"month": "%02d" % ProfileGenerator.ym_month(index)})


func _period(a: int, b: int) -> String:
	return tr_key("PROFILE_PERIOD_FORMAT").format({"from": _ym(a), "to": _ym(b)}) + " " + tr_key("PROFILE_GRADUATED")


func _months(m: int) -> String:
	return Lang.plural(tr_key("PROFILE_MONTHS_FORMAT").format({"months": m}))


func _gpa(g: float, mx: float) -> String:
	return tr_key("PROFILE_GPA_FORMAT").format({"gpa": "%.2f" % g, "max": "%.1f" % mx})


func _hours(h: int) -> String:
	return Lang.plural(tr_key("PROFILE_HOURS_FORMAT").format({"hours": _commas(h)}))


func _score(s: int) -> String:
	return Lang.plural(tr_key("PROFILE_SCORE_FORMAT").format({"score": _commas(s)}))


func _intern(company: String, role: String, a: int, b: int, length: String) -> String:
	return "%s · %s · %s ~ %s (%s)" % [company, role, _ym(a), _ym(b), length]


func _part(job: String, a: int, b: int, length: String) -> String:
	return "%s · %s ~ %s (%s)" % [job, _ym(a), _ym(b), length]


static func _commas(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0:
			out += ","
		out += s[i]
	return out


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


func _pick_other(list: Array, not_this: String) -> String:
	for i in 50:
		var v: String = _pick(list)
		if v != not_this:
			return v
	return not_this


func _change_char(s: String, charset: String) -> String:
	var spots := []
	for i in s.length():
		if charset.contains(s[i]):
			spots.append(i)
	if spots.is_empty():
		return s + charset[0]
	var at: int = spots[rng.randi() % spots.size()]
	var c := s[at]
	while c == s[at]:
		c = charset[rng.randi() % charset.length()]
	return s.substr(0, at) + c + s.substr(at + 1)
