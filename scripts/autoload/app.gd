extends Node

const LOCALE := "ko"


var mouse_captured := false
var _free_mouse: bool = Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool:
	return a.begins_with("--autoshot=") or a.begins_with("--shot="))


func is_capture_run() -> bool:
	return _free_mouse


func capture_mouse(on: bool) -> void:
	mouse_captured = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on and not _free_mouse else Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale(LOCALE)
	_build_fade()
	var shot_dir := user_arg("--autoshot=")
	if shot_dir != "" and OS.is_debug_build():
		var shooter: Node = load("res://scripts/dev/autoshot.gd").new()
		shooter.set("out_dir", shot_dir)
		add_child(shooter)


const ROOM_SCENE := "res://scenes/main.tscn"
const TITLE_SCENE := "res://scenes/title.tscn"


func reset_run(infinite := false, speed := false) -> void:
	GameState.new_game()
	GameState.infinite = infinite
	GameState.speed = speed
	TimeManager.reset()
	Mailbox.reset()
	JobBoard.reset()
	Shop.reset()
	Interview.reset()
	LifeEvents.reset()
	Study.reset()


func start_new(infinite := false, speed := false) -> void:
	SaveGame.delete()
	reset_run(infinite, speed)
	_enter_room()


func continue_run() -> void:
	if SaveGame.load_game():
		_enter_room()


func restart() -> void:
	start_new(GameState.infinite, GameState.speed)


func to_title() -> void:
	SaveGame.save_run()
	get_tree().paused = false
	go_scene(TITLE_SCENE)


func quit_game() -> void:
	SaveGame.save_run()
	get_tree().quit()


func in_room() -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path == ROOM_SCENE


func _enter_room() -> void:
	get_tree().paused = false
	go_scene(ROOM_SCENE)


var _fade: ColorRect
var _fading := false


func _build_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


func go_scene(path: String) -> void:
	if _fading:
		return
	var t := Balance.num("transitions.scene_fade_seconds")
	if t <= 0.0 or is_capture_run():
		get_tree().change_scene_to_file(path)
		return
	_fading = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var out := create_tween()
	out.tween_property(_fade, "color:a", 1.0, t)
	await out.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var back := create_tween()
	back.tween_property(_fade, "color:a", 0.0, t)
	await back.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fading = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveGame.save_run()


func debug_enabled() -> bool:
	return OS.is_debug_build()


func user_arg(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return ""
