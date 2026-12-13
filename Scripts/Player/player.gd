extends Area2D

signal died
signal xp_gained(amount: int)

const MAX_SPELL_LENGTH = 6
const MULTISHOT_COUNT = 3
const MULTISHOT_DAMAGE = 0.3
const MULTISHOT_STAGGER = 0.12
const DELAY_SECONDS = 5.0
const SACRIFICE_PERCENT = 0.1
const TELEPORT_AREA_SIZE = 96.0

@export var max_hp = 100
@export var hp = 100
@export var xp = 0
@export var level = 1
@export var upgrade_damage = 0
@export var spell_scene: PackedScene
@export var area_spell_scene: PackedScene
@export var upgrade_manager: Node # leave empty to unlock every spell and skip bonuses

@export var base_spell_damage = 10
@export var spell_damage_per_level = 2
@export var base_spell_cooldown = 1.0
@export var cooldown_reduction_per_level = 0.05

var overshield = 0
var is_dead = false
var current_letter_i = 0
var spell_typing = false
var spell_processing = false
var letters_pressed = []
var selected_types = []
var selected_areas = []
var selected_fxs = []
var selected_targ = ""
var selected_modifier = ""
var cooldowns = {}
var heal_queue = []
var heal_accum = 0.0
var regen_accum = 0.0

var spell_types = {"1":"magic missile", "2":"earth", "Q":"fire", "W":"light", "A":"gas", "S":"lightning", "Z":"teleport", "X":"metal", "-":"repair", "=":"ice", "[":"boulder", "]":"water", ";":"dark", "'":"wind", ".":"nature", "/":"crystal"}
var spell_casting_area = {"3":"square", "4":"circle", "E":"triangle left", "R":"triangle right", "D":"rectangle long", "F":"rectangle tall", "C":"line x", "V":"line y"}
var spell_effect = {"9":"aflame", "0":"poison", "O":"random", "P":"confusion", "K":"stunned", "L":"bleed", "M":"frost", ",":"plague"}
var spell_target_keys = ["5","T","6","Y","7","U","8","I"]
var spell_modifier_keys = ["G","B","H","N","J"]
var spell_target = {"5T":"target first enemy", "T5":"target first enemy", "6Y":"target last enemy", "Y6":"target last enemy", "7U":"target strongest enemy", "U7":"target strongest enemy", "8I":"target weakest enemy", "I8":"target weakest enemy"}
var spell_modifier = {"GB":"chain", "BG":"chain", "HN":"multishot", "NH":"multishot", "JJ":"delayed"}

var spell_data = {
	"magic missile":{"damage":10.0, "effects":[], "delivery":"projectile"},
	"earth":{"damage":10.0, "effects":[], "delivery":"projectile"},
	"fire":{"damage":10.0, "effects":["aflame"], "delivery":"projectile"},
	"light":{"damage":10.0, "effects":[], "delivery":"projectile"},
	"gas":{"damage":10.0, "effects":[], "delivery":"area", "radius":80.0, "spread":true},
	"lightning":{"damage":10.0, "effects":["electrified"], "delivery":"projectile", "damage_type":"electric"},
	"teleport":{"damage":0.0, "effects":[], "delivery":"utility"},
	"metal":{"damage":10.0, "effects":[], "delivery":"projectile"},
	"repair":{"damage":0.0, "effects":[], "delivery":"utility", "heal":20.0, "heal_time":10.0},
	"ice":{"damage":10.0, "effects":["frost"], "delivery":"projectile"},
	"boulder":{"damage":10.0, "effects":[], "delivery":"projectile"},
	"water":{"damage":10.0, "effects":["wet"], "delivery":"projectile", "damage_type":"water"},
	"dark":{"damage":10.0, "effects":[], "delivery":"projectile"},
	"wind":{"damage":10.0, "effects":[], "delivery":"area", "radius":96.0, "duration":0.3, "pushback":3.0},
	"nature":{"damage":10.0, "effects":["thorns"], "delivery":"area", "echo_hits":1, "echo_multiplier":0.25},
	"crystal":{"damage":10.0, "effects":[], "delivery":"projectile"}
}

