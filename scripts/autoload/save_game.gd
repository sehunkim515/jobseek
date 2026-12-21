extends Node

const PATH := "user://save.dat"
const META_PATH := "user://meta.cfg"
const VERSION := 1
var capture_records: Array = []
var capture_seen: Array = []

const PARTS := ["GameState", "TimeManager", "JobBoard", "Mailbox", "Shop", "LifeEvents", "Study"]


func _ready() -> void:
	GameState.month_changed.connect(func(_y: int, _m: int, _n: bool) -> void: save_run.call_deferred())
	GameState.ending_reached.connect(_on_ending)


func exists() -> bool:
	if Demo.on():
		return false
	return FileAccess.file_exists(PATH)


func delete() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func save_run() -> void:
	if Demo.on() or not App.in_room() or GameState.ended or GameState.collapsing:
		return
	var d := {"version": VERSION}
	for part in PARTS:
		d[part] = get_node("/root/" + part).save_data()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(var_to_str(d))


func load_game() -> bool:
	if not exists():
		return false
	var d = str_to_var(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("version", 0) != VERSION:
		return false
	for part in PARTS:
		get_node("/root/" + part).load_data(d.get(part, {}))
	return true


func infinite_unlocked() -> bool:
	return _meta_get("infinite_unlocked", false)


func _on_ending(ending_id: int) -> void:
	delete()
	if App.is_capture_run():
		return
	var seen: Array = _meta_get("seen_endings", [])
	if not ending_id in seen:
		seen.append(ending_id)
		_meta_set("seen_endings", seen)
	if ending_id == GameState.ENDING_AI_REPLACED:
		_meta_set("infinite_unlocked", true)


func seen_endings() -> Array:
	if App.is_capture_run():
		return capture_seen
	return _meta_get("seen_endings", [])


func records() -> Array:
	if App.is_capture_run():
		return capture_records
	return _meta_get("records", [])


func add_record(r: Dictionary) -> int:
	var list := records()
	list.append(r)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score))
	list.resize(mini(list.size(), Balance.integer("records.max")))
	var rank := list.find(r) + 1
	if rank > 0 and not App.is_capture_run():
		_meta_set("records", list)
	return rank


func wipe_all() -> void:
	if App.is_capture_run():
		return
	delete()
	for p in [META_PATH, Settings.PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	Settings.reset()
	Achievements.reload()


func best_score() -> int:
	return _meta_get("best_score", 0)


func record_score(score: int) -> bool:
	if score <= best_score():
		return false
	if not App.is_capture_run():
		_meta_set("best_score", score)
	return true


func _meta_get(key: String, default: Variant) -> Variant:
	var cfg := ConfigFile.new()
	cfg.load(META_PATH)
	return cfg.get_value("meta", key, default)


func _meta_set(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(META_PATH)
	cfg.set_value("meta", key, value)
	cfg.save(META_PATH)
