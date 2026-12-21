extends Control

const APP_WINDOW := preload("res://scenes/apps/desktop/app_window.tscn")
const INTERVIEW_SCREEN := preload("res://scenes/apps/interview/interview_screen.gd")

const SITE_THEMES := {"job_site": "job", "shop": "shop", "mail": "mail", "ai_plan": "ai", "profile": "profile", "study": "profile"}
const APPS := {
	"job_site": "res://scenes/apps/job_site/job_site.tscn",
	"shop": "res://scenes/apps/shop/shop.tscn",
	"mail": "res://scenes/apps/mail/mail.tscn",
	"ai_plan": "res://scenes/apps/ai_plan/ai_plan.tscn",
	"profile": "res://scenes/apps/profile/profile.tscn",
	"study": "res://scenes/apps/study/study.tscn",
}

@onready var toast: PanelContainer = %Toast
@onready var app_layer: Control = %AppLayer
@onready var money_label: Label = %Money

var _window: Node = null
var _toast_tween: Tween
var _money_tip: PanelContainer
var _interview: Control


func _ready() -> void:
	toast.hide()
	GameState.money_changed.connect(_on_money)
	GameState.rent_settled.connect(_on_rent)
	%MailTray.pressed.connect(open_app.bind("mail", &"APP_MAIL"))
	_on_money(GameState.money)
	_build_money_tip()
	_build_streak()
	for icon in %Icons.get_children():
		icon.pressed.connect(open_app.bind(icon.app_id, icon.label_key))
	JobBoard.applications_changed.connect(_paint_lock)
	_paint_lock()


func _tutorial_app() -> String:
	if not GameState.profile_seen:
		return "profile"
	return "job_site" if GameState.ai_subscribed else "ai_plan"


func _paint_lock() -> void:
	var locked := JobBoard.in_tutorial()
	for icon in %Icons.get_children():
		icon.modulate.a = 0.35 if locked and icon.app_id != _tutorial_app() else 1.0
	%MailTray.modulate.a = 0.35 if locked else 1.0


func open_app(app_id: String, title_key: StringName) -> void:
	if JobBoard.in_tutorial() and app_id != _tutorial_app():
		return
	var path: String = APPS.get(app_id, "")
	if path == "" or not ResourceLoader.exists(path):
		_show_toast()
		return
	close_app(false)
	_window = APP_WINDOW.instantiate()
	app_layer.add_child(_window)
	var app: Control = load(path).instantiate()
	app.theme = load("res://assets/ui/site_%s.tres" % SITE_THEMES.get(app_id, "os"))
	_window.setup(title_key, app)
	_window.closed.connect(close_app)
	if JobBoard.in_tutorial() and app_id == "profile":
		GameState.profile_seen = true
		_paint_lock()
		EventBus.guide("profile")
	if JobBoard.in_tutorial() and app_id == "ai_plan":
		app.subscribed.connect(_paint_lock)


func close_app(animate := true) -> void:
	var had_window := _window != null
	if _window != null and is_instance_valid(_window):
		if animate:
			_window.close_animated()
		else:
			_window.queue_free()
	_window = null
	if had_window and JobBoard.in_tutorial():
		EventBus.guide(GameState.desktop_guide())


func show_interview(mode: String) -> void:
	end_interview()
	_interview = INTERVIEW_SCREEN.new()
	add_child(_interview)
	if mode == "reveal":
		_interview.reveal()
	else:
		_interview.talk()
		var black := ColorRect.new()
		black.color = Color(0, 0, 0)
		black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		black.size = Vector2(4000, 4000)
		_interview.add_child(black)
		var t := black.create_tween()
		t.tween_property(black, "color:a", 0.0, Balance.num("ui.call_connect_seconds"))
		t.tween_callback(black.queue_free)


func end_interview() -> void:
	if _interview != null and is_instance_valid(_interview):
		_interview.queue_free()
	_interview = null


func go_back() -> bool:
	if _interview != null:
		return true
	if _window == null:
		return false
	if not _window.go_back():
		close_app()
	return true


func _build_money_tip() -> void:
	_money_tip = PanelContainer.new()
	_money_tip.name = "MoneyTip"
	var st := UiKit.box(Color(0.1, 0.12, 0.17, 0.96), 6)
	st.set_content_margin_all(10)
	_money_tip.add_theme_stylebox_override(&"panel", st)
	_money_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.name = "Text"
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override(&"font_size", 14)
	_money_tip.add_child(l)
	add_child(_money_tip)
	_money_tip.hide()
	money_label.mouse_filter = Control.MOUSE_FILTER_STOP
	money_label.mouse_entered.connect(show_money_tip)
	money_label.mouse_exited.connect(_money_tip.hide)


func _build_streak() -> void:
	var l := Label.new()
	l.name = "Streak"
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.add_theme_font_size_override(&"font_size", 12)
	l.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.75))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	l.offset_left = -480
	l.offset_right = -332
	$Taskbar.add_child(l)
	var paint := func(n: int) -> void:
		l.visible = n > 0
		l.text = tr(&"STREAK_FORMAT").format({"count": n})
	JobBoard.streak_changed.connect(paint)
	paint.call(JobBoard.perfect_streak)


func money_tip_text() -> String:
	var next := GameState.next_rent()
	var text := tr(&"MONEY_TIP_NEXT").format({"year": next.year, "month": next.month,
			"amount": GameState.format_money(next.amount)})
	if GameState.arrears > 0:
		text += "\n" + Lang.plural(tr(&"MONEY_TIP_ARREARS").format({"months": GameState.arrears,
				"amount": GameState.format_money(GameState.owed_rent)}))
	return text


func show_money_tip() -> void:
	(_money_tip.get_node("Text") as Label).text = money_tip_text()
	_money_tip.reset_size()
	_money_tip.show()
	var r := money_label.get_global_rect()
	_money_tip.global_position = Vector2(r.end.x - _money_tip.size.x, r.position.y - _money_tip.size.y - 8)


func _on_money(money: int) -> void:
	money_label.text = GameState.format_money(money)
	money_label.add_theme_color_override(&"font_color",
			Color(1.0, 0.45, 0.4) if money < 0 else Color(0.92, 0.94, 0.97))


func _on_rent(paid: bool, _rent: int, _arrears: int) -> void:
	if not paid:
		return
	var t := create_tween()
	var step := Balance.num("ui.money_blink_seconds")
	for i in Balance.integer("ui.money_blink_times"):
		t.tween_property(money_label, "modulate:a", 0.15, step)
		t.tween_property(money_label, "modulate:a", 1.0, step)


func _show_toast() -> void:
	toast.show()
	toast.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(Balance.num("ui.desktop_toast_seconds"))
	_toast_tween.tween_property(toast, "modulate:a", 0.0, Balance.num("ui.notice_fade_seconds"))
	_toast_tween.tween_callback(toast.hide)
