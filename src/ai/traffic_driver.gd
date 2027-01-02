class_name TrafficDriver
extends Node
## Drives its parent Car along the road graph with the same controls the player has.

signal stranded  # dead end or stuck: the traffic manager should recycle this car

const LINE_FITS := 2.3  # half the length of the car that the waiting lines are laid out for
const USUAL_BRAKES := 11.0  # m/s2 a saloon can do
const INSET := 8.0  # lanes stop this far from a junction's centre
const SHARP := Vector2(1.8, 1.2)  # radians of a turn to the right from which a car, and a long vehicle, needs more room than INSET gives. At a right angle it has enough
const FURTHEST := 30.0  # metres from a junction at which such a turn may begin or end
const EASY_LOCK := 0.72  # share of its lock with which it takes a sharp corner
const CLOSE_LOOK := 1.8  # metres it aims ahead there: further on it would cut the corner
const SWING_OUT := 0.5  # metres it moves to the left before such a corner if it does not get round otherwise, and in how many
const SWUNG_OVER := 10.0
const CORNER_PULL := 2.2  # m/s2 sideways it takes there
const COMFORT_BRAKING := 3.6
const CORNER_SPEED := 5.2
const LOOK := 18.0  # longest straight look along the lane
const ELBOW := 0.1  # metres it leaves on either side of its body to whoever stands in the street
const WALKING := 2.0  # m/s at which it passes them: from 3 on, a touch hurts
const LOOK_FOR_PEOPLE := 5.0  # metres: 18 straight ones cut a bend by 0.4 m, and whoever stands at the edge is missed
const PEOPLE_EVERY := 6  # ticks from one look to the next
const STUCK_AFTER := 25.0
const WEDGED := 3.0  # seconds of driving on without moving before it takes it that something solid is in the way
const PATHS_APART := 2.5  # two ways through a junction closer than this cannot be driven at once
const TIGHTEST := 2.5  # radius of the sharpest turn worth trying: below it a car swings on to the other side and may stay there
const LONG_ONE := 6.5  # metres from which a vehicle is too long for the sharpest corners
const PATIENCE := Vector3(4.0, 8.0, 14.0)  # seconds nose to nose with another before backing up: off its lane, before one that turns, and in it
const BACK_UP := 7.5  # metres it backs up then
const WORK_ROOM := 9.5  # metres kept free behind an ambulance or a fire engine whose crew is out
const SIREN_REACH := 45.0  # metres from a junction at which others leave it to a car with a siren
const HALTED := 2.0  # seconds after which one that stands in a junction is not on its way any more
const OVER_LINE := 1.6  # metres past its line at which it is on its way: whoever stops there comes to rest up to 1.2 past it
const OVERSTAYED := 10.0  # seconds a car may stand in a junction before the others stop waiting for it

## Service vehicles at the roadside with their crew at work behind them. Nobody drives up close.
static var kept_clear: Array[Car] = []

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
var braking := COMFORT_BRAKING  # m/s2 it uses for all that it sees coming

var _car: Car
var _leaves := INSET  # metres before the junction at which the turn ahead begins,
var _joins := INSET  # and behind it at which it ends
var _joined := INSET  # the same of the turn it has just made
var _bow := Vector2.ZERO  # how far a sharp one is drawn out towards the corner from either end, in metres, and
var _bend := 0.0  # how long it is. 0 for all others
var _corner := INF  # m/s for it
var _last_corner := INF
var _swing := 0.0  # how far it moves to the left for the turn ahead, and has for the last one
var _last_swing := 0.0
var _pedal := 0.22  # how hard it brakes for each m/s too much: a heavy one has to press harder
var _stuck := 0.0
var _tries := 0  # how often it has backed off from something solid, since it last got going
var _held := 0.0  # seconds spent standing inside a junction, or over the line with the right to cross it
var _booked := -1  # the junction this car has the right to cross
var _path := PackedVector3Array()  # its way through, until it is on the next road
var _way := PackedVector3Array()  # the same, kept until the tail is clear, for others to compare with
var _came_from := Vector2i.ZERO  # road and direction, lane
var _room := BoxShape3D.new()
var _room_query := PhysicsShapeQueryParameters3D.new()
var _yield := 0.0  # how far it has pulled over for a siren, 0 to 1
var _probe := BoxShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _wide := BoxShape3D.new()
var _wide_query := PhysicsShapeQueryParameters3D.new()
var _flank := BoxShape3D.new()
var _flank_query := PhysicsShapeQueryParameters3D.new()
var _walker := INF  # metres to the next person who stands before any part of its body
var _passing := 0.0  # metres until its tail is past them
var _rolls := 0.0  # seconds it has gone forwards though it wants to go back
var _backing := 0.0  # metres still to go in reverse
var _facing := 0.0  # seconds spent nose to nose with somebody who does not move either
var _faces_one_that_turns := false


