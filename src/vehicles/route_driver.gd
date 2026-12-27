class_name RouteDriver
extends Node
## Drives its parent car fast along the roads toward a goal: plans a way, slows for bends, goes round what stands in
## the lane and backs out when stuck. Patrol cars and people running from Ines share it. Subclasses decide where to go.

const TOP_SPEED := 31.0
const CORNER_GRIP := 6.5  # m/s2 the driver is willing to use in bends
const BRAKING := 6.5
const STEP := 5.0

## Every car on its way with a siren on, so traffic can make way.
static var sirens: Array[Car] = []

var top_speed := TOP_SPEED
var corner_grip := CORNER_GRIP
var look_ahead := 22  # points of the route searched for bends
var graph: RoadGraph
var rng := RandomNumberGenerator.new()

var _car: Car
var _path := PackedVector3Array()
var _plan_wait := 0.0
var _stuck := 0.0
var _back := 0.0
var _tries := 0  # times stuck in the same spot; each one backs out further
var _swerve := 0.0
var _detour := PackedVector3Array()  # points that lead round something solid
var _detour_left := 0.0
var _siren: AudioStreamPlayer3D


## Where to drive to. Subclasses answer.
func _goal() -> Vector3:
	return _car.global_position


## Bodies that are not obstacles, such as the car being chased.
func _ignored() -> Array[RID]:
	return []


## Siren and beacons. `pitch` tells one service from another.
func _sound(on: bool, pitch := 1.0) -> void:
	sirens.erase(_car)
	if is_instance_valid(_car):
		_car.beacons = on
	if on:
		sirens.append(_car)
		if not is_instance_valid(_siren) or _siren.is_queued_for_deletion():
			_siren = AudioDirector.play_on(&"siren", _car)
			_siren.pitch_scale *= pitch
	elif is_instance_valid(_siren):
		AudioDirector.stop_on(_siren)
		_siren = null


func _hold() -> void:
	_car.throttle = 0.0
	_car.brake = 0.0
	_car.steer = 0.0
	_car.handbrake = true


## Heads for a point, or first round whatever it has just been stuck behind.
func _steer_past(target: Vector3, limit: float, delta: float) -> void:
	var at := _car.global_position
	_detour_left -= delta
	if _detour_left <= 0.0:
		_detour.clear()
	elif not _detour.is_empty():
		target = _detour[0]
		limit = 6.0
		if Vector2(target.x - at.x, target.z - at.z).length() < 3.0:
			_detour.remove_at(0)
	_steer_to(target, limit, delta)


# ---- Route -----------------------------------------------------------------------------------------------------------

## A line of points along the right-hand lanes from here to the goal.
func _plan(goal: Vector3) -> void:
	_path.clear()
	var here := graph.nearest_road(_car.global_position)
	var there := graph.nearest_road(goal)
	if here.road < 0 or there.road < 0:
		_path.append(goal)
		return
	var start := graph.roads[here.road]
	var finish := graph.roads[there.road]
	if here.road == there.road:
		_lay(here.road, there.along > here.along, here.along, there.along)
	else:
		var best := INF
		var way := PackedInt32Array()
		var heading := -_car.global_basis.z
		for from: int in [start.a, start.b]:
			var first: float = here.along if from == start.a else start.length - here.along
			# Turning round costs time, so prefer the end already ahead.
			if heading.dot(graph.junctions[from] - _car.global_position) < 0.0:
				first += 25.0
			for to: int in [finish.a, finish.b]:
				var last: float = there.along if to == finish.a else finish.length - there.along
				var route := graph.route(from, to, true)
				if route.is_empty() or (first >= best):
					continue
				var length := first + last + graph.route_length(route)
				if length < best:
					best = length
					way = route
		if way.is_empty():
			_path.append(goal)
			return
		_lay(here.road, way[0] == start.b, here.along, start.length if way[0] == start.b else 0.0)
		for i in range(1, way.size()):
			var id := graph.road_joining(way[i - 1], way[i])
			var road := graph.roads[id]
			var forward := road.a == way[i - 1]
			_lay(id, forward, 0.0 if forward else road.length, road.length if forward else 0.0)
		var from_a := way[way.size() - 1] == finish.a
		_lay(there.road, from_a, 0.0 if from_a else finish.length, there.along)
	_path.append(goal)


## Adds points along one road between two distances measured from its end a.
func _lay(id: int, forward: bool, from: float, to: float) -> void:
	var road := graph.roads[id]
	var inset := minf(7.0, road.length * 0.3)
	var a := clampf(from, inset, road.length - inset)
	var b := clampf(to, inset, road.length - inset)
	var steps := maxi(ceili(absf(b - a) / STEP), 1)
	for i in steps + 1:
		var along := lerpf(a, b, float(i) / steps)
		_path.append(graph.lane_transform(id, forward, 0, along if forward else road.length - along).origin)