var combination_data = {
	"ice|magic missile":{"name":"icicles", "damage":0.7, "effects":["frost"], "delivery":"projectile", "multishot":3},
	"boulder|magic missile":{"name":"normal missile", "damage":1.5, "effects":[], "delivery":"projectile", "explosion_radius":48.0},
	"earth|water":{"name":"mud", "damage":0.5, "effects":["wet"], "delivery":"area", "damage_type":"water", "slow":0.8, "duration":5.0, "radius":64.0},
	"fire|gas":{"name":"explosion", "damage":2.0, "effects":["aflame"], "delivery":"area", "radius":128.0, "duration":0.2},
	"boulder|fire":{"name":"fireboulder", "damage":1.5, "effects":["aflame"], "delivery":"projectile", "explosion_radius":48.0},
	"fire|water":{"name":"steam", "damage":0.5, "effects":["wet"], "delivery":"area", "damage_type":"water", "slow":0.15, "radius":80.0, "duration":5.0, "spread":true},
	"light|repair":{"name":"overshield", "damage":0.0, "effects":[], "delivery":"utility", "shield":25},
	"crystal|light":{"name":"rays of shine", "damage":0.7, "effects":[], "delivery":"projectile", "multishot":3, "homing":false, "pierce":99, "spread_angle":10.0},
	"dark|gas":{"name":"poisonous gas", "damage":2.0, "effects":["poison"], "delivery":"area", "radius":80.0, "spread":true, "duration_multiplier":0.7},
	"gas|wind":{"name":"gas blanket", "damage":1.0, "effects":[], "delivery":"area", "radius":80.0, "spread":true, "spread_multiplier":2.0},
	"lightning|metal":{"name":"shock", "damage":1.0, "effects":["electrified"], "delivery":"projectile", "damage_type":"electric"},
	"lightning|water":{"name":"shocking", "damage":1.0, "effects":["electrified"], "delivery":"area", "damage_type":"electric", "radius":64.0, "duration":0.2},
	"dark|repair":{"name":"sacrifice", "damage":0.0, "effects":[], "delivery":"utility"},
	"nature|water":{"name":"growth", "damage":1.0, "effects":["wet","thorns"], "delivery":"area", "damage_type":"water", "radius_multiplier":1.5, "echo_hits":1, "echo_multiplier":0.25},
	"crystal|nature":{"name":"crystalized", "damage":1.0, "effects":["thorns"], "delivery":"area", "echo_hits":2, "echo_multiplier":0.3}
}

func _ready() -> void:
	add_to_group("player")
	position.y = get_viewport_rect().size.y / 2
	set_process_input(true)
	print("Spell casting ready. Type a spell and press Enter/Space. Backspace deletes a letter, Delete clears the spell.")

func _input(event: InputEvent) -> void:
	if is_dead:
		return
	if not event is InputEventKey:
		return
	if not event.pressed || event.echo:
		return
	if event.keycode == KEY_ENTER || event.keycode == KEY_KP_ENTER || event.keycode == KEY_SPACE:
		if spell_typing && letters_pressed.size() >= 1:
			spell_typing = false
			spell_processing = true
			process_spell()
			spell_processing = false
			letters_pressed.clear()
			current_letter_i = 0
		return

	if event.keycode == KEY_BACKSPACE:
		if spell_typing && letters_pressed.size() > 0:
			letters_pressed.pop_back()
			current_letter_i = letters_pressed.size()
			print("Spell: ", "".join(PackedStringArray(letters_pressed)))
		return

	if event.keycode == KEY_DELETE || event.keycode == KEY_ESCAPE:
		letters_pressed.clear()
		current_letter_i = 0
		spell_typing = false
		print("Spell cleared")
		return

	var key = event.physical_keycode
	if key == 0:
		key = event.keycode
	var letter = get_key_string(key)
	if not is_valid_letter(letter):
		return
	if not spell_typing:
		spell_typing = true
		letters_pressed.clear()
		current_letter_i = 0

	if letters_pressed.size() >= MAX_SPELL_LENGTH:
		return

	letters_pressed.append(letter)
	current_letter_i += 1
	print("Spell: ", "".join(PackedStringArray(letters_pressed)))

