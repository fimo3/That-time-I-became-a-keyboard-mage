extends Node2D

@onready var enemy = preload("res://Scenes/enemy.tscn")

func _ready() -> void:
	for i in range(1, 2):
		var enemy_instance = enemy.instantiate()
		add_child(enemy_instance)
		enemy_instance.position.x  = 1000
		enemy_instance.position.y = ((get_viewport().size.y / 2)*i)
		enemy_instance.direction = Vector2(-1,0)

func _process(_delta: float) -> void:
	pass
