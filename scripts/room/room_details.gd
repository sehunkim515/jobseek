extends Node3D

const W := 1.5
const D := 1.75
const H := 2.4


func _ready() -> void:
	_molding()
	_outlet(Vector3(-0.35, 0.32, -D), Vector3.ZERO)
	_outlet(Vector3(0.38, 0.32, -D), Vector3.ZERO)
	_outlet(Vector3(W, 0.32, -0.45), Vector3(0, -90, 0))
	_outlet(Vector3(0.72, 0.32, D), Vector3(0, 180, 0))
	_switch(Vector3(-W, 1.22, 1.52))
	_wall_pad(Vector3(-W, 1.45, 1.08))
	_boiler(Vector3(-W, 1.12, 1.08))
	_air_con(Vector3(W, 2.05, 0.55))


func _molding() -> void:
	var t := 0.035
	var y := H - t * 0.5
	DetailKit.box(self, Vector3(W * 2, t, 0.02), Vector3(0, y, -D + 0.01), DetailKit.PVC)
	DetailKit.box(self, Vector3(W * 2, t, 0.02), Vector3(0, y, D - 0.01), DetailKit.PVC)
	DetailKit.box(self, Vector3(0.02, t, D * 2), Vector3(W - 0.01, y, 0), DetailKit.PVC)
	DetailKit.box(self, Vector3(0.02, t, D * 2), Vector3(-W + 0.01, y, 0), DetailKit.PVC)


func _mount(pos: Vector3, rot: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	add_child(n)
	return n


func _facing(pos: Vector3) -> Vector3:
	if is_equal_approx(pos.x, -W):
		return Vector3(0, 90, 0)
	if is_equal_approx(pos.x, W):
		return Vector3(0, -90, 0)
	if is_equal_approx(pos.z, D):
		return Vector3(0, 180, 0)
	return Vector3.ZERO


func _outlet(pos: Vector3, rot: Vector3) -> void:
	var n := _mount(pos, rot if rot != Vector3.ZERO else _facing(pos))
	DetailKit.box(n, Vector3(0.075, 0.125, 0.01), Vector3(0, 0, 0.005), DetailKit.PVC)
	var hole := DetailKit.flat(Color(0.08, 0.08, 0.08), 0.8)
	for y in [0.029, -0.029]:
		DetailKit.cyl(n, 0.021, 0.006, Vector3(0, y, 0.011), DetailKit.flat(Color(0.86, 0.86, 0.84), 0.5), Vector3(90, 0, 0))
		for x in [-0.009, 0.009]:
			DetailKit.cyl(n, 0.0028, 0.004, Vector3(x, y, 0.0145), hole, Vector3(90, 0, 0))


func _switch(pos: Vector3) -> void:
	var n := _mount(pos, _facing(pos))
	DetailKit.box(n, Vector3(0.075, 0.12, 0.01), Vector3(0, 0, 0.005), DetailKit.PVC)
	for x in [-0.017, 0.017]:
		DetailKit.box(n, Vector3(0.026, 0.07, 0.008), Vector3(x, 0, 0.013), DetailKit.flat(Color(0.97, 0.97, 0.95), 0.35), Vector3(6, 0, 0))


func _wall_pad(pos: Vector3) -> void:
	var n := _mount(pos, _facing(pos))
	DetailKit.box(n, Vector3(0.17, 0.24, 0.028), Vector3(0, 0, 0.014), DetailKit.flat(Color(0.9, 0.9, 0.88), 0.4))
	DetailKit.box(n, Vector3(0.13, 0.095, 0.004), Vector3(0, 0.05, 0.029), DetailKit.flat(Color(0.06, 0.08, 0.1), 0.15))
	for i in 5:
		DetailKit.box(n, Vector3(0.05, 0.003, 0.002), Vector3(0, -0.035 - i * 0.008, 0.029), DetailKit.flat(Color(0.35, 0.35, 0.35), 0.6))
	for x in [-0.045, 0.0, 0.045]:
		DetailKit.box(n, Vector3(0.032, 0.018, 0.006), Vector3(x, -0.095, 0.03), DetailKit.flat(Color(0.75, 0.75, 0.73), 0.4))
	DetailKit.cyl(n, 0.003, 0.003, Vector3(0.068, 0.1, 0.029), DetailKit.flat(Color(0.2, 0.9, 0.35), 0.4, 1.5), Vector3(90, 0, 0))


func _boiler(pos: Vector3) -> void:
	var n := _mount(pos, _facing(pos))
	DetailKit.box(n, Vector3(0.1, 0.13, 0.025), Vector3(0, 0, 0.0125), DetailKit.flat(Color(0.95, 0.95, 0.93), 0.4))
	DetailKit.box(n, Vector3(0.07, 0.035, 0.003), Vector3(0, 0.03, 0.026), DetailKit.flat(Color(0.95, 0.55, 0.18), 0.4, 0.9))
	DetailKit.cyl(n, 0.016, 0.01, Vector3(0, -0.025, 0.028), DetailKit.flat(Color(0.8, 0.8, 0.78), 0.35), Vector3(90, 0, 0))
	for x in [-0.034, 0.034]:
		DetailKit.box(n, Vector3(0.014, 0.01, 0.005), Vector3(x, -0.025, 0.027), DetailKit.flat(Color(0.6, 0.6, 0.6), 0.5))


func _air_con(pos: Vector3) -> void:
	var n := _mount(pos, _facing(pos))
	var body := DetailKit.flat(Color(0.94, 0.94, 0.92), 0.35)
	DetailKit.box(n, Vector3(0.82, 0.25, 0.19), Vector3(0, 0, 0.095), body)
	DetailKit.box(n, Vector3(0.8, 0.07, 0.01), Vector3(0, 0.08, 0.191), DetailKit.flat(Color(0.88, 0.88, 0.86), 0.3))
	DetailKit.box(n, Vector3(0.72, 0.022, 0.06), Vector3(0, -0.118, 0.15), DetailKit.flat(Color(0.2, 0.21, 0.22), 0.7))
	DetailKit.box(n, Vector3(0.72, 0.01, 0.07), Vector3(0, -0.128, 0.16), body, Vector3(-18, 0, 0))
	DetailKit.cyl(n, 0.004, 0.003, Vector3(0.33, -0.06, 0.191), DetailKit.flat(Color(0.3, 0.7, 1.0), 0.4, 2.0), Vector3(90, 0, 0))
	DetailKit.box(n, Vector3(0.14, 0.07, 0.07), Vector3(0.48, -0.06, 0.05), body)
