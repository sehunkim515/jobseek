class_name ProfileGenerator
extends RefCounted

const WORDS_PATH := "res://data/profile_words.json"

var rng := RandomNumberGenerator.new()
var words: Dictionary


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	words = DataFile.json(WORDS_PATH)


static func ym(year: int, month: int) -> int:
	return year * 12 + month - 1


static func ym_year(index: int) -> int:
	@warning_ignore("integer_division")
	return index / 12


static func ym_month(index: int) -> int:
	return index % 12 + 1


func generate(companies: CompanyNameGenerator) -> Dictionary:
	var p := {}
	var birth_year := Balance.integer("time.birth_year")
	var start := ym(Balance.integer("time.start_year"), Balance.integer("time.start_month"))
	_personal(p, birth_year)
	_education(p, birth_year)
	_career(p, companies, start)
	_activities(p)
	_skills(p)
	return p


func is_banned_name(person: String) -> bool:
	return person in words.banned_names


static func full_name(surname: String, given: String) -> String:
	return TranslationServer.translate(&"PROFILE_NAME_FORMAT").format({"surname": surname, "given": given})


func _pick(list: Array) -> Variant:
	return list[rng.randi() % list.size()]


func _pick_many(list: Array, count: int) -> Array:
	var pool := list.duplicate()
	var out := []
	for i in mini(count, pool.size()):
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


func _personal(p: Dictionary, birth_year: int) -> void:
	var surname: Dictionary
	var given: Dictionary
	for i in 200:
		surname = _pick(words.surnames)
		given = _pick(words.given_names)
		if not is_banned_name(full_name(surname.ko, given.ko)):
			break
	p.name = full_name(surname.ko, given.ko)
	var month := rng.randi_range(1, 12)
	var day := rng.randi_range(1, _days_in_month(birth_year, month))
	p.birth = {"year": birth_year, "month": month, "day": day}
	p.phone = TranslationServer.translate(&"PROFILE_PHONE_FORMAT").format({
		"a": "%04d" % rng.randi_range(1000, 9999), "b": "%04d" % rng.randi_range(0, 9999)})
	var mail_name: String = given.en if Lang.code() == Lang.SOURCE else _ascii_lower(given.ko)
	p.email = Lang.address("%s%02d%02d@%s" % [mail_name, month, day, _pick(words.email_domains)])
	p.address = TranslationServer.translate(&"PROFILE_ADDRESS_FORMAT").format({
		"city": _pick(words.cities), "district": _pick(words.districts)})


func _education(p: Dictionary, birth_year: int) -> void:
	var prefixes: Array = _pick_many(words.school_prefixes, 2)
	var hs_grad := ym(birth_year + Balance.integer("profile.high_school_graduation_age"), 2)
	p.high_school = {
		"name": prefixes[0] + words.high_school_suffix,
		"admitted": ym(birth_year + Balance.integer("profile.high_school_entry_age"), 3),
		"graduated": hs_grad,
	}
	var adm_year := ym_year(hs_grad)
	if rng.randf() < Balance.num("profile.university_retake_chance"):
		adm_year += 1
	var major: Dictionary = _pick(words.majors)
	var minor := ""
	if rng.randf() < Balance.num("profile.minor_chance"):
		while minor == "" or minor == major.name:
			minor = _pick(words.majors).name
	var gpa := snappedf(rng.randf_range(Balance.num("profile.gpa_min"), Balance.num("profile.gpa_roll_max")), 0.01)
	p.university = {
		"name": prefixes[1] + words.university_suffix,
		"major": major.name,
		"minor": minor,
		"gpa": gpa,
		"gpa_max": Balance.num("profile.gpa_max"),
		"admitted": ym(adm_year, 3),
		"graduated": ym(birth_year + Balance.integer("profile.university_graduation_age"),
				int(_pick(Balance.get_value("profile.graduation_months")))),
	}
	p.major_info = major


func _career(p: Dictionary, companies: CompanyNameGenerator, start: int) -> void:
	var uni: Dictionary = p.university
	p.internships = []
	for i in rng.randi_range(Balance.integer("profile.internships_min"), Balance.integer("profile.internships_max")):
		var months := rng.randi_range(Balance.integer("profile.internship_months_min"),
				Balance.integer("profile.internship_months_max"))
		var earliest: int = uni.admitted + Balance.integer("profile.intern_earliest_months_after_admission")
		var begin := rng.randi_range(earliest, uni.graduated - months)
		p.internships.append({
			"company": companies.generate(),
			"role": _pick(p.major_info.intern_roles),
			"start": begin,
			"end": begin + months - 1,
			"months": months,
			"duty": _pick(words.intern_duties),
		})
	p.part_times = []
	var jobs: Array = _pick_many(words.part_time_jobs, rng.randi_range(
			Balance.integer("profile.part_time_jobs_min"), Balance.integer("profile.part_time_jobs_max")))
	var earliest_pt: int = p.high_school.graduated + 1
	for job in jobs:
		var months := rng.randi_range(Balance.integer("profile.part_time_months_min"),
				Balance.integer("profile.part_time_months_max"))
		var latest := start - 1 - months
		if latest < earliest_pt:
			break
		var begin := rng.randi_range(earliest_pt, latest)
		p.part_times.append({"name": job.name, "duty": job.duty, "start": begin,
				"end": begin + months - 1, "months": months})
		earliest_pt = begin + months
	p.part_times.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.start < b.start)


func _activities(p: Dictionary) -> void:
	p.club = {"name": _pick(words.clubs), "role": _pick(words.club_roles)}
	p.contest = {}
	if rng.randf() < Balance.num("profile.contest_chance"):
		p.contest = {"name": _pick(words.contests), "award": _pick(words.contest_awards)}
	var step := Balance.integer("profile.volunteer_hours_step")
	@warning_ignore("integer_division")
	p.volunteer_hours = rng.randi_range(0, Balance.integer("profile.volunteer_hours_max") / step) * step
	p.overseas = ""
	if rng.randf() < Balance.num("profile.overseas_chance"):
		p.overseas = _pick(words.overseas)


func _skills(p: Dictionary) -> void:
	var count := rng.randi_range(Balance.integer("profile.certificates_min"), Balance.integer("profile.certificates_max"))
	var certs: Array = [_pick(p.major_info.certificates)]
	var pool: Array = p.major_info.certificates + words.common_certificates
	for c in _pick_many(pool, pool.size()):
		if certs.size() >= count:
			break
		if c not in certs:
			certs.append(c)
	p.certificates = certs
	var step := Balance.integer("profile.english_score_step")
	var lo := Balance.integer("profile.english_score_min")
	var hi := Balance.integer("profile.english_score_max")
	@warning_ignore("integer_division")
	p.english_score = lo + rng.randi_range(0, (hi - lo) / step) * step
	var grades: Array = words.conversation_grades
	var t := float(p.english_score - lo) / float(hi - lo)
	var g := clampi(roundi(t * (grades.size() - 1) + rng.randf_range(-0.6, 0.6)), 0, grades.size() - 1)
	p.conversation = grades[g]
	p.tools = _pick_many(words.tools, rng.randi_range(Balance.integer("profile.tools_min"), Balance.integer("profile.tools_max")))
	p.specialty = _pick(words.specialties)
	p.erase("major_info")


static func _days_in_month(year: int, month: int) -> int:
	if month == 2:
		return 29 if (year % 4 == 0 and year % 100 != 0) or year % 400 == 0 else 28
	return 30 if month in [4, 6, 9, 11] else 31


static func _ascii_lower(text: String) -> String:
	var out := ""
	for ch in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out if out != "" else "user"
