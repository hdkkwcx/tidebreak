class_name ServiceDriver
extends RouteDriver
## Takes an ambulance or a fire engine along a way that is laid out for it, with its siren on, and draws in to the kerb at the end.

const PACE := 17.0
const HARD := 3.6  # m/s2 it brakes with at the end
const DRAW_IN := 24.0
const CLOSE := 1.3
const FULL_STOP := 0.35
const WAITS := 2.5

var loud := true  # with siren and beacons
var pace := PACE
## Where it comes to rest.
var stand := Transform3D.IDENTITY
var pitch := 1.0  # of the siren
var arrived := false
var _waited := 0.0  # seconds behind something that stands there
var tired := 0.0  # seconds without getting on

var _probe := BoxShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _nose := BoxShape3D.new()
var _ahead_query := PhysicsShapeQueryParameters3D.new()


## Lays the way that WayIn.search found, ending `kerb` metres to the right of the lane. Call it before adding the driver.
func lay(roads: RoadGraph, way: Dictionary, kerb: float) -> void:
	graph = roads
	var here: Dictionary = way.first
	var from: float = way.along
	var legs: Array = way.legs
	for i in legs.size():
		_lay_on(here, from, graph.roads[here.road].length, way.lane)
		here = legs[i]
		from = 0.0
	var road := graph.roads[here.road]
	var lane := road.lanes - 1
	stand = graph.lane_transform(here.road, here.from_a, lane, way.stop_at)
	stand.origin += stand.basis.x * kerb
	var first := _path.size()
	# Past the stop the line goes straight on, or the last metres would be steered at a point beside the car.
	_lay_on(here, from, way.stop_at, lane)
	for i in range(first, _path.size()):
		var left: float = -(stand.affine_inverse() * _path[i]).z
		left = absf(left)
		_path[i] += stand.basis.x * kerb * (1.0 - smoothstep(6.0, DRAW_IN, left))
	_path.append(stand.origin)
	_path.append(stand.origin - stand.basis.z * 12.0)


func _lay_on(leg: Dictionary, from: float, to: float, lane: int) -> void:
	var road := graph.roads[leg.road]
	var inset := minf(7.0, road.length * 0.3)
	var a := clampf(from, inset, road.length - inset)
	var b := clampf(to, inset, road.length - inset)
	var steps := maxi(ceili(absf(b - a) / STEP), 1)
	for i in steps + 1:
		_path.append(graph.lane_transform(leg.road, leg.from_a, mini(lane, road.lanes - 1), lerpf(a, b, float(i) / steps)).origin)


## Whether what is left of its way meets a place. `there`: Callable(at) -> bool.
func comes_by(there: Callable) -> bool:
	return _meets(_path, there)


## Looks between the points as well: over a junction they lie far apart.
func _meets(points: PackedVector3Array, there: Callable) -> bool:
	if points.is_empty():
		return false
	var from := _car.global_position if _car else points[0]
	for to in points:
		var steps := maxi(ceili(from.distance_to(to) / 3.0), 1)
		for i in steps:
			if there.call(from.lerp(to, float(i + 1) / steps)):
				return true
		from = to
	return false


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	top_speed = pace
	corner_grip = 4.2
	_probe.size = Vector3(_car.body_size.x + 0.5, 1.0, 0.4)
	_query.shape = _probe
	_nose.size = Vector3(_car.body_size.x * 0.8, 0.8, 0.4)
	_ahead_query.shape = _nose
	_ahead_query.collision_mask = 0b100
	_ahead_query.exclude = [_car.get_rid()]
	_query.collision_mask = 0b10
	if loud:
		_sound(true, pitch)


func _exit_tree() -> void:
	_sound(false)


func _goal() -> Vector3:
	return stand.origin


## Metres to the stop along the last stretch, or a good many while it is still far off.
func left() -> float:
	var local := stand.affine_inverse() * _car.global_position
	return local.z if absf(local.x) < 5.0 and local.z < 55.0 and _path.size() < 16 else 60.0


