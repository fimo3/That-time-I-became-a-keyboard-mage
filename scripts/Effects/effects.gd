class_name Effect extends Resource 
signal ended(effect: Effect)
var _name: String
var _duration: int
var _effectivness: int


func apply(enemy:Enemy)->void:
	if _name == "slowness": applySlowness(enemy)
	if _name == "confusion": applyConfusion(enemy)
	if _name == "stunned": applyStun(enemy)

func kill(enemy:Enemy)->void:
	if _name == "slowness": killSlowness(enemy)
	if _name == "confusion": killConfusion(enemy)
	if _name == "stunned": killStun(enemy)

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

func stackeffect(stacks:int, enemy:Enemy)->void:
	pass

func tick():
	_duration -= 1;
	if _duration == 0:
		ended.emit(self)

func init(duration:int):
	_duration = duration
