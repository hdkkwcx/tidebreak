class_name VehicleTyres
extends Node3D
## Smoke from sliding tyres and the marks they leave.

var car: Car

var _smoke: GPUParticles3D
var _last: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]


func _physics_process(_delta: float) -> void:
	var worst := 0.0
	var middle := Vector3.ZERO
	var count := 0
	for i in 4:
		var slide := car.wheel_slide(i)
		if slide <= 0.05:
			_last[i] = Vector3.INF
			continue
		var at := car.wheel_contact(i)
		worst = maxf(worst, slide)
		middle += at
		count += 1
		if _last[i] == Vector3.INF:
			_last[i] = at
		elif _last[i].distance_to(at) > 0.28:
			SkidMarks.of(car).add(_last[i], at, car.global_basis.y, car.spec.wheel_width * 0.8, slide)
			_last[i] = at
	if worst > 0.3 and count > 0:
		if _smoke == null:
			_smoke = VehicleFx.tyre_smoke(0.1 if car is Bike else 0.75)
			_smoke.top_level = true
			add_child(_smoke)
		_smoke.global_position = middle / count
		_smoke.amount_ratio = clampf(worst, 0.2, 1.0)
		_smoke.emitting = true
	elif _smoke:
		_smoke.emitting = false
