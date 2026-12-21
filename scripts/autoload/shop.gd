extends Node

signal orders_changed
signal parcel_arrived(item_id: String)
signal parcel_opened(item_id: String)
signal stock_changed

var orders: Array = []
var parcels: Array[String] = []
var shelf := {}
var charms := 0

var _items: Dictionary = {}
var _reviews: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for item in Balance.get_value("shop.items"):
		_items[item.id] = item
	_reviews = DataFile.json("res://data/shop_reviews.json")


func reset() -> void:
	orders.clear()
	parcels.clear()
	shelf.clear()
	charms = 0


func items() -> Array:
	return Balance.get_value("shop.items")


func item(id: String) -> Dictionary:
	return _items.get(id, {})


func cost(id: String, express: bool) -> int:
	return int(item(id).price) + (Balance.integer("shop.delivery_express_fee") if express else 0)


func can_afford(id: String, express: bool) -> bool:
	return GameState.money >= cost(id, express)


func buy(id: String, express: bool) -> bool:
	if item(id).is_empty() or not can_afford(id, express) or GameState.ended:
		return false
	GameState.add_money(-cost(id, express))
	if id == DESK_ITEM:
		charms += 1
		stock_changed.emit()
		return true
	var seconds := Balance.num("shop.delivery_express_seconds" if express else "shop.delivery_normal_seconds")
	orders.append({"item": id, "left": seconds, "express": express})
	orders_changed.emit()
	return true


func gift(id: String) -> void:
	if item(id).is_empty():
		return
	orders.append({"item": id, "left": Balance.num("shop.delivery_normal_seconds"), "express": false})
	orders_changed.emit()


func reviews(id: String) -> Array:
	var pool: Array = _reviews.get(id, []).duplicate()
	pool.shuffle()
	return pool.slice(0, Balance.integer("shop.reviews_shown"))


const DESK_ITEM := "lucky_charm"


func open_parcel(id: String) -> void:
	parcels.erase(id)
	shelf[id] = int(shelf.get(id, 0)) + 1
	parcel_opened.emit(id)
	stock_changed.emit()


func use_from_shelf(id: String) -> Dictionary:
	if int(shelf.get(id, 0)) <= 0:
		return {}
	shelf[id] = int(shelf[id]) - 1
	if shelf[id] <= 0:
		shelf.erase(id)
	var out := GameState.use_item(item(id))
	stock_changed.emit()
	return out


var _held := false


func _process(delta: float) -> void:
	if orders.is_empty() or GameState.ended:
		return
	var arrived: Array = []
	for o in orders:
		o.left -= delta
		if o.left <= 0.0:
			if Interview.active():
				_held = true
			else:
				arrived.append(o)
	for o in arrived:
		orders.erase(o)
		parcels.append(o.item)
		parcel_arrived.emit(o.item)
	if not arrived.is_empty():
		orders_changed.emit()
		if _held:
			_held = false
			EventBus.narrate_now("parcel_after_interview")


func save_data() -> Dictionary:
	return {"orders": orders, "parcels": Array(parcels), "shelf": shelf, "charms": charms}


func load_data(d: Dictionary) -> void:
	orders = d.get("orders", [])
	parcels.assign(d.get("parcels", []))
	shelf = d.get("shelf", {})
	charms = d.get("charms", 0)
	orders_changed.emit()
	stock_changed.emit()
