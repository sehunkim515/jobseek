extends CharacterBody3D

signal hold_progress(ratio: float)
signal focus_changed(target: Interactable)
signal monitor_entered(monitor: Node)

var walk_speed: float
var acceleration: float
var mouse_sensitivity: float
var pitch_limit_deg: float
var focus_time: float

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var ray: RayCast3D = $Head/Camera3D/InteractRay

var _target: Interactable = null
var _has_target := false
var _locked := false
var _hold_target: Interactable
var _hold_time := 0.0
var _tween: Tween
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))


func _ready() -> void:
	walk_speed = Balance.num("player.walk_speed")
	acceleration = Balance.num("player.acceleration")
	mouse_sensitivity = Balance.num("player.mouse_sensitivity")
	pitch_limit_deg = Balance.num("player.pitch_limit_deg")
	focus_time = Balance.num("player.monitor_focus_seconds")
	head.position.y = Balance.num("player.eye_height")
	ray.target_position = Vector3(0.0, 0.0, -Balance.num("player.interact_range"))
	ray.add_exception(self)
	App.capture_mouse(true)


func _unhandled_input(event: InputEvent) -> void:
	if _locked:
		return
	if event is InputEventMouseMotion and App.mouse_captured:
		rotate_y(-event.relative.x * mouse_sensitivity * Settings.sensitivity)
		var limit := deg_to_rad(pitch_limit_deg)
		head.rotation.x = clampf(head.rotation.x - event.relative.y * mouse_sensitivity * Settings.sensitivity, -limit, limit)
	elif event is InputEventMouseButton and event.pressed and not App.mouse_captured:
		App.capture_mouse(true)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and _target != null and _target.clickable:
		_target.interact(self)
	elif event.is_action_pressed(&"interact") and _target != null:
		if _target.hold_seconds > 0.0:
			_hold_target = _target
			_hold_time = 0.0
		else:
			_target.interact(self)
	elif event.is_action_released(&"interact"):
		_cancel_hold()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var wish := Vector3.ZERO
	if not _locked:
		var iv := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
		wish = (transform.basis * Vector3(iv.x, 0.0, iv.y)) * walk_speed
	velocity.x = move_toward(velocity.x, wish.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, wish.z, acceleration * delta)
	move_and_slide()
	_update_target()
	_update_hold(delta)


func _update_hold(delta: float) -> void:
	if _hold_target == null:
		return
	if not is_instance_valid(_hold_target) or _hold_target != _target or not Input.is_action_pressed(&"interact"):
		_cancel_hold()
		return
	_hold_time += delta
	hold_progress.emit(clampf(_hold_time / _hold_target.hold_seconds, 0.0, 1.0))
	if _hold_time >= _hold_target.hold_seconds:
		var t := _hold_target
		_cancel_hold()
		t.interact(self)


func _cancel_hold() -> void:
	if _hold_target != null:
		_hold_target = null
		hold_progress.emit(0.0)


func _update_target() -> void:
	var found: Interactable = null
	if not _locked and ray.is_colliding():
		var hit := ray.get_collider()
		if hit is Interactable and hit.usable():
			found = hit
	_set_target(found)


func _set_target(t: Interactable) -> void:
	var stale := _has_target and not is_instance_valid(_target)
	if t == _target and not stale:
		return
	_has_target = t != null
	if _target != null and is_instance_valid(_target):
		_target.set_highlight(false)
	_target = t
	if _target != null:
		_target.set_highlight(true)
	focus_changed.emit(_target)


func focus_on(monitor: Node) -> void:
	if _locked:
		return
	_locked = true
	_set_target(null)
	velocity = Vector3.ZERO
	var from := camera.global_transform
	camera.top_level = true
	camera.global_transform = from
	_tween_camera(from, monitor.get_view_transform(), func() -> void:
		App.capture_mouse(false)
		monitor_entered.emit(monitor))


func exit_focus() -> void:
	if not _locked or not camera.top_level:
		return
	App.capture_mouse(true)
	_tween_camera(camera.global_transform, head.global_transform, func() -> void:
		camera.top_level = false
		camera.transform = Transform3D.IDENTITY
		_locked = false)


func wake_at(spot: Transform3D) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	camera.top_level = false
	camera.transform = Transform3D.IDENTITY
	_locked = false
	velocity = Vector3.ZERO
	global_position = spot.origin
	rotation.y = spot.basis.get_euler().y
	head.rotation.x = 0.0
	App.capture_mouse(true)


func is_locked() -> bool:
	return _locked


func _tween_camera(from: Transform3D, to: Transform3D, done: Callable) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(func(t: float) -> void:
		camera.global_transform = from.interpolate_with(to, t), 0.0, 1.0, focus_time)
	_tween.tween_callback(done)
