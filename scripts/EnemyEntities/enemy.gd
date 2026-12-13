extends CharacterBody2D

signal died(xp)

const CHAIN_RATIO = 0.6
const CHAIN_RADIUS = 100.0
const HISTORY_INTERVAL = 0.1
const HISTORY_MAX = 40
const DARKNESS_DAMAGE_MULTIPLIER = 0.5

enum Effects {
	AFLAME,
	POISON,
	RANDOM,
	CONFUSION,
	STUNNED,
	BLEED,
	FROST,
	PLAGUE,
	DEATH,
	ELECTRIFIED,
	WET,
	THORNS,
	DARKNESS
}

enum DamageTypes {
	NORMAL,
	WATER,
	ELECTRIC
}

const STATUS_TINTS = {
	Effects.AFLAME: Color(1.0, 0.45, 0.25),
	Effects.POISON: Color(0.55, 1.0, 0.45),
	Effects.CONFUSION: Color(1.0, 0.6, 1.0),
	Effects.STUNNED: Color(0.65, 0.65, 0.65),
	Effects.BLEED: Color(0.9, 0.2, 0.2),
	Effects.FROST: Color(0.55, 0.8, 1.0),
	Effects.PLAGUE: Color(0.6, 0.7, 0.3),
	Effects.DEATH: Color(0.35, 0.2, 0.45),
	Effects.ELECTRIFIED: Color(1.0, 1.0, 0.35),
	Effects.WET: Color(0.45, 0.55, 1.0),
	Effects.THORNS: Color(0.45, 0.75, 0.3),
	Effects.DARKNESS: Color(0.3, 0.3, 0.4)
}

var effect = {
	"9": Effects.AFLAME,
	"0": Effects.POISON,
	"O": Effects.RANDOM,
	"P": Effects.CONFUSION,
	"K": Effects.STUNNED,
	"L": Effects.BLEED,
	"M": Effects.FROST,
	",": Effects.PLAGUE
}

var effect_data = {
	Effects.AFLAME: {"duration": 5.0, "damage": 20.0, "damage_per_level": 4.5 , "interval": 1.0, "max_stacks": 1},
	Effects.POISON: {"duration": 5.0, "percent": 5, "damage_per_level": 4.5, "interval": 0.2, "max_stacks": 1},
	Effects.CONFUSION: {"duration": 5.0, "max_stacks": 1, "max_radius": 200.0, "growth": 50.0, "attack_interval": 1.0, "attacks": 15, "damage_multiplier": 300.0},
	Effects.STUNNED: {"duration": 5.0, "max_stacks": 3},
	Effects.BLEED: {"duration": 8.0, "damage": 15.0, "damage_per_level": 8.0, "interval": 0.5, "max_stacks": 18},
	Effects.FROST: {"duration": 7.0, "max_stacks": 3},
	Effects.PLAGUE: {"duration": 5.0, "damage": 2.0, "damage_per_level": 5, "interval": 0.7, "max_stacks": 1, "radius": 300.0, "spread_targets": 9},
	Effects.DEATH: {"duration": 5.0, "max_stacks": 1},
	Effects.ELECTRIFIED: {"duration": 5.0, "max_stacks": 1},
	Effects.WET: {"duration": 10.0, "max_stacks": 1},
	Effects.THORNS: {"duration": 10.0, "max_stacks": 1},
	Effects.DARKNESS: {"duration": 15.0, "max_stacks": 1}
}

@export var type := "Goblin"
@export var hp := 100
@export var max_hp := 100
@export var damage := 15
@export var speed := 23.0
@export var speed_bonus_scale := 1.2
@export var xp := 10
@export var level := 1
@export var damage_upgrade := 1.1
@export var is_basic := true
@export var effectStack: Dictionary[int, int] = {}
@export var effects: Array[int] = []
@export var immunity: Array[int] = []
@export var direction := Vector2(1, 0)
@export var attack_range := 30.0
@export var attack_interval := 1.5

var animated_sprite: AnimatedSprite2D

