class_name RaceDriver
extends RouteDriver
## A rival in a street race: holds to the course, brakes for its bends and works round traffic. Quicker or slower by skill,
## and a little by how the race stands, so that it stays one.

const EASE := 0.93  # share of his pace when far ahead of her
const PUSH := 1.04  # and far behind
const TOUGH := 2.0  # he takes this many times the usual knocks
const GLIDE := 0.72  # share of his best pace he makes good where nobody is there to see it
const GROUND_AHEAD := 22.0
const STREET := 34.0  # metres per second at most between houses
const OUT := 1.7  # metres the line runs to the right of the middle of the road

var line: RaceLine
var skill := 1.0
var top := STREET
var lane := 0.0  # metres to the right of the lane's middle he likes to drive
var waiting := true
var progress := 0.0
var her_progress := func() -> float: return 0.0
var finished := false
var tidy := false  # eases off the throttle in a turn or a slide, so that a strong car does not spin out of a corner
var in_file := 0.0  # metres from the start on which there is no room to pass, so he follows
var late := 0.0  # seconds he lets the one in front of him go first

## Whether she could see a car put back on the road there.
var in_view := func(_at: Vector3) -> bool: return false

## Whether there is ground under a place. Streets far from her are not there to drive on.
var is_ready := func(_at: Vector3) -> bool: return true

var _best := 0.0
var _gate := 0  # the next one, whose width tells how much road there is
var _no_gain := 0.0


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	_car.health = _car.spec.health * TOUGH
	look_ahead = 30 if top <= STREET else 70  # from there he has to brake for a corner
	top_speed = top * skill
	corner_grip = 7.6 * skill * minf(_car.spec.grip, 1.12)
	for i in line.points.size():
		var way := line.points[mini(i + 1, line.points.size() - 1)] - line.points[maxi(i - 1, 0)]
		_path.append(line.points[i] + way.cross(Vector3.UP).normalized() * lane)
	_hold()


func _physics_process(delta: float) -> void:
	if waiting or _car.wrecked:
		_hold()
		return
	late -= delta
	if late > 0.0:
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
	_steer_past(_ahead(5.0 + maxf(_car.speed, 0.0) * 0.5), minf(minf(top_speed, _bend_speed()) * pace, _following()), delta)
	if tidy:
		var slide := absf((_car.global_basis.inverse() * _car.linear_velocity).x)
		_car.throttle *= lerpf(1.0, 0.35, clampf(maxf(absf(_car.steer) * 1.4, slide * 0.25), 0.0, 1.0))
	_check_stuck(delta)


## Out where the streets are not loaded he is moved along the course instead of driven. True while that lasts.
func _glide(delta: float) -> bool:
	var here := line.at(minf(progress, line.length))
	var solid: bool = is_ready.call(here.origin) and is_ready.call(line.at(minf(progress + GROUND_AHEAD, line.length)).origin)
	if tidy and solid:  # tunnels and bridges are there a little later than the ground under them
		solid = _has_road(here.origin) and _has_road(line.at(minf(progress + GROUND_AHEAD * 0.6, line.length)).origin) and _has_road(line.at(minf(progress + GROUND_AHEAD, line.length)).origin)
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


## The speed that keeps him behind the car in front while nobody can pass.
func _following() -> float:
	if progress >= in_file:
		return INF
	var nose := _car.global_position + Vector3.UP * 0.7
	var query := PhysicsRayQueryParameters3D.create(nose, line.at(minf(progress + 26.0, line.length)).origin + Vector3.UP * 0.9, 0b0100, [_car.get_rid()])
	var hit := _car.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not hit.collider is Car:
		return INF
	return maxf(maxf((hit.collider as Car).speed, 0.0) + (nose.distance_to(hit.position) - 7.0) * 0.9, 2.0)


## A tidy driver overtakes on the road, not on the pavement or in the ditch.
func _way_round(speed: float) -> float:
	if progress < in_file:
		return 0.0
	var shift := super(speed)
	if not tidy or shift == 0.0:
		return shift
	while _gate < line.gates.size() - 1 and line.gates[_gate].along < progress:
		_gate += 1
	var room: float = line.gates[_gate].half - 0.9 - _car.body_size.x * 0.5
	var out := (line.at(progress).affine_inverse() * _car.global_position).x + OUT  # to the right of the middle of the road
	return clampf(out + shift, minf(-room, out), maxf(room, out)) - out


func _has_road(at: Vector3) -> bool:
	return not _car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at + Vector3.DOWN * 2.5, 1)).is_empty()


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
