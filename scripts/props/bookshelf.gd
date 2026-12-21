extends "res://scripts/interactable.gd"

var _layer: CanvasLayer


func usable() -> bool:
	return not Interview.active()


func interact(_player: Node) -> void:
	if _layer:
		return
	_layer = CanvasLayer.new()
	_layer.layer = 90
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := RecordsPanel.new()
	panel.name = "BookshelfRecords"
	panel.header = tr(&"BOOKSHELF_LINE")
	_layer.add_child(panel)
	get_tree().current_scene.add_child(_layer)
	get_tree().paused = true
	App.capture_mouse(false)
	panel.closed.connect(_close)
	if not App.is_capture_run():
		panel.modulate.a = 0.0
		panel.create_tween().tween_property(panel, "modulate:a", 1.0, Balance.num("transitions.panel_fade_seconds"))


func is_open() -> bool:
	return _layer != null


func _close() -> void:
	_layer.queue_free()
	_layer = null
	get_tree().paused = false
	App.capture_mouse(true)
