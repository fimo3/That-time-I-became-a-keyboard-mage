extends Node

signal upgrades_offered(choices: Array[Dictionary])
signal upgrade_chosen

@export var xp_manager: Node

var hp_regen_per_second: float = 0.0
var spell_damage_bonus: Dictionary[String, float] = {}
var spell_cd_reduction: Dictionary[String, float] = {}
var spell_duration_bonus: Dictionary[String, float] = {}
var unlocked_spells: Array[String] = ["magic missile", "earth"]

var _locked_spells: Array[String] = [
	"fire", "light", "gas", "lightning", "teleport", "metal",
	"repair", "ice", "boulder", "water", "dark", "wind", "nature", "crystal"
]

const ALL_SPELLS: Array[String] = [
	"magic missile", "earth", "fire", "light", "gas", "lightning",
	"teleport", "metal", "repair", "ice", "boulder", "water",
	"dark", "wind", "nature", "crystal"
]

var _available_upgrades: Array[Dictionary] = [
	{"id": "unlock_spell", "type": "unlock_spell", "repeatable": false, "label": "Unlock New Spell: [SPELL]"},
	{"id": "dmg_1", "type": "spell_damage", "amount": 0.25, "repeatable": true, "label": "+25% Damage to [SPELL]"},
	{"id": "cd_1", "type": "spell_cd", "amount": 0.15, "repeatable": true, "label": "-15% Cooldown on [SPELL]"},
	{"id": "dur_1", "type": "spell_duration", "amount": 0.50, "repeatable": true, "label": "+50% Duration on [SPELL]"},
	{"id": "regen_1", "type": "hp_regen", "amount": 2.0, "repeatable": true, "label": "+2 HP Regen/sec"},
	{"id": "xp_1", "type": "xp_gain", "amount": 0.20, "repeatable": true, "label": "+20% XP Gain"}
]

var _current_choices: Array[Dictionary] = []
var _is_choosing_upgrade: bool = false
var _pending_rolls: int = 0


func _ready() -> void:
	# must keep running while the game is paused, or F1-F3 never arrive
	process_mode = Node.PROCESS_MODE_ALWAYS
	if xp_manager != null and xp_manager.has_signal("leveled_up"):
		xp_manager.leveled_up.connect(_on_leveled_up)


func is_choosing() -> bool:
	return _is_choosing_upgrade


func _on_leveled_up(_new_level: int) -> void:
	if _is_choosing_upgrade:
		_pending_rolls += 1 # level-ups during a choice are queued
	else:
		_roll_upgrades()


func _roll_upgrades() -> void:
	var pool: Array[Dictionary] = []
	for upgrade in _available_upgrades:
		if upgrade["type"] == "unlock_spell" and _locked_spells.is_empty():
			continue
		pool.append(upgrade.duplicate(true))
	if pool.is_empty():
		return

	pool.shuffle()
	_current_choices.clear()

	for i: int in range(min(3, pool.size())):
		var upgrade: Dictionary = pool[i]
		var type: String = upgrade["type"]

		if type == "unlock_spell":
			var new_spell: String = _locked_spells.pick_random()
			upgrade["target_spell"] = new_spell
			upgrade["display_text"] = upgrade["label"].replace("[SPELL]", new_spell.capitalize())
		elif type in ["spell_damage", "spell_cd", "spell_duration"]:
			# only upgrade spells the player actually has
			var spell: String = unlocked_spells.pick_random()
			upgrade["target_spell"] = spell
			upgrade["display_text"] = upgrade["label"].replace("[SPELL]", spell.capitalize())
		else:
			upgrade["display_text"] = upgrade["label"]

		_current_choices.append(upgrade)

	_is_choosing_upgrade = true
	upgrades_offered.emit(_current_choices)


func select_upgrade(choice_index: int) -> void:
	if not _is_choosing_upgrade:
		return
	if choice_index < 0 or choice_index >= _current_choices.size():
		return

	var chosen: Dictionary = _current_choices[choice_index]

	if not chosen["repeatable"]:
		for i: int in range(_available_upgrades.size()):
			if _available_upgrades[i]["id"] == chosen["id"]:
				_available_upgrades.remove_at(i)
				break

	_apply_upgrade_effect(chosen)
	_current_choices.clear()
	_is_choosing_upgrade = false
	upgrade_chosen.emit()

	if _pending_rolls > 0:
		_pending_rolls -= 1
		_roll_upgrades()


func _apply_upgrade_effect(upgrade: Dictionary) -> void:
	match upgrade["type"]:
		"unlock_spell":
			var spell: String = upgrade["target_spell"]
			_locked_spells.erase(spell)
			if spell not in unlocked_spells:
				unlocked_spells.append(spell)
		"spell_damage":
			var spell: String = upgrade["target_spell"]
			spell_damage_bonus[spell] = spell_damage_bonus.get(spell, 0.0) + float(upgrade["amount"])
		"spell_cd":
			var spell: String = upgrade["target_spell"]
			spell_cd_reduction[spell] = spell_cd_reduction.get(spell, 0.0) + float(upgrade["amount"])
		"spell_duration":
			var spell: String = upgrade["target_spell"]
			spell_duration_bonus[spell] = spell_duration_bonus.get(spell, 0.0) + float(upgrade["amount"])
		"hp_regen":
			hp_regen_per_second += float(upgrade["amount"])
		"xp_gain":
			if xp_manager != null:
				xp_manager.xp_gain_multiplier += float(upgrade["amount"])
	print("Upgrade chosen: ", upgrade["display_text"])


func _unhandled_input(event: InputEvent) -> void:
	if not _is_choosing_upgrade:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1: select_upgrade(0)
			KEY_F2: select_upgrade(1)
			KEY_F3: select_upgrade(2)