func start(road: int, forward: bool, on_lane: int, along: float) -> void:
	road_id = road
	from_a = forward
	lane = on_lane
	distance = clampf(along, INSET, _exit_distance())
	_choose_next()


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	_pedal = 0.22 * maxf(USUAL_BRAKES * _car.mass / _car.brake_force, 1.0)
	_probe.size = Vector3(1.7, 0.9, 0.4)
	_query.shape = _probe
	_query.collision_mask = 0b110
	_query.exclude = [_car.get_rid()]
	_wide.size = Vector3(_car.body_size.x + 2.0 * ELBOW, 0.9, 0.4)
	_wide_query.shape = _wide
	_wide_query.collision_mask = 0b10
	_wide_query.exclude = [_car.get_rid()]
	_flank.size = Vector3(_car.body_size.x + 0.6, 0.9, _car.body_size.z + 1.0)
	_flank_query.shape = _flank
	_flank_query.collision_mask = 0b10
	_flank_query.exclude = [_car.get_rid()]
	_room.size = Vector3(1.6, 0.9, _car.body_size.z + 1.5)
	_room_query.shape = _room
	_room_query.collision_mask = 0b100
	_room_query.exclude = [_car.get_rid()]


func _exit_tree() -> void:
	_leave_junction()


func _physics_process(delta: float) -> void:
	if _car.driver != null:
		_car.engine_on = false
		queue_free()  # someone has taken the wheel
		return
	var here := _sample(distance)
	# Not below 0: behind the start of its road the same metres would be taken off again in every tick, and it would never find back.
	distance = maxf(distance + (_car.global_position - here.origin).dot(-here.basis.z), 0.0)
	here = _sample(distance)
	off_line = absf((_car.global_position - here.origin).dot(here.basis.x))
	if distance > _exit_distance() + _gap():
		_advance_road()
	elif _may_change() and next_road >= 0 and not graph.is_open(next_road) and distance < _exit_distance():
		_leave_junction()
		_choose_next()  # it was closed after this car had picked it

	var speed := maxf(_car.speed, 0.0)
	_yield = lerpf(_yield, 1.0 if _siren_near() else 0.0, 1.0 - exp(-2.0 * delta))
	_car.steer = _car.steer_for(_wheel(speed))
	_car.handbrake = false
	if _backing > 0.0:
		_back_up(delta)
		return

	if _is_nose_to_nose(speed):
		_facing += delta
		var astray := off_line > 1.0 or here.basis.z.dot(_car.global_basis.z) < 0.8 or is_crossing()
		if _facing > (PATIENCE.x if astray else PATIENCE.y if _faces_one_that_turns else PATIENCE.z) and _room_behind(3.0) > 2.0:
			_facing = 0.0
			_leave_junction()
			_backing = BACK_UP
	else:
		_facing = 0.0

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
		_car.brake = clampf(-error * _pedal, 0.0, 1.0) if error < -0.4 and speed > 0.8 else 0.0

	# Clear of the junction once the tail is off it.
	if _booked >= 0 and _path.is_empty() and distance > _joined + _tail() - 1.0:
		_leave_junction()
	_stuck = _stuck + delta if speed < 0.3 and wanted > 1.0 else 0.0
	if speed > 4.0:
		_tries = 0
	elif _stuck > WEDGED and _tries < 2 and off_line > 1.0 and _room_behind(3.0) > 2.0:
		# It looks out for cars and people only: this is a post or a wall, met on a bend that it took too wide. What stands across its lane
		# is still there after backing off, and whoever sent for the car would only wait longer until it looks for another way.
		_tries += 1
		_backing = BACK_UP
	_held = _held + delta if speed < 0.3 and (distance > _exit_distance() + 1.0 or _booked >= 0 and (_path.is_empty() or distance > _exit_distance() - 1.8)) else 0.0
	if next_road < 0 and distance > _exit_distance() - 3.0 or _stuck > STUCK_AFTER or _held > STUCK_AFTER:
		_stuck = 0.0
		_held = 0.0
		stranded.emit()


