extends Node

signal upgrades_offered(choices: Array[Dictionary])
signal upgrade_chosen

@export var xp_manager: Node

const KEY_NAMES = {
	"1": "magic missile", "2": "earth", "Q": "fire", "W": "light", "A": "gas", "S": "lightning",
	"Z": "teleport", "X": "metal", "-": "repair", "=": "ice", "[": "boulder", "]": "water",
	";": "dark", "'": "wind", ".": "nature", "/": "crystal",
	"3": "square", "4": "circle", "E": "triangle left", "R": "triangle right",
	"D": "rectangle long", "F": "rectangle tall", "C": "line x", "V": "line y",
	"9": "aflame", "0": "poison", "O": "random", "P": "confusion",
	"K": "stunned", "L": "bleed", "M": "frost", ",": "plague",
	"5": "target first enemy", "T": "target first enemy",
	"6": "target last enemy", "Y": "target last enemy",
	"7": "target strongest enemy", "U": "target strongest enemy",
	"8": "target weakest enemy", "I": "target weakest enemy",
	"G": "chain", "B": "chain", "H": "multishot", "N": "multishot", "J": "delayed"
}

const SPELL_KEYS: Array[String] = ["1", "2", "Q", "W", "A", "S", "Z", "X", "-", "=", "[", "]", ";", "'", ".", "/"]
const DURATION_EFFECTS: Array[String] = ["aflame", "poison", "confusion", "stunned", "bleed", "frost", "plague", "electrified", "wet", "thorns"]
const MIN_ENEMY_HP_MULTIPLIER = 1.3

var unlocked_keys: Array[String] = ["Q", "W", "E", "R", "T", "5"]
var hp_regen_per_minute: float = 0.0
var enemy_hp_multiplier: float = 1.5
var spell_damage_bonus: Dictionary[String, float] = {}
var spell_cd_reduction: Dictionary[String, float] = {}
var effect_duration_bonus: Dictionary[String, float] = {}

var _templates: Array[Dictionary] = [
	{"type": "unlock_key", "label": "Unlock key"},
	{"type": "key_damage", "amount": 0.25, "label": "+25% damage to [TARGET]"},
	{"type": "key_cd", "amount": 0.15, "label": "-15% cooldown on [TARGET]"},
	{"type": "effect_duration", "amount": 0.5, "label": "+50% duration of [TARGET]"},
	{"type": "hp_regen", "amount": 12.0, "label": "+12 HP regen/min"},
	{"type": "xp_gain", "amount": 0.2, "label": "+20% XP gain"},
	{"type": "enemy_hp", "amount": 0.1, "label": "-10% enemy HP"}
]

var _current_choices: Array[Dictionary] = []
var _is_choosing_upgrade: bool = false
var _pending_rolls: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("upgrade_manager")
	if xp_manager != null and xp_manager.has_signal("leveled_up"):
		xp_manager.leveled_up.connect(_on_leveled_up)


func is_choosing() -> bool:
	return _is_choosing_upgrade


func is_key_unlocked(key: String) -> bool:
	return key in unlocked_keys


func locked_keys() -> Array[String]:
	var result: Array[String] = []
	for key in KEY_NAMES:
		if key not in unlocked_keys:
			result.append(key)
	return result


func unlocked_spell_names() -> Array[String]:
	var result: Array[String] = []
	for key in SPELL_KEYS:
		if key in unlocked_keys:
			result.append(KEY_NAMES[key])
	return result


func _on_leveled_up(_new_level: int) -> void:
	if _is_choosing_upgrade:
		_pending_rolls += 1
	else:
		_roll_upgrades()


func _roll_upgrades() -> void:
	var pool: Array[Dictionary] = []
	for template in _templates:
		pool.append(template.duplicate(true))
	pool.shuffle()

	_current_choices.clear()
	var used_keys: Array[String] = []

	for upgrade in pool:
		if _current_choices.size() >= 3:
			break
		if _fill_target(upgrade, used_keys):
			_current_choices.append(upgrade)

	if _current_choices.is_empty():
		return

	_is_choosing_upgrade = true
	upgrades_offered.emit(_current_choices)


func _fill_target(upgrade: Dictionary, used_keys: Array[String]) -> bool:
	match upgrade["type"]:
		"unlock_key":
			var options: Array = locked_keys().filter(func(k): return k not in used_keys)
			if options.is_empty():
				return false
			var key: String = options.pick_random()
			used_keys.append(key)
			upgrade["target"] = key
			upgrade["display_text"] = "Unlock key %s (%s)" % [key, KEY_NAMES[key]]
		"key_damage", "key_cd":
			var names := unlocked_spell_names()
			if names.is_empty():
				return false
			var spell_name: String = names.pick_random()
			upgrade["target"] = spell_name
			upgrade["display_text"] = upgrade["label"].replace("[TARGET]", spell_name.capitalize())
		"effect_duration":
			var effect_name: String = DURATION_EFFECTS.pick_random()
			upgrade["target"] = effect_name
			upgrade["display_text"] = upgrade["label"].replace("[TARGET]", effect_name.capitalize())
		_:
			upgrade["display_text"] = upgrade["label"]
	return true


func select_upgrade(choice_index: int) -> void:
	if not _is_choosing_upgrade:
		return
	if choice_index < 0 or choice_index >= _current_choices.size():
		return

	_apply_upgrade_effect(_current_choices[choice_index])
	_current_choices.clear()
	_is_choosing_upgrade = false
	upgrade_chosen.emit()

	if _pending_rolls > 0:
		_pending_rolls -= 1
		_roll_upgrades()


func _apply_upgrade_effect(upgrade: Dictionary) -> void:
	match upgrade["type"]:
		"unlock_key":
			var key: String = upgrade["target"]
			if key not in unlocked_keys:
				unlocked_keys.append(key)
		"key_damage":
			var spell_name: String = upgrade["target"]
			spell_damage_bonus[spell_name] = spell_damage_bonus.get(spell_name, 0.0) + float(upgrade["amount"])
		"key_cd":
			var spell_name: String = upgrade["target"]
			spell_cd_reduction[spell_name] = spell_cd_reduction.get(spell_name, 0.0) + float(upgrade["amount"])
		"effect_duration":
			var effect_name: String = upgrade["target"]
			effect_duration_bonus[effect_name] = effect_duration_bonus.get(effect_name, 0.0) + float(upgrade["amount"])
		"hp_regen":
			hp_regen_per_minute += float(upgrade["amount"])
		"xp_gain":
			if xp_manager != null:
				xp_manager.xp_gain_multiplier += float(upgrade["amount"])
		"enemy_hp":
			enemy_hp_multiplier = max(MIN_ENEMY_HP_MULTIPLIER, enemy_hp_multiplier - float(upgrade["amount"]))
	print("Upgrade chosen: ", upgrade["display_text"])


func _unhandled_input(event: InputEvent) -> void:
	if not _is_choosing_upgrade:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1: select_upgrade(0)
			KEY_F2: select_upgrade(1)
			KEY_F3: select_upgrade(2)
