class_name RaceDriver
extends RouteDriver
## A rival in a street race: holds to the course, brakes for its bends and works round traffic. Quicker or slower by skill,
## and a little by how the race stands, so that it stays one.

const EASE := 0.93  # share of his pace when far ahead of her
const PUSH := 1.04  # and far behind
const TOUGH := 2.0  # he takes this many times the usual knocks
const GLIDE := 0.72  # share of his best pace he makes good where nobody is there to see it
const GROUND_AHEAD := 22.0

var line: RaceLine
var skill := 1.0
var lane := 0.0  # metres to the right of the lane's middle he likes to drive
var waiting := true
var progress := 0.0
var her_progress := func() -> float: return 0.0
var finished := false
## Whether she could see a car put back on the road there.
var in_view := func(_at: Vector3) -> bool: return false

## Whether there is ground under a place. Streets far from her are not there to drive on.
var is_ready := func(_at: Vector3) -> bool: return true

var _best := 0.0
var _no_gain := 0.0


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	_car.health = _car.spec.health * TOUGH
	look_ahead = 30
	top_speed = 34.0 * skill
	corner_grip = 7.6 * skill * minf(_car.spec.grip, 1.12)
	for i in line.points.size():
		var way := line.points[mini(i + 1, line.points.size() - 1)] - line.points[maxi(i - 1, 0)]
		_path.append(line.points[i] + way.cross(Vector3.UP).normalized() * lane)
	_hold()


func _physics_process(delta: float) -> void:
	if waiting or _car.wrecked:
		_hold()
		return
	if _glide(delta):
		return
	progress = line.find(_car.global_position, progress)
	if finished or progress > line.length - 2.0:
		finished = true
		_steer_to(line.points[-1] + (line.points[-1] - line.points[-3]).normalized() * 60.0, 0.0, delta)
		return
	_gain(delta)
	if _back > 0.0:
		_reverse(delta)
		return
	var lead: float = progress - her_progress.call()
	var pace := lerpf(PUSH, EASE, smoothstep(-90.0, 140.0, lead))
	_steer_past(_ahead(5.0 + maxf(_car.speed, 0.0) * 0.5), minf(top_speed, _bend_speed()) * pace, delta)
	_check_stuck(delta)


## Out where the streets are not loaded he is moved along the course instead of driven. True while that lasts.
func _glide(delta: float) -> bool:
	var here := line.at(minf(progress, line.length))
	var solid: bool = is_ready.call(here.origin) and is_ready.call(line.at(minf(progress + GROUND_AHEAD, line.length)).origin)
	if solid:
		if _car.freeze:
			_car.freeze = false
			_car.linear_velocity = -here.basis.z * 12.0
			_car.angular_velocity = Vector3.ZERO
			_no_gain = 0.0
		return false
	_car.freeze = true
	_ahead(1.0)  # drops the points behind him
	progress = minf(progress + minf(top_speed, _bend_speed()) * GLIDE * delta, line.length)
	_best = progress
	finished = finished or progress > line.length - 2.0
	_car.global_transform = line.at(progress).translated(Vector3.UP * 0.4)
	_car.reset_physics_interpolation()
	return true


func _goal() -> Vector3:
	return line.at(minf(progress + 14.0, line.length)).origin


## Someone upside down or wedged for good is set back on the road, where she cannot see it happen.
func _gain(delta: float) -> void:
	if progress > _best + 4.0:
		_best = progress
		_no_gain = 0.0
	_no_gain += delta
	if _no_gain > 6.0 and not in_view.call(_car.global_position):
		var spot := line.at(progress + 6.0)
		if not in_view.call(spot.origin):
			_no_gain = 0.0
			_back = 0.0
			_detour.clear()
			_car.global_transform = spot.translated(Vector3.UP * 0.4)
			_car.linear_velocity = -spot.basis.z * 6.0
			_car.angular_velocity = Vector3.ZERO
			_car.reset_physics_interpolation()
