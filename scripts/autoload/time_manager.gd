extends Node

var running := true
var elapsed := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	GameState.month_changed.connect(func(_y: int, _m: int, _n: bool) -> void: elapsed = 0.0)


func reset() -> void:
	running = true
	elapsed = 0.0


func month_length() -> float:
	var base := "speed_mode." if GameState.speed else "time."
	return Balance.num(base + ("early_seconds_per_month" if GameState.in_early_months() else "seconds_per_month"))


func _interview_stops_time() -> bool:
	return Interview.active() and not GameState.speed


func _process(delta: float) -> void:
	if not running or not App.in_room() or GameState.ended or GameState.collapsing or JobBoard.in_tutorial() or _interview_stops_time():
		return
	var month_len := month_length()
	GameState.change_health(-Balance.num("health.monthly_drain") * GameState.drain_multiplier() * delta / month_len)
	if GameState.collapsing or GameState.ended:
		return
	elapsed += delta
	if elapsed >= month_len:
		skip_month()


func skip_month() -> void:
	elapsed = 0.0
	GameState.advance_month()


func save_data() -> Dictionary:
	return {"elapsed": elapsed}


func load_data(d: Dictionary) -> void:
	running = true
	elapsed = d.get("elapsed", 0.0)
