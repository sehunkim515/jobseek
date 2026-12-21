extends Node

const DATA_PATH := "res://data/achievements.json"

var list: Array = []
var _stats := {}
var _unlocked: Array = []
var _dirty := false


func _ready() -> void:
	list = DataFile.json(DATA_PATH).list
	reload()
	GameState.ending_reached.connect(_on_ending)
	GameState.collapsed.connect(func(_c: int) -> void: add("collapses"))
	JobBoard.work_finished.connect(func(_j: Dictionary) -> void: add("part_time"))
	JobBoard.plan_changed.connect(func(id: String) -> void:
		if id == "ultra":
			add("ultra"))
	Shop.parcel_opened.connect(func(_id: String) -> void: add("parcels"))
	GameState.month_changed.connect(func(_y: int, _m: int, _n: bool) -> void: flush())


func reload() -> void:
	_stats = {}
	_unlocked = []
	if App.is_capture_run():
		return
	var cfg := ConfigFile.new()
	if cfg.load(SaveGame.META_PATH) == OK:
		for k in (cfg.get_section_keys("stats") if cfg.has_section("stats") else PackedStringArray()):
			_stats[k] = int(cfg.get_value("stats", k, 0))
		_unlocked = cfg.get_value("achievements", "unlocked", [])


func stat(key: String) -> int:
	if key == "endings_seen":
		return SaveGame.seen_endings().size()
	return int(_stats.get(key, 0))


func is_unlocked(id: String) -> bool:
	return id in _unlocked


func unlocked_count() -> int:
	return _unlocked.size()


func add(key: String, n := 1) -> void:
	_stats[key] = stat(key) + n
	_dirty = true
	_check()


func _check() -> void:
	var fresh := false
	for a in list:
		if not a.id in _unlocked and stat(a.stat) >= int(a.target):
			_unlocked.append(a.id)
			fresh = true
			EventBus.show_notice(tr(&"ACHIEVEMENT_UNLOCKED").format({"name": a.name}))
	if fresh:
		_dirty = true
		flush()


func flush() -> void:
	if not _dirty or App.is_capture_run():
		return
	_dirty = false
	var cfg := ConfigFile.new()
	cfg.load(SaveGame.META_PATH)
	for k in _stats:
		cfg.set_value("stats", k, _stats[k])
	cfg.set_value("achievements", "unlocked", _unlocked)
	cfg.save(SaveGame.META_PATH)


func _on_ending(ending_id: int) -> void:
	if ending_id == GameState.ENDING_AI_REPLACED:
		add("hires")
		if GameState.speed:
			add("speed_hires")
		if GameState.age() <= Balance.integer("achievements.young_hire_age"):
			add("young_hires")
	_check.call_deferred()
	flush.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush()
