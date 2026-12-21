extends Control

const BRAND := Color("e8702a")
const INK := Color("1e2330")
const MUTED := Color("6b7280")
const LINE := Color("e3e6ec")

var _category := "all"
var _detail := ""
var _express := false
var _body: Control
var _page: Control
var _cat_buttons := {}
var _balance: Label
var _footer: Label
var _buy: Button
var _total: Label
var _delivery_buttons: Array[Button] = []


const BODY_FONT := preload("res://assets/ui/fonts/jua/Jua-Regular.ttf")
const HEAD_FONT := preload("res://assets/ui/fonts/black_han_sans/BlackHanSans-Regular.ttf")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.site_theme(BODY_FONT)
	var bg := ColorRect.new()
	bg.color = Color(0.97, 0.97, 0.98)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override(&"separation", 0)
	add_child(col)
	col.add_child(_build_header())
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 0)
	col.add_child(row)
	row.add_child(_build_categories())
	_body = Control.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.clip_contents = true
	row.add_child(_body)
	col.add_child(_build_footer())
	GameState.money_changed.connect(_on_money)
	Shop.orders_changed.connect(_paint_footer)
	Shop.parcel_opened.connect(func(_id: String) -> void: _paint_footer())
	_on_money(GameState.money)
	_show_list()


func _process(_delta: float) -> void:
	if not Shop.orders.is_empty():
		_paint_footer()


func _build_header() -> Control:
	var bar := PanelContainer.new()
	var st := UiKit.box(Color(1, 1, 1), 0, 0, BRAND)
	UiKit.pad(st, 24, 12)
	st.border_width_bottom = 3
	bar.add_theme_stylebox_override(&"panel", st)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 24)
	bar.add_child(top)
	var logo := _label(tr(&"APP_SHOP"), 28, BRAND)
	logo.add_theme_constant_override(&"outline_size", 1)
	logo.add_theme_color_override(&"font_outline_color", BRAND)
	top.add_child(logo)
	var search := LineEdit.new()
	search.placeholder_text = "SHOP_SEARCH_PLACEHOLDER"
	search.editable = false
	var box := UiKit.box(Color(1, 1, 1), 4, 2, BRAND)
	box.content_margin_left = 14
	search.add_theme_stylebox_override(&"read_only", box)
	search.add_theme_color_override(&"font_placeholder_color", MUTED)
	search.custom_minimum_size = Vector2(380, 36)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(search)
	_balance = _label("", 16, INK)
	_balance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_balance)
	return bar


func _build_categories() -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(Color(1, 1, 1), 0, 0, LINE)
	st.content_margin_top = 12
	st.border_width_right = 1
	panel.add_theme_stylebox_override(&"panel", st)
	panel.custom_minimum_size.x = 150
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	panel.add_child(col)
	for cat in ["all"] + Array(Balance.get_value("shop.categories")):
		var b := Button.new()
		b.text = "SHOP_CAT_" + cat.to_upper()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(150, 42)
		b.add_theme_font_size_override(&"font_size", 16)
		b.pressed.connect(_set_category.bind(cat))
		col.add_child(b)
		_cat_buttons[cat] = b
	return panel


func _build_footer() -> Control:
	var bar := PanelContainer.new()
	var st := UiKit.box(Color(0.99, 0.95, 0.92), 0, 0, LINE)
	UiKit.pad(st, 24, 8)
	st.border_width_top = 1
	bar.add_theme_stylebox_override(&"panel", st)
	_footer = _label("", 14, Color(0.5, 0.25, 0.1))
	bar.add_child(_footer)
	_paint_footer()
	return bar


func _paint_footer() -> void:
	if _footer == null:
		return
	var parts: Array[String] = []
	if not Shop.orders.is_empty():
		var names: Array[String] = []
		for o in Shop.orders:
			names.append(tr(&"SHOP_TRANSIT_ITEM").format({"item": _name(o.item), "seconds": ceili(o.left)}))
		parts.append(tr(&"SHOP_IN_TRANSIT") + ": " + " · ".join(names))
	if not Shop.parcels.is_empty():
		parts.append(tr(&"SHOP_AT_DOOR").format({"count": Shop.parcels.size()}))
	_footer.text = "     ".join(parts)
	_footer.get_parent().visible = not parts.is_empty()


