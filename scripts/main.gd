extends Node3D


@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var desktop_overlay: CanvasLayer = $DesktopOverlay
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var collapse_screen: CanvasLayer = $CollapseScreen
@onready var narrator: CanvasLayer = $Narrator
@onready var post_fx: CanvasLayer = $PostFX

var _sleeping := false

var _start_pos: Vector3
var _intro_done := false


func _ready() -> void:
	player.focus_changed.connect(hud.set_focus)
	player.monitor_entered.connect(_on_monitor_entered)
	GameState.collapsed.connect(_on_collapsed)
	collapse_screen.finished.connect(narrator.release_after_collapse)
	collapse_screen.slept.connect(narrator.release_after_sleep)
	EventBus.sleep_requested.connect(_on_sleep)
	_start_pos = player.global_position
	Shop.parcel_arrived.connect(_on_parcel_arrived)
	Shop.parcel_opened.connect(func(_id: String) -> void: _layout_parcels.call_deferred())
	Shop.stock_changed.connect(_layout_stock)
	player.hold_progress.connect(hud.set_hold_progress)
	add_child(load("res://scripts/ui/mail_toast.gd").new())
	Interview.lens = $Webcam/LensView.global_transform
	Interview.phase_changed.connect(_on_interview_phase)
	Interview.countdown.connect(_on_interview_countdown)
	Interview.trash_changed.connect(func(_left: int) -> void: _on_interview_countdown(Interview.time_left))
	Interview.resume()
	for id in Shop.parcels:
		_spawn_parcel(id)
	_layout_parcels()
	_layout_stock()
	if GameState.tutorial_step == 0:
		if not GameState.intro_seen:
			var disclaimer: CanvasLayer = load("res://scripts/ui/disclaimer_screen.gd").new()
			add_child(disclaimer)
			await disclaimer.closed
			var intro: CanvasLayer = load("res://scripts/ui/intro_screen.gd").new()
			add_child(intro)
			await intro.closed
			App.capture_mouse(true)
		narrator.say("game_start")
		await narrator.queue_finished
	_intro_done = true
	_refresh_hint()


func _process(_delta: float) -> void:
	if GameState.tutorial_step == 0 and player.global_position.distance_to(_start_pos) > Balance.num("tutorial.move_hint_distance"):
		GameState.tutorial_step = 1
		_refresh_hint()


func _refresh_hint() -> void:
	if not _intro_done:
		return
	match GameState.tutorial_step:
		0:
			hud.show_hint(&"HINT_MOVE")
		1:
			hud.show_hint(&"HINT_COMPUTER")
		_:
			hud.show_hint(&"")


func _on_monitor_entered(monitor: Node) -> void:
	if Interview.phase == Interview.CALL:
		Interview.sat.call_deferred()
	elif Interview.phase == Interview.TALK:
		monitor.get_desktop().show_interview("talk")
	if GameState.tutorial_step < 2:
		GameState.tutorial_step = 2
		_refresh_hint()
	hud.set_desktop_mode(true)
	post_fx.set_desktop_mode(true)
	desktop_overlay.open(monitor)
	if JobBoard.in_tutorial() and not Interview.active():
		EventBus.guide(GameState.desktop_guide())


func _leave_monitor() -> void:
	desktop_overlay.close()
	EventBus.guide("")
	hud.set_desktop_mode(false)
	post_fx.set_desktop_mode(false)
	player.exit_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"back") or GameState.collapsing or GameState.ended:
		return
	if desktop_overlay.is_open():
		get_viewport().set_input_as_handled()
		if Interview.phase == Interview.REVEAL or Interview.phase == Interview.TALK:
			return
		if not desktop_overlay.go_back():
			_leave_monitor()
	elif not player.is_locked() and not pause_menu.is_open():
		get_viewport().set_input_as_handled()
		pause_menu.open()


