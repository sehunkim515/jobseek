extends Control

signal pressed

enum Glyph { JOB_SITE, SHOP, MAIL, AI, PROFILE, NOTEBOOK }

const TILE_COLORS := [Color(0.95, 0.62, 0.30), Color(0.40, 0.76, 0.54), Color(0.36, 0.56, 0.95),
		Color(0.62, 0.45, 0.92), Color(0.45, 0.70, 0.80), Color(0.86, 0.5, 0.36)]

@export var glyph: Glyph = Glyph.JOB_SITE
@export var app_id := "job_site"
@export var label_key: StringName = &"APP_JOB_SITE"

const ICON_DIR := "res://assets/ui/app_icons/"

var _hover := false
var _logo: Texture2D
var badge := false:
	set(v):
		badge = v
		queue_redraw()
var _tile_box := StyleBoxFlat.new()
var _hover_box := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_tile_box.set_corner_radius_all(14)
	_tile_box.bg_color = TILE_COLORS[glyph]
	var path := ICON_DIR + app_id + ".png"
	if ResourceLoader.exists(path):
		_logo = load(path)
	_hover_box.set_corner_radius_all(10)
	_hover_box.bg_color = Color(1, 1, 1, 0.14)
	var label := Label.new()
	label.text = label_key
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 16)
	label.add_theme_color_override(&"font_color", Color(1, 1, 1))
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override(&"outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -30.0
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


func _set_hover(on: bool) -> void:
	_hover = on
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


func _draw() -> void:
	if _hover:
		draw_style_box(_hover_box, Rect2(Vector2.ZERO, size))
	var c := Vector2(size.x * 0.5, 40.0)
	if _logo:
		draw_texture_rect(_logo, Rect2(c - Vector2(30, 30), Vector2(60, 60)), false)
	else:
		_draw_glyph(c)
	if badge:
		draw_circle(c + Vector2(26, -26), 7.0, Color(0.95, 0.2, 0.18))
		draw_arc(c + Vector2(26, -26), 7.0, 0.0, TAU, 20, Color(1, 1, 1), 1.5)


func _draw_glyph(c: Vector2) -> void:
	draw_style_box(_tile_box, Rect2(c - Vector2(30, 30), Vector2(60, 60)))
	var w := Color(1, 1, 1, 0.95)
	match glyph:
		Glyph.JOB_SITE:
			var r := Rect2(c - Vector2(17, 9), Vector2(34, 23))
			draw_rect(r, w, false, 2.5)
			draw_rect(Rect2(c + Vector2(-7, -15), Vector2(14, 6)), w, false, 2.5)
			draw_line(Vector2(r.position.x, c.y + 1), Vector2(r.end.x, c.y + 1), w, 2.0)
		Glyph.SHOP:
			var r := Rect2(c - Vector2(15, 6), Vector2(30, 22))
			draw_rect(r, w, false, 2.5)
			draw_arc(Vector2(c.x, c.y - 6.0), 8.0, PI, TAU, 16, w, 2.5)
		Glyph.MAIL:
			var r := Rect2(c - Vector2(17, 11), Vector2(34, 22))
			draw_rect(r, w, false, 2.5)
			draw_polyline(PackedVector2Array([r.position, c + Vector2(0, 2), Vector2(r.end.x, r.position.y)]), w, 2.5)
		Glyph.AI:
			var r := Rect2(c - Vector2(17, 13), Vector2(34, 22))
			draw_rect(r, w, false, 2.5)
			draw_polyline(PackedVector2Array([Vector2(c.x - 9, r.end.y), Vector2(c.x - 11, r.end.y + 7),
					Vector2(c.x - 3, r.end.y)]), w, 2.5)
			var s := Vector2(c.x, c.y - 2.0)
			draw_colored_polygon(PackedVector2Array([s + Vector2(0, -7), s + Vector2(2, -2), s + Vector2(7, 0),
					s + Vector2(2, 2), s + Vector2(0, 7), s + Vector2(-2, 2), s + Vector2(-7, 0), s + Vector2(-2, -2)]), w)
		Glyph.PROFILE:
			draw_arc(Vector2(c.x, c.y - 7.0), 7.0, 0.0, TAU, 20, w, 2.5)
			draw_arc(Vector2(c.x, c.y + 16.0), 14.0, PI * 1.15, PI * 1.85, 16, w, 2.5)
		Glyph.NOTEBOOK:
			var r := Rect2(c - Vector2(13, 17), Vector2(28, 34))
			draw_rect(r, w, false, 2.5)
			for i in 4:
				var y := r.position.y + 6.0 + i * 7.5
				draw_circle(Vector2(r.position.x, y), 2.5, w)
				draw_line(Vector2(r.position.x + 7, y), Vector2(r.end.x - 5, y), w, 1.5)