## How far its end is behind its middle.
func _tail() -> float:
	return _car.body_size.z * 0.5


## The angle of the front wheels that leads back to the lane some way ahead.
func _wheel(speed: float) -> float:
	# Look less far ahead in junctions, so tight turns are followed instead of cut.
	var enters := distance > _exit_distance() - 3.0
	var in_turn := enters or distance < _joined + 4.0
	var ahead := 2.6 + speed * (0.24 if in_turn else 0.55)
	if in_turn and (_corner if enters else _last_corner) < INF:
		ahead = CLOSE_LOOK + speed * 0.1
	var lane_point := _sample(distance + ahead)
	var local := _car.global_transform.affine_inverse() * (lane_point.origin + lane_point.basis.x * _yield * 1.1)
	var angle := atan2(local.x, maxf(-local.z, 0.1))
	return atan(2.0 * _car.body_size.z * Car.BASE_SHARE * sin(angle) / ahead)


## True while somebody with a siren on comes up from behind.
func _siren_near() -> bool:
	for other in RouteDriver.sirens:
		var offset := other.global_position - _car.global_position
		if offset.length() < 60.0 and offset.dot(_car.global_basis.z) > 0.0 and other.speed > 4.0:
			return true
	return false


## True while somebody with a siren on is about to come through a junction. Those right in front of it had better get out of its way.
func _siren_at(junction: int) -> bool:
	for other in RouteDriver.sirens:
		var to_there := graph.junctions[junction] - other.global_position
		if to_there.length() < SIREN_REACH and other.speed > 4.0 and to_there.dot(-other.global_basis.z) > 0.0 \
				and (other.global_position - _car.global_position).normalized().dot(_car.global_basis.z) < 0.7:
			return true
	return false


## Metres left until the place that a crew at work needs behind its vehicle. Below zero: standing in it.
func _work_ahead() -> float:
	var room := INF
	for other in kept_clear:
		var local := other.global_transform.affine_inverse() * _car.global_position
		if other != _car and absf(local.x) < 3.0 and absf(local.y) < 3.0 and local.z > 0.0 and local.z < 70.0 and other.global_basis.z.dot(_car.global_basis.z) > 0.5:
			room = minf(room, local.z - (other.body_size.z + _car.body_size.z) * 0.5 - WORK_ROOM)
	return room


## Whether it is on its way over a junction: past the end of its lane, or on the next road and still swinging into the lane there.
func is_crossing() -> bool:
	return next_road >= 0 and distance > _exit_distance() + 1.0 or distance < _joined + _car.body_size.z and off_line > 0.8


static func _crosses(car: Car) -> bool:
	for child in car.get_children():
		if child is TrafficDriver:
			return (child as TrafficDriver).is_crossing()
	return false


