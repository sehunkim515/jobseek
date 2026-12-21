class_name UiKit
extends RefCounted


const OVERLAY := preload("res://assets/ui/overlay.tres")


static func site_theme(font: Font) -> Theme:
	var t := Theme.new()
	t.default_font = font
	return t


static func use_overlay(layer: Node) -> void:
	for c in layer.get_children():
		if c is Control:
			c.theme = OVERLAY


static func full_rect(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r


static func label(key: String, size: int, color := Color(0.95, 0.95, 0.97)) -> Label:
	var l := Label.new()
	l.text = key
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


static func button(key: String) -> Button:
	var b := Button.new()
	b.text = key
	b.custom_minimum_size = Vector2(280, 52)
	b.add_theme_font_size_override(&"font_size", 20)
	return b


static func center_column(parent: Node, width: float) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = width
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 18)
	center.add_child(box)
	return box


static func num(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func text(value: String, size: int, color: Color, translate := false) -> Label:
	var l := Label.new()
	l.text = value
	if not translate:
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


static func box(bg: Color, radius := 0, border := 0, border_color := Color(0.8, 0.8, 0.8)) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	if radius:
		st.set_corner_radius_all(radius)
	if border:
		st.set_border_width_all(border)
	st.border_color = border_color
	return st


static func pad(st: StyleBox, h: float, v: float) -> void:
	st.content_margin_left = h
	st.content_margin_right = h
	st.content_margin_top = v
	st.content_margin_bottom = v
