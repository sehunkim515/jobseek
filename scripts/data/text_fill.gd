class_name TextFill

const COMMON := ["company", "other_company", "age", "interview_date", "name", "year", "month"]


static func fill(text: String, vars: Dictionary = {}) -> String:
	if not text.contains("{"):
		return text
	var v := {}
	for key in COMMON:
		if not vars.has(key) and text.contains("{" + key + "}"):
			v[key] = _default(key, vars, v)
	v.merge(vars, true)
	v.erase("fallback_company")
	return Lang.plural(text.format(v))


static func _default(key: String, vars: Dictionary, made: Dictionary) -> Variant:
	match key:
		"company":
			return vars.get("fallback_company", _company(""))
		"other_company":
			return _company(String(vars.get("company", made.get("company", vars.get("fallback_company", "")))))
		"age":
			return GameState.age()
		"name":
			return GameState.profile.get("name", "")
		"year":
			return GameState.year
		"month":
			return GameState.month
		"interview_date":
			var at := GameState.year * 12 + GameState.month
			return TranslationServer.translate(&"INTERVIEW_DATE_FORMAT").format(
					{"year": at / 12, "month": at % 12 + 1})
	return ""


static func _company(not_this: String) -> String:
	var gen: CompanyNameGenerator = GameState.companies
	if gen == null:
		return ""
	for i in 8:
		var c := gen.generate()
		if c != not_this:
			return c
	return gen.generate()