func _on_parcel_arrived(id: String) -> void:
	_spawn_parcel(id)
	_layout_parcels()
	EventBus.show_notice(&"SHOP_DOORBELL")


func _spawn_parcel(id: String) -> void:
	var p := Parcel.new()
	p.item_id = id
	p.add_to_group(&"parcel")
	$Parcels.add_child(p)


func _layout_parcels() -> void:
	var spot: Vector3 = $ParcelSpot.global_position
	var per_row := Balance.integer("shop.parcels_per_row")
	var gap := Balance.num("shop.parcel_spacing")
	var i := 0
	for p in $Parcels.get_children():
		if p.is_queued_for_deletion():
			continue
		p.global_position = spot + Vector3((i % per_row) * gap, 0, -(i / per_row) * gap)
		p.rotation.y = deg_to_rad(((i * 37) % 21) - 10.0)
		i += 1


func _on_interview_phase(phase: int) -> void:
	var desktop: Control = $Monitor.get_desktop()
	match phase:
		Interview.CALL:
			if desktop_overlay.is_open():
				Interview.sat.call_deferred()
		Interview.REVEAL:
			_spawn_trash()
			hud.set_banner("")
			desktop.show_interview("reveal")
		Interview.CLEAN:
			desktop.end_interview()
			if desktop_overlay.is_open():
				_leave_monitor()
		Interview.TALK:
			hud.set_banner("")
			if desktop_overlay.is_open():
				desktop.show_interview("talk")
			else:
				player.focus_on($Monitor)
		Interview.IDLE:
			hud.set_banner("")
			desktop.end_interview()
			for t in $TrashItems.get_children():
				t.queue_free()


func _on_interview_countdown(left: float) -> void:
	match Interview.phase:
		Interview.CALL:
			hud.set_banner(Lang.plural(tr(&"INTERVIEW_CALL_BANNER").format({"s": ceili(left)})))
		Interview.CLEAN:
			hud.set_banner(tr(&"INTERVIEW_CLEAN_BANNER").format({"n": Interview.trash_left, "s": ceili(left)}))


func _spawn_trash() -> void:
	for t in $TrashItems.get_children():
		t.queue_free()
	var spots: Array = get_tree().get_nodes_in_group(&"trash_spawn").filter(func(n: Node) -> bool:
		return n.get_meta(&"in_webcam_view", false))
	spots.shuffle()
	var kinds: Array = Trash.KINDS.duplicate()
	kinds.shuffle()
	var count := mini(Interview.trash_total, spots.size())
	var fits := {}
	for kind in kinds:
		var probe := Trash.new()
		probe.setup(kind)
		$TrashItems.add_child(probe)
		for spot in spots:
			var at := _drop_point(spot.global_position, probe)
			fits[[kind, spot]] = [at, _free_yaw(probe, at)]
		$TrashItems.remove_child(probe)
		probe.free()
	var best := {"score": -1, "pairs": []}
	var t0 := Time.get_ticks_usec()
	_best_assignment(kinds, spots, count, [], fits, best)
	if OS.is_debug_build() and Time.get_ticks_usec() - t0 > 20000:
		print("trash placement took %d ms" % ((Time.get_ticks_usec() - t0) / 1000))
	for pair in best.pairs:
		var t := Trash.new()
		t.setup(pair[0])
		$TrashItems.add_child(t)
		var fit: Array = fits[pair]
		var yaw: float = fit[1] if not is_nan(fit[1]) else randf() * TAU
		t.global_transform = Transform3D(Basis(Vector3.UP, yaw), fit[0])


func _best_assignment(kinds: Array, spots: Array, count: int, pairs: Array, fits: Dictionary, best: Dictionary,
		from := 0) -> bool:
	if pairs.size() == count:
		var score := 0
		for p in pairs:
			if not is_nan(fits[p][1]):
				score += 1
		if score > best.score:
			best.score = score
			best.pairs = pairs.duplicate()
		return score == count
	for si in range(from, spots.size() - (count - pairs.size()) + 1):
		for kind in kinds:
			if kinds.size() >= count and pairs.any(func(p: Array) -> bool: return p[0] == kind):
				continue
			if _best_assignment(kinds, spots, count, pairs + [[kind, spots[si]]], fits, best, si + 1):
				return true
	return false


