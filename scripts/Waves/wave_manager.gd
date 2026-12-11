extends Node

signal wave_started(wave_number: int)
signal enemy_spawn_requested(wave_number: int, 
speed_bonus: float, is_boss_wave: bool, 
is_miniboss_wave: bool)
signal wave_finished_spawning(wave_number: int)


# WAVE SETTINGS

@export_group("Enemy Count")

@export var starting_enemy_count: int = 5
@export var enemies_per_wave: int = 3

@export_group("Spawn Settings")

@export var spawn_interval: float = 0.1
@export var next_wave_delay: float = 5

@export_group("Speed Settings")

@export var miniboss_speed_increase: int = 4
@export var boss_speed_increase: int = 9



# CURRENT WAVE DATA

var current_wave: int = 0
var speed_bonus: int = 0
var wave_system_running: bool = false
var next_wave_is_paused: bool = false



# WAVE CALCULATIONS

func get_enemy_count(wave: int) -> int:
	return starting_enemy_count + (wave - 1) * enemies_per_wave

func is_boss_wave(wave: int) -> bool:
	return wave % 20 == 0

func is_miniboss_wave(wave: int) -> bool:
	return wave % 10 == 0 and wave % 20 != 0



# WAVE PROGRESSION

func _ready() -> void:
	start_wave_system()


func start_wave_system() -> void:
	if next_wave_is_paused == false:
		wave_system_running = true
		start_next_wave()
	else:
		print("Next wave is paused")


func start_next_wave() -> void:
	current_wave += 1
	_run_wave(current_wave)


func _run_wave(wave_number: int) -> void:
	wave_started.emit(wave_number)

	var enemy_count: int = get_enemy_count(wave_number)
	var boss_wave: bool = is_boss_wave(wave_number)
	var miniboss_wave: bool = is_miniboss_wave(wave_number)
	
	if miniboss_wave:
		speed_bonus += miniboss_speed_increase
		print("Mini-boss defeated! Speed bonus: ", speed_bonus)
	elif boss_wave:
		speed_bonus += boss_speed_increase
		print("Boss defeated! Speed bonus: ", speed_bonus)

	print("Starting wave ", wave_number)
	print("Enemies to spawn: ", enemy_count)

	for i in range(enemy_count):
		enemy_spawn_requested.emit(
			wave_number,
			speed_bonus,
			boss_wave,
			miniboss_wave
		)
		var random_delay = randf_range(0.0, 0.3)
		await get_tree().create_timer(spawn_interval + random_delay).timeout

	print("Finished spawning wave ", wave_number)
	wave_finished_spawning.emit(wave_number)

	# The next wave starts 3 seconds after the final spawn.
	await get_tree().create_timer(next_wave_delay).timeout

	start_next_wave()
