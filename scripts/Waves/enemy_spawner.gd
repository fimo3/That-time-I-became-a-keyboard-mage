extends Node

signal enemy_escaped

@export_group("Enemy Scenes")
@export var enemy_scene: PackedScene = preload("res://Scenes/enemy.tscn")
@export var miniboss_scene: PackedScene = preload("res://Scenes/mini_boss.tscn")
@export var boss_scene: PackedScene = preload("res://Scenes/enemy.tscn")

@export_group("Enemy Sizes")
@export var enemy_scale: Vector2 = Vector2(1.0, 1.0)
@export var miniboss_scale: Vector2 = Vector2(1.0, 1.0)
@export var boss_scale: Vector2 = Vector2(4.0, 4.0)
@export var spawn_width: float = -50.0

@onready var wave_manager = get_parent().get_node("WaveManager")

var spawned_enemies: Array[CharacterBody2D] = []
var last_special_wave_spawned: int = -1


func _ready() -> void:
	wave_manager.enemy_spawn_requested.connect(_on_enemy_spawn_requested)


func _on_enemy_spawn_requested(wave_number: int, speed_bonus: int, is_boss_wave: bool, is_miniboss_wave: bool) -> void:
	_spawn_enemy(enemy_scene, enemy_scale, speed_bonus)
	if wave_number == last_special_wave_spawned:
		return
	if is_boss_wave:
		_spawn_enemy(boss_scene, boss_scale, speed_bonus)
		last_special_wave_spawned = wave_number
	elif is_miniboss_wave:
		_spawn_enemy(miniboss_scene, miniboss_scale, speed_bonus)
		last_special_wave_spawned = wave_number


func _spawn_enemy(scene: PackedScene, scale_value: Vector2, speed_bonus: int) -> void:
	var enemy = scene.instantiate()
	var screen_height = get_viewport().get_visible_rect().size.y
	enemy.scale = scale_value
	enemy.position = Vector2(spawn_width, randf_range(0.0, screen_height))
	enemy.add_speed_bonus(speed_bonus)
	spawned_enemies.append(enemy)
	get_parent().add_child.call_deferred(enemy)


func _physics_process(_delta: float) -> void:
	var screen_width = get_viewport().get_visible_rect().size.x
	for i in range(spawned_enemies.size() - 1, -1, -1):
		var enemy = spawned_enemies[i]
		if not is_instance_valid(enemy):
			spawned_enemies.remove_at(i)
		elif not enemy.is_inside_tree():
			continue
		elif enemy.global_position.x > screen_width:
			enemy_escaped.emit()
			enemy.queue_free()
			spawned_enemies.remove_at(i)