func _on_money(money: int) -> void:
	_balance.text = tr(&"SHOP_BALANCE").format({"money": GameState.format_money(money)})
	if _buy != null and is_instance_valid(_buy):
		_paint_buy()


func _set_category(cat: String) -> void:
	_category = cat
	_show_list()


func _set_page(page: Control) -> void:
	if _page != null:
		_page.queue_free()
	_page = page
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_body.add_child(_page)


func _show_list() -> void:
	_detail = ""
	_buy = null
	for cat in _cat_buttons:
		var b: Button = _cat_buttons[cat]
		var on: bool = cat == _category
		b.add_theme_color_override(&"font_color", BRAND if on else INK)
		b.add_theme_color_override(&"font_hover_color", BRAND)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	scroll.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 14)
	margin.add_child(grid)
	for item in Shop.items():
		if _category == "all" or item.category == _category:
			grid.add_child(_product_card(item))
	_set_page(scroll)


func _product_card(item: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Card_" + item.id
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 214)
	for s in [&"normal", &"hover", &"pressed"]:
		var st := UiKit.box(Color(1, 1, 1), 6, 1 if s == &"normal" else 2, LINE if s == &"normal" else BRAND)
		b.add_theme_stylebox_override(s, st)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override(&"separation", 4)
	b.add_child(col)
	var icon := ItemIcon.new()
	icon.item_id = item.id
	icon.custom_minimum_size = Vector2(0, 104)
	col.add_child(icon)
	col.add_child(_label(_name(item.id), 16, INK))
	col.add_child(_label(GameState.format_money(int(item.price)), 16, INK))
	var fx := _label(_effect_text(item), 12, MUTED)
	fx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(fx)
	for c in col.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(_show_detail.bind(item.id))
	return b


func _show_detail(id: String) -> void:
	_detail = id
	_express = false
	var item := Shop.item(id)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	scroll.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 28)
	margin.add_child(row)
	var pic := PanelContainer.new()
	var pst := UiKit.box(Color(1, 1, 1), 6, 1, LINE)
	pic.add_theme_stylebox_override(&"panel", pst)
	pic.custom_minimum_size = Vector2(260, 260)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var icon := ItemIcon.new()
	icon.item_id = id
	pic.add_child(icon)
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override(&"separation", 8)
	row.add_child(col)
	col.add_child(_label(_name(id), 28, INK))
	col.add_child(_label(GameState.format_money(int(item.price)), 20, BRAND))
	var desc := _label(tr(StringName("ITEM_" + id.to_upper() + "_DESC")), 16, INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc)
	col.add_child(_chip(_effect_text(item)))
	col.add_child(_gap(6))
	_delivery_buttons.clear()
	var dels := HBoxContainer.new()
	dels.add_theme_constant_override(&"separation", 10)
	col.add_child(dels)
	for express in [false, true]:
		dels.add_child(_delivery_button(express))
	var buy_row := HBoxContainer.new()
	buy_row.add_theme_constant_override(&"separation", 16)
	col.add_child(buy_row)
	_buy = Button.new()
	_buy.name = "BuyButton"
	_buy.text = "SHOP_BUY"
	_buy.focus_mode = Control.FOCUS_NONE
	_buy.custom_minimum_size = Vector2(200, 48)
	_buy.add_theme_font_size_override(&"font_size", 16)
	for s in [&"normal", &"hover", &"pressed", &"disabled"]:
		var st := UiKit.box(BRAND if s != &"disabled" else Color(0.78, 0.78, 0.8))
		if s == &"hover":
			st.bg_color = BRAND.lightened(0.1)
		st.set_corner_radius_all(6)
		_buy.add_theme_stylebox_override(s, st)
	_buy.add_theme_color_override(&"font_color", Color(1, 1, 1))
	_buy.add_theme_color_override(&"font_hover_color", Color(1, 1, 1))
	_buy.add_theme_color_override(&"font_disabled_color", Color(1, 1, 1))
	_buy.pressed.connect(_on_buy)
	buy_row.add_child(_buy)
	_total = _label("", 16, INK)
	_total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy_row.add_child(_total)
	col.add_child(_gap(10))
	col.add_child(_label(tr(&"SHOP_REVIEWS"), 16, INK))
	for text in Shop.reviews(id):
		col.add_child(_review(TextFill.fill(text)))
	_set_page(scroll)
	_paint_buy()


