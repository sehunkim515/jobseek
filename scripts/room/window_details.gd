extends Node3D

const CURTAIN := preload("res://assets/materials/fabric_curtain.tres")
const SCREEN := preload("res://assets/materials/insect_screen.tres")

const SASH_W := 0.045
const SASH_D := 0.035


func _ready() -> void:
	var win := get_parent()
	var mullion := win.get_node_or_null(^"Mullion") as Node3D
	if mullion != null:
		mullion.hide()
	for n in [^"FrameTop", ^"FrameBottom", ^"FrameSide2", ^"FrameSide3", ^"Sill"]:
		var mi := win.get_node_or_null(n) as MeshInstance3D
		if mi != null:
			mi.material_override = DetailKit.PVC
	_sash(-0.47, 0.03, -0.022)
	_sash(-0.03, 0.47, 0.022)
	for y in [-0.49, 0.49]:
		DetailKit.box(self, Vector3(0.94, 0.012, 0.1), Vector3(0, y, 0), DetailKit.PVC)
	DetailKit.box(self, Vector3(0.022, 0.06, 0.014), Vector3(0.0, 0.0, 0.048), DetailKit.METAL)
	DetailKit.cyl(self, 0.014, 0.008, Vector3(-0.012, 0.0, 0.058), DetailKit.METAL, Vector3(90, 0, 0))
	DetailKit.box(self, Vector3(0.012, 0.11, 0.008), Vector3(0.43, 0.0, 0.044), DetailKit.GREY)
	DetailKit.box(self, Vector3(0.012, 0.11, 0.008), Vector3(-0.43, 0.0, 0.0), DetailKit.GREY)
	DetailKit.box(self, Vector3(0.46, 0.96, 0.002), Vector3(0.235, 0.0, -0.05), SCREEN).add_to_group(&"no_outline")
	for x in [0.012, 0.458]:
		DetailKit.box(self, Vector3(0.024, 0.96, 0.012), Vector3(x, 0.0, -0.05), DetailKit.flat(Color(0.75, 0.76, 0.76), 0.4))
	_curtains()


func _sash(x0: float, x1: float, z: float) -> void:
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	var h := 0.96
	DetailKit.box(self, Vector3(w, SASH_W, SASH_D), Vector3(cx, h * 0.5 - SASH_W * 0.5, z), DetailKit.PVC)
	DetailKit.box(self, Vector3(w, SASH_W, SASH_D), Vector3(cx, -h * 0.5 + SASH_W * 0.5, z), DetailKit.PVC)
	DetailKit.box(self, Vector3(SASH_W, h, SASH_D), Vector3(x0 + SASH_W * 0.5, 0, z), DetailKit.PVC)
	DetailKit.box(self, Vector3(SASH_W, h, SASH_D), Vector3(x1 - SASH_W * 0.5, 0, z), DetailKit.PVC)


func _curtains() -> void:
	var z := 0.2
	var top := 0.7
	DetailKit.cyl(self, 0.011, 1.86, Vector3(0, top + 0.03, z), DetailKit.METAL, Vector3(0, 0, 90))
	for x in [-0.88, 0.88]:
		DetailKit.box(self, Vector3(0.02, 0.03, z + 0.06), Vector3(x, top + 0.03, z * 0.5 - 0.03), DetailKit.METAL)
		DetailKit.cyl(self, 0.018, 0.03, Vector3(signf(x) * 0.945, top + 0.03, z), DetailKit.METAL, Vector3(0, 0, 90))
	var h := 1.36
	for x0 in [-0.92, 0.58]:
		DetailKit.cloth(self, x0, 0.34, top, h, z, 4, 0.025, CURTAIN).add_to_group(&"no_outline")