var active_effects = {}
var current_speed = 23.0
var can_move = true
var can_act = true
var confused_target: Node2D
var confusion_radius = 1.2
var is_dead = false
var slow_multiplier = 1.2
var slow_time = 1
var chain_pending = 1
var attack_timer = 1
var in_attack_range = false
var position_history = []
var history_timer = 1
var current_tint = Color.WHITE

func add_speed_bonus(amount) -> void:
	speed += float(amount) * speed_bonus_scale
	current_speed = speed

func find_sprite() -> AnimatedSprite2D:
	for child in get_children():
		if child is AnimatedSprite2D:
			return child
	return null

func play_anim(suffix: String) -> void:
	if animated_sprite == null || animated_sprite.sprite_frames == null:
		return

	var wanted = (type + "_" + suffix).to_lower()
	var anim_name = ""
	for candidate in animated_sprite.sprite_frames.get_animation_names():
		if String(candidate).to_lower() == wanted:
			anim_name = candidate
			break

	if anim_name == "":
		return

	if animated_sprite.animation != anim_name || !animated_sprite.is_playing():
		animated_sprite.play(anim_name)

func update_status_tint() -> void:
	if animated_sprite == null:
		return

	var total = Vector3.ZERO
	var count = 0
	for curr_effect in effects:
		if STATUS_TINTS.has(curr_effect):
			var c: Color = STATUS_TINTS[curr_effect]
			total += Vector3(c.r, c.g, c.b)
			count += 1

	var tint = Color.WHITE
	if count > 0:
		total /= count
		tint = Color(total.x, total.y, total.z)

	if tint != current_tint:
		current_tint = tint
		animated_sprite.modulate = tint

func effect_duration(curr_effect: int) -> float:
	var base = effect_data[curr_effect]["duration"]
	var manager = get_tree().get_first_node_in_group("upgrade_manager")
	if manager == null:
		return base
	var bonus = manager.effect_duration_bonus.get(getEffectName(curr_effect).to_lower(), 0.0)
	return base * (1.0 + bonus)

func hurt(dmg: int, damage_type: int = DamageTypes.NORMAL) -> void:
	if is_dead:
		return
	var final_damage = float(dmg)
	if damage_type == DamageTypes.WATER && Effects.ELECTRIFIED in effects:
		final_damage *= 1.5

	if damage_type == DamageTypes.ELECTRIC && Effects.WET in effects:
		final_damage *= 1.5
	print("Enemy ID: ", get_instance_id(),
	" | HP before: ", hp,
	" | Damage received: ", final_damage,
	" | Time: ", Time.get_ticks_msec())

	hp = max(0, hp - roundi(final_damage))

	print("HP after: ", hp)
	printStatus()
	if hp <= 0:
		is_dead = true
		spreadPlague()
		chainDamage()
		died.emit(xp)
		queue_free()

func receiveSpell(dmg: int, spell_effects: Array, damage_type: String = "normal", opts: Dictionary = {}) -> void:
	if is_dead:
		return
	var damage_type_id = DamageTypes.NORMAL
	if damage_type == "water":
		damage_type_id = DamageTypes.WATER
	elif damage_type == "electric":
		damage_type_id = DamageTypes.ELECTRIC

	var effects_to_apply = spell_effects.duplicate()

	if Effects.THORNS in effects:
		removeEffect(Effects.THORNS)
		effects_to_apply.append_array(spell_effects.duplicate())

	if opts.get("chain", false):
		chain_pending = dmg

	hurt(dmg, damage_type_id)

	if is_dead:
		return

	applyEchoes(dmg, damage_type_id, opts.get("source", null))

	if is_dead:
		return

	for fx in effects_to_apply:
		match fx:
			"aflame":
				applyEffect(Effects.AFLAME)
			"poison":
				applyEffect(Effects.POISON)
			"random":
				applyEffect(Effects.RANDOM)
			"confusion":
				applyEffect(Effects.CONFUSION)
			"stunned":
				applyEffect(Effects.STUNNED)
			"bleed":
				applyEffect(Effects.BLEED)
			"frost":
				applyEffect(Effects.FROST)
			"plague":
				applyEffect(Effects.PLAGUE)
			"death":
				applyEffect(Effects.DEATH)
			"electrified":
				applyEffect(Effects.ELECTRIFIED)
			"wet":
				applyEffect(Effects.WET)
			"thorns":
				applyEffect(Effects.THORNS)
			"darkness":
				applyEffect(Effects.DARKNESS)

		if is_dead:
			return

	printStatus()

