extends Node

signal leveled_up(new_level: int)
var _current_level: int = 0;
var _current_xp = 0;
var _needed_xp = 100;
var _multyplier_xp: float =  1.4;

func _ready() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.died.connect(_on_enemy_died);

func _on_enemy_died(xp_amount: int) -> void:
	_current_xp += xp_amount;

func _add_xp(amount: int) -> void:
	_current_xp += amount;
	while _current_xp >= _needed_xp: _level_up(); 

func _level_up() -> void:
	_current_xp -= _needed_xp;
	_current_level += 1;
	_needed_xp = _needed_xp + _needed_xp*_multyplier_xp;
	leveled_up.emit(_current_level)
	print("New Level");
