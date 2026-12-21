class_name ShelfItem
extends "res://scripts/interactable.gd"

const MODEL_DIR := "res://assets/models/items/"
const ModelFit := preload("res://scripts/props/model_fit.gd")

var item_id := ""
var count := 0
var _width := 0.1
var _shape := BoxShape3D.new()


func _init() -> void:
	action_key = &"ACT_USE_ITEM"
	var col := CollisionShape3D.new()
	col.shape = _shape
	add_child(col)


func setup(id: String, n: int) -> void:
	item_id = id
	count = n
	var fit := ModelFit.new()
	fit.model = load(MODEL_DIR + id + ".glb")
	var widths: Dictionary = Balance.get_value("shop.shelf_widths")
	var h := 0.0
	if widths.has(id):
		fit.uniform_axis = 0
		fit.size = Vector3(float(widths[id]), 1, 1)
	else:
		fit.uniform_axis = 1
		fit.size = Vector3(1, float(Balance.get_value("shop.shelf_heights").get(id, 0.12)), 1)
	fit.yaw_deg = float(Balance.get_value("shop.item_yaw").get(id, 0.0))
	add_child(fit)
	var box := _bounds_of(fit)
	_width = box.size.x
	h = box.size.y
	_shape.size = Vector3(maxf(_width, 0.06), h, maxf(box.size.z, 0.16))
	get_child(0).position = Vector3(0, h / 2.0, 0.03)
	action_key = &"ACT_LOOK" if id == Shop.DESK_ITEM else &"ACT_USE_ITEM"
	_collect_meshes(fit)


func width() -> float:
	return _width


func title() -> String:
	var name := tr(&"ITEM_" + item_id.to_upper())
	if item_id == Shop.DESK_ITEM:
		return name
	return tr(&"ITEM_LEFT").format({"item": name, "n": count})


func _bounds_of(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var xf := _local_xf(mi)
		var b := xf * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func _local_xf(n: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent()
	while p != null and p != self:
		xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


func interact(_player: Node) -> void:
	if item_id == Shop.DESK_ITEM:
		EventBus.show_notice(tr(&"ITEM_LUCKY_CHARM_DESC"))
		return
	var out := Shop.use_from_shelf(item_id)
	if not out.is_empty():
		EventBus.show_notice(Parcel.use_text(item_id, out))