func _physics_process(delta: float) -> void:
	if _car.driver != null or _car.wrecked:
		_car.engine_on = false
		queue_free()
		return
	if arrived:
		_hold()
		return
	tired = tired + delta if absf(_car.speed) < 0.6 else 0.0
	if _back > 0.0:
		if _is_free_behind():
			_reverse(delta)
			_car.brake = 0.45
			_car.steer *= 0.5
		else:
			_back = 0.0
			_hold()
		return
	var room := left() - FULL_STOP
	var limit := minf(_bend_speed(), sqrt(2.0 * HARD * maxf(room, 0.0)))
	var for_cars := _for_cars()
	limit = minf(limit, minf(_for_people(), for_cars))
	_waited = _waited + delta if for_cars < 0.5 and absf(_car.speed) < 0.4 else 0.0
	if _waited > WAITS:  # that one will not move: back, and round it
		_waited = 0.0
		_tries += 1
		_back = 1.6 + 0.5 * mini(_tries, 4)
		return
	if room < CLOSE and absf(_car.speed) < 0.9 or room < 0.0 and room > -4.0:
		limit = 0.0
		if absf(_car.speed) < 0.3:
			arrived = true
	_car.indicator = 1 if room < DRAW_IN else 0
	_steer_past(_ahead(4.0 + maxf(_car.speed, 0.0) * 0.55), limit, delta)
	if limit < 0.3 and _car.speed > 0.3:
		_car.brake = maxf(_car.brake, 0.4)
	if limit >= 0.3:
		_check_stuck(delta)


## The fastest it may go because of somebody on foot in front.
func _for_people() -> float:
	var speed := maxf(_car.speed, 0.0)
	var basis := _car.global_basis.orthonormalized()
	_query.transform = Transform3D(basis, _car.global_position - basis.z * (_car.body_size.z * 0.5 + 0.3) + Vector3.UP * 0.9)
	_query.motion = -basis.z * (3.0 + speed * 1.6)
	var space := _car.get_world_3d().direct_space_state
	if not space.intersect_shape(_query, 1).is_empty():
		return 0.0
	var free := space.cast_motion(_query)[0]
	return INF if free >= 1.0 else sqrt(2.0 * HARD * maxf(free * _query.motion.length() - 1.6, 0.0))


## The fastest it may go because of what drives or stands right in front. It goes round where there is room, but no closer than it can stop.
func _for_cars() -> float:
	var speed := maxf(_car.speed, 0.0)
	var basis := _car.global_basis.orthonormalized()
	var reach := 4.0 + speed * 0.4 + speed * speed / (2.0 * HARD)
	_ahead_query.transform = Transform3D(basis, _car.global_position - basis.z * (_car.body_size.z * 0.5 + 0.3) + Vector3.UP * 0.9)
	_ahead_query.motion = -basis.z * reach
	var space := _car.get_world_3d().direct_space_state
	var free := space.cast_motion(_ahead_query)
	if free[0] >= 1.0:
		return INF
	_ahead_query.transform.origin += _ahead_query.motion * free[1]
	_ahead_query.motion = Vector3.ZERO
	var pace := 0.0
	for hit in space.intersect_shape(_ahead_query, 1):
		if hit.collider is RigidBody3D:
			pace = (hit.collider as RigidBody3D).linear_velocity.dot(-basis.z)
	# Whoever comes towards it leaves less room by the time it has stopped. Down to a crawl it may still squeeze by.
	return maxf(maxf(pace, 0.0) + sqrt(2.0 * HARD * maxf(free[0] * reach - 1.6 + minf(pace, 0.0) * 1.2, 0.0)), 1.6 if free[0] * reach > 0.7 else 0.0)


func _is_free_behind() -> bool:
	var basis := _car.global_basis.orthonormalized()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _nose
	query.exclude = [_car.get_rid()]
	query.collision_mask = 0b110
	query.transform = Transform3D(basis, _car.global_position + basis.z * (_car.body_size.z * 0.5 + 1.0) + Vector3.UP * 0.9)
	return _car.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## It cannot get any further.
func is_jammed() -> bool:
	return _tries >= 5 or tired > 22.0


## Siren off at the scene; the beacons stay on for those who come by.
func quiet() -> void:
	_sound(false)
	_car.beacons = true
