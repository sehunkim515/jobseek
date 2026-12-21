extends CanvasLayer

var _stack: VBoxContainer
var _held: Array[Dictionary] = []


func _ready() -> void:
	layer = 26
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_stack = VBoxContainer.new()
	_stack.add_theme_constant_override(&"separation", 8)
	_stack.alignment = BoxContainer.ALIGNMENT_END
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.anchor_left = 1.0
	_stack.anchor_right = 1.0
	_stack.anchor_top = 1.0
	_stack.anchor_bottom = 1.0
	_stack.offset_left = -360
	_stack.offset_right = -20
	_stack.offset_top = -420
	_stack.offset_bottom = -72
	root.add_child(_stack)
	Mailbox.mail_arrived.connect(_on_mail)


func _process(_delta: float) -> void:
	_stack.visible = not _blocked()
	if not _held.is_empty() and not _blocked():
		var show := _held.slice(-Balance.integer("mail.toast_max"))
		_held.clear()
		for m in show:
			_on_mail(m)


func _blocked() -> bool:
	return not get_tree().get_nodes_in_group(&"no_toast").is_empty()


func _on_mail(mail: Dictionary) -> void:
	if not Mailbox.wants_toast(mail):
		return
	if _blocked():
		_held.append(mail)
		return
	while _stack.get_child_count() >= Balance.integer("mail.toast_max"):
		var old := _stack.get_child(0)
		_stack.remove_child(old)
		old.queue_free()
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := UiKit.box(Color(0.1, 0.12, 0.16, 0.94), 8, 0, Color(0.3, 0.55, 0.95))
	st.set_content_margin_all(12)
	st.border_width_left = 4
	panel.add_theme_stylebox_override(&"panel", st)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 2)
	panel.add_child(col)
	col.add_child(_label(tr(&"MAIL_TOAST_NEW") + "  ·  " + String(mail.sender), 12, Color(0.65, 0.7, 0.78)))
	var subject := _label(String(mail.subject), 15, Color(0.95, 0.96, 0.98))
	subject.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subject.clip_text = true
	col.add_child(subject)
	_stack.add_child(panel)
	panel.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(panel, "modulate:a", 1.0, 0.25)
	t.tween_interval(Balance.num("mail.toast_seconds"))
	t.tween_property(panel, "modulate:a", 0.0, 0.4)
	t.tween_callback(panel.queue_free)


func _label(text: String, size: int, color: Color) -> Label:
	var l := UiKit.text(text, size, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
