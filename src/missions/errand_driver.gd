class_name ErrandDriver
extends GetawayDriver
## Someone driving to a place who does not know that he is being followed. He keeps an ordinary pace and waits for nobody.

signal arrived

const PACE := 12.5
const THERE := 14.0

var to := Vector3.INF

var _slack := 1.0  # eases off when she has fallen well behind, so that one red light does not end the job


func _physics_process(delta: float) -> void:
	if _over or not off or _car.wrecked:
		_hold()
		return
	if _car.global_position.distance_to(to) < THERE:
		_over = true
		_hold()
		arrived.emit()
		return
	if _back > 0.0:
		_reverse(delta)
		return
	_plan_wait -= delta
	if _plan_wait <= 0.0:
		_plan_wait = 2.5
		_plan(to)
	_slack = move_toward(_slack, lerpf(1.0, 0.5, smoothstep(90.0, 170.0, lead())), 0.3 * delta)
	_steer_past(_ahead(5.0 + maxf(_car.speed, 0.0) * 0.55), minf(PACE * _slack, _bend_speed()), delta)
	_check_stuck(delta)


func _goal() -> Vector3:
	return to