func _free_yaw(trash: Trash, at: Vector3) -> float:
	var col: CollisionShape3D = null
	for c in trash.get_children():
		if c is CollisionShape3D:
			col = c
	if col == null:
		return randf() * TAU
	var size: Vector3 = (col.shape as BoxShape3D).size
	var box := BoxShape3D.new()
	box.size = (size - Vector3.ONE * 0.02).max(Vector3.ONE * 0.01)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	var excl: Array[RID] = [player.get_rid()]
	for other in $TrashItems.get_children():
		if other is CollisionObject3D:
			excl.append(other.get_rid())
	q.exclude = excl
	var space := get_world_3d().direct_space_state
	var start := randf() * TAU
	for k in 12:
		var yaw := start + k * TAU / 12.0
		q.transform = Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * (size.y / 2.0 + 0.01))
		if space.intersect_shape(q, 1).is_empty():
			return yaw
	return NAN


const MAX_TRASH_DROP := 0.5


func _drop_point(spot: Vector3, trash: CollisionObject3D) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.25, spot + Vector3.DOWN * 2.0)
	var excl: Array[RID] = [trash.get_rid(), player.get_rid()]
	for other in $TrashItems.get_children():
		if other is CollisionObject3D:
			excl.append(other.get_rid())
	query.exclude = excl
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or spot.y - hit.position.y > MAX_TRASH_DROP:
		return spot
	return hit.position


func _layout_stock() -> void:
	for c in $ShelfItems.get_children():
		c.queue_free()
	var ids: Array = Shop.shelf.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return Shop.items().find(Shop.item(a)) < Shop.items().find(Shop.item(b)))
	var rows: Array = Balance.get_value("shop.shelf_rows")
	var width := Balance.num("shop.shelf_width")
	var gap := Balance.num("shop.shelf_gap")
	var shelf: Node3D = $Bookshelf
	var row := 0
	var x := -width / 2.0
	for i in ids.size():
		var it := ShelfItem.new()
		$ShelfItems.add_child(it)
		it.setup(ids[i], Shop.shelf[ids[i]])
		var w := it.width()
		if x + w > width / 2.0 + 0.001 and x > -width / 2.0:
			row += 1
			x = -width / 2.0
		if row >= rows.size():
			it.queue_free()
			break
		it.global_transform = shelf.global_transform * Transform3D(Basis(), Vector3(x + w / 2.0, float(rows[row]), 0.06))
		x += w + gap
	if Shop.charms > 0:
		var charm := ShelfItem.new()
		$ShelfItems.add_child(charm)
		charm.setup(Shop.DESK_ITEM, Shop.charms)
		charm.global_position = $CharmSpot.global_position
		charm.rotation.y = deg_to_rad(-12.0)


func _on_sleep() -> void:
	if _sleeping or GameState.collapsing:
		return
	_sleeping = true
	narrator.held = true
	await collapse_screen.play_sleep(_sleep_through)
	_sleeping = false


func _sleep_through() -> void:
	player.wake_at($WakeSpot.global_transform)
	for i in Balance.integer("sleep.months"):
		TimeManager.skip_month()
		if GameState.ended:
			return
	GameState.set_health(GameState.health + Balance.num("sleep.heal"))
	for id in GameState.conditions.duplicate():
		GameState.cure(id)
	Achievements.add("sleeps")


func _on_collapsed(count: int) -> void:
	narrator.held = true
	collapse_screen.play(count, _wake_up)


func _wake_up() -> void:
	if desktop_overlay.is_open():
		_leave_monitor()
	player.wake_at($WakeSpot.global_transform)
	GameState.finish_collapse()
