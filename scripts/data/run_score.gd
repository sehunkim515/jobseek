class_name RunScore


static func parts(ending_id: int) -> Dictionary:
	var s: Dictionary = Balance.get_value("score")
	var perfect := JobBoard.applications.filter(func(a: Dictionary) -> bool:
		return int(a.get("errors_left", 1)) == 0 and not a.get("tutorial", false)).size()
	return {
		"applications": JobBoard.applications.size() * int(s.per_application),
		"perfect": perfect * int(s.per_perfect),
		"passes": JobBoard.pass_count * int(s.per_document_pass),
		"interviews": JobBoard.interview_count * int(s.per_interview),
		"months": maxi(GameState.months_played(), 0) * int(s.per_month),
		"replaced": JobBoard.replaced_count * int(s.per_replaced),
		"ending": int(s.ending_bonus.get(str(ending_id), 0)),
	}


static func total(p: Dictionary) -> int:
	var t := 0
	for v in p.values():
		t += int(v)
	return t