## Whether it stands before another car that stands and points its way. Whoever waits in a queue, or before a wreck, does not count.
## Where one of the two is turning they need not point straight at each other: a nose often ends up against whoever waits at the line.
func _is_nose_to_nose(speed: float) -> bool:
	if speed > 0.3 or _car.speed < -0.3:
		return false
	if _facing == 0.0 and Engine.get_physics_frames() % 15 != get_instance_id() % 15:
		return false
	if _facing > 0.0 and Engine.get_physics_frames() % 15 != 0:
		return true  # looked at a few times a second
	var basis := _car.global_basis.orthonormalized()
	var nose := _car.body_size.z * 0.5
	var from := _car.global_position - basis.z * (nose + 0.3) + Vector3.UP * 0.8
	var space := _car.get_world_3d().direct_space_state
	# Straight on, and along its way: in a turn that leads past whoever is straight ahead, and into somebody else.
	for on: Vector3 in [Vector3.ZERO, -basis.z * 3.0, _sample(distance + nose + 3.3).origin + Vector3.UP * 0.8 - from]:
		_query.transform = Transform3D(basis, from)
		_query.motion = on
		if on != Vector3.ZERO:
			var share := space.cast_motion(_query)
			if share[0] >= 1.0:
				continue
			_query.transform.origin += on * share[1]
			_query.motion = Vector3.ZERO
		for hit in space.intersect_shape(_query, 2):
			var other := hit.collider as Car
			if other and other.engine_on and other.linear_velocity.length() < 0.5:
				var facing := other.global_basis.z.dot(basis.z)
				_faces_one_that_turns = _crosses(other)
				if facing < -0.5 or facing < 0.0 and (is_crossing() or _faces_one_that_turns):
					return true
	return false


## In reverse along the way it came, slowly, as long as there is room.
func _back_up(delta: float) -> void:
	_backing -= delta * maxf(-_car.speed, 0.15)  # one that cannot move does not try for ever
	var reach := 5.0
	var behind := _sample(maxf(distance - reach, 0.0)).origin
	var local := _car.global_transform.affine_inverse() * behind
	var wheel := atan(2.0 * _car.body_size.z * Car.BASE_SHARE * sin(atan2(local.x, maxf(local.z, 0.1))) / reach)
	_car.steer = clampf(wheel / _car.max_steer, -1.0, 1.0)
	_car.throttle = 0.0
	# Tail uphill, it has to push its own weight as well, or it rolls down into whoever it makes room for.
	var weight := _car.mass * 9.8 * maxf(_car.global_basis.z.y, 0.0) / (_car.max_drive_force * 0.5)
	_car.brake = minf(0.45 + weight, 1.0) if _car.speed > -1.6 else 0.0
	_stuck = 0.0
	_rolls = _rolls + delta if _car.speed > 0.1 else 0.0
	if _backing <= 0.0 or _room_behind(1.6) < 1.0 or _rolls > 1.5:  # too steep for it
		_rolls = 0.0
		_backing = 0.0
		_car.brake = 0.0
		_car.handbrake = true


## Something that cannot go round it asks for room, such as a tram.
func give_way() -> void:
	if _backing <= 0.0 and absf(_car.speed) < 0.3 and _room_behind(3.0) > 2.0:
		_leave_junction()
		_backing = BACK_UP


## Free distance behind the bumper, as far as `reach`.
func _room_behind(reach: float) -> float:
	var basis := _car.global_basis.orthonormalized()
	_query.transform = Transform3D(basis, _car.global_position + basis.z * (_car.body_size.z * 0.5 + 0.3) + Vector3.UP * 0.8)
	_query.motion = basis.z * reach
	return _car.get_world_3d().direct_space_state.cast_motion(_query)[0] * reach


func _wanted_speed(speed: float) -> float:
	var road := graph.roads[road_id]
	var wanted := road.speed_limit * pace
	var to_exit := _exit_distance() - distance
	var clear := _clear_ahead(speed) - 2.2
	if next_road < 0:
		wanted = minf(wanted, _speed_to_stop(to_exit - 2.0))
	else:
		var out := -graph.lane_transform(road_id, from_a, lane, _exit_distance()).basis.z
		var into := -graph.lane_transform(next_road, next_from_a, next_lane, _joins).basis.z
		var turn := out.angle_to(into)
		if turn > 0.3:
			var corner := minf(lerpf(CORNER_SPEED * 1.6, CORNER_SPEED, clampf((turn - 0.3) / 1.2, 0.0, 1.0)), _corner)
			wanted = minf(wanted, sqrt(corner * corner + 2.0 * braking * maxf(to_exit, 0.0)))
		var junction := road.b if from_a else road.a
		var line := _line_before(junction)
		if signals and to_exit > -1.0 and not signals.may_go(junction, out, road_id):
			# Carry on if it is too late to stop comfortably.
			if speed * speed / (2.0 * braking * 1.5) < to_exit + 3.5 - line:
				wanted = minf(wanted, _speed_to_stop(to_exit - line))
				_give_up(junction)
		elif to_exit > line - 0.7 and speed < 0.3 and clear <= 0.0:  # past its line it is in the way itself, and keeps its claim
			_give_up(junction)  # whoever stands in front may be waiting for this very car
		elif to_exit > -1.0 and to_exit < 3.5 + line + speed * speed / (2.0 * braking) and not _may_cross(junction, to_exit, speed):
			wanted = minf(wanted, _speed_to_stop(to_exit - line))
	if distance < _joined + 12.0 and off_line > 0.5:
		wanted = minf(wanted, _last_corner)  # not yet round
	if _held >= OVERSTAYED and _others_cross():
		return 0.0
	var work := _work_ahead()
	if work < -1.0 and speed < 0.3 and _room_behind(3.0) > 2.0:
		_backing = minf(-work, 6.0)
	return minf(minf(wanted, _pace_beside_people(speed)), _speed_to_stop(minf(clear, work)))


