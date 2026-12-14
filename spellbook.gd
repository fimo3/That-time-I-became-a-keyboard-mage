
extends CanvasLayer

const MAX_LEN := 6

var unlocked_keys := {
	"Q": true, "W": true, "E": true, "R": true, "T": true, "5": true
}

var typed_spell: String = ""
var shift_held: bool = false
var current_tab: String = "ELEMENTS"
var selected_entry: Dictionary = {}

const COL_RED := "#8d5524"
const COL_BROWN := "#f1c27d"
const COL_GREEN := "#e0ac69"
const COL_GOLD := "#c68642"
const COL_LOCKED := "#ffdbac"

var book_font: Font
var book_theme: Theme

var elements_data: Array[Dictionary] = [
	{"key": "1", "name": "Magic Missile", "cat": "RED", "desc": "A missile made of magic! How unique and interesting that is!", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "ice, boulder"},
	{"key": "2", "name": "Earth", "cat": "RED", "desc": "Imagine you go outside and… Actually nevermind.", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "water"},
	{"key": "Q", "name": "Fire", "cat": "RED", "desc": "Flame conjured from your inner rage. It calls to kill.", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "aflame", "comb": "water, gas, boulder"},
	{"key": "W", "name": "Light", "cat": "RED", "desc": "Kind of like a torch but more magical, yk?", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "repair"},
	{"key": "A", "name": "Gas", "cat": "RED", "desc": "A state of matter, just like solid and liquid but less dense.", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "fire, wind, dark"},
	{"key": "S", "name": "Lightning", "cat": "RED", "desc": "The thing that happens when Zeus gets angry.", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "electrified", "comb": "crystal, metal, water"},
	{"key": "Z", "name": "Teleport", "cat": "RED", "desc": "Change positions but not quite like Einstein expected.", "dmg": "none", "cd": "Y - Y/lvl", "eff": "none", "comb": "none"},
	{"key": "X", "name": "Metal", "cat": "RED", "desc": "Material like Fe, Cu, Ag, Au", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "lightning"},
	{"key": "-", "name": "Repair", "cat": "RED", "desc": "Verb meaning to ‘fix something broken’", "dmg": "Heals X HP/min", "cd": "Y - Y/lvl", "eff": "none", "comb": "light, dark"},
	{"key": "=", "name": "Ice", "cat": "RED", "desc": "That thing that water turns into when it gets REAL cold", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "frost", "comb": "magic missile"},
	{"key": "[", "name": "Boulder", "cat": "RED", "desc": "Rock but make it larger than 25cm", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "fire, magic missile"},
	{"key": "]", "name": "Water", "cat": "RED", "desc": "H20", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "wet", "comb": "earth, fire, lighting, nature"},
	{"key": ";", "name": "Dark", "cat": "RED", "desc": "Kind of like an extinguished torch in a cave but more magical, yk?", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "repair, gas"},
	{"key": "'", "name": "Wind", "cat": "RED", "desc": "Moving air, germans create it by opening 2 windows", "dmg": "Pushes enemies back slightly", "cd": "Y - Y/lvl", "eff": "pushes back", "comb": "gas"},
	{"key": ".", "name": "Nature", "cat": "RED", "desc": "All of the green, brown and living stuff outside", "dmg": "Extra hit X% on nature tile", "cd": "Y - Y/lvl", "eff": "thorns", "comb": "water"},
	{"key": "/", "name": "Crystal", "cat": "RED", "desc": "That thing the cool guys and girls collect", "dmg": "X + X/lvl", "cd": "Y - Y/lvl", "eff": "none", "comb": "light"}
]