func get_key_string(key: int) -> String:
	match key:
		KEY_MINUS:
			return "-"
		KEY_EQUAL:
			return "="
		KEY_BRACKETLEFT:
			return "["
		KEY_BRACKETRIGHT:
			return "]"
		KEY_SEMICOLON:
			return ";"
		KEY_APOSTROPHE:
			return "'"
		KEY_PERIOD:
			return "."
		KEY_SLASH:
			return "/"
		KEY_COMMA:
			return ","
		_:
			if key < 0 || key > 255:
				return ""
			return char(key).to_upper()

func _process(delta: float) -> void:
	for spell_name in cooldowns.keys():
		cooldowns[spell_name] = max(0.0, cooldowns[spell_name] - delta)

	process_healing(delta)
	process_regen(delta)

func process_healing(delta: float) -> void:
	if is_dead || heal_queue.is_empty():
		return

	for entry in heal_queue:
		heal_accum += entry["rate"] * min(delta, entry["time"])
		entry["time"] -= delta

	heal_queue = heal_queue.filter(func(entry): return entry["time"] > 0.0)

	var whole = int(heal_accum)

	if whole > 0:
		heal_accum -= whole
		heal(whole)

func process_regen(delta: float) -> void:
	if is_dead or upgrade_manager == null:
		return
	var rate = upgrade_manager.hp_regen_per_second
	if rate <= 0.0 or hp >= max_hp:
		return
	regen_accum += rate * delta
	var whole = int(regen_accum)
	if whole > 0:
		regen_accum -= whole
		heal(whole)

func start_heal(total: float, seconds: float) -> void:
	heal_queue.append({"rate": total / seconds, "time": seconds})

# ---------- upgrades ----------

func is_spell_unlocked(spell_name: String) -> bool:
	return upgrade_manager == null or spell_name in upgrade_manager.unlocked_spells

# sums one upgrade table over the spell types in the current cast
func spell_bonus(table_name: String) -> float:
	if upgrade_manager == null:
		return 0.0
	var table = upgrade_manager.get(table_name)
	if table == null:
		return 0.0
	var total = 0.0
	for type_name in selected_types:
		total += table.get(type_name, 0.0)
	return total

# ---------- spell building ----------

func process_spell() -> void:
	selected_types.clear()
	selected_areas.clear()
	selected_fxs.clear()
	selected_targ = ""
	selected_modifier = ""

	var i = 0

	while i < letters_pressed.size():
		if i + 1 < letters_pressed.size():
			var combination = letters_pressed[i] + letters_pressed[i + 1]

			if spell_target.has(combination):
				if selected_targ == "":
					selected_targ = spell_target[combination]
				i += 2
				continue

			if spell_modifier.has(combination):
				if selected_modifier == "":
					selected_modifier = spell_modifier[combination]
				i += 2
				continue

		var key = letters_pressed[i]

		if spell_types.has(key):
			var type_name = spell_types[key]
			if not is_spell_unlocked(type_name):
				print("Spell locked: ", type_name)
			elif selected_types.size() < 2 && type_name not in selected_types:
				selected_types.append(type_name)
		elif spell_casting_area.has(key):
			if selected_areas.size() < 2 && spell_casting_area[key] not in selected_areas:
				selected_areas.append(spell_casting_area[key])
		elif spell_effect.has(key):
			if selected_fxs.size() < 2 && spell_effect[key] not in selected_fxs:
				selected_fxs.append(spell_effect[key])

		i += 1

	if selected_types.is_empty():
		print("No spell type selected")
		return

	if selected_targ == "":
		selected_targ = "target random enemy"

	print("Types: ", selected_types)
	print("Areas: ", selected_areas)
	print("Effects: ", selected_fxs)
	print("Target: ", selected_targ)
	print("Modifier: ", selected_modifier)

	cast_spell()

