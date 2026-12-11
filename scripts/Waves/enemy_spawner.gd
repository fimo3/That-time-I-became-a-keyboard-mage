extends Node
signal enemy_escaped

# ENEMY SETTINGS
@export_group("Enemy Scenes")
@export var enemy_scene: PackedScene = preload("res://enemy.tscn")
@export var miniboss_scene: PackedScene = preload("res://enemy.tscn")
@export var boss_scene: PackedScene = preload("res://enemy.tscn")

@export_group("Enemy Sizes")
@export var enemy_scale: Vector2 = Vector2(1.0, 1.0)
@export var miniboss_scale: Vector2 = Vector2(2.0, 2.0)
@export var boss_scale: Vector2 = Vector2(4.0, 4.0)

@export var spawn_width: float = -50.0


# REFERENCES
@onready var wave_manager = get_parent().get_node("WaveManager")


# ENEMY TRACKING
var spawned_enemies: Array[CharacterBody2D] = []
var last_special_wave_spawned: int = -1

# INITIALIZATION

func _ready() -> void:
	wave_manager.enemy_spawn_requested.connect(_on_enemy_spawn_requested)


# ENEMY SPAWNING

func _on_enemy_spawn_requested(
	wave_number: int,
	speed_bonus: int,
	is_boss_wave: bool,
	is_miniboss_wave: bool
) -> void:

	# Always spawn a regular enemy 
	spawn_regular_enemy(speed_bonus)

	# Spawn only one special enemy per special wave
	if wave_number != last_special_wave_spawned:

		if is_boss_wave:
			spawn_special_enemy("boss", speed_bonus)
			last_special_wave_spawned = wave_number

		elif is_miniboss_wave:
			spawn_special_enemy("miniboss", speed_bonus)
			last_special_wave_spawned = wave_number


# REGULAR ENEMY

func spawn_regular_enemy(speed_bonus: int) -> void:
	var enemy = enemy_scene.instantiate()

	get_parent().add_child(enemy)
	enemy.add_speed_bonus(speed_bonus)
	spawned_enemies.append(enemy)

	enemy.scale = enemy_scale

	var screen_height = get_viewport().get_visible_rect().size.y

	enemy.position = Vector2(
		spawn_width,
		randf_range(0.0, screen_height)
	)


# SPECIAL ENEMY

func spawn_special_enemy(enemy_type: String, speed_bonus: int) -> void:
	var selected_scene: PackedScene
	var selected_scale: Vector2

	match enemy_type:
		"boss":
			selected_scene = boss_scene
			selected_scale = boss_scale

		"miniboss":
			selected_scene = miniboss_scene
			selected_scale = miniboss_scale

	var enemy = selected_scene.instantiate()

	get_parent().add_child(enemy)
	enemy.add_speed_bonus(speed_bonus)
	spawned_enemies.append(enemy)

	enemy.scale = selected_scale

	var screen_height = get_viewport().get_visible_rect().size.y

	enemy.position = Vector2(
		spawn_width,
		randf_range(0.0, screen_height)
	)


# ENEMY ESCAPE DETECTION

func _physics_process(_delta: float) -> void:
	var screen_width = get_viewport().get_visible_rect().size.x
	for i in range(spawned_enemies.size() - 1, -1, -1):
		var enemy = spawned_enemies[i]

		#if the enemy is delited brfore reaching the end
		if not is_instance_valid(enemy):
			spawned_enemies.remove_at(i)

		elif enemy.global_position.x > screen_width:
			enemy_escaped.emit()

			#if the enemy escapes
			enemy.queue_free()
			print("Escaped enemy!")
			spawned_enemies.remove_at(i)