var combos_data: Array[Dictionary] = [
	{"key": "MM+ICE", "name": "Icicles", "cat": "RED", "desc": "Many little ice shards, deal less damage, but when the enemy dies, the left over icicles deal damage to the next enemy.", "dmg": "X + X/lvl + upgrades", "eff": "frost"},
	{"key": "MM+BLD", "name": "Normal missile", "cat": "RED", "desc": "You just throw those rocks real hard, somehow they make a small explosion on impact, deals damage in a small area.", "dmg": "X + X/lvl + upgrades", "eff": "none"},
	{"key": "ERT+WTR", "name": "Mud", "cat": "RED", "desc": "Slows enemies down in a small area by 80%.", "dmg": "X + X/lvl + upgrades", "eff": "wet"},
	{"key": "FIR+GAS", "name": "Explosion", "cat": "RED", "desc": "Deals damage in a large area.", "dmg": "X + X/lvl + upgrades", "eff": "aflame"},
	{"key": "BLD+FIR", "name": "Fireboulder", "cat": "RED", "desc": "Deals damage in a small area and applies the aflame effect.", "dmg": "X + X/lvl + upgrades", "eff": "aflame"},
	{"key": "FIR+WTR", "name": "Steam", "cat": "RED", "desc": "Works as gas but slows enemies inside by 15%.", "dmg": "Duration X + X/lvl + upgrades", "eff": "wet"},
	{"key": "LGT+RPR", "name": "Overshield", "cat": "RED", "desc": "Grants extra XP that does not regenerate once lost.", "dmg": "Overshield HP X + X/lvl", "eff": "none"},
	{"key": "CRY+LGT", "name": "Rays of shine", "cat": "RED", "desc": "Splits the light into 3 beams fired forward.", "dmg": "X + X/lvl + upgrades", "eff": "none"},
	{"key": "DRK+GAS", "name": "Poisonous gas", "cat": "RED", "desc": "Gas deals 2x damage but lasts 0.7x as much.", "dmg": "2x dmg / 0.7x dur", "eff": "poison"},
	{"key": "GAS+WND", "name": "Gas blanket", "cat": "RED", "desc": "Gas spreads 2x as fast.", "dmg": "2x spread speed", "eff": "none"},
	{"key": "LGTN+MTL", "name": "Shock", "cat": "RED", "desc": "Applies electrified effect to a single target.", "dmg": "X + X/lvl + upgrades", "eff": "electrified"},
	{"key": "LGTN+WTR", "name": "Shocking", "cat": "RED", "desc": "Applies electrified effect in a small area.", "dmg": "X + X/lvl + upgrades", "eff": "electrified"},
	{"key": "DRK+RPR", "name": "Sacrifice", "cat": "RED", "desc": "Take 10% of your max HP as damage, reset all cooldowns in exchange.", "dmg": "-10% max HP -> Reset CDs", "eff": "none"},
	{"key": "WTR+NAT", "name": "Growth", "cat": "RED", "desc": "Nature covers 1.5x the chosen surface area.", "dmg": "1.5x area", "eff": "wet + thorns"},
	{"key": "NAT+CRY", "name": "Crystalized", "cat": "RED", "desc": "Makes the enemy hit on this tile affected with crystalized 2 extra times for X% of initial damage.", "dmg": "2 extra hits (X%)", "eff": "thorns"}
]

var effects_data: Array[Dictionary] = [
	{"key": "3/4/ER/DF/CV", "name": "Areas (Square/Circle/Tri/Rect/Line)", "cat": "BROWN", "desc": "3: Квадрат | 4: Кръг | E: Триъгълник към нас | R: Триъгълник към враг | D/F: Правоъгълник | C/V: Линия.", "dmg": "Area shape", "eff": "5s base"},
	{"key": "9", "name": "Aflame", "cat": "BROWN", "desc": "Deals X damage every second, can kill target, gets removed if the target is wet.", "dmg": "X dmg/s + lvl + upgrades", "eff": "5s (removed by wet)"},
	{"key": "0", "name": "Poison", "cat": "BROWN", "desc": "Deals X% of the enemy's max HP every second, can't fully kill target.", "dmg": "% max HP/s + lvl + upgrades", "eff": "5s (non-lethal)"},
	{"key": "O", "name": "Random", "cat": "BROWN", "desc": "Casts a random effect from all the possible effects.", "dmg": "Random", "eff": "5s"},
	{"key": "P", "name": "Confusion", "cat": "BROWN", "desc": "Target may attack another enemy 3 times, dealing 300x the damage it deals to your castle.", "dmg": "300x castle dmg (3 hits)", "eff": "5s"},
	{"key": "K", "name": "Stunned", "cat": "BROWN", "desc": "Stuns the target for X seconds. Gets removed if the target is electrified.", "dmg": "None (Stun)", "eff": "Removed by electrified"},
	{"key": "L", "name": "Bleed", "cat": "BROWN", "desc": "Stacks up to 10 times; when fully stacked deals all remaining damage at once.", "dmg": "X dmg/s per stack (max 10)", "eff": "5s"},
	{"key": "M", "name": "Frost", "cat": "BROWN", "desc": "Slows enemies and stacks up to 3 times. Each stack slows more: 25% / 40% / 60%.", "dmg": "Slow 25/40/60%", "eff": "5s (3 stacks)"},
	{"key": ",", "name": "Plague", "cat": "BROWN", "desc": "Upon the death of the enemy, the status effect spreads to the closest ones.", "dmg": "X dmg/s + lvl + upgrades", "eff": "5s (spreads on death)"},
	{"key": "B+P+PLG", "name": "Death", "cat": "BROWN", "desc": "Triggered by having bleed, poison and plague applied at the same time. Instantly kills basic enemies after 5s.", "dmg": "100% max HP (basic)", "eff": "5s trigger"},
	{"key": "PASSIVE", "name": "Electrified / Wet / Thorns", "cat": "BROWN", "desc": "Electrified: +50% dmg from water (removed by stun). Wet: +50% dmg from electric (removed by aflame). Thorns: reapplies next spell's effects.", "dmg": "+50% / Reapply", "eff": "5s"}
]

