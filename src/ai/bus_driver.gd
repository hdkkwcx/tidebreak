class_name BusDriver
extends TrafficDriver
## Drives a bus round its line, through the same traffic and under the same rules as everybody else, and stops where people wait.
## BusLine knows the way: `distance` counts from where the bus is off the last junction, for the middle of the bus.
## BusService puts it on the road, sees to the people and takes it off again.

signal arrived  ## its doors begin to open at a stop
signal left  ## they are shut again and it sets off

enum Doing { ROLL, OPENING, OPEN, CLOSING }

const DOORS := 1.1  # seconds to open or shut them
const EASY := 1.2  # m/s2 for all that the driver knows beforehand
const CLIMB := 0.55  # the most of the pedal it uses, for those who stand
const GAP := 2.6  # metres left to whatever stands ahead
const LOOK_EVERY := 0.05
const DODGE_ROOM := 9.0  # metres it needs before a parked car to swing round it
const DODGE_PACE := 3.2
const BESIDE := 0.45  # left between its flank and what it passes
const SIGHT := 45.0  # clear road it wants to see ahead while it is out of its lane
const STRAIGHT := 0.3  # radians: over such a junction it may still be on its way back into its lane
const SHORT := 16.0  # so close to its stop the doors may open if somebody has parked there
const ASKS_AFTER := 10.0  # seconds it waits for a gap at a junction before the others leave it one
const LONGEST := 25.0  # seconds it waits at most for somebody in a doorway

var line: BusLine
var leg := 0
var stop: BusLine.Stop  # the next one, or the one it stands at
var doing := Doing.ROLL
var clock := 0.0  # of the doors
var held_open := false  # somebody is in a doorway; set anew by the service all the time
var linger := 0.0  # seconds more than usual at this stop, to keep its distance from the bus ahead
var alarm := 0.0  # seconds for which it stays where it is, with its doors open
var blocked_by: Node3D
var blocked_for := 0.0

var _exit := 0.0
var _over := 0.0
var _clear := INF
var _next_look := 0.0
var _since := 99.0  # seconds since it last set off
var _body := BoxShape3D.new()
var _body_query := PhysicsShapeQueryParameters3D.new()
var _dodge := Vector4.ZERO  # along the line: begins, is out, begins to go back, is back in its lane
var _aside := 0.0  # how far to the left it goes for that
var _tooted := 0.0
var _over_way := PackedVector3Array()
var _asks := -1  # the junction where it is next
var _waited := 0.0


## Takes its place on the line, under way or at a stop with its doors open.
func start_on(way: BusLine, along: float) -> void:
	line = way
	leg = way.leg_at(along)
	_take_leg()
	distance = INSET + fposmod(along - way.starts[leg], way.track.length)
	_choose_next()
	stop = way.next_stop(along, -0.7)
	if fposmod(stop.halt - along + 0.7, way.track.length) < 1.4:
		doing = Doing.OPEN
		clock = 3.0


func _ready() -> void:
	super()
	braking = 2.4
	_probe.size = Vector3(2.3, 1.1, 0.4)
	_wide.size = Vector3((BusLine.HALF_WIDE + ELBOW) * 2.0, 1.1, 0.4)
	_body.size = Vector3(BusLine.HALF_WIDE * 2.0 + 0.1, 1.3, BusLine.NOSE * 2.0 - 0.3)
	_body_query.shape = _body
	_body_query.collision_mask = 0b100
	_body_query.exclude = [_car.get_rid()]


## Where the middle of the bus is along the line.
func where() -> float:
	return fposmod(line.starts[leg] + distance - INSET, line.track.length)


func stands() -> bool:
	return doing != Doing.ROLL


func _take_leg() -> void:
	var way := line.legs[leg]
	road_id = way.road
	from_a = way.forward
	lane = graph.roads[road_id].lanes - 1
	_exit = INSET + fposmod(line.gates[leg].enter - line.starts[leg], line.track.length)
	_over = fposmod(line.gates[leg].leave - line.gates[leg].enter, line.track.length)


func _choose_next() -> void:
	var after := line.legs[(leg + 1) % line.legs.size()]
	next_road = after.road
	next_from_a = after.forward
	next_lane = graph.roads[next_road].lanes - 1