## It does not wait for those who only stand at the edge of its way, or one of them could close the street. It goes by at walking pace.
func _pace_beside_people(speed: float) -> float:
	_passing = maxf(_passing - speed * get_physics_process_delta_time(), 0.0)
	if _walker < 3.0:
		_passing = _car.body_size.z + 3.0
	elif _passing > 0.0 and _passing < 1.0 and (Engine.get_physics_frames() + get_instance_id()) % PEOPLE_EVERY == 0 and _somebody_beside():
		_passing = 1.0  # they came along with it, or walk the same way
	return WALKING if _passing > 0.0 else maxf(_speed_to_stop(_walker - 2.0), WALKING)


## Whether anybody stands or walks right beside its body.
func _somebody_beside() -> bool:
	_flank_query.transform = Transform3D(_car.global_basis.orthonormalized(), _car.global_position + Vector3.UP * 0.8)
	return not _car.get_world_3d().direct_space_state.intersect_shape(_flank_query, 1).is_empty()


## How far before the junction it waits.
func _line_before(_junction: int) -> float:
	var back := 2.5 + maxf(_car.body_size.z * 0.5 - LINE_FITS, 0.0) + float(graph.setbacks.get(Vector3i(road_id, int(from_a), lane), 0.0))
	return maxf(back + INSET - _leaves, 2.0)  # the line stays where it is, unless the turn begins before it


## Whether a street race has yet to come through a junction, and this road is not part of its course.
func _waits_for_race(junction: int) -> bool:
	return graph.raced.has(junction) and not graph.raced[junction].has(road_id)


## Whether it is on its way over the junction ahead and will not wait there any more. Well before the middle it may have turned in so far
## that it follows its turn even into a road that has been closed.
func goes_over(junctions: Dictionary) -> bool:
	var road := graph.roads[road_id]
	var junction := road.b if from_a else road.a
	return next_road >= 0 and junctions.has(junction) and (_booked == junction or _exit_distance() - distance <= _line_before(junction) - OVER_LINE)


## Books the way through a junction. Refused while someone is crossing it, or when there is no room to get out on the far side.
func _may_cross(junction: int, to_exit: float, speed: float) -> bool:
	if _booked != junction and _waits_for_race(junction) and to_exit > _line_before(junction) - OVER_LINE:  # further on it would stand in the way
		return false
	if graph.links[junction].size() < 3:
		return true  # a bend in the road
	if _booked == junction:
		if to_exit < 1.0 or speed > 0.5 or _room_beyond():
			return true
		_leave_junction()  # it closed up in front of a car that has not set off
		return false
	if not _room_beyond() or _siren_at(junction):
		return false
	var path := _way_over()
	if graph.asked.has(junction) and not _may_go_before(graph.asked[junction], path, junction):
		return false
	var crossing: Array = graph.crossing.get_or_add(junction, [])
	for other: TrafficDriver in crossing:
		if other._held < OVERSTAYED and not _shares_lane(other) and _meets(path, other._way):
			return false
	_leave_junction()
	_booked = junction
	_path = path
	_way = path
	_came_from = Vector2i(road_id * 2 + int(from_a), lane)
	crossing.append(self)
	return true


