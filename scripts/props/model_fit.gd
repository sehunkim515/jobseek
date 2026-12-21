extends Node3D

@export var model: PackedScene
@export var size := Vector3.ONE
@export var yaw_deg := 0.0
@export var opaque := true
@export_range(0.0, 1.0) var normal_strength := 1.0
@export var uniform_axis := -1


func _ready() -> void:
	if model == null:
		return
	var turn := Node3D.new()
	turn.rotation_degrees.y = yaw_deg
	var m: Node3D = model.instantiate()
	turn.add_child(m)
	add_child(turn)
	if opaque or normal_strength < 1.0:
		_solid(m)
	var box := _bounds(self, Transform3D.IDENTITY)
	var s := Vector3(size.x / maxf(box.size.x, 0.0001), size.y / maxf(box.size.y, 0.0001),
			size.z / maxf(box.size.z, 0.0001))
	if uniform_axis >= 0:
		s = Vector3.ONE * s[uniform_axis]
	scale = s
	var c := box.get_center()
	position += Vector3(-c.x * s.x, -box.position.y * s.y, -c.z * s.z)


func _solid(node: Node) -> void:
	for c in node.get_children():
		if c is MeshInstance3D and c.mesh != null:
			for i in c.mesh.get_surface_count():
				var mat := c.mesh.surface_get_material(i) as BaseMaterial3D
				if mat == null:
					continue
				var fix_alpha := opaque and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
				var fix_normal := normal_strength < 1.0 and mat.normal_enabled
				if fix_alpha or fix_normal:
					mat = mat.duplicate()
					if fix_alpha:
						mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
					if fix_normal:
						mat.normal_scale *= normal_strength
					c.set_surface_override_material(i, mat)
		_solid(c)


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