var modifiers_data: Array[Dictionary] = [
	{"key": "5T / 6Y / 7U / 8I", "name": "Targets (First/Last/Strongest/Weakest)", "cat": "GREEN", "desc": "5T: target first enemy | 6Y: target last enemy | 7U: target strongest enemy | 8I: target weakest enemy.", "dmg": "Targeting", "eff": "Instant"},
	{"key": "G + B", "name": "Chain", "cat": "GREEN", "desc": "When an enemy dies, adjacent enemies take 60% of the damage dealt to the killed enemy.", "dmg": "60% splash on kill", "eff": "Cooldown Y"},
	{"key": "H + N", "name": "Multishot", "cat": "GREEN", "desc": "Fires the chosen spell 3 times at a chosen enemy. Each cast deals 30% of the damage it would have dealt otherwise.", "dmg": "3 hits x 30% dmg", "eff": "Cooldown Y"},
	{"key": "J + J", "name": "Delayed", "cat": "GREEN", "desc": "The spell casts a second time after 5 seconds.", "dmg": "2nd cast after 5s", "eff": "Cooldown Y"}
]

var list_container: VBoxContainer
var detail_rich: RichTextLabel
var spell_input_label: RichTextLabel
var shift_badge: Label

func _ready() -> void:
	book_font = load("res://Assets/NewRocker-Regular.ttf") as Font

	if book_font == null:
		push_error("Could not load NewRocker-Regular.ttf")
	else:
		book_theme = Theme.new()
		book_theme.default_font = book_font

	_build_book_ui()
	_switch_tab("ELEMENTS")
	_update_spell_bar()

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		shift_held = event.shift_pressed
		_update_shift_badge()

		if selected_entry.size() > 0:
			_render_detail(selected_entry)

		if not event.pressed or event.echo:
			return

		match event.keycode:
			KEY_BACKSPACE:
				if typed_spell.length() > 0:
					typed_spell = typed_spell.left(typed_spell.length() - 1)
				_update_spell_bar()
				return
			KEY_DELETE:
				typed_spell = ""
				_update_spell_bar()
				return
			KEY_SPACE, KEY_ENTER:
				if typed_spell.length() > 0:
					spell_input_label.text = "[color=%s][b]CASTED: %s[/b][/color] (cleared)" % [COL_GOLD, typed_spell]
					typed_spell = ""
				return

		var ch := _key_to_char(event.keycode)
		if ch != "" and unlocked_keys.get(ch, false) and typed_spell.length() < MAX_LEN:
			typed_spell += ch
			_update_spell_bar()

func _key_to_char(kc: int) -> String:
	if kc >= KEY_A and kc <= KEY_Z:
		return char(kc)
	if kc >= KEY_0 and kc <= KEY_9:
		return char(kc)
	match kc:
		KEY_MINUS: return "-"
		KEY_EQUAL: return "="
		KEY_BRACKETLEFT: return "["
		KEY_BRACKETRIGHT: return "]"
		KEY_SEMICOLON: return ";"
		KEY_APOSTROPHE: return "'"
		KEY_COMMA: return ","
		KEY_PERIOD: return "."
		KEY_SLASH: return "/"
	return ""

func _cat_color(cat: String) -> String:
	match cat:
		"RED": return COL_RED
		"BROWN": return COL_BROWN
		"GREEN": return COL_GREEN
		_: return "#FFFFFF"