func _advance_road() -> void:
	distance = INSET + distance - _exit - _over
	_dodge -= Vector4.ONE * (_exit + _over - INSET)
	leg = (leg + 1) % line.legs.size()
	_take_leg()
	roads_driven += 1
	_path = PackedVector3Array()
	_over_way = PackedVector3Array()
	_waited = 0.0
	_choose_next()


func _may_change() -> bool:
	return false  # its way is set


func _exit_distance() -> float:
	return _exit


func _gap() -> float:
	return _over


func _line_before(_junction: int) -> float:
	return line.gates[leg].line


func _sample(along: float) -> Transform3D:
	var at := line.pose(line.starts[leg] + along - INSET)
	var out := _out_of_lane(along)
	if out != 0.0:
		at.origin += at.basis.x * out
	return at


# --- Each tick -----------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_instance_valid(blocked_by):
		blocked_by = null
	if _car.driver == null:
		_since += delta
		_next_look -= delta
		alarm = maxf(alarm - delta, 0.0)
		_work_doors(delta)
		_dodging()
		_ask(delta)
	super(delta)
	if _car.driver:
		return
	_car.throttle = minf(_car.throttle, CLIMB)
	if stands():
		_car.throttle = 0.0
		_car.brake = 0.0
		_car.steer = 0.0
		_car.handbrake = true
		_stuck = 0.0
		_held = 0.0
	_blink()
	var waits := _car.speed < 0.3 and not stands() and blocked_by != null
	blocked_for = blocked_for + delta if waits else 0.0
	_toot(delta)


## The rear axle stays on the track, and the front goes where that leads.
func _wheel(speed: float) -> float:
	var in_turn := distance > _exit - 4.0 and absf(line.gates[leg].turn) > 0.3 or distance < INSET + 8.0
	var ahead := 3.0 + speed * (0.3 if in_turn else 0.7)
	var aim := _sample(distance + ahead) * Vector3(0, 0, BusLine.REAR)
	var room := maxf(line.legs[leg].kerb - line.legs[leg].lane - BusLine.HALF_WIDE - 0.12, 0.0)
	var local := _car.global_transform.affine_inverse() * (aim + _car.global_basis.x * _yield * room) - Vector3(0, 0, BusLine.REAR)
	var reach := maxf(Vector2(local.x, local.z).length(), 1.0)
	return atan(2.0 * BusLine.BASE * sin(atan2(local.x, maxf(-local.z, 0.1))) / reach)


func _wanted_speed(speed: float) -> float:
	if stands():
		return 0.0
	var at := where()
	var inside := distance > _exit - 1.0
	if alarm > 0.0 and not inside:
		if speed < 0.3:
			_open()
		return 0.0
	var wanted := minf(super(speed), minf(line.pace_at(at), line.pace_at(at + speed * 0.4)) * pace)
	if _aside != 0.0:
		wanted = minf(wanted, DODGE_PACE)
	if not inside and not graph.is_open(next_road):  # it waits before a closed street
		wanted = minf(wanted, sqrt(2.0 * EASY * maxf(_exit - _line_before(0) - distance, 0.0)))
	var to_stop := fposmod(stop.halt - at, line.track.length)
	if to_stop > line.track.length - 30.0:
		to_stop = 0.0  # a little past it
	wanted = minf(wanted, sqrt(2.0 * EASY * maxf(to_stop - 0.6, 0.0)))  # so heavy, it always rolls on a little
	if speed < 0.3 and (to_stop < 0.9 or to_stop < SHORT and blocked_for > 2.5 and _is_idle(blocked_by) and _aside == 0.0):
		_open()
		arrived.emit()
		return 0.0
	return wanted


# --- Doors ---------------------------------------------------------------------------------------------------------

func _open() -> void:
	doing = Doing.OPENING
	clock = 0.0
	AudioDirector.play_at(&"bus_doors", _car.global_position + Vector3.UP * 1.5)


## How far they are open, 0 to 1.
func doors() -> float:
	match doing:
		Doing.OPENING: return clampf(clock / DOORS, 0.0, 1.0)
		Doing.OPEN: return 1.0
		Doing.CLOSING: return clampf(1.0 - (clock - 0.6) / DOORS, 0.0, 1.0)
	return 0.0


