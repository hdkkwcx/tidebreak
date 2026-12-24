class_name PursuitDriver
extends Node
## Drives its parent patrol car after the suspect: along the roads while far away, straight at them when close.
## It only knows what the police know, so once the suspect is out of sight it goes to the last sighting and searches.

signal unload(car: Car)  # stopped near a suspect on foot; the game puts the crew on the street

const SIGHT := 85.0
const TOP_SPEED := 31.0
const CORNER_GRIP := 6.5  # m/s2 the driver is willing to use in bends
const BRAKING := 6.5
const CLOSE := 38.0
const DISMOUNT := 15.0
const REPLAN := 1.4
const STEP := 5.0

## Everyone on duty, so traffic can make way.
static var active: Array[PursuitDriver] = []

var graph: RoadGraph
var heat: Heat
var suspect: Node3D
var rng := RandomNumberGenerator.new()
var crew := 2
var sees := false
var arrived := false  # crew is out

var _car: Car
var _path := PackedVector3Array()
var _plan_wait := 0.0
var _look_wait := 0.0
var _search_at := Vector3.INF
var _stuck := 0.0
var _back := 0.0
var _tries := 0  # times stuck in the same spot; each one backs out further
var _swerve := 0.0
var _detour := PackedVector3Array()  # points that lead round something solid
var _detour_left := 0.0
var _done := false
var _siren: AudioStreamPlayer3D


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	_car.beacons = true
	_look_wait = rng.randf() * 0.2
	active.append(self)
	_siren = AudioDirector.play_on(&"siren", _car)


func _exit_tree() -> void:
	active.erase(self)
	if is_instance_valid(_siren):
		AudioDirector.stop_on(_siren)
	if is_instance_valid(_car):
		_car.beacons = false


func _physics_process(delta: float) -> void:
	if _car.driver != null or _car.wrecked:
		_car.engine_on = false
		queue_free()
		return
	if _done:
		if heat.level == 0:
			_hold()
			return
		_done = false
		_car.beacons = true
		active.append(self)
		_siren = AudioDirector.play_on(&"siren", _car)
	_look(delta)
	var at := _car.global_position
	var goal := _goal()
	var apart := at.distance_to(goal)
	var fleeing := _suspect_car()
	if arrived and (fleeing == null or not sees) and apart < 70.0:
		_hold()
		return
	arrived = false

	if _back > 0.0:
		_reverse(delta)
		return
	var target := goal
	var limit := TOP_SPEED
	if sees and apart < CLOSE:
		if fleeing:
			# Aim where they will be, a little to one side to turn them rather than run up the bumper.
			var lead := clampf(apart / maxf(_car.speed, 8.0), 0.0, 0.8)
			target = goal + fleeing.linear_velocity * lead
			limit = maxf(fleeing.linear_velocity.length() + 4.0 + apart * 0.25, 7.0)
		else:
			limit = sqrt(2.0 * BRAKING * 0.7 * maxf(apart - DISMOUNT * 0.7, 0.0))
			if apart < DISMOUNT and absf(_car.speed) < 2.0:
				arrived = true
				unload.emit(_car)
				return
	else:
		_plan_wait -= delta
		if _plan_wait <= 0.0:
			_plan_wait = REPLAN
			_plan(goal)
		if apart < 14.0 and not sees:
			_search_at = _somewhere_near(heat.last_seen)
		target = _ahead(5.0 + maxf(_car.speed, 0.0) * 0.55)
		limit = minf(limit, _bend_speed())
	_detour_left -= delta
	if _detour_left <= 0.0:
		_detour.clear()
	elif not _detour.is_empty():
		target = _detour[0]
		limit = 6.0
		if Vector2(target.x - at.x, target.z - at.z).length() < 3.0:
			_detour.remove_at(0)
	_steer_to(target, limit, delta)
	_check_stuck(delta)


func _look(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.2
	sees = heat.level > 0 and can_see(suspect.global_position + Vector3.UP * (Constable.showing(suspect) * 0.9 - 1.0), SIGHT)
	if sees:
		_search_at = Vector3.INF
		heat.spotted(suspect.global_position)


## Boxed in for good; someone else had better take the call.
func is_jammed() -> bool:
	return _tries >= 4 and not sees


func can_see(at: Vector3, reach: float) -> bool:
	var eyes := _car.global_position + Vector3.UP * 1.3
	var target := at + Vector3.UP
	if eyes.distance_to(target) > reach:
		return false
	return _car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, target, 1)).is_empty()


func _suspect_car() -> Car:
	var theirs: Variant = suspect.get("car")
	return theirs as Car if is_instance_valid(theirs) else null


func _goal() -> Vector3:
	if sees:
		return suspect.global_position
	return _search_at if _search_at.is_finite() else heat.last_seen


func _somewhere_near(centre: Vector3) -> Vector3:
	var best := centre
	for attempt in 12:
		var junction := graph.junctions[rng.randi_range(0, graph.junctions.size() - 1)]
		if junction.distance_to(centre) < maxf(heat.search_radius(), 60.0) and junction.distance_to(_car.global_position) > 25.0:
			return junction
	return best


func _hold() -> void:
	_car.throttle = 0.0
	_car.brake = 0.0
	_car.steer = 0.0
	_car.handbrake = true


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
				var route := graph.route(from, to)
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
	var limit := TOP_SPEED
	var travelled := 0.0
	for i in range(2, mini(_path.size(), 22)):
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
			var bend := maxf(sqrt(CORNER_GRIP * radius), 5.5)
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


## Sideways shift that clears whatever stands in the lane: positive to the right. The suspect's own car is no obstacle.
func _way_round(speed: float) -> float:
	var space := _car.get_world_3d().direct_space_state
	var skip: Array[RID] = [_car.get_rid()]
	var theirs := _suspect_car()
	if theirs:
		skip.append(theirs.get_rid())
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


## Backs out, turning the nose toward the goal.
func _reverse(delta: float) -> void:
	_back -= delta
	var local := _car.global_transform.affine_inverse() * _goal()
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
	var way := _goal() - at
	way.y = 0.0
	way = way.normalized()
	var out := way.cross(Vector3.UP) * (1.0 if _tries % 2 == 0 else -1.0) * (5.0 + 1.5 * _tries)
	_detour = PackedVector3Array([at + out + way * 3.0, at + out + way * 16.0])
	_detour_left = 9.0


## The hunt is over: siren and beacons off, park here.
func stand_down() -> void:
	if _done:
		return
	_done = true
	_car.beacons = false
	active.erase(self)
	AudioDirector.stop_on(_siren)
