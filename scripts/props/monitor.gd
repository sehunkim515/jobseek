extends "res://scripts/interactable.gd"

@onready var _viewport: SubViewport = $DesktopViewport
@onready var _screen: MeshInstance3D = $ScreenMesh
@onready var _view_point: Marker3D = $ViewPoint


func _ready() -> void:
	super._ready()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.0, 0.0)
	mat.roughness = 0.3
	mat.metallic_specular = 0.25
	mat.emission_enabled = true
	mat.emission_texture = _viewport.get_texture()
	mat.emission_energy_multiplier = 1.0
	_screen.material_override = mat


func interact(player: Node) -> void:
	player.focus_on(self)


func get_view_transform() -> Transform3D:
	return _view_point.global_transform


func get_desktop_texture() -> Texture2D:
	return _viewport.get_texture()


func get_desktop() -> Control:
	return _viewport.get_node("Desktop")


func get_desktop_size() -> Vector2i:
	return _viewport.size


func push_desktop_input(event: InputEvent) -> void:
	_viewport.push_input(event, true)


func go_back() -> bool:
	return _viewport.get_node("Desktop").go_back()