func applyEchoes(dmg: int, damage_type_id: int, source) -> void:
	if dmg <= 0:
		return

	for zone in get_tree().get_nodes_in_group("echo_zones"):
		if !is_instance_valid(zone) || zone == source:
			continue
		if !zone.contains_point(global_position):
			continue

		for i in range(zone.echo_hits):
			hurt(roundi(dmg * zone.echo_multiplier), damage_type_id)
			if is_dead:
				return

func applyEffect(curr_effect: int, can_spread: bool = true) -> void:
	if is_dead:
		return

	if curr_effect == Effects.RANDOM:
		var possible = [
			Effects.AFLAME,
			Effects.POISON,
			Effects.CONFUSION,
			Effects.STUNNED,
			Effects.BLEED,
			Effects.FROST,
			Effects.PLAGUE,
			Effects.ELECTRIFIED,
			Effects.WET,
			Effects.THORNS,
			Effects.DARKNESS
		]

		var available = []

		for e in possible:
			if e not in immunity:
				available.append(e)

		if available.is_empty():
			return

		applyEffect(available.pick_random())
		return
	if curr_effect in immunity:
		return
	if !effect_data.has(curr_effect):
		return
	if curr_effect == Effects.DEATH && !is_basic:
		return
	if curr_effect == Effects.AFLAME && Effects.WET in effects:
		removeEffect(Effects.WET)
	if curr_effect == Effects.WET && Effects.AFLAME in effects:
		removeEffect(Effects.AFLAME)
	if curr_effect == Effects.STUNNED && Effects.ELECTRIFIED in effects:
		removeEffect(Effects.ELECTRIFIED)
	if curr_effect == Effects.ELECTRIFIED && Effects.STUNNED in effects:
		removeEffect(Effects.STUNNED)
	if curr_effect in effects && active_effects.has(curr_effect):
		active_effects[curr_effect]["time_left"] = effect_duration(curr_effect)
		if curr_effect == Effects.BLEED || curr_effect == Effects.FROST:
			var max_stacks = effect_data[curr_effect]["max_stacks"]
			if effectStack.get(curr_effect, 1) < max_stacks:
				effectStack[curr_effect] = effectStack.get(curr_effect, 1) + 1
				active_effects[curr_effect]["stacks"] += 1
				if curr_effect == Effects.BLEED && effectStack[curr_effect] >= max_stacks:
					burstBleed()
					return
		checkDeath()
		printStatus()
		return
	var data = effect_data[curr_effect].duplicate(true)
	data["time_left"] = effect_duration(curr_effect)
	data["tick_timer"] = data.get("interval", 0.0)
	data["stacks"] = 1
	data["can_spread"] = can_spread
	data["current_radius"] = 0.0
	data["attack_timer"] = 0.0
	data["attacks_left"] = data.get("attacks", 0)
	active_effects[curr_effect] = data
	if curr_effect not in effects:
		effects.append(curr_effect)
	effectStack[curr_effect] = 1
	if curr_effect == Effects.CONFUSION:
		confusion_radius = 0.0
		confused_target = null
	checkDeath()
	printStatus()

func burstBleed() -> void:
	if !active_effects.has(Effects.BLEED):
		return
	var data = active_effects[Effects.BLEED]
	var remaining_ticks = max(0.0, data["time_left"]) / data["interval"]
	var burst = getEffectDamage(Effects.BLEED) * data["stacks"] * remaining_ticks
	removeEffect(Effects.BLEED)
	hurt(roundi(burst))

func removeEffect(curr_effect: int) -> void:
	if curr_effect not in effects:
		return
	effects.erase(curr_effect)
	effectStack.erase(curr_effect)
	active_effects.erase(curr_effect)
	if curr_effect == Effects.CONFUSION:
		confused_target = null
		confusion_radius = 0.0
	printStatus()

