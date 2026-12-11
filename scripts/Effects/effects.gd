class_name Effect extends Resource 
signal ended(effect: Effect)
var _name: String
var _duration: float
var _durationStart: float
var _effectivness: int
var _color: Color


func apply(enemy:Enemy)->void:
	if _name == "slowness": applySlowness(enemy)
	if _name == "confusion": applyConfusion(enemy)
	if _name == "stunned": applyStun(enemy)
	if _name == "frost": applyFrost(enemy)

func kill(enemy:Enemy)->void:
	if _name == "slowness": killSlowness(enemy)
	if _name == "confusion": killConfusion(enemy)
	if _name == "stunned": killStun(enemy)
	if _name == "frost": killFrost(enemy)

func applySlowness(enemy:Enemy)->void:
	enemy._speed -= _effectivness

func killSlowness(enemy:Enemy)->void:
	enemy._speed += _effectivness

func applyConfusion(enemy:Enemy)->void:
	enemy._direction = Vector2(-1, 0)

func killConfusion(enemy:Enemy)->void:
	enemy._direction = Vector2(1, 0)

func applyStun(enemy:Enemy)->void:
	enemy._direction = Vector2(0, 0)

func killStun(enemy: Enemy)->void:
	enemy._direction = Vector2(1, 0)

func tickAflame(delta:float, enemy: Enemy)->void:
	enemy._hp -= _effectivness*delta

func tickPoison(delta:float, enemy:Enemy)->void:
	if enemy._hp - _effectivness: 
		enemy._hp -= _effectivness*delta

func tickBleed(delta: float, enemy:Enemy)->void:
	enemy._hp -= _effectivness

func applyFrost(enemy:Enemy)->void:
	applyStun(enemy)

func killFrost(enemy:Enemy)->void:
	killStun(enemy)
	enemy.applyEffect(Effect.new(_durationStart, "slowness", 10, Color(0,5,200)))

func stackeffect(stacks:int, enemy:Enemy)->void:
	if _name == "bleed" && stacks == 10:
		enemy._hp = _duration * _effectivness;

func applyTick(delta:float, enemy:Enemy):
	if _name == "aflame": tickAflame(delta, enemy)
	if _name == "poison": tickPoison(delta, enemy)
	if _name == "bleed": tickBleed(delta, enemy)

func tick(delta:float, enemy:Enemy):
	_duration -= delta;
	if ceili(_duration + delta) > ceili(_duration): applyTick(delta, enemy)
	if _duration <= 0:
		ended.emit(self)

func _init(duration:float, p_name:String, effectiveness:int, color:=Color(255,255,255))->void:
	_duration = duration
	_durationStart = duration
	_name = p_name
	_effectivness = effectiveness
	_color = color
