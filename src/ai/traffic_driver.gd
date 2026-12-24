class_name TrafficDriver
extends Node
## Drives its parent Car along the road graph with the same controls the player has.

signal stranded  # dead end or stuck: the traffic manager should recycle this car

const INSET := 8.0  # lanes stop this far from a junction's centre
const COMFORT_BRAKING := 3.6
const CORNER_SPEED := 5.2
const LOOK := 18.0  # longest straight look along the lane
const STUCK_AFTER := 25.0

var graph: RoadGraph
var signals: TrafficSignals
var rng := RandomNumberGenerator.new()
var road_id := 0
var from_a := true
var lane := 0
var distance := 0.0
var next_road := -1
var next_from_a := true
var next_lane := 0
var pace := 1.0  # personal share of the speed limit
var roads_driven := 0
var off_line := 0.0

var _car: Car
var _stuck := 0.0
var _yield := 0.0  # how far it has pulled over for a siren, 0 to 1
var _probe := BoxShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()


func start(road: int, forward: bool, on_lane: int, along: float) -> void:
	road_id = road
	from_a = forward
	lane = on_lane
	distance = clampf(along, INSET, _exit_distance())
	_choose_next()


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	_probe.size = Vector3(1.7, 0.9, 0.4)
	_query.shape = _probe
	_query.collision_mask = 0b110
	_query.exclude = [_car.get_rid()]


func _physics_process(delta: float) -> void:
	if _car.driver != null:
		_car.engine_on = false
		queue_free()  # someone has taken the wheel
		return
	var here := _sample(distance)
	distance += (_car.global_position - here.origin).dot(-here.basis.z)
	here = _sample(distance)
	off_line = absf((_car.global_position - here.origin).dot(here.basis.x))
	if distance > _exit_distance() + _gap():
		_advance_road()

	var speed := maxf(_car.speed, 0.0)
	# Look less far ahead in junctions, so tight turns are followed instead of cut.
	var in_turn := distance > _exit_distance() - 3.0 or distance < INSET + 4.0
	var ahead := 2.6 + speed * (0.24 if in_turn else 0.55)
	var lane_point := _sample(distance + ahead)
	_yield = lerpf(_yield, 1.0 if _siren_near() else 0.0, 1.0 - exp(-2.0 * delta))
	var local := _car.global_transform.affine_inverse() * (lane_point.origin + lane_point.basis.x * _yield * 1.1)
	var angle := atan2(local.x, maxf(-local.z, 0.1))
	var wheel := atan(2.0 * _car.body_size.z * 0.61 * sin(angle) / ahead)
	_car.steer = clampf(wheel * (1.0 + speed * 0.055) / _car.max_steer, -1.0, 1.0)
	_car.handbrake = false

	var wanted := _wanted_speed(speed)
	if _yield > 0.5:
		wanted = minf(wanted, 4.0)
	var error := wanted - speed
	if wanted < 0.3 and speed < 0.8:
		# Hold with the handbrake: the foot brake means reverse at a standstill.
		_car.throttle = 0.0
		_car.brake = 0.0
		_car.handbrake = true
	else:
		_car.throttle = clampf(error * 0.35 + 0.05, 0.0, 0.7) if error > 0.0 else 0.0
		_car.brake = clampf(-error * 0.22, 0.0, 1.0) if error < -0.4 and speed > 0.8 else 0.0

	_stuck = _stuck + delta if speed < 0.3 and wanted > 1.0 else 0.0
	if next_road < 0 and distance > _exit_distance() - 3.0 or _stuck > STUCK_AFTER:
		_stuck = 0.0
		stranded.emit()


## True while a patrol car with its siren on comes up from behind.
func _siren_near() -> bool:
	for patrol in PursuitDriver.active:
		var other := patrol.get_parent() as Car
		var offset := other.global_position - _car.global_position
		if offset.length() < 60.0 and offset.dot(_car.global_basis.z) > 0.0 and other.speed > 4.0:
			return true
	return false


func _wanted_speed(speed: float) -> float:
	var road := graph.roads[road_id]
	var wanted := road.speed_limit * pace
	var to_exit := _exit_distance() - distance
	if next_road < 0:
		wanted = minf(wanted, _speed_to_stop(to_exit - 2.0))
	else:
		var out := -graph.lane_transform(road_id, from_a, lane, _exit_distance()).basis.z
		var into := -graph.lane_transform(next_road, next_from_a, next_lane, INSET).basis.z
		var turn := out.angle_to(into)
		if turn > 0.3:
			var corner := lerpf(CORNER_SPEED * 1.6, CORNER_SPEED, clampf((turn - 0.3) / 1.2, 0.0, 1.0))
			wanted = minf(wanted, sqrt(corner * corner + 2.0 * COMFORT_BRAKING * maxf(to_exit, 0.0)))
		var junction := road.b if from_a else road.a
		if signals and to_exit > -1.0 and not signals.may_go(junction, out, road_id):
			# Carry on if it is too late to stop comfortably.
			if speed * speed / (2.0 * COMFORT_BRAKING * 1.5) < to_exit + 1.0:
				wanted = minf(wanted, _speed_to_stop(to_exit - 2.5))
	return minf(wanted, _speed_to_stop(_clear_ahead(speed) - 2.2))


## Drivers brake earlier on a wet road.
func _speed_to_stop(room: float) -> float:
	return sqrt(2.0 * COMFORT_BRAKING * Weather.grip() * room) if room > 0.0 else 0.0


## Free distance in front of the bumper. Looks along the lane in short pieces: on a bend, one long straight look
## leaves the lane and misses a car standing right in front.
func _clear_ahead(speed: float) -> float:
	var reach := 5.0 + speed * 1.2 + speed * speed / (2.0 * COMFORT_BRAKING)
	var nose := _car.body_size.z * 0.5
	var from := _car.global_position - _car.global_basis.z * (nose + 0.3) + Vector3.UP * 0.8
	var basis := _car.global_basis.orthonormalized()
	var space := _car.get_world_3d().direct_space_state
	_query.transform = Transform3D(basis, from)
	_query.motion = Vector3.ZERO
	if not space.intersect_shape(_query, 1).is_empty():
		return 0.0
	var clear := 0.0
	var pieces := ceili(reach / LOOK)
	for i in pieces:
		var ahead := _sample(distance + nose + reach * (i + 1) / pieces)
		var to := ahead.origin + Vector3.UP * 0.8
		_query.transform = Transform3D(basis, from)
		_query.motion = to - from
		var share := space.cast_motion(_query)[0]
		clear += share * _query.motion.length()
		if share < 1.0:
			break
		from = to
		basis = ahead.basis
	return clear


func _exit_distance() -> float:
	return maxf(graph.roads[road_id].length - INSET, INSET)


func _gap() -> float:
	if next_road < 0:
		return 0.0
	var a := graph.lane_transform(road_id, from_a, lane, _exit_distance()).origin
	return maxf(a.distance_to(graph.lane_transform(next_road, next_from_a, next_lane, INSET).origin), 0.5)


## Where the car should be at a distance along its lane, continuing through the junction into the next road.
func _sample(along: float) -> Transform3D:
	var exit := _exit_distance()
	if along <= exit or next_road < 0:
		return graph.lane_transform(road_id, from_a, lane, minf(along, exit + 2.0))
	var gap := _gap()
	if along >= exit + gap:
		return graph.lane_transform(next_road, next_from_a, next_lane, INSET + along - exit - gap)
	var a := graph.lane_transform(road_id, from_a, lane, exit)
	var b := graph.lane_transform(next_road, next_from_a, next_lane, INSET)
	var t := (along - exit) / gap
	var p1 := a.origin - a.basis.z * gap * 0.36
	var p2 := b.origin + b.basis.z * gap * 0.36
	var tangent := a.origin.bezier_derivative(p1, p2, b.origin, t)
	return Transform3D(Basis.looking_at(tangent, Vector3.UP), a.origin.bezier_interpolate(p1, p2, b.origin, t))


func _advance_road() -> void:
	distance = INSET + distance - _exit_distance() - _gap()
	road_id = next_road
	from_a = next_from_a
	lane = next_lane
	roads_driven += 1
	_choose_next()


func _choose_next() -> void:
	var road := graph.roads[road_id]
	var junction := road.b if from_a else road.a
	var options: Array[int] = []
	for id in graph.links[junction]:
		if id != road_id and graph.roads[id].length > INSET * 2.5:
			options.append(id)
	next_road = -1 if options.is_empty() else options[rng.randi_range(0, options.size() - 1)]
	if next_road >= 0:
		next_from_a = graph.roads[next_road].a == junction
		next_lane = mini(lane, graph.roads[next_road].lanes - 1)