func checkDeath() -> void:
	if Effects.DEATH in effects || !is_basic:
		return
	if Effects.POISON in effects && Effects.BLEED in effects && Effects.PLAGUE in effects:
		var data = effect_data[Effects.DEATH].duplicate(true)
		data["time_left"] = data["duration"]
		data["stacks"] = 1
		active_effects[Effects.DEATH] = data
		effects.append(Effects.DEATH)
		effectStack[Effects.DEATH] = 1

func getEffectDamage(curr_effect: int) -> float:
	var data = effect_data[curr_effect]
	return data.get("damage", 0.0) + (level - 1) * data.get("damage_per_level", 0.0) + damage_upgrade

func updateEffects(delta: float) -> void:
	for curr_effect in active_effects.keys():
		if !active_effects.has(curr_effect):
			continue
		var data = active_effects[curr_effect]
		data["time_left"] -= delta
		if curr_effect in [Effects.AFLAME, Effects.POISON, Effects.PLAGUE, Effects.BLEED]:
			data["tick_timer"] -= delta
			while data["tick_timer"] <= 0.0:
				data["tick_timer"] += data["interval"]
				if curr_effect == Effects.POISON:
					var poison_damage = max_hp * data["percent"] + (level - 1) * data["damage_per_level"] + damage_upgrade
					hp = max(1, hp - roundi(poison_damage))
					printStatus()
				elif curr_effect == Effects.BLEED:
					hurt(roundi(getEffectDamage(curr_effect) * data["stacks"]))
				else:
					hurt(roundi(getEffectDamage(curr_effect)))
				if is_dead:
					return
		if curr_effect == Effects.CONFUSION:
			data["current_radius"] = min(data["current_radius"] + data["growth"] * delta, data["max_radius"])
			confusion_radius = data["current_radius"]
			confused_target = getNearestEnemy(confusion_radius)
			data["attack_timer"] -= delta
			if is_instance_valid(confused_target) && data["attack_timer"] <= 0.0:
				confused_target.hurt(roundi(damage * data["damage_multiplier"]))
				data["attacks_left"] -= 1
				data["attack_timer"] = data["attack_interval"]
				if data["attacks_left"] <= 0:
					removeEffect(curr_effect)
					continue
		if curr_effect == Effects.DEATH && data["time_left"] <= 0.0:
			if is_basic:
				hurt(hp)
				return
			else:
				removeEffect(curr_effect)
				continue
		if data["time_left"] <= 0.0:
			removeEffect(curr_effect)
			continue
		active_effects[curr_effect] = data

func getNearestEnemy(radius: float) -> Node2D:
	var nearest: Node2D
	var nearest_distance = radius
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == self || !is_instance_valid(enemy):
			continue
		if !enemy is Node2D:
			continue
		if enemy.is_dead:
			continue
		var dist = global_position.distance_to(enemy.global_position)
		if dist < nearest_distance:
			nearest = enemy
			nearest_distance = dist
	return nearest

func spreadPlague() -> void:
	if !active_effects.has(Effects.PLAGUE):
		return
	var data = active_effects[Effects.PLAGUE]
	if !data["can_spread"]:
		return
	var nearby_enemies = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == self || !is_instance_valid(enemy):
			continue
		if !enemy is Node2D:
			continue
		if enemy.is_dead:
			continue
		var distance = global_position.distance_to(enemy.global_position)
		if distance <= data["radius"]:
			nearby_enemies.append({"enemy": enemy, "distance": distance})
	nearby_enemies.sort_custom(func(a, b): return a["distance"] < b["distance"])
	var count = min(data["spread_targets"], nearby_enemies.size())
	for i in range(count):
		var enemy = nearby_enemies[i]["enemy"]
		if is_instance_valid(enemy):
			enemy.applyEffect(Effects.PLAGUE, false)

func chainDamage() -> void:
	if chain_pending <= 0:
		return
	var amount = roundi(chain_pending * CHAIN_RATIO)
	if amount <= 0:
		return
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == self || !is_instance_valid(enemy):
			continue
		if enemy.is_dead:
			continue
		if global_position.distance_to(enemy.global_position) <= CHAIN_RADIUS:
			enemy.receiveSpell(amount, [], "normal", {"chain": true})

