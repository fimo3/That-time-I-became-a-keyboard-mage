class_name Enemy
extends CharacterBody2D

signal died(xp:int)

var _name:String
var _hp:int
var _damage:int
var _speed:int
var _xp:int
var _effects: Dictionary[String, int]
var _immunity: Effect
var _direction: Vector2

func init(p_name:String, hp:int, damage:int, speed:int, xp:int, immunity):
	_name = p_name
	_hp = hp
	_damage = damage
	_speed = speed
	_xp = xp
	if immunity: _immunity = immunity
	_direction = Vector2(300, 0)


func add_speed_bonus(bonus: int) -> void:
	_speed += bonus

func hurt(dmg: int) -> void:
	_hp -= dmg
	if _hp == 0:
		died.emit(_xp)

func applyEffect(effect: Effect) -> void:
	if effect._name == _immunity._name:
		return;
	effect.apply(self)
	effect.ended.connect(removeEffect)
	if _effects.find_key(effect._name):
		_effects[effect._name] += 1
		effect.stackeffect(_effects[effect._name], self)

func removeEffect(effect:Effect):
	_effects[effect._name] -= 1

func _ready() -> void:
	init("Pesho", 300, 20, 30, 10, null)
	#print("Enemy " + _name + " created!")

func _physics_process(_delta: float) -> void:
	velocity = Vector2.RIGHT * _speed
	move_and_slide()
