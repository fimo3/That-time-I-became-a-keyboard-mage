extends Area2D

@export var speed = 500.0
@export var lifetime = 5.0
@export var default_impact_size = 64.0
@export var hit_radius = 24.0 # distance check, works even if collision layers are wrong

# animations that don't follow the automatic naming (spell name -> your animation name)
const ANIM_ALIASES = {
	"shootMagicMissile": "shootMagicMissle",
}

@onready var sprite = $AnimatedSprite2D

var spell_data = {}
var damage = 10.0
var spell_effects = []
var target: Node2D
var target_position = Vector2.ZERO
var direction = Vector2.RIGHT
var damage_type = "normal"
var already_hit = []
var pierce_left = 1
var homing = true
var chain = false
var pushback = 0.0
var age = 0.0
var shoot_anim = ""
var pending_name = ""
var area_scene: PackedScene = null
var area_on_hit = false
var area_spawned = false

func setup(data: Dictionary, spell_damage: float, effects: Array, target_node: Node2D, target_pos: Vector2, angle_offset: float = 0.0) -> void:
	spell_data = data.duplicate(true)
	damage = spell_damage
	spell_effects = effects.duplicate()
	target = target_node
	target_position = target_pos
	damage_type = data.get("damage_type", "normal")
	pierce_left = data.get("pierce", 1)
	homing = data.get("homing", true)
	chain = data.get("modifier", "") == "chain"
	pushback = data.get("pushback", 0.0)

	# area spells, and any spell with an area key, spawn an area where they hit
	var has_areas = not data.get("areas", []).is_empty()
	area_on_hit = area_scene != null and (data.get("delivery", "projectile") == "area" or has_areas)
	if area_on_hit:
		pushback = 0.0 # the area applies the pushback instead

	direction = global_position.direction_to(target_position).rotated(angle_offset)
	if direction == Vector2.ZERO:
		direction = Vector2.RIGHT
	rotation = direction.angle()

	var spell_name = data.get("name", data.get("spell_name", ""))
	if is_node_ready():
		shoot_anim = find_shoot_anim(spell_name)
		play_shoot()
	else:
		pending_name = spell_name

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if pending_name != "":
		shoot_anim = find_shoot_anim(pending_name)
	play_shoot()

# "magic missile" -> "shootMagicMissile", "fire" -> "shootFire"
func shoot_anim_name(spell_name: String) -> String:
	var result = "shoot"
	for word in spell_name.split(" "):
		result += word.capitalize()
	return result

# "fire+light" -> tries shootFireLight, then shootFire, then shootLight
func find_shoot_anim(spell_name: String) -> String:
	if spell_name == "" or sprite == null or sprite.sprite_frames == null:
		return ""

	var candidates = []
	candidates.append(shoot_anim_name(spell_name.replace("+", " ")))
	for part in spell_name.split("+"):
		var trimmed = part.strip_edges()
		if trimmed != "":
			candidates.append(shoot_anim_name(trimmed))

	for anim in candidates:
		if sprite.sprite_frames.has_animation(anim):
			return anim
		var alias = ANIM_ALIASES.get(anim, "")
		if alias != "" and sprite.sprite_frames.has_animation(alias):
			return alias

	push_warning("No shoot animation found for: '" + spell_name + "'")
	return ""

func play_shoot() -> void:
	if sprite == null or sprite.sprite_frames == null or shoot_anim == "":
		return
	sprite.play(shoot_anim)

func _physics_process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
		return
	if homing:
		if not is_instance_valid(target) or target.is_dead or target in already_hit:
			target = get_next_target()
		if is_instance_valid(target):
			target_position = target.global_position
			direction = global_position.direction_to(target_position)
	global_position += direction * speed * delta
	rotation = direction.angle()
	check_proximity_hits()

# guarantees a hit when the projectile reaches an enemy, whatever the collision layers are
func check_proximity_hits() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_queued_for_deletion():
			return
		if not is_instance_valid(enemy) or enemy.is_dead or enemy in already_hit:
			continue
		var reach = hit_radius * max(1.0, absf(enemy.global_scale.x))
		if global_position.distance_to(enemy.global_position) <= reach:
			hit_target(enemy)

func _on_body_entered(body: Node2D) -> void:
	hit_target(body)

func _on_area_entered(area: Area2D) -> void:
	hit_target(area)

func hit_target(hit: Node2D) -> void:
	if is_queued_for_deletion():
		return
	if not hit.is_in_group("enemies") or hit in already_hit or hit.is_dead:
		return
	already_hit.append(hit)
	var hit_pos = hit.global_position
	var hit_id = hit.get_instance_id()
	hit_enemy(hit)
	if area_on_hit:
		if not area_spawned:
			area_spawned = true
			call_deferred("spawn_hit_area", hit_pos, hit_id)
	else:
		impact_burst(hit)
	pierce_left -= 1
	if pierce_left <= 0:
		queue_free()

func spawn_hit_area(pos: Vector2, hit_id: int) -> void:
	var area_data = spell_data.duplicate(true)
	if area_data.get("delivery", "projectile") != "area":
		# projectile spell with an area key: a one-tick burst around the hit
		var explosion_size = area_data.get("explosion_radius", 0.0)
		area_data["radius"] = explosion_size if explosion_size > 0.0 else default_impact_size
		area_data["duration"] = 0.2
		area_data["skip_enemy_id"] = hit_id # the projectile already damaged this enemy
	var area = area_scene.instantiate()
	get_tree().current_scene.add_child(area)
	area.global_position = pos
	area.setup(area_data, damage, spell_effects)

func hit_enemy(enemy: Node2D) -> void:
	enemy.receiveSpell(roundi(damage), spell_effects, damage_type, {"chain": chain})
	if pushback > 0.0 and is_instance_valid(enemy) and not enemy.is_dead:
		enemy.pushBack(pushback)

func impact_burst(primary: Node2D) -> void:
	var shapes = spell_data.get("areas", [])
	var explosion_size = spell_data.get("explosion_radius", 0.0)
	if shapes.is_empty() and explosion_size <= 0.0:
		return # plain single shot

	if shapes.is_empty():
		shapes = ["circle"] # explosion with no area selected

	var burst_size = explosion_size if explosion_size > 0.0 else default_impact_size
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy == primary or enemy in already_hit or enemy.is_dead:
			continue
		if SpellShapes.contains_any(shapes, enemy.global_position - global_position, burst_size):
			hit_enemy(enemy)

func get_next_target() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance = INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.is_dead or enemy in already_hit:
			continue
		var distance = global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest
