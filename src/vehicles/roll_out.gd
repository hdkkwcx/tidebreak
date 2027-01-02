class_name RollOut
extends Node
## A car whose driver was shot: nobody steers it or steps on anything. It slows down by itself and stands.

const DRAG := 0.3  # of its brakes, as the foot lies on the pedal

var _car: Car


func _ready() -> void:
	_car = get_parent() as Car
	_car.throttle = 0.0
	_car.handbrake = false


func _physics_process(delta: float) -> void:
	if _car.driver != null or _car.wrecked:
		queue_free()
		return
	_car.throttle = 0.0
	_car.steer = move_toward(_car.steer, 0.0, delta * 0.4)
	_car.brake = DRAG
	if _car.speed < 0.8:  # the foot brake would mean reverse now
		_car.brake = 0.0
		_car.handbrake = true
		queue_free()