func _work_doors(delta: float) -> void:
	clock += delta
	match doing:
		Doing.OPENING:
			if clock >= DOORS:
				doing = Doing.OPEN
				clock = 0.0
		Doing.OPEN:
			var enough := clock > BusLine.DWELL + linger and (not held_open or clock > LONGEST + linger)
			if enough and alarm <= 0.0 and _yield < 0.4:
				doing = Doing.CLOSING
				clock = 0.0
				AudioDirector.play_at(&"bus_doors", _car.global_position + Vector3.UP * 1.5, 0.0, 1.06)
		Doing.CLOSING:
			if (held_open or alarm > 0.0) and clock < 0.8:
				doing = Doing.OPENING
				clock = DOORS * 0.5
			elif clock > DOORS + 0.9:
				doing = Doing.ROLL
				_since = 0.0
				_next_look = 0.0
				linger = 0.0
				var at := where()
				if fposmod(stop.halt - at + SHORT, line.track.length) < SHORT * 2.0:  # not after an alarm between two stops
					stop = line.stops[(stop.number + 1) % line.stops.size()]
				left.emit()


## Hazard lights in an alarm; else the side it is about to go to.
func _blink() -> void:
	if alarm > 0.0:
		_car.indicator = 2
	elif stands():
		_car.indicator = 1 if doing != Doing.CLOSING else -1
	elif _since < 3.5 or _aside < 0.0 and distance < _dodge.y:
		_car.indicator = -1
	elif _aside < 0.0 and distance > _dodge.z or fposmod(stop.halt - where(), line.track.length) < 28.0:
		_car.indicator = 1
	elif _exit - distance < 32.0 and absf(line.gates[leg].turn) > 0.45:
		_car.indicator = 1 if line.gates[leg].turn > 0.0 else -1
	else:
		_car.indicator = 0


# --- What stands in its way ----------------------------------------------------------------------------------------

## Free metres ahead of the nose, as it will swing along the track, and beside it where it turns. Looked at some times a second.
func _clear_ahead(speed: float) -> float:
	if _next_look > 0.0:
		_clear -= speed * get_physics_process_delta_time()
		_walker = maxf(_walker - speed * get_physics_process_delta_time(), 0.0)
		return _clear + 2.2 - GAP
	_next_look = LOOK_EVERY
	var reach := 7.0 + speed * 1.2 + speed * speed / (2.0 * braking)
	var free := _look(_query, reach)
	var found := _met
	_walker = _look(_wide_query, reach)  # people before its corners
	if _met == null:
		_walker = INF
	var space := _car.get_world_3d().direct_space_state
	if _aside != 0.0 or absf(line.gates[leg].turn) > 0.3 and distance > _exit - 4.0 or distance < INSET + 9.0:
		var beside := _beside(space, minf(1.0 + speed * 0.5, free), free)
		if beside.x < free:
			free = beside.x
			found = _touched
	_clear = free if found else INF
	if found != blocked_by:
		blocked_by = found
		blocked_for = 0.0
	return _clear + 2.2 - GAP


## Free metres along the track, at most `reach`. `_met` is what ends them.
func _look(query: PhysicsShapeQueryParameters3D, reach: float) -> float:
	_met = null
	var free := 0.0
	var space := _car.get_world_3d().direct_space_state
	var here := _car.global_transform.orthonormalized()
	var nose := Vector3(0, 0.95, -BusLine.NOSE - 0.25)
	var from := here * nose
	query.transform = Transform3D(here.basis, from)
	query.motion = Vector3.ZERO
	var hits := space.intersect_shape(query, 1)
	if not hits.is_empty():
		_met = hits[0].collider
		return 0.0
	while free < reach:
		var piece := 4.0
		var next := _sample(distance + free + piece)
		var to := next * nose
		query.transform = Transform3D(here.basis, from)
		query.motion = to - from
		var share := space.cast_motion(query)
		free += share[0] * piece
		if share[0] < 1.0:
			query.transform.origin += query.motion * minf(share[1] + 0.02, 1.0)
			query.motion = Vector3.ZERO
			hits = space.intersect_shape(query, 1)
			if not hits.is_empty():
				_met = hits[0].collider
			break
		here = next
		from = to
	return free


