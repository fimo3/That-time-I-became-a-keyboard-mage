extends Area2D

var current_letter_i = 0
var spell_typing = false
var spell_processing = false
var letters_pressed= []
var selected_types = []
var selected_areas = []
var selected_fxs = []
var selected_targ = ""
var selected_modifier = ""

var spell_types = {"1":"magic missile", "2":"earth", "Q":"fire", "W":"light", "A":"gas", "S":"lightning", "Z":"teleport", "X":"metal", "-":"repair", "=":"ice", "[":"boulder", "]":"water", ";":"dark", "'":"wind", ".":"nature", "/":"crystal"}
var spell_casting_area = {"3":"square", "4":"circle", "E":"triangle left", "R":"triangle right", "D":"rectangle long", "F":"rectangle tall", "C":"line x", "V":"line y",}
var spell_effect = {"9":"aflame", "0":"poison", "O":"slowness", "P":"confusion", "K":"stunned", "L":"bleed", "M":"frost", ",":"plague",}
var spell_target_keys = ["5","T","6","Y","7","U","8","I"]
var spell_modifier_keys = ["G","B","H","N","J","J"]
var spell_target = {"5T":"target first enemy", "T5":"target first enemy", "6Y":"target last enemy", "Y6":"target last enemy", "7U":"target strongest enemy", "U7":"target strongest enemy", "8I":"target weakest enemy", "I8":"target weakest enemy"}
var spell_modifier = {"GB":"chain", "BG":"chain", "HN":"multishot", "NH":"multishot", "JJ":"delayed"}
func _ready() -> void:
	position.y = get_viewport().size.y / 2

func _input(event: InputEvent) -> void:
	if !event is InputEventKey: return
	if !event.pressed || event.echo: return
	var key = event.physical_keycode

	if Input.is_action_just_pressed("cast"):
		if spell_typing && letters_pressed.size()>=4:
			spell_typing = false
			print("Spell: ", letters_pressed)
			spell_processing = true
		return
	if Input.is_action_just_pressed("delete"):
		if spell_typing && letters_pressed.size() > 0:
			letters_pressed.pop_back()
			current_letter_i -= 1
			print(letters_pressed)
		return
		
	if !is_valid_letter(key): return
	if !spell_typing:
		spell_typing = true
		letters_pressed.clear()
		current_letter_i = 0
	if letters_pressed.size() >= 6: return
	letters_pressed.append(char(key))
	current_letter_i += 1
	print(letters_pressed)

func _process(_delta) -> void:
	if spell_processing:
		process_spell()
		spell_processing = false
func process_spell() -> void:
	selected_types.clear()
	selected_areas.clear()
	selected_fxs.clear()
	selected_targ == ""
	selected_modifier = ""
	var i = 0
	
	while i < letters_pressed.size():
		if i + 1 < letters_pressed.size():
			var combination = letters_pressed[i] + letters_pressed[i+1]
			if spell_target.has(combination):
				if selected_targ.is_empty():
					selected_targ+=spell_target[combination]
				i += 2
				continue
			if spell_modifier.has(combination):
				if selected_modifier == "":
					selected_modifier = spell_modifier[combination]
				i += 2
				continue
		var key = letters_pressed[i]
		if spell_types.has(key):
			if selected_types.size() < 2:
				selected_types.append(spell_types[key])
		elif spell_casting_area.has(key):
			if selected_fxs.size() < 2:
				selected_areas.append(spell_casting_area[key])
		elif spell_effect.has(key):
			if selected_fxs.size() < 2:
				selected_fxs.append(spell_effect[key])
		i += 1
	print(letters_pressed)
	print("Types: ", selected_types)
	print("Area: ", selected_areas)
	print("Effects: ", selected_fxs)
	if selected_targ == "":
		selected_targ = "target random enemy"
	print("Target: ", selected_targ)
	print("Modifier: ", selected_modifier)
	

func is_valid_letter(key) -> bool:
	var letter = char(key)
	return spell_types.has(letter) || spell_casting_area.has(letter) || spell_effect.has(letter) || spell_target_keys.has(letter) || spell_modifier_keys.has(letter)
