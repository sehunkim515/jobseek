class_name Parcel
extends "res://scripts/interactable.gd"

const SIZE := Vector3(0.3, 0.2, 0.24)
const MODEL := preload("res://assets/models/props/parcel.glb")
const MODEL_FIT := preload("res://scripts/props/model_fit.gd")

var item_id := ""


func _init() -> void:
	action_key = &"ACT_UNWRAP"
	hold_seconds = Balance.num("shop.unwrap_seconds")
	var fit: Node3D = MODEL_FIT.new()
	fit.model = MODEL
	fit.size = SIZE
	fit.yaw_deg = -90.0
	add_child(fit)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = SIZE
	col.shape = shape
	col.position = Vector3(0, SIZE.y / 2, 0)
	add_child(col)


func interact(_player: Node) -> void:
	Shop.open_parcel(item_id)
	EventBus.show_notice(tr(&"SHOP_SHELVED").format({"item": tr(StringName("ITEM_" + item_id.to_upper()))}))
	queue_free()


static func use_text(item_id: String, out: Dictionary) -> String:
	var item := Shop.item(item_id)
	var name_text := TranslationServer.translate(StringName("ITEM_" + item_id.to_upper()))
	var text: String
	if out.heartburn:
		text = TranslationServer.translate(&"ITEM_USED_HEARTBURN").format({"item": name_text})
		EventBus.narrate("ramen_3")
	elif out.cured != "":
		text = TranslationServer.translate(&"ITEM_USED_CURED").format({"item": name_text,
				"status": TranslationServer.translate(StringName("STATUS_" + out.cured.to_upper()))})
	elif out.heal > 0:
		text = TranslationServer.translate(&"ITEM_USED_HEAL").format({"item": name_text, "heal": out.heal})
	elif item.has("drain_multiplier"):
		text = TranslationServer.translate(&"ITEM_USED_EFFECT").format({"item": name_text})
	else:
		text = TranslationServer.translate(&"ITEM_USED_NOTHING").format({"item": name_text})
	return text
