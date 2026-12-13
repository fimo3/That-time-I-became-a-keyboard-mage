extends Node

signal wave_started(wave_number: int)
signal enemy_spawn_requested(wave_number: int, speed_bonus: float, is_boss_wave: bool, is_miniboss_wave: bool)
signal wave_finished_spawning(wave_number: int)

@export var starting_enemy_count: int = 5
@export var enemies_per_wave: int = 3
@export var spawn_interval: float = 0.1
@export var next_wave_delay: float = 5
@export var miniboss_speed_increase: int = 4
@export var boss_speed_increase: int = 9

@onready var waveTextCounter=$"../WaveCounter"
signal enemy_spawn_requested(wave_number: int, speed_bonus: int, is_boss_wave: bool, is_miniboss_wave: bool)
signal wave_finished_spawning(wave_number: int)

@export_group("Enemy Count")
@export var starting_enemy_count: int = 5
@export var enemies_per_wave: int = 3

@export_group("Spawn Settings")
@export var spawn_interval: float = 0.1
@export var spawn_random_delay: float = 0.3
@export var next_wave_delay: float = 5.0

@export_group("Special Waves")
@export var miniboss_every: int = 10
@export var boss_every: int = 20
@export var miniboss_speed_increase: int = 4
@export var boss_speed_increase: int = 9

var current_wave: int = 0
var speed_bonus: int = 0
var running: bool = false
var paused: bool = false


func _ready() -> void:
	start()


func start() -> void:
	if running:
		return
	running = true
	_wave_loop()


func stop() -> void:
	running = false


func get_enemy_count(wave: int) -> int:
	return starting_enemy_count + (wave - 1) * enemies_per_wave


func is_boss_wave(wave: int) -> bool:
	return wave % boss_every == 0


func is_miniboss_wave(wave: int) -> bool:
	return wave % miniboss_every == 0 and not is_boss_wave(wave)


func _wave_loop() -> void:
	while running:
		while paused and running:
			await get_tree().process_frame
		if not running:
			return

		current_wave += 1
		await _run_wave(current_wave)

func start_next_wave() -> void:
	current_wave += 1
	waveTextCounter.text = "Wave " + str(current_wave)
	_run_wave(current_wave)


func _run_wave(wave: int) -> void:
	var boss := is_boss_wave(wave)
	var miniboss := is_miniboss_wave(wave)

	if boss:
		speed_bonus += boss_speed_increase
		print("Boss spawned!")
	elif miniboss:
		speed_bonus += miniboss_speed_increase
		print("Mini-Boss spawned!")

	var count := get_enemy_count(wave)
	print("Wave %d: %d enemies, speed bonus %d" % [wave, count, speed_bonus])
	wave_started.emit(wave)

	for i in range(count):
		if not running:
			return
		enemy_spawn_requested.emit(wave, speed_bonus, boss, miniboss)
		var delay := spawn_interval + randf_range(0.0, spawn_random_delay)
		await get_tree().create_timer(delay).timeout

	wave_finished_spawning.emit(wave)