func _build_book_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.08, 0.92)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.offset_left = 24
	root_vbox.offset_right = -24
	root_vbox.offset_top = 20
	root_vbox.offset_bottom = -20
	root_vbox.add_theme_constant_override("separation", 12)

	if book_theme != null:
		root_vbox.theme = book_theme

	add_child(root_vbox)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_vbox.add_child(top_bar)

	var title := Label.new()
	title.text = "QUIRT SPELLBOOK"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.95, 0.79, 0.42))
	top_bar.add_child(title)

	var tabs := [
		["ELEMENTS", "1. Elements (Red)"],
		["COMBOS", "2. Combinations"],
		["EFFECTS", "3. Effects & Area (Brown)"],
		["MODIFIERS", "4. Target & Mod (Green)"]
	]

	for t in tabs:
		var b := Button.new()
		b.text = t[1]
		b.custom_minimum_size = Vector2(0, 36)
		b.pressed.connect(_switch_tab.bind(t[0]))
		top_bar.add_child(b)

	shift_badge = Label.new()
	shift_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shift_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_bar.add_child(shift_badge)
	_update_shift_badge()

	var book_panel := PanelContainer.new()
	book_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.10, 0.08)
	style.border_color = Color(0.58, 0.43, 0.22)
	style.set_border_width_all(3)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)

	book_panel.add_theme_stylebox_override("panel", style)
	root_vbox.add_child(book_panel)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	book_panel.add_child(split)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	list_container = VBoxContainer.new()
	list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_container.add_theme_constant_override("separation", 6)
	scroll.add_child(list_container)

	split.add_child(VSeparator.new())

	detail_rich = RichTextLabel.new()
	detail_rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_rich.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_rich.bbcode_enabled = true
	detail_rich.add_theme_font_size_override("normal_font_size", 16)
	split.add_child(detail_rich)

	var bottom_panel := PanelContainer.new()
	bottom_panel.custom_minimum_size = Vector2(0, 56)
	root_vbox.add_child(bottom_panel)

	spell_input_label = RichTextLabel.new()
	spell_input_label.bbcode_enabled = true
	spell_input_label.add_theme_font_size_override("normal_font_size", 18)
	bottom_panel.add_child(spell_input_label)

func _switch_tab(tab_name: String) -> void:
	current_tab = tab_name

	for c in list_container.get_children():
		c.queue_free()

	var source: Array[Dictionary]

	match tab_name:
		"ELEMENTS": source = elements_data
		"COMBOS": source = combos_data
		"EFFECTS": source = effects_data
		"MODIFIERS": source = modifiers_data

	for item in source:
		var btn := Button.new()
		var is_unlocked := true

		if tab_name == "ELEMENTS":
			is_unlocked = unlocked_keys.get(item["key"], false)

		var prefix := "[%s] " % item["key"]

		if not is_unlocked:
			btn.text = prefix + item["name"] + " (LOCKED)"
			btn.modulate = Color(0.55, 0.55, 0.6)
		else:
			btn.text = prefix + item["name"]
			var hex := _cat_color(item["cat"])
			btn.add_theme_color_override("font_color", Color.from_string(hex, Color.WHITE))

		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 36)
		btn.pressed.connect(_on_entry_selected.bind(item))
		list_container.add_child(btn)

	if source.size() > 0:
		_on_entry_selected(source[0])

func _on_entry_selected(item: Dictionary) -> void:
	selected_entry = item
	_render_detail(item)

func _render_detail(item: Dictionary) -> void:
	var hex := _cat_color(item["cat"])
	var txt := "[color=%s][font_size=24][b]%s[/b][/font_size][/color]\n" % [hex, item["name"]]
	txt += "[b]Key / Combo:[/b] %s\n\n" % item["key"]
	txt += "[b]Description:[/b]\n%s\n" % item["desc"]

	if shift_held:
		txt += "\n[color=%s][b]=== SHIFT TOOLTIP ===[/b]\n" % COL_GOLD
		txt += "Damage / Scaling: %s\n" % item.get("dmg", "N/A")

		if item.has("cd"):
			txt += "Cooldown: %s\n" % item["cd"]

		txt += "Effects: %s\n" % item.get("eff", "none")

		if item.has("comb"):
			txt += "Combinations: %s\n" % item["comb"]

		txt += "[/color]"
	else:
		txt += "\n[color=#9E98A8](Hold SHIFT for detailed stats & combinations)[/color]"

	detail_rich.text = txt

func _update_shift_badge() -> void:
	if shift_badge == null:
		return

	if shift_held:
		shift_badge.text = "SHIFT: ACTIVE (Detailed Tooltip)"
		shift_badge.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
	else:
		shift_badge.text = "Hold SHIFT for stats"
		shift_badge.add_theme_color_override("font_color", Color(0.75, 0.72, 0.8))

func _update_spell_bar() -> void:
	if spell_input_label == null:
		return

	var colored_chars := ""

	for i in range(typed_spell.length()):
		var ch := typed_spell[i]
		var col := "#FFFFFF"

		if ch in ["1", "2", "Q", "W", "A", "S", "Z", "X", "-", "=", "[", "]", ";", "'", ".", "/"]:
			col = COL_RED
		elif ch in ["3", "4", "E", "R", "D", "F", "C", "V", "9", "0", "O", "P", "K", "L", "M", ","]:
			col = COL_BROWN
		elif ch in ["5", "T", "6", "Y", "7", "U", "8", "I", "G", "B", "H", "N", "J"]:
			col = COL_GREEN

		colored_chars += "[color=%s][b]%s[/b][/color] " % [col, ch]

	spell_input_label.text = "  Spell (%d/%d): %s  |  [Space/Enter] Cast  |  [Backspace] Del  |  [Delete] Clear" % [
		typed_spell.length(), MAX_LEN, colored_chars
	]
