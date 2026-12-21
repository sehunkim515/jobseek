class_name CompanyNameGenerator
extends RefCounted

const WORDS_PATH := "res://data/company_words.json"
const MAX_TRIES := 500

const HANGUL_FIRST := 0xAC00
const HANGUL_LAST := 0xD7A3
const SIMILAR_LETTER := {
	"a": "eo", "b": "dh", "c": "ek", "d": "bt", "e": "ac", "f": "t", "g": "q", "h": "bn", "i": "lj",
	"j": "i", "k": "c", "l": "it", "m": "n", "n": "mh", "o": "ae", "p": "q", "q": "pg", "r": "n",
	"s": "z", "t": "fl", "u": "v", "v": "uw", "w": "v", "x": "k", "y": "v", "z": "s",
}
const SIMILAR_VOWEL := {1: 5, 5: 1, 3: 7, 7: 3, 10: 15, 11: 15, 15: 11}
const SIMILAR_INITIAL := {0: [15, 1], 15: [0], 1: [0], 3: [16, 4], 16: [3], 4: [3],
		7: [17, 8], 17: [7], 8: [7], 12: [14, 13], 14: [12], 13: [12], 9: [10], 10: [9]}
const ADD_FINAL := [1, 4, 21, 19]
const SIMILAR_FINAL := {1: [24], 24: [1], 4: [21, 16], 21: [4, 16], 16: [4, 21], 7: [19, 22],
		19: [7, 20], 20: [19], 22: [7], 8: [4]}

enum TypoKind { SIMILAR, REPEAT }

var rng := RandomNumberGenerator.new()

var _fronts: PackedStringArray = []
var _modifiers: PackedStringArray = []
var _industries: PackedStringArray = []
var _banned: PackedStringArray = []
var _modifier_chance := 0.4
var _used := {}


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	_load_words()


func _load_words() -> void:
	var data = DataFile.json(WORDS_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		push_error("company_name_generator: cannot read " + WORDS_PATH)
		return
	_fronts = PackedStringArray(data.front_animals + data.front_objects)
	_modifiers = PackedStringArray(data.modifiers_onomatopoeia + data.modifiers_grand)
	_industries = PackedStringArray(data.industries)
	for w in data.banned:
		_banned.append(String(w).to_lower())
	_modifier_chance = float(data.get("modifier_chance", 0.4))


func generate() -> String:
	for i in MAX_TRIES:
		var parts := PackedStringArray()
		if rng.randf() < _modifier_chance:
			parts.append(_pick(_modifiers))
		parts.append(_pick(_fronts))
		parts.append(_pick(_industries))
		var company := " ".join(parts)
		if _used.has(company) or is_banned(company):
			continue
		_used[company] = true
		return company
	push_error("company_name_generator: no free name after %d tries" % MAX_TRIES)
	return ""


func generate_many(count: int) -> PackedStringArray:
	var out := PackedStringArray()
	for i in count:
		out.append(generate())
	return out


func is_banned(company: String) -> bool:
	var low := company.to_lower()
	var joined := low.replace(" ", "")
	for w in _banned:
		if low.contains(w) or joined.contains(w):
			return true
	return false


func reset() -> void:
	_used.clear()


func make_typo(company: String) -> String:
	return make_typo_detail(company).text


func make_typo_detail(company: String) -> Dictionary:
	var slots: Array[int] = []
	for i in company.length():
		if company[i] != " ":
			slots.append(i)
	if slots.is_empty():
		return {"text": company, "index": -1, "kind": TypoKind.REPEAT}
	for attempt in 20:
		var i: int = slots[rng.randi() % slots.size()]
		if rng.randf() < 0.7:
			var swapped := _similar_syllable(company[i])
			if swapped != "" and swapped != company[i]:
				return {"text": company.substr(0, i) + swapped + company.substr(i + 1), "index": i,
						"kind": TypoKind.SIMILAR}
		else:
			return {"text": company.substr(0, i + 1) + company[i] + company.substr(i + 1), "index": i,
					"kind": TypoKind.REPEAT}
	var j: int = slots[0]
	return {"text": company.substr(0, j + 1) + company[j] + company.substr(j + 1), "index": j,
			"kind": TypoKind.REPEAT}


@warning_ignore("integer_division")
func _similar_syllable(ch: String) -> String:
	var code := ch.unicode_at(0)
	if code < HANGUL_FIRST or code > HANGUL_LAST:
		return _similar_letter(ch)
	var offset := code - HANGUL_FIRST
	var initial := offset / (21 * 28)
	var vowel := (offset / 28) % 21
	var tail := offset % 28
	var options: Array[Callable] = []
	if SIMILAR_VOWEL.has(vowel):
		options.append(func() -> Array: return [initial, SIMILAR_VOWEL[vowel], tail])
	if SIMILAR_INITIAL.has(initial):
		options.append(func() -> Array:
			var alts: Array = SIMILAR_INITIAL[initial]
			return [alts[rng.randi() % alts.size()], vowel, tail])
	if tail == 0:
		options.append(func() -> Array: return [initial, vowel, ADD_FINAL[rng.randi() % ADD_FINAL.size()]])
	else:
		options.append(func() -> Array: return [initial, vowel, 0])
		if SIMILAR_FINAL.has(tail):
			options.append(func() -> Array:
				var alts: Array = SIMILAR_FINAL[tail]
				return [initial, vowel, alts[rng.randi() % alts.size()]])
	var parts: Array = options[rng.randi() % options.size()].call()
	return String.chr(HANGUL_FIRST + (parts[0] * 21 + parts[1]) * 28 + parts[2])


func _similar_letter(ch: String) -> String:
	var alts: String = SIMILAR_LETTER.get(ch.to_lower(), "")
	if alts == "":
		return ""
	var out := alts[rng.randi() % alts.length()]
	return out.to_upper() if ch != ch.to_lower() else out


func _pick(words: PackedStringArray) -> String:
	return words[rng.randi() % words.size()]