func applySlow(amount: float, duration: float) -> void:
	slow_multiplier = min(slow_multiplier, 1.0 - amount)
	slow_time = max(slow_time, duration)

func pushBack(seconds: float = 3.0) -> void:
	if is_dead || position_history.is_empty():
		return
	var steps = roundi(seconds / HISTORY_INTERVAL)
	var index = max(0, position_history.size() - steps)
	global_position = position_history[index]
	position_history = [global_position]

func teleportTo(new_position: Vector2) -> void:
	if is_dead:
		return

	global_position = new_position
	position_history.clear()

func getEffectName(curr_effect: int) -> String:
	match curr_effect:
		Effects.AFLAME: return "Aflame"
		Effects.POISON: return "Poison"
		Effects.RANDOM: return "Random"
		Effects.CONFUSION: return "Confusion"
		Effects.STUNNED: return "Stunned"
		Effects.BLEED: return "Bleed"
		Effects.FROST: return "Frost"
		Effects.PLAGUE: return "Plague"
		Effects.DEATH: return "Death"
		Effects.ELECTRIFIED: return "Electrified"
		Effects.WET: return "Wet"
		Effects.THORNS: return "Thorns"
		Effects.DARKNESS: return "Darkness"

	return "Unknown"

func printStatus() -> void:
	var names = []
	for curr_effect in effects:
		var effect_name = getEffectName(curr_effect)
		if effectStack.get(curr_effect, 1) > 1:
			effect_name += " x" + str(effectStack[curr_effect])
		names.append(effect_name)
	var status = ", ".join(names)
	if status == "":
		status = "None"
	print("HP: ", hp, "/", max_hp, " | Effects: ", status)

func getPlayer() -> Node:
	var player = get_tree().get_first_node_in_group("player")
	if !is_instance_valid(player):
		return null
	if "is_dead" in player && player.is_dead:
		return null
	return player

func _ready() -> void:
	add_to_group("enemies")
	animated_sprite = find_sprite()
	var manager = get_tree().get_first_node_in_group("upgrade_manager")
	if manager != null:
		max_hp = max(1, roundi(max_hp * manager.enemy_hp_multiplier))
	current_speed = speed
	hp = min(hp, max_hp)
	play_anim("Walk")
	var player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player) && player.has_method("gainXP") && !died.is_connected(player.gainXP):
		died.connect(player.gainXP)
	printStatus()

func _process(delta: float) -> void:
	if is_dead:
		return
	updateEffects(delta)
	if is_dead:
		return
	update_status_tint()
	can_act = Effects.STUNNED not in effects
	can_move = can_act
	current_speed = speed
	if Effects.FROST in effects:
		match effectStack.get(Effects.FROST, 1):
			1:
				current_speed *= 0.75
			2:
				current_speed *= 0.60
			3:
				current_speed *= 0.40
	if slow_time > 0.0:
		slow_time -= delta
		current_speed *= slow_multiplier
	else:
		slow_multiplier = 1.0
	history_timer += delta
	if history_timer >= HISTORY_INTERVAL:
		history_timer -= HISTORY_INTERVAL
		position_history.append(global_position)
		if position_history.size() > HISTORY_MAX:
			position_history.pop_front()

	var reach = attack_range * absf(global_scale.x)
	var player = getPlayer()
	in_attack_range = player != null && absf(global_position.x - player.global_position.x) <= reach
	if in_attack_range && can_act && Effects.CONFUSION not in effects:
		attack_timer -= delta
		play_anim("Attack")
		if attack_timer <= 0.0:
			attack_timer = attack_interval
			if player.has_method("hurt"):
				var hit_damage = damage
				if Effects.DARKNESS in effects:
					hit_damage = roundi(damage * DARKNESS_DAMAGE_MULTIPLIER)
				player.hurt(hit_damage)
	else:
		play_anim("Walk")

func _physics_process(_delta: float) -> void:
	if !can_move || in_attack_range:
		velocity = Vector2.ZERO
	else:
		velocity = current_speed * direction

	move_and_slide()
