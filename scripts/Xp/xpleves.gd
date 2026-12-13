extends Node

signal leveled_up(new_level: int)

@export var xp_per_level_growth: float = 1.4
@export var starting_needed_xp: int = 100

var xp_gain_multiplier: float = 1.0
var current_level: int = 0
var current_xp: int = 0
var needed_xp: int = 100


func _ready() -> void:
	needed_xp = starting_needed_xp
	# wait a frame so the player has joined the "player" group
	await get_tree().process_frame
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player.has_signal("xp_gained"):
		player.xp_gained.connect(add_xp)
	else:
		push_warning("XPManager: no player with an xp_gained signal found")


func add_xp(amount: int) -> void:
	current_xp += roundi(amount * xp_gain_multiplier)
	while current_xp >= needed_xp:
		_level_up()


func _level_up() -> void:
	current_xp -= needed_xp
	current_level += 1
	needed_xp = roundi(needed_xp * xp_per_level_growth)
	print("Level up! Level ", current_level, ", next at ", needed_xp, " xp")
	leveled_up.emit(current_level)