## A bus that has waited long for a gap goes before all whose way meets its own, unless it has to wait for a race itself.
func _may_go_before(bus: Variant, path: PackedVector3Array, junction: int) -> bool:
	return bus == self or not is_instance_valid(bus) or (bus as TrafficDriver)._waits_for_race(junction) or not _meets(path, (bus as TrafficDriver)._way_over())


## Points along its way through the junction ahead.
func _way_over() -> PackedVector3Array:
	var path := PackedVector3Array()
	var gap := _gap()
	for i in 9:
		path.append(_sample(_exit_distance() + (gap + 3.0) * i / 8.0).origin)
	return path


## Once it has overstayed, the others have stopped waiting for this car. Whether one of them is on its way across now. One that has come
## to a stand does not count: it may be this very car that it cannot get past.
func _others_cross() -> bool:
	if _booked < 0:
		return false
	for other: TrafficDriver in graph.crossing.get(_booked, []):
		if other != self and other.standing() < HALTED and not _shares_lane(other) and _meets(_way, other._way):
			return true
	return false


## Seconds it has stood where others have to get past.
func standing() -> float:
	return _held


## Cars out of the same lane follow one another.
func _shares_lane(other: TrafficDriver) -> bool:
	return other._came_from == Vector2i(road_id * 2 + int(from_a), lane)