var _met: Node3D
var _touched: Node3D


## How far it gets before its flank touches something it does not touch yet.
func _beside(space: PhysicsDirectSpaceState3D, first: float, last: float) -> Vector2:
	var now := {}
	_body_query.transform = _car.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0))
	for hit in space.intersect_shape(_body_query, 6):
		now[hit.collider] = true
	for on: float in [first, first + 1.8, first + 3.6]:
		if on > last + 0.5:
			break
		_body_query.transform = _sample(distance + on) * Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0))
		for hit in space.intersect_shape(_body_query, 6):
			if not now.has(hit.collider):
				_touched = hit.collider
				return Vector2(maxf(on - 1.0, 0.0), 0)
	return Vector2(INF, 0)


func _room_beyond() -> bool:
	var gate := line.gates[leg]
	_body_query.transform = line.pose(gate.leave + BusLine.NOSE + 1.0) * Transform3D(Basis.IDENTITY, Vector3(0, 1.05, 0))
	for hit in _car.get_world_3d().direct_space_state.intersect_shape(_body_query, 4):
		if hit.collider is RigidBody3D and (hit.collider as RigidBody3D).linear_velocity.length() < 1.5:
			return false
	return true


## Both flanks of its way over a junction, for others to compare with theirs.
func _way_over() -> PackedVector3Array:
	if not _over_way.is_empty():
		return _over_way
	var out := PackedVector3Array()
	var length := _over + 4.0
	var count := ceili(length / 2.2)
	for i in count + 1:
		var at := line.pose(line.gates[leg].enter - 1.0 + length * i / count)
		at.origin += at.basis.x * _out_of_lane(_exit - 1.0 + length * i / count)
		out.append(at * Vector3(-0.7, 0, 0))
		out.append(at * Vector3(0.7, 0, 0))
		out.append(at * Vector3(0.0, 0, -BusLine.NOSE + 1.0))
	_over_way = out
	return out


## Asks for a gap when it has stood at the head of the queue for long, its light is green and there is room for it on the far side.
func _ask(delta: float) -> void:
	var junction := line.gates[leg].junction
	var to_line := _exit - _line_before(junction) - distance
	var stuck := _car.speed < 0.5 and not stands() and alarm <= 0.0 and to_line < 3.0 and distance < _exit and _booked != junction and graph.is_open(next_road) \
			and blocked_by == null and signals != null and signals.may_go(junction, line.gate_heading(leg), road_id)
	_waited = _waited + delta if stuck else maxf(_waited - delta * 0.1, 0.0)
	if stuck and _waited > ASKS_AFTER and _room_beyond():
		if not is_instance_valid(graph.asked.get(junction)):
			graph.asked[junction] = self
			_asks = junction
	elif _asks >= 0:
		_ask_no_more()


func _ask_no_more() -> void:
	if _asks >= 0 and graph.asked.get(_asks) == self:
		graph.asked.erase(_asks)
	_asks = -1


func _exit_tree() -> void:
	super()
	_ask_no_more()


func _toot(delta: float) -> void:
	_tooted -= delta
	if blocked_for > 4.0 and _tooted <= 0.0 and _is_idle(blocked_by):
		_tooted = 12.0
		AudioDirector.play_at(&"horn_truck", _car.to_global(Vector3(0, 0.8, -4.8)), 0.0, 0.8)


# --- Round a parked car --------------------------------------------------------------------------------------------

## A car that nobody will drive on: empty, burnt out, or left standing by Ines.
func _is_idle(what: Node3D) -> bool:
	var car := what as Car
	if car == null or car.linear_velocity.length() > 0.5:
		return false
	return car.wrecked or car.driver == null and Occupant.of(car) == null or car.driver != null and blocked_for > 8.0


func _out_of_lane(along: float) -> float:
	if _aside == 0.0:
		return 0.0
	return _aside * smoothstep(_dodge.x, _dodge.y, along) * (1.0 - smoothstep(_dodge.z, _dodge.w, along))


