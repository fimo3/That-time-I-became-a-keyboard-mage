class_name Enemy
extends CharacterBody2D

signal died(xp:int)

var _name:String
var _hp:int
var _damage:int
var _speed:int
var _xp:int
var _effectStack: Dictionary[String, int]
var _effects: Array[Effect]
var _immunity: Effect
var _direction: Vector2

func init(p_name:String, hp:int, damage:int, speed:int, xp:int, immunity):
	_name = p_name
	_hp = hp
	_damage = damage
	_speed = speed
	_xp = xp
	if immunity: _immunity = immunity
	_direction = Vector2(1, 0)

func hurt(dmg: int) -> void:
	_hp -= dmg
	if _hp == 0:
		died.emit(_xp)

func applyEffect(effect: Effect) -> void:
	if effect._name == _immunity._name:
		return;
	_effects.push_back(effect)
	effect.apply(self)
	effect.ended.connect(removeEffect)
	if _effectStack.find_key(effect._name):
		_effectStack[effect._name] += 1
		effect.stackeffect(_effectStack[effect._name], self)

func removeEffect(effect:Effect):
	_effectStack[effect._name] -= 1
	_effects.erase(effect)
	effect.kill(self)

func _ready() -> void:
	init("Pesho", 300, 20, 30, 10, null)
	print("Enemy " + _name + " created!")

func _process(delta: float) -> void:
	for e in _effects:
		e.tick()

func _physics_process(delta: float) -> void:
	velocity = _speed * 1000 * _direction * delta
	move_and_slide()
