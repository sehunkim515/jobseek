extends Node

signal notice_requested(text: String)


func show_notice(text: String) -> void:
	notice_requested.emit(text)


signal narration_requested(kind: String)


func narrate(kind: String) -> void:
	narration_requested.emit(kind)


signal guide_requested(step: String)


signal sleep_requested


signal narration_now_requested(kind: String)


func narrate_now(kind: String) -> void:
	narration_now_requested.emit(kind)


func guide(step: String) -> void:
	guide_requested.emit(step)
