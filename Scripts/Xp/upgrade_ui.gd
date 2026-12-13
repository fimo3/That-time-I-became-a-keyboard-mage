extends CanvasLayer

@export var upgrade_manager: Node

var label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	label = Label.new()
	label.position = Vector2(60, 60)
	label.add_theme_font_size_override("font_size", 28)
	add_child(label)
	visible = false
	upgrade_manager.upgrades_offered.connect(_on_offered)
	upgrade_manager.upgrade_chosen.connect(_on_chosen)


func _on_offered(choices: Array) -> void:
	var text = "LEVEL UP!\n\n"
	for i in range(choices.size()):
		text += "F%d: %s\n" % [i + 1, choices[i]["display_text"]]
	label.text = text
	visible = true
	get_tree().paused = true


func _on_chosen() -> void:
	# a queued level-up immediately offers the next choices, so stay paused if so
	if not upgrade_manager.is_choosing():
		visible = false
		get_tree().paused = false
