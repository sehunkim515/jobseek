class_name ItemIcon
extends Control

const PHOTO_DIR := "res://assets/ui/items/"

var item_id := "":
	set(v):
		item_id = v
		var path := PHOTO_DIR + v + ".png"
		_photo = load(path) as Texture2D if ResourceLoader.exists(path) else null
		queue_redraw()
var _photo: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) / 2
	if _photo:
		draw_texture_rect(_photo, Rect2(o, Vector2(s, s)), false)
		return
	var k := s / 100.0
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * k
	var r := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(o + Vector2(x, y) * k, Vector2(w, h) * k)
	match item_id:
		"water":
			draw_rect(r.call(42, 12, 16, 10), Color(0.2, 0.45, 0.85))
			draw_rect(r.call(32, 24, 36, 66), Color(0.72, 0.86, 0.98))
			draw_rect(r.call(32, 46, 36, 18), Color(0.22, 0.55, 0.9))
			draw_rect(r.call(36, 28, 6, 56), Color(1, 1, 1, 0.5))
		"cup_ramen":
			draw_colored_polygon(PackedVector2Array([p.call(22, 30), p.call(78, 30), p.call(70, 88), p.call(30, 88)]), Color(0.95, 0.93, 0.88))
			draw_rect(r.call(26, 46, 48, 16), Color(0.86, 0.22, 0.18))
			draw_rect(r.call(18, 22, 64, 10), Color(0.92, 0.75, 0.25))
			draw_line(p.call(64, 22), p.call(76, 12), Color(0.6, 0.6, 0.62), 3 * k)
		"triangle_kimbap":
			draw_colored_polygon(PackedVector2Array([p.call(50, 14), p.call(88, 84), p.call(12, 84)]), Color(0.97, 0.97, 0.95))
			draw_colored_polygon(PackedVector2Array([p.call(28, 56), p.call(72, 56), p.call(88, 84), p.call(12, 84)]), Color(0.12, 0.2, 0.14))
			draw_rect(r.call(40, 60, 20, 10), Color(0.9, 0.3, 0.25))
		"lunch_box":
			draw_rect(r.call(12, 28, 76, 52), Color(0.15, 0.15, 0.17))
			draw_rect(r.call(16, 32, 40, 44), Color(0.98, 0.98, 0.96))
			draw_rect(r.call(60, 32, 24, 20), Color(0.9, 0.55, 0.25))
			draw_rect(r.call(60, 56, 24, 20), Color(0.4, 0.68, 0.32))
		"mom_side_dishes":
			for i in 3:
				var x := 10 + i * 28
				draw_rect(r.call(x, 44, 24, 36), Color(0.94, 0.95, 0.96))
				draw_rect(r.call(x, 38, 24, 8), [Color(0.3, 0.6, 0.35), Color(0.85, 0.3, 0.25), Color(0.95, 0.7, 0.2)][i])
				draw_rect(r.call(x + 3, 52, 18, 24), [Color(0.35, 0.55, 0.2), Color(0.8, 0.25, 0.15), Color(0.85, 0.6, 0.3)][i])
			draw_line(p.call(14, 30), p.call(86, 30), Color(0.86, 0.3, 0.5), 3 * k)
		"energy_drink":
			draw_rect(r.call(32, 16, 36, 72), Color(0.14, 0.15, 0.2))
			draw_rect(r.call(34, 12, 32, 6), Color(0.7, 0.72, 0.75))
			draw_colored_polygon(PackedVector2Array([p.call(54, 26), p.call(40, 54), p.call(50, 54), p.call(44, 78), p.call(62, 46), p.call(52, 46)]), Color(1.0, 0.85, 0.1))
		"multivitamin":
			draw_rect(r.call(28, 26, 44, 62), Color(0.98, 0.72, 0.2))
			draw_rect(r.call(30, 14, 40, 14), Color(0.95, 0.95, 0.95))
			draw_rect(r.call(32, 44, 36, 24), Color(1, 1, 1))
			draw_circle(p.call(50, 56), 7 * k, Color(0.98, 0.55, 0.15))
		"cold_medicine":
			draw_rect(r.call(14, 30, 72, 40), Color(0.92, 0.94, 0.97))
			for i in 4:
				for j in 2:
					draw_circle(p.call(26 + i * 16, 42 + j * 16), 5 * k, Color(0.3, 0.55, 0.9))
		"digestive":
			draw_rect(r.call(26, 18, 48, 70), Color(0.42, 0.75, 0.6))
			draw_rect(r.call(26, 18, 48, 8), Color(0.3, 0.6, 0.48))
			draw_rect(r.call(34, 44, 32, 18), Color(1, 1, 1))
		"lucky_charm":
			draw_colored_polygon(PackedVector2Array([p.call(30, 18), p.call(70, 18), p.call(70, 88), p.call(50, 80), p.call(30, 88)]), Color(0.96, 0.84, 0.3))
			draw_rect(r.call(38, 30, 24, 6), Color(0.85, 0.15, 0.12))
			draw_rect(r.call(46, 40, 8, 30), Color(0.85, 0.15, 0.12))
			draw_line(p.call(50, 18), p.call(50, 6), Color(0.85, 0.15, 0.12), 2 * k)