static func _meets(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	for p in a:
		for q in b:
			if p.distance_squared_to(q) < PATHS_APART * PATHS_APART:
				return true
	return false


## Lets others across the junction ahead. The one its tail is still in stays booked.
func _give_up(junction: int) -> void:
	if _booked == junction:
		_leave_junction()


func _leave_junction() -> void:
	if _booked >= 0:
		(graph.crossing.get(_booked, []) as Array).erase(self)
	_booked = -1
	_path = PackedVector3Array()


## No car standing where this one would come to rest beyond the junction.
func _room_beyond() -> bool:
	var spot := graph.lane_transform(next_road, next_from_a, next_lane, _joins + _room.size.z * 0.5)
	_room_query.transform = spot.translated(Vector3.UP * 0.8)
	for hit in _car.get_world_3d().direct_space_state.intersect_shape(_room_query, 4):
		if hit.collider is RigidBody3D and (hit.collider as RigidBody3D).linear_velocity.length() < 1.5 or hit.collider is Tram and (hit.collider as Tram).speed < 1.5:
			return false
	return true


## Drivers brake earlier on a wet road.
func _speed_to_stop(room: float) -> float:
	return sqrt(2.0 * braking * Weather.grip() * room) if room > 0.0 else 0.0


## Free distance in front of the bumper. Other cars may stand close beside its way, so for them it looks along a narrow strip;
## `_walker` tells of people across its whole width, or its corner hits those that it believes to be beside it.
func _clear_ahead(speed: float) -> float:
	var reach := 5.0 + speed * 1.2 + speed * speed / (2.0 * braking)
	if (Engine.get_physics_frames() + get_instance_id()) % PEOPLE_EVERY == 0:
		_walker = _free_way(_wide_query, reach, LOOK_FOR_PEOPLE)
	elif _walker != INF:
		_walker = maxf(_walker - speed * get_physics_process_delta_time(), 0.0)
	return _free_way(_query, reach)


## Looks along the lane in short pieces: on a bend, one long straight look leaves the lane and misses a car standing right in front.
func _free_way(query: PhysicsShapeQueryParameters3D, reach: float, longest := LOOK) -> float:
	var nose := _car.body_size.z * 0.5
	var from := _car.global_position - _car.global_basis.z * (nose + 0.3) + Vector3.UP * 0.8
	var basis := _car.global_basis.orthonormalized()
	var space := _car.get_world_3d().direct_space_state
	query.transform = Transform3D(basis, from)
	query.motion = Vector3.ZERO
	if not space.intersect_shape(query, 1).is_empty():
		return 0.0
	var clear := 0.0
	var step := reach / ceili(reach / longest)
	# One piece ends where the lane does: straight on to the road round the corner it would pass beside whoever stands at the line.
	var to_exit := _exit_distance() - distance - nose
	var looked := 0.0
	while looked < reach - 0.01:
		var until := minf(looked + step, reach)
		looked = to_exit if looked < to_exit - 0.5 and until > to_exit else until
		var ahead := _sample(distance + nose + looked)
		var to := ahead.origin + Vector3.UP * 0.8
		query.transform = Transform3D(basis, from)
		query.motion = to - from
		var share := space.cast_motion(query)[0]
		clear += share * query.motion.length()
		if share < 1.0:
			break
		from = to
		basis = ahead.basis
	return clear


func _exit_distance() -> float:
	return maxf(graph.roads[road_id].length - _leaves, INSET)


func _gap() -> float:
	if next_road < 0:
		return 0.0
	if _bend > 0.0:
		return _bend
	var a := graph.lane_transform(road_id, from_a, lane, _exit_distance()).origin
	return maxf(a.distance_to(graph.lane_transform(next_road, next_from_a, next_lane, _joins).origin), 0.5)


## Where the car should be at a distance along its lane, continuing through the junction into the next road.
func _sample(along: float) -> Transform3D:
	var exit := _exit_distance()
	if along <= exit or next_road < 0:
		var out := 0.0
		if _last_swing > 0.0:
			out = _last_swing * (1.0 - smoothstep(_joined, _joined + SWUNG_OVER, along))
		if _swing > 0.0:
			out = maxf(out, _swing * smoothstep(exit - SWUNG_OVER, exit, along))
		return graph.lane_transform(road_id, from_a, lane, minf(along, exit + 2.0)).translated_local(Vector3.LEFT * out)
	var gap := _gap()
	if along >= exit + gap:
		var on := along - exit - gap
		return graph.lane_transform(next_road, next_from_a, next_lane, _joins + on).translated_local(Vector3.LEFT * _swing * (1.0 - smoothstep(0.0, SWUNG_OVER, on)))
	var a := graph.lane_transform(road_id, from_a, lane, exit).translated_local(Vector3.LEFT * _swing)
	var b := graph.lane_transform(next_road, next_from_a, next_lane, _joins).translated_local(Vector3.LEFT * _swing)
	var t := (along - exit) / gap
	var bow := _bow if _bend > 0.0 else Vector2(0.36, 0.36) * gap
	var p1 := a.origin - a.basis.z * bow.x
	var p2 := b.origin + b.basis.z * bow.y
	var tangent := a.origin.bezier_derivative(p1, p2, b.origin, t)
	return Transform3D(Basis.looking_at(tangent, Vector3.UP), a.origin.bezier_interpolate(p1, p2, b.origin, t))


func _advance_road() -> void:
	distance = _joins + distance - _exit_distance() - _gap()
	_joined = _joins
	_last_corner = _corner
	_last_swing = _swing
	road_id = next_road
	from_a = next_from_a
	lane = next_lane
	roads_driven += 1
	_path = PackedVector3Array()  # on its way out
	_choose_next()


## Whether it goes where it likes.
func _may_change() -> bool:
	return true


func _choose_next() -> void:
	var road := graph.roads[road_id]
	var junction := road.b if from_a else road.a
	var options: Array[int] = []
	for id in graph.links[junction]:
		if id != road_id and graph.roads[id].length > INSET * 2.5 and graph.is_open(id):
			options.append(id)
	var easy: Array[int] = options.filter(func(id: int) -> bool: return _radius(id, junction) > TIGHTEST)
	if not easy.is_empty():
		options = easy
	if _car and _car.body_size.z > LONG_ONE:
		easy = options.filter(_gets_round.bind(junction))
		if not easy.is_empty():
			options = easy
	next_road = -1 if options.is_empty() else options[rng.randi_range(0, options.size() - 1)]
	if next_road >= 0:
		next_from_a = graph.roads[next_road].a == junction
		next_lane = mini(lane, graph.roads[next_road].lanes - 1)
	_lay_turn()


## Gives a sharp corner to the right the room that this car needs to get round. It leaves its lane sooner and is in the next one later,
## as near to the kerb as its tail allows.
func _lay_turn(furthest := FURTHEST) -> void:
	_leaves = INSET
	_joins = INSET
	_bend = 0.0
	_corner = INF
	_swing = 0.0
	if next_road < 0 or _car == null:
		return
	var here := graph.roads[road_id]
	var there := graph.roads[next_road]
	var most := Vector2(minf(here.length - distance - 1.0, minf(here.length * 0.4, FURTHEST)), minf(there.length * 0.4, furthest))
	var base := _car.body_size.z * Car.BASE_SHARE
	var needs := base / tan(_car.max_steer * EASY_LOCK)
	var flank := _car.body_size.x * 0.5 + 0.25 + base * base / (2.0 * needs)  # its rear wheels cut the corner
	var legs := Vector2.ZERO  # from either end to where the two lanes would meet
	var turn := 0.0
	for i in 4:
		var a := graph.lane_transform(road_id, from_a, lane, here.length - _leaves).translated_local(Vector3.LEFT * _swing)
		var b := graph.lane_transform(next_road, next_from_a, next_lane, _joins).translated_local(Vector3.LEFT * _swing)
		var on := Vector2(-a.basis.z.x, -a.basis.z.z)
		var off := Vector2(-b.basis.z.x, -b.basis.z.z)
		var between := Vector2(b.origin.x - a.origin.x, b.origin.z - a.origin.z)
		turn = on.angle_to(off)
		if turn < (SHARP.y if _car.body_size.z > LONG_ONE else SHARP.x) or turn > 3.0:
			legs = Vector2.ZERO
			break
		legs = Vector2(between.cross(off), on.cross(between)) / on.cross(off)
		if i == 3:
			break
		# The arc may come as near to the tip of the kerb as its flank allows.
		var wide := 1.0 / cos(turn * 0.5)
		var meet := Vector2(a.origin.x, a.origin.z) + on * legs.x
		var tip := graph.kerb_tip(road_id, from_a, next_road, next_from_a)
		var room := (Vector2(tip.x, tip.z) - meet).dot((off - on).normalized()) - _swing * wide
		var fits := (room - flank) / (wide - 1.0)
		_swing = clampf((needs - fits) * (wide - 1.0) / wide, 0.0, SWING_OUT)
		var leg := minf(needs, fits + _swing * wide / (wide - 1.0)) * tan(turn * 0.5)
		_leaves = clampf(_leaves + leg - legs.x, INSET, maxf(most.x, INSET))
		_joins = clampf(_joins + leg - legs.y, INSET, maxf(most.y, INSET))
	if _leaves == INSET and _joins == INSET or minf(legs.x, legs.y) < 0.5:
		_leaves = INSET
		_joins = INSET
		_swing = 0.0
		return
	_bow = legs * (4.0 / 3.0 * tan(turn * 0.25) / tan(turn * 0.5))
	_bend = minf(legs.x, legs.y) / tan(turn * 0.5) * turn + absf(legs.x - legs.y)
	_corner = sqrt(CORNER_PULL * minf(legs.x, legs.y) / tan(turn * 0.5))


## Whether a long vehicle can get round into another road, with the wheels hard over if need be.
func _gets_round(id: int, junction: int) -> bool:
	next_road = id
	next_from_a = graph.roads[id].a == junction
	next_lane = mini(lane, graph.roads[id].lanes - 1)
	_lay_turn()
	var laid := _corner * _corner / CORNER_PULL if _bend > 0.0 else _radius(id, junction)
	return laid > _car.body_size.z * Car.BASE_SHARE / tan(_car.max_steer)


## How tight the turn into another road would be, in metres, between the usual two places.
func _radius(id: int, junction: int) -> float:
	var into_it := graph.roads[id].a == junction
	var out := graph.lane_transform(road_id, from_a, lane, maxf(graph.roads[road_id].length - INSET, INSET))
	var into := graph.lane_transform(id, into_it, mini(lane, graph.roads[id].lanes - 1), INSET)
	var turn := out.basis.z.angle_to(into.basis.z)
	return out.origin.distance_to(into.origin) / (2.0 * sin(turn * 0.5)) if turn > 0.3 else INF