## Drops the points already passed and returns the one a distance further on.
func _ahead(reach: float) -> Vector3:
	var at := _car.global_position
	var nearest := 0
	var best := INF
	for i in mini(_path.size(), 14):
		var gap := _path[i].distance_squared_to(at)
		if gap < best:
			best = gap
			nearest = i
	if nearest > 0:
		_path = _path.slice(nearest)
	var left := reach
	for i in range(1, _path.size()):
		var span := _path[i - 1].distance_to(_path[i])
		if left <= span:
			return _path[i - 1].lerp(_path[i], left / maxf(span, 0.01))
		left -= span
	return _path[_path.size() - 1] if not _path.is_empty() else _goal()


## The fastest speed that still allows slowing for the bends ahead.
func _bend_speed() -> float:
	var limit := top_speed
	var travelled := 0.0
	for i in range(2, mini(_path.size(), look_ahead)):
		var a := _path[i - 1] - _path[i - 2]
		var b := _path[i] - _path[i - 1]
		travelled += a.length()
		a.y = 0.0
		b.y = 0.0
		if a.length() < 0.5 or b.length() < 0.5:
			continue
		var turn := a.angle_to(b)
		if turn > 0.05:
			var radius := (a.length() + b.length()) * 0.5 / turn
			var bend := maxf(sqrt(corner_grip * radius), 5.5)
			limit = minf(limit, sqrt(bend * bend + 2.0 * BRAKING * 0.7 * maxf(travelled - 4.0, 0.0)))
	return limit


# ---- Controls --------------------------------------------------------------------------------------------------------

func _steer_to(target: Vector3, limit: float, delta: float) -> void:
	var speed := maxf(_car.speed, 0.0)
	_swerve = lerpf(_swerve, _way_round(speed), 1.0 - exp(-6.0 * delta))
	var local := _car.global_transform.affine_inverse() * target
	local.x += _swerve
	var reach := maxf(Vector2(local.x, local.z).length(), 3.0)
	var angle := atan2(local.x, -local.z)
	if absf(angle) > 1.9 and speed < 6.0:
		_back = 1.3  # the way on is behind; make a three-point turn
		return
	var wheel := atan(2.0 * _car.body_size.z * 0.61 * sin(angle) / reach)
	_car.steer = clampf(wheel * (1.0 + speed * 0.05) / _car.max_steer, -1.0, 1.0)
	_car.handbrake = false
	if absf(angle) > 0.6:
		limit = minf(limit, 9.0)
	var error := limit - speed
	_car.throttle = clampf(error * 0.4 + 0.1, 0.0, 1.0) if error > 0.0 else 0.0
	_car.brake = clampf(-error * 0.25, 0.0, 1.0) if error < -0.5 and speed > 0.8 else 0.0
	if limit < 0.3 and speed < 0.8:
		_car.handbrake = true


## Sideways shift that clears whatever stands in the lane: positive to the right.
func _way_round(speed: float) -> float:
	var space := _car.get_world_3d().direct_space_state
	var skip: Array[RID] = [_car.get_rid()]
	skip.append_array(_ignored())
	var basis := _car.global_basis
	var nose := _car.global_position - basis.z * _car.body_size.z * 0.5 + Vector3.UP * 0.8
	var reach := 7.0 + speed * 0.9
	var room := []
	var shifts: Array[float] = [0.0, -3.4, 3.4, -6.5, 6.5]  # overtaking on the left comes first
	for shift in shifts:
		var worst := reach
		for edge: float in [-0.8, 0.8]:
			var from := nose + basis.x * edge
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + basis.x * shift - basis.z * reach, 0b0101, skip))
			if not hit.is_empty() and hit.normal.y < 0.6:  # a slope is not an obstacle
				worst = minf(worst, from.distance_to(hit.position))
		room.append(worst)
	if room[0] > reach * 0.92:
		return 0.0
	var best := 0
	for i in range(1, shifts.size()):
		if room[i] > room[best] + 1.0:
			best = i
	return shifts[best]


func _check_stuck(delta: float) -> void:
	_stuck = _stuck + delta if absf(_car.speed) < 0.7 and not _car.handbrake else 0.0
	if _stuck > 1.1:
		_stuck = 0.0
		_tries += 1
		_back = 1.0 + 0.8 * mini(_tries, 5)
	if _car.speed > 8.0:
		_tries = 0


## Backs out, turning the nose to where the way goes on.
func _reverse(delta: float) -> void:
	_back -= delta
	var local := _car.global_transform.affine_inverse() * _ahead(12.0)
	_car.throttle = 0.0
	_car.brake = 0.75
	_car.handbrake = false
	_car.steer = -1.0 if local.x > 0.0 else 1.0
	if _back <= 0.0:
		_car.brake = 0.0
		_plan_wait = 0.0
		if _tries >= 2:
			_go_round()


## Repeated knocks mean something wide is in the way: go well out to one side, then past it. Sides alternate, wider each time.
func _go_round() -> void:
	var at := _car.global_position
	var way := _ahead(18.0) - at  # along the street: straight for the goal there are houses in the way
	way.y = 0.0
	way = way.normalized()
	var out := way.cross(Vector3.UP) * (1.0 if _tries % 2 == 0 else -1.0) * (5.0 + 1.5 * mini(_tries, 4))
	_detour = PackedVector3Array([at + out + way * 3.0, at + out + way * 16.0])
	_detour_left = 9.0
