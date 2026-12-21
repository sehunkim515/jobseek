class_name Interactable
extends StaticBody3D

const OUTLINE_MAT := preload("res://assets/materials/outline.tres")

@export var action_key: StringName = &"ACT_USE"
var hold_seconds := 0.0
var clickable := false

var _meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	_collect_meshes(self)


func _collect_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is SubViewport:
			continue
		if child is MeshInstance3D and not child.is_in_group(&"no_outline"):
			_meshes.append(child)
		_collect_meshes(child)


func title() -> String:
	return ""


func usable() -> bool:
	return true


func set_highlight(on: bool) -> void:
	for m in _meshes:
		m.material_overlay = OUTLINE_MAT if on else null


func interact(_player: Node) -> void:
	pass
