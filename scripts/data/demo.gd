class_name Demo
extends RefCounted

const ITCH_URL := "https://example.itch.io/job-hunt-simulator"
const SEED := 20270101
const WALL_DELAY := 3.0


static func on() -> bool:
	return OS.has_feature("demo") or OS.get_cmdline_user_args().has("--demo")


static func document_passes(app: Dictionary) -> bool:
	if JobBoard.pass_count > 0:
		return false
	var n := 0
	for a in JobBoard.applications:
		if a.tutorial:
			continue
		if is_same(a, app):
			return n >= 1
		n += 1
	return false


static func show_wall(delay := 0.0) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if delay > 0.0:
		await tree.create_timer(delay, false).timeout
	var scene := tree.current_scene
	if scene == null or scene.has_node("DemoWall"):
		return
	var wall := DemoWall.new()
	wall.name = "DemoWall"
	scene.add_child(wall)
