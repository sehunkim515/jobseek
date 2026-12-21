extends Control

const INK := Color("1e2330")
const MUTED := Color("6b7280")
const RULE := Color("e3e6ec")
const ACCENT := Color("334155")

var compact := false
var _age_label: Label
var _column: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.9, 0.91, 0.93)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8 if compact else 28)
	scroll.add_child(margin)
	var page := PanelContainer.new()
	var style := UiKit.box(Color(1, 1, 1), 6)
	style.set_content_margin_all(16 if compact else 32)
	page.add_theme_stylebox_override(&"panel", style)
	margin.add_child(page)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override(&"separation", 6 if compact else 10)
	page.add_child(_column)
	_build(GameState.profile)
	GameState.month_changed.connect(func(_y: int, _m: int, _n: bool) -> void: _refresh_age())


func _build(p: Dictionary) -> void:
	_header(p)
	_section(&"PROFILE_PERSONAL")
	_row(&"PROFILE_BIRTH", tr(&"PROFILE_BIRTH_FORMAT").format(p.birth), "birth")
	_age_label = _row(&"PROFILE_AGE", "", "age")
	_refresh_age()
	_row(&"PROFILE_PHONE", p.phone, "phone")
	_row(&"PROFILE_EMAIL", p.email, "email")
	_row(&"PROFILE_ADDRESS", p.address, "address")

	_section(&"PROFILE_EDUCATION")
	var hs: Dictionary = p.high_school
	_row(&"PROFILE_HIGH_SCHOOL", "%s  ·  %s %s" % [hs.name, _period(hs.admitted, hs.graduated), tr(&"PROFILE_GRADUATED")], "high_school")
	var uni: Dictionary = p.university
	_row(&"PROFILE_UNIVERSITY", "%s  ·  %s %s" % [uni.name, _period(uni.admitted, uni.graduated), tr(&"PROFILE_GRADUATED")], "university")
	_row(&"PROFILE_MAJOR", uni.major, "major")
	_row(&"PROFILE_MINOR", uni.minor if uni.minor != "" else tr(&"PROFILE_NONE"), "minor")
	_row(&"PROFILE_GPA", tr(&"PROFILE_GPA_FORMAT").format({"gpa": "%.2f" % uni.gpa, "max": "%.1f" % uni.gpa_max}), "gpa")

	_section(&"PROFILE_CAREER")
	if p.internships.is_empty():
		_row(&"PROFILE_INTERN", tr(&"PROFILE_NONE"), "intern_none")
	for i in p.internships.size():
		var it: Dictionary = p.internships[i]
		_row(&"PROFILE_INTERN", "%s  ·  %s  ·  %s (%s)\n%s" % [it.company, it.role, _period(it.start, it.end),
				_months(it.months), it.duty], "intern_%d" % i)
	for i in p.part_times.size():
		var pt: Dictionary = p.part_times[i]
		_row(&"PROFILE_PART_TIME", "%s  ·  %s (%s)\n%s" % [pt.name, _period(pt.start, pt.end), _months(pt.months),
				pt.duty], "part_%d" % i)

	_section(&"PROFILE_ACTIVITIES")
	_row(&"PROFILE_CLUB", "%s  ·  %s" % [p.club.name, p.club.role], "club")
	_row(&"PROFILE_CONTEST", "%s  ·  %s" % [p.contest.name, p.contest.award] if not p.contest.is_empty() else tr(&"PROFILE_NONE"), "contest")
	_row(&"PROFILE_VOLUNTEER", Lang.plural(tr(&"PROFILE_HOURS_FORMAT").format({"hours": p.volunteer_hours})), "volunteer")
	_row(&"PROFILE_OVERSEAS", p.overseas if p.overseas != "" else tr(&"PROFILE_NONE"), "overseas")

	_section(&"PROFILE_SKILLS")
	_row(&"PROFILE_CERTIFICATES", ", ".join(PackedStringArray(p.certificates)), "certificates")
	_row(&"PROFILE_ENGLISH", Lang.plural(tr(&"PROFILE_SCORE_FORMAT").format({"score": p.english_score})), "english")
	_row(&"PROFILE_CONVERSATION", p.conversation, "conversation")
	_row(&"PROFILE_TOOLS", ", ".join(PackedStringArray(p.tools)), "tools")
	_row(&"PROFILE_SPECIALTY", p.specialty, "specialty")


func _header(p: Dictionary) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 14 if compact else 22)
	_column.add_child(box)
	var photo := Control.new()
	photo.custom_minimum_size = Vector2(60, 76) if compact else Vector2(96, 120)
	photo.clip_contents = true
	photo.draw.connect(_draw_photo.bind(photo))
	box.add_child(photo)
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(names)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title := _label(p.name, 20 if compact else 28, INK)
	names.add_child(_pickable(title, "name"))
	var uni: Dictionary = p.university
	var school := _label("%s %s" % [uni.name, uni.major], 14 if compact else 16, MUTED)
	school.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(school)


func _draw_photo(c: Control) -> void:
	var r := Rect2(Vector2.ZERO, c.size)
	c.draw_rect(r, Color(0.86, 0.88, 0.91))
	c.draw_rect(r, RULE, false, 2.0)
	var mid := c.size * 0.5
	var s := c.size.x / 96.0
	c.draw_circle(Vector2(mid.x, mid.y - 14 * s), 20 * s, Color(0.74, 0.77, 0.82))
	c.draw_circle(Vector2(mid.x, c.size.y + 12 * s), 42 * s, Color(0.74, 0.77, 0.82))


func _section(key: StringName) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 4 if compact else 8
	_column.add_child(gap)
	_column.add_child(_label(tr(key), 16 if compact else 20, ACCENT))
	var rule := ColorRect.new()
	rule.color = RULE
	rule.custom_minimum_size.y = 2
	_column.add_child(rule)


func _row(key: StringName, value: String, id := "") -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	_column.add_child(row)
	var font := 15 if compact else 17
	var k := _label(tr(key), font - 1 if compact else font, MUTED)
	k.custom_minimum_size.x = 78 if compact else 150
	k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(k)
	var v := _label(value, font, INK)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_pickable(v, id))
	return v


func _pickable(value: Control, _id: String) -> Control:
	return value


func _label(text: String, font_size: int, color: Color) -> Label:
	return UiKit.text(text, font_size, color)


func _refresh_age() -> void:
	_age_label.text = tr(&"PROFILE_AGE_FORMAT").format({"age": GameState.age()})


func _period(from_ym: int, to_ym: int) -> String:
	return tr(&"PROFILE_PERIOD_FORMAT").format({"from": _ym(from_ym), "to": _ym(to_ym)})


func _ym(index: int) -> String:
	return tr(&"PROFILE_YM_FORMAT").format({"year": ProfileGenerator.ym_year(index),
			"month": "%02d" % ProfileGenerator.ym_month(index)})


func _months(m: int) -> String:
	return Lang.plural(tr(&"PROFILE_MONTHS_FORMAT").format({"months": m}))
