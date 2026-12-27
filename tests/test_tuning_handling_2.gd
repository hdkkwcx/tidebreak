extends "res://tests/test_tuning_handling.gd"
## The same on the best tyres. Without the armoured car: on slicks it leans out of a bend, tuned or not.

func _init() -> void:
	_tyres = &"slick"


func _line_up(speeds: Array, wet: float) -> Array[Trial]:
	var trials := await super(speeds, wet)
	return trials.filter(func(trial: Trial) -> bool: return trial.car.spec.id != &"armoured_car")