func cast_spell() -> void:
	var data = get_spell_data()

	if data.is_empty():
		print("Invalid spell")
		return

	var spell_name = data["name"]
	var cd_cut = clamp(spell_bonus("spell_cd_reduction"), 0.0, 0.9)
	var cooldown = max(0.1, (base_spell_cooldown - cooldown_reduction_per_level * (level - 1)) * (1.0 - cd_cut))

	if cooldowns.get(spell_name, 0.0) > 0.0:
		print("Spell on cooldown: ", cooldowns[spell_name])
		return

	var damage = (base_spell_damage + spell_damage_per_level * (level - 1) + upgrade_damage) * data.get("damage", 1.0) * (1.0 + spell_bonus("spell_damage_bonus"))
	var spell_effects = data.get("effects", []).duplicate()

	for fx in selected_fxs:
		if fx not in spell_effects:
			spell_effects.append(fx)

	data["modifier"] = selected_modifier
	data["areas"] = selected_areas.duplicate()
	data["duration_multiplier"] = data.get("duration_multiplier", 1.0) * (1.0 + spell_bonus("spell_duration_bonus"))

	var cast = {
		"data": data,
		"damage": damage,
		"effects": spell_effects,
		"target_mode": selected_targ,
		"modifier": selected_modifier
	}

	if not run_cast(cast):
		return

	cooldowns[spell_name] = cooldown

	if selected_modifier == "delayed":
		get_tree().create_timer(DELAY_SECONDS).timeout.connect(run_delayed.bind(cast))

func run_delayed(cast: Dictionary) -> void:
	if not is_dead:
		run_cast(cast)

func get_spell_data() -> Dictionary:
	if selected_types.is_empty():
		return {}

	if selected_types.size() >= 2:
		var combo = selected_types.duplicate()
		combo.sort()
		var key = combo[0] + "|" + combo[1]

		if combination_data.has(key):
			var data = combination_data[key].duplicate(true)
			data["sprite"] = data["name"]
			data["image_type"] = selected_types[0]
			data["utilities"] = [data["name"]] if data.get("delivery", "") == "utility" else []
			return data

	return merge_without_combo()

func merge_without_combo() -> Dictionary:
	var merged = {}
	var base_type = ""
	var utilities = []
	var effects = []
	var damage_type = "normal"
	var pushback = 0.0
	var echo_hits = 0
	var echo_multiplier = 0.0

	for type_name in selected_types:
		var d = spell_data.get(type_name, {})
		if d.is_empty():
			continue
		if d.get("delivery", "projectile") == "utility":
			utilities.append(type_name)
		elif merged.is_empty():
			merged = d.duplicate(true)
			base_type = type_name
		for fx in d.get("effects", []):
			if fx not in effects:
				effects.append(fx)
		if damage_type == "normal":
			damage_type = d.get("damage_type", "normal")
		pushback = max(pushback, d.get("pushback", 0.0))
		if d.get("echo_hits", 0) > echo_hits:
			echo_hits = d["echo_hits"]
			echo_multiplier = d.get("echo_multiplier", 0.0)
	if merged.is_empty():
		merged = {"damage": 0.0, "delivery": "utility"}
		base_type = selected_types[0]
	merged["name"] = "+".join(selected_types)
	merged["effects"] = effects
	merged["utilities"] = utilities
	merged["sprite"] = base_type
	merged["image_type"] = base_type
	if damage_type != "normal":
		merged["damage_type"] = damage_type
	if pushback > 0.0:
		merged["pushback"] = pushback
	if echo_hits > 0:
		merged["echo_hits"] = echo_hits
		merged["echo_multiplier"] = echo_multiplier
	return merged

# ---------- firing ----------

func run_cast(cast: Dictionary) -> bool:
	var data = cast["data"]
	var multishot = cast["modifier"] == "multishot"
	var damage = cast["damage"] * (MULTISHOT_DAMAGE if multishot else 1.0)
	var delivery = data.get("delivery", "projectile")
	var fired = false
	if delivery != "utility":
		var target = get_spell_target(cast["target_mode"])
		if is_instance_valid(target):
			# every damaging spell is a single-target projectile first;
			# area spells and spells with an area key spawn their area on hit (see spell.gd)
			cast_projectile(data, damage, cast["effects"], target, multishot)
			fired = true
		else:
			print("No enemies to target")
	for utility_name in data.get("utilities", []):
		cast_utility(utility_name, data, cast["target_mode"])
		fired = true
	return fired

func cast_projectile(data: Dictionary, damage: float, spell_effects: Array, target: Node2D, multishot: bool) -> void:
	if spell_scene == null:
		push_warning("Assign Spell.tscn to spell_scene in the Inspector")
		return
	var per_group = data.get("multishot", 1)
	var groups = MULTISHOT_COUNT if multishot else 1
	var spread = deg_to_rad(data.get("spread_angle", 0.0))
	for g in range(groups):
		for j in range(per_group):
			var offset_index = j - (per_group - 1) / 2.0
			var launch = spawn_projectile.bind(data, damage, spell_effects, target, offset_index, spread)
			if g == 0:
				launch.call()
			else:
				get_tree().create_timer(g * MULTISHOT_STAGGER).timeout.connect(launch)

