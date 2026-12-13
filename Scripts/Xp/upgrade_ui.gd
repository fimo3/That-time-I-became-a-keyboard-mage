
extends CanvasLayer

@export var upgrade_manager: Node
@export var upgrade_panel_texture: Texture2D

@onready var panel: Panel = $Panel
@onready var content: VBoxContainer = $Panel/Content
@onready var title: Label = $Panel/Content/Title
@onready var upgrades: HBoxContainer = $Panel/Content/Upgrades

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	panel.size = Vector2(900, 480)
	panel.position = (get_viewport().get_visible_rect().size - panel.size) / 2
	
	title.text = "LEVEL UP!"
	title.add_theme_font_size_override("font_size", 38)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	upgrades.add_theme_constant_override("separation", 20)
	
	visible = false
	
	upgrade_manager.upgrades_offered.connect(_on_offered)
	upgrade_manager.upgrade_chosen.connect(_on_chosen)

func _on_offered(choices: Array) -> void:
	for child in upgrades.get_children():
		child.queue_free()
	
	for i in range(choices.size()):
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(250, 300)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		
		var style = StyleBoxTexture.new()
		style.texture = upgrade_panel_texture
		style.texture_margin_left = 12
		style.texture_margin_right = 12
		style.texture_margin_top = 12
		style.texture_margin_bottom = 12
		style.content_margin_left = 15
		style.content_margin_right = 15
		style.content_margin_top = 20
		style.content_margin_bottom = 20
		
		card.add_theme_stylebox_override("panel", style)
		
		var column = VBoxContainer.new()
		column.add_theme_constant_override("separation", 18)
		card.add_child(column)
		
		var key = Label.new()
		key.text = "F%d" % (i + 1)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.add_theme_font_size_override("font_size", 32)
		key.add_theme_color_override("font_color", Color("#EBD7A8"))
		column.add_child(key)
		
		var separator = HSeparator.new()
		column.add_child(separator)
		
		var description = Label.new()
		description.text = choices[i]["display_text"]
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		description.add_theme_font_size_override("font_size", 23)
		description.add_theme_color_override("font_color", Color.WHITE)
		column.add_child(description)
		
		upgrades.add_child(card)
	
	visible = true
	get_tree().paused = true

func _on_chosen() -> void:
	if not upgrade_manager.is_choosing():
		visible = false
		get_tree().paused = false
