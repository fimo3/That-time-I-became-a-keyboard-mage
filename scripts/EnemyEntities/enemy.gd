extends Node

class Enemy:
	var _hp:int:
		set(value): _hp = maxi(0, value)
		get(): return _hp
	var _damage:int:
		get(): return _damage
	var _xp:int:
		get(): return _xp
	var _effects = Array(Array())
	func applyEffect(effect: Effect) -> void:
		pass
	func hurt(dmg: int) -> void:
		_hp -= dmg

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