func spawn_projectile(data: Dictionary, damage: float, spell_effects: Array, target: Node2D, offset_index: float, spread: float) -> void:
	if is_dead || spell_scene == null:
		return
	var spell = spell_scene.instantiate()
	get_tree().current_scene.add_child(spell)
	spell.global_position = global_position + Vector2(0, offset_index * 14.0)
	spell.area_scene = area_spell_scene # must be set before setup()
	var target_pos = global_position + Vector2(300, 0)
	if is_instance_valid(target):
		target_pos = target.global_position
	spell.setup(data, damage, spell_effects, target, target_pos, offset_index * spread)

func cast_utility(utility_name: String, data: Dictionary, target_mode: String) -> void:
	match utility_name:
		"repair":
			var spec = spell_data["repair"]
			var total = spec.get("heal", 20.0) + upgrade_damage + spell_damage_per_level * (level - 1)
			start_heal(total, spec.get("heal_time", 10.0))
		"overshield":
			overshield += data.get("shield", 0) + upgrade_damage
			print("Overshield: ", overshield)
		"sacrifice":
			hp = max(1, hp - roundi(max_hp * SACRIFICE_PERCENT))
			cooldowns.clear()
			print("Player HP: ", hp, "/", max_hp, " | Overshield: ", overshield, " | XP: ", xp)
		"teleport":
			teleport_enemies(data, target_mode)

func teleport_enemies(data: Dictionary, target_mode: String) -> void:
	var areas = data.get("areas", [])
	var center = get_spell_target(target_mode)
	var pool = []
	for enemy in alive_enemies():
		if areas.is_empty():
			pool.append(enemy)
		elif is_instance_valid(center) && SpellShapes.contains_any(areas, enemy.global_position - center.global_position, TELEPORT_AREA_SIZE):
			pool.append(enemy)
	var positions = []
	for enemy in pool:
		positions.append(enemy.global_position)
	positions.shuffle()
	for i in range(pool.size()):
		pool[i].teleportTo(positions[i])

# ---------- targeting ----------

func alive_enemies() -> Array:
	var result = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		if not enemy is Node2D:
			continue
		if enemy.is_dead:
			continue
		result.append(enemy)
	return result

func get_spell_target(mode: String) -> Node2D:
	var valid_enemies = alive_enemies()
	if valid_enemies.is_empty():
		return null
	match mode:
		"target first enemy":
			valid_enemies.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
			return valid_enemies.front()
		"target last enemy":
			valid_enemies.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
			return valid_enemies.back()
		"target strongest enemy":
			valid_enemies.sort_custom(func(a, b): return a.hp > b.hp)
			return valid_enemies.front()
		"target weakest enemy":
			valid_enemies.sort_custom(func(a, b): return a.hp < b.hp)
			return valid_enemies.front()
		_:
			return valid_enemies.pick_random()

# ---------- health and xp ----------

func hurt(dmg: int) -> void:
	if is_dead:
		return
	var remaining = dmg
	if overshield > 0:
		var absorbed = min(overshield, remaining)
		overshield -= absorbed
		remaining -= absorbed
	hp = max(0, hp - remaining)
	print("Player HP: ", hp, "/", max_hp, " | Overshield: ", overshield, " | XP: ", xp)
	if hp <= 0:
		is_dead = true
		died.emit()

func heal(amount: int) -> void:
	if is_dead:
		return
	hp = min(max_hp, hp + amount)
	print("Player HP: ", hp, "/", max_hp, " | Overshield: ", overshield, " | XP: ", xp)

func gainXP(amount: int) -> void:
	xp += amount
	xp_gained.emit(amount)
	print("Player HP: ", hp, "/", max_hp, " | Overshield: ", overshield, " | XP: ", xp)

func is_valid_letter(letter: String) -> bool:
	return spell_types.has(letter) || spell_casting_area.has(letter) || spell_effect.has(letter) || spell_target_keys.has(letter) || spell_modifier_keys.has(letter)