func _delivery_button(express: bool) -> Button:
	var b := Button.new()
	b.name = "Express" if express else "Normal"
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(230, 58)
	var key := "SHOP_DELIVERY_EXPRESS" if express else "SHOP_DELIVERY_NORMAL"
	var info := tr(StringName(key + "_INFO")).format({
		"fee": GameState.format_money(Balance.integer("shop.delivery_express_fee")),
		"seconds": Balance.integer("shop.delivery_express_seconds" if express else "shop.delivery_normal_seconds")})
	b.text = tr(StringName(key)) + "\n" + info
	b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.add_theme_font_size_override(&"font_size", 14)
	b.pressed.connect(func() -> void:
		_express = express
		_paint_buy())
	_delivery_buttons.append(b)
	return b


func _paint_buy() -> void:
	for b in _delivery_buttons:
		var on: bool = (b.name == "Express") == _express
		b.button_pressed = on
		for s in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			var st := UiKit.box(Color(1.0, 0.95, 0.91) if on else Color(1, 1, 1), 6, 2 if on else 1, BRAND if on else LINE)
			b.add_theme_stylebox_override(s, st)
		for c in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
			b.add_theme_color_override(c, BRAND if on else INK)
	var ok := Shop.can_afford(_detail, _express)
	_buy.disabled = not ok
	_total.text = tr(&"SHOP_TOTAL").format({"money": GameState.format_money(Shop.cost(_detail, _express))}) \
			if ok else tr(&"SHOP_NO_MONEY")
	_total.add_theme_color_override(&"font_color", INK if ok else Color(0.8, 0.2, 0.15))


func _on_buy() -> void:
	if Shop.buy(_detail, _express):
		_toast(tr(&"SHOP_ORDERED"))


func _review(text: String) -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(Color(1, 1, 1), 0, 0, LINE)
	st.content_margin_left = 4
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	st.border_width_bottom = 1
	panel.add_theme_stylebox_override(&"panel", st)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(_label("★★★★★", 14, Color(0.95, 0.65, 0.1)))
	var l := _label(text, 14, INK)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	return panel


func _name(id: String) -> String:
	return tr(StringName("ITEM_" + id.to_upper()))


func _effect_text(item: Dictionary) -> String:
	var parts: Array[String] = []
	if int(item.get("heal", 0)) > 0:
		parts.append(tr(&"EFFECT_HEAL").format({"heal": int(item.heal)}))
	if item.has("drain_multiplier"):
		parts.append(Lang.plural(tr(&"EFFECT_DRAIN").format({"months": int(item.effect_months), "mult": item.drain_multiplier})))
	if item.has("cures"):
		parts.append(tr(&"EFFECT_CURE").format({"status": tr(StringName("STATUS_" + String(item.cures).to_upper()))}))
	if parts.is_empty():
		parts.append(tr(&"EFFECT_NONE"))
	return " · ".join(parts)


func _chip(text: String) -> Control:
	var panel := PanelContainer.new()
	var st := UiKit.box(Color(0.93, 0.96, 1.0), 4)
	UiKit.pad(st, 10, 4)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.add_child(_label(text, 14, Color(0.16, 0.36, 0.7)))
	return panel


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _toast(text: String) -> void:
	var panel := PanelContainer.new()
	var st := UiKit.box(Color(0.1, 0.12, 0.18, 0.9), 10)
	st.set_content_margin_all(16)
	panel.add_theme_stylebox_override(&"panel", st)
	panel.add_child(_label(text, 20, Color(1, 1, 1)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 60)
	var t := create_tween()
	t.tween_interval(Balance.num("ui.desktop_toast_seconds"))
	t.tween_property(panel, "modulate:a", 0.0, Balance.num("ui.notice_fade_seconds"))
	t.tween_callback(panel.queue_free)


func go_back() -> bool:
	if _detail != "":
		_show_list()
		return true
	if _category != "all":
		_category = "all"
		_show_list()
		return true
	return false


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := UiKit.text(text, font_size, color)
	if font_size >= 22:
		l.add_theme_font_override(&"font", HEAD_FONT)
	return l
