extends CanvasLayer

@onready var label: Label = %CompanyLabel

var generator := CompanyNameGenerator.new()


func _ready() -> void:
	if not App.debug_enabled():
		queue_free()
		return
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.hide()


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed(&"debug_company_names"):
		if label.visible:
			label.hide()
		else:
			show_batch()
	elif event.is_action_pressed(&"debug_next_month"):
		TimeManager.skip_month()
	elif event.is_action_pressed(&"debug_money"):
		GameState.add_money(Balance.integer("debug.money_cheat"))
	elif event.is_action_pressed(&"debug_health_zero"):
		GameState.set_health(0.0)
	elif event.is_action_pressed(&"debug_interview"):
		Interview.debug_start()


func show_batch() -> void:
	var lines := PackedStringArray([tr(&"DEBUG_COMPANY_TITLE")])
	for company in generator.generate_many(5):
		lines.append("%s  →  %s" % [company, generator.make_typo(company)])
	label.text = "\n".join(lines)
	label.show()
