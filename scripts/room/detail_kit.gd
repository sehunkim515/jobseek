class_name DetailKit

const PVC := preload("res://assets/materials/pvc_white.tres")
const TRIM := preload("res://assets/materials/paint_trim.tres")
const METAL := preload("res://assets/materials/metal_brushed.tres")
const DARK := preload("res://assets/materials/plastic_matte_black.tres")
const GREY := preload("res://assets/materials/plastic_grey.tres")

static var _flat: Dictionary = {}


static func flat(color: Color, roughness := 0.5, glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), roughness, glow]
	if not _flat.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_flat[key] = m
	return _flat[key]


static func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _add(parent, m, pos, mat, rot_deg)


static func cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = 20
	m.rings = 1
	return _add(parent, m, pos, mat, rot_deg)


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot_deg: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func cloth(parent: Node3D, x0: float, width: float, top: float, height: float, z: float,
		folds: int, depth: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := folds * 8
	var rows := 6
	for c in cols:
		for r in rows:
			var quad: Array[Vector3] = []
			for d in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var u := float(c + d[0]) / cols
				var v := float(r + d[1]) / rows
				var zf := z + sin(u * folds * TAU) * depth * (0.8 + 0.4 * v)
				quad.append(Vector3(x0 + u * width, top - v * height, zf))
			for i in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(quad[i])
	st.generate_normals()
	return _add(parent, st.commit(), Vector3.ZERO, mat, Vector3.ZERO)
