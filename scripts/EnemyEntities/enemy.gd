class_name Enemy
extends CharacterBody2D
@onready var goblin: AnimatedSprite2D = $Goblin
@onready var ray_front: RayCast2D = $RayFront

signal died(xp:int)

var _name:String
var _hp:int
var _damage:int
var _speed:int
var _xp:int
var _effectStack: Dictionary[String, int] = {}
var _effects: Array[Effect] = []
var _immunity: String
var _direction: Vector2

func init(p_name:String, hp:int, damage:int, speed:int, xp:int, immunity:String ):
	ray_front.target_position = Vector2(100,0)
	_name = p_name
	_hp = hp
	_damage = damage
	_speed = speed
	_xp = xp
	if immunity: _immunity = immunity
	_direction = Vector2(1, 0)

func applyEffect(effect: Effect) -> void:
	print("applyEffect")
	if effect._name == _immunity:
		return;
	_effects.push_back(effect)
	effect.apply(self)
	effect.ended.connect(removeEffect)
	_effectStack[effect._name] = _effectStack.get(effect._name, 0) + 1
	effect.stackeffect(_effectStack[effect._name], self)

func removeEffect(effect:Effect):
	print("removeEffect")
	effect.kill(self)
	_effects.erase(effect)
	_effectStack[effect._name] -= 1

func _ready() -> void:
	init("Pesho", 300, 20, 10, 10, "aflame")
	print("Enemy " + _name + " created!")

func _process(delta: float) -> void:
	for e in _effects:
		e.tick(delta, self)
	if _hp <= 0:
		died.emit(_xp)
		queue_free()

func _physics_process(delta: float) -> void:
	if ray_front.is_colliding():
		print("attack")
		goblin.play("Attack")
	else:
		goblin.play("Walk")
	velocity = _speed * 1000 * _direction * delta
	move_and_slide()
