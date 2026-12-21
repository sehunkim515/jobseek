class_name Trash
extends "res://scripts/interactable.gd"

const KINDS := ["can", "bag", "laundry", "cup", "pizza"]
const MODEL_DIR := "res://assets/models/trash/"

var kind := ""


func setup(k: String) -> void:
	kind = k
	var model: Node3D = load(MODEL_DIR + k + ".glb").instantiate()
	add_child(model)
	_soften_metal(model)
	var box := _bounds(model, Transform3D.IDENTITY)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var s: float = float(Balance.get_value("trash.model_size")[k]) / maxf(longest, 0.0001)
	model.scale = Vector3.ONE * s
	var center := box.get_center() * s
	model.position = Vector3(-center.x, -box.position.y * s, -center.z)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = (box.size * s).max(Vector3(0.08, 0.06, 0.08))
	col.shape = shape
	col.position.y = shape.size.y / 2.0
	add_child(col)
	action_key = &"ACT_CLEAN"
	clickable = true


func _soften_metal(node: Node) -> void:
	for c in node.get_children():
		if c is MeshInstance3D and c.mesh != null:
			for i in c.mesh.get_surface_count():
				var m := c.mesh.surface_get_material(i) as BaseMaterial3D
				if m != null and m.metallic > 0.4:
					m = m.duplicate()
					m.metallic = 0.35
					c.set_surface_override_material(i, m)
		_soften_metal(c)


func _bounds(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for c in node.get_children():
		var cx: Transform3D = xf * c.transform if c is Node3D else xf
		var b := AABB()
		var has := false
		if c is MeshInstance3D and c.mesh != null:
			b = cx * c.mesh.get_aabb()
			has = true
		var sub := _bounds(c, cx)
		if sub.size != Vector3.ZERO:
			b = b.merge(sub) if has else sub
			has = true
		if has:
			out = b if first else out.merge(b)
			first = false
	return out


func interact(_player: Node) -> void:
	Interview.trash_cleared()
	queue_free()
