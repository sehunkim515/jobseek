extends "res://scripts/interactable.gd"


func usable() -> bool:
	return not (JobBoard.in_tutorial() or GameState.collapsing or GameState.ended or Interview.active())


func interact(_player: Node) -> void:
	if usable():
		EventBus.sleep_requested.emit()