func _dodging() -> void:
	if _aside != 0.0:
		if distance > _dodge.w or distance > _exit and _dodge.w < _exit or blocked_for > 4.0 and distance < _dodge.y and _is_idle(blocked_by):
			_aside = 0.0  # done, or it does not fit after all
			_over_way = PackedVector3Array()
		return
	if _backing > 0.0:
		return
	if Engine.get_physics_frames() % 24 != 0 or stands() or not _is_idle(blocked_by) or _clear > 24.0:
		return
	_swing_out(blocked_by as Car)


## Plans a way round it on the left, if the road there is free for long enough. Backs up first if it stands too close for that.
func _swing_out(car: Car) -> void:
	var at := _measure(car)
	if at.is_empty():
		return
	var aside: float = at.left - BusLine.HALF_WIDE - BESIDE
	var from: float = at.along - at.half - BusLine.NOSE
	var to: float = at.along + at.half + BusLine.NOSE + 1.0
	var way := line.legs[leg]
	if aside > -0.2 or way.lane + aside - BusLine.HALF_WIDE < -way.kerb + 0.15:
		return
	var over := to + 9.0 > _exit - _line_before(0)  # it stands at the mouth of the junction: back into the lane on the far side
	var after := line.legs[(leg + 1) % line.legs.size()]
	if over and (absf(line.gates[leg].turn) > STRAIGHT or not graph.is_open(next_road) or to + 9.0 > _exit + _over + 20.0 \
			or after.lane + aside - BusLine.HALF_WIDE < -after.kerb + 0.15):
		return
	var until := maxf(_exit + 10.0, to + SIGHT if over else 0.0)
	for node in get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		if other == car or other == _car or other.global_position.distance_to(_car.global_position) > 90.0:
			continue
		var there := _measure(other, until)
		if there.is_empty():
			continue
		var comes := other.global_basis.z.dot(_car.global_basis.z) < 0.0
		if there.left < aside + BusLine.HALF_WIDE + 0.2 and there.right > aside - BusLine.HALF_WIDE - 0.2 \
				and there.along > distance - (18.0 if other.linear_velocity.length() > 2.0 else 6.0) and there.along - there.half < to + (SIGHT if comes else 6.0):
			return
	if fposmod(stop.halt - where(), line.track.length) < to + 9.0 - distance:
		return  # its stop comes first
	if from - distance < 3.0:
		var back := DODGE_ROOM + distance - from - 3.0
		if blocked_for > 1.5 and _backing <= 0.0 and _room_behind(back + 1.0) > back:
			_backing = back
		return
	_aside = aside
	_dodge = Vector4(distance, maxf(from + 1.5, distance + 5.0), to, to + 9.0)
	if over:
		_over_way = PackedVector3Array()
		if not _may_go_over():
			_aside = 0.0
			_over_way = PackedVector3Array()


## Out of its lane it cannot wait at the line: it needs the junction for itself, and green for long enough to get there.
func _may_go_over() -> bool:
	var junction := line.gates[leg].junction
	var to_line := _exit - _line_before(junction) - distance
	return (signals == null or signals.green_left(junction, line.gate_heading(leg)) > 3.0 + maxf(to_line + 2.0, 0.0) / DODGE_PACE * 1.3) \
			and _may_cross(junction, maxf(_exit - distance, 1.0), 0.0)


## Where a car is on this road: along it, half its length that way, and its flanks from the lane, to the right. Empty if it is elsewhere.
func _measure(car: Car, until := _exit + 10.0) -> Dictionary:
	var best := INF
	var along := 0.0
	var on := maxf(distance - 24.0, INSET - 14.0)
	while on < minf(distance + 96.0, until):
		var gap := _sample(on).origin.distance_squared_to(car.global_position)
		if gap < best:
			best = gap
			along = on
		on += 2.0
	if best > 150.0:
		return {}
	var lane_there := _sample(along)
	var offset := car.global_position - lane_there.origin
	var turn := absf(car.global_basis.z.normalized().dot(lane_there.basis.z))
	var across := sqrt(maxf(1.0 - turn * turn, 0.0))
	var half_long := (car.body_size.z * turn + car.body_size.x * across) * 0.5
	var half_wide := (car.body_size.x * turn + car.body_size.z * across) * 0.5
	var out := offset.dot(lane_there.basis.x)
	return {"along": along - offset.dot(lane_there.basis.z), "half": half_long, "left": out - half_wide, "right": out + half_wide}
