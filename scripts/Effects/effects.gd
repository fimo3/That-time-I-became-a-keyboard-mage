@abstract
class_name Effect extends Resource 
signal ended(effect: Effect)
var _name: String
var _duration: int

@abstract func apply(enemy:Enemy)->void
@abstract func stackeffect(stacks:int, enemy:Enemy)->void

func tick(delta: float):
	_duration -= delta;
	if _duration == 0:
		ended.emit(self)

func init(duration:int):
	_duration = duration
