class_name RiderDriver
extends TrafficDriver
## Rides a motorcycle in the traffic, by the same rules as the cars. It takes bends at a pace it can lean for, and at a red light it goes
## slowly past those who stand there: between two lanes that go the same way, or along the kerb. It waits beside the first car, rides off
## before it and drops back into its lane. It never leaves its own half of the road for that. Where it does not do it at all: junctions
## without lights, where nobody can say who goes first, and streets with tram rails.

enum Way { LANE, PASSING, FRONT, RETURN }

const SIDEWAYS := 2.5  ## m/s2 in a bend, in the dry.
const CREEP := 2.8  ## Metres per second between standing cars.
const HALF := 0.42  ## Of what the bike takes up from side to side, with its mirrors.
const SPARE := 0.13  ## Left free on each side of that.
const EDGE := 0.35  ## From the outer lane to the kerb, or to the line of the parked cars.
const FRONT_LINE := 1.35  ## From the end of the lane to its middle when it stands beside the first car.
const ROOM := 3.0  ## Metres more than a car leaves to whoever stands ahead, to be able to pull out.
const SLANT := 0.42  ## Metres to the side for each one forwards, when it goes back into its lane.
const SWING := Vector3(1.9, 0.4, 1.0)  ## Measured: metres forwards for each one to the side, more for each m/s, and what the first moment takes.
const SLOWLY := 5.5  ## Metres per second at which it pulls out at the most.
const FAR := 32.0  ## Of the light, when it begins at the most: from further away the red would not last.
const LONG := 6.5  ## On the right of a longer vehicle nobody is seen, and it cuts its bends.
const STANDS := 0.6
const LOOK_EVERY := 8  ## Ticks.
const GIVES_UP := 7.0  ## Seconds of green after which the others need not wait for it any more.

static var passed := 0  ## How often one has begun to pass a queue, and
static var led := 0  ## how often it came to the front of it. For measuring.

var way := Way.LANE
var aside := 0.0  ## Metres to the right of its lane where it wants to ride.

var _offset := 0.0  # the same where it is now
var _bend_pace := 99.0
var _asks := -1
var _crossed := false  # the other roads have green now
var _green_for := 0.0


func _ready() -> void:
	super()
	_probe.size.x = 1.15
	_wide.size.x = maxf(_car.body_size.x, HALF * 2.0) + ELBOW * 2.0


func _exit_tree() -> void:
	super()
	_ask_no_more()


func _physics_process(delta: float) -> void:
	if (_car as Bike).fallen:
		_leave_junction()
		_ask_no_more()
		queue_free()
		return
	if Engine.get_physics_frames() % LOOK_EVERY == get_instance_id() / 2 % LOOK_EVERY and _car.driver == null:
		_bend_pace = _pace_in_bends()
		_look_round()
	if way == Way.LANE:
		_offset = move_toward(_offset, 0.0, maxf(_car.speed, 0.0) * SLANT * delta)
	else:
		_offset = _out()
	super(delta)
	if way == Way.FRONT:
		_go_first(delta)


## What the next metres of its way allow without leaning far.
func _pace_in_bends() -> float:
	var most := 99.0
	var pull := SIDEWAYS * Weather.grip()
	var last := _sample(distance).basis.z
	for on: float in [3.0, 6.0, 9.0, 13.0, 18.0, 25.0, 34.0]:
		var next := _sample(distance + on).basis.z
		var long := 3.0 if on < 10.0 else on * 0.27
		most = minf(most, sqrt(pull / maxf(last.angle_to(next) / long, 0.001) + 2.0 * braking * 0.7 * maxf(on - long, 0.0)))
		last = next
	return maxf(most, 2.6)


## Metres to the right of its lane where it is.
func _out() -> float:
	var here := graph.lane_transform(road_id, from_a, lane, minf(distance, _exit_distance()))
	return (_car.global_position - here.origin).dot(here.basis.x)


func _sample(along: float) -> Transform3D:
	var at := super(along)
	if _offset == 0.0 and aside == 0.0:
		return at
	var exit := _exit_distance()
	var out := move_toward(_offset, aside, maxf(along - distance, 0.0) * SLANT) * (1.0 - smoothstep(exit, exit + maxf(_gap() * 0.7, 4.0), along))
	at.origin += at.basis.x * out
	return at


## Past others it aims for a place close ahead: the usual long look takes nine metres to get out of its lane.
func _wheel(speed: float) -> float:
	var ahead := 1.9 + speed * 0.3
	if way == Way.LANE or distance + ahead > _exit_distance():
		return super(speed)
	var place := graph.lane_transform(road_id, from_a, lane, distance + ahead)
	var out := _out()
	var most := SIDEWAYS * ahead * ahead / (2.0 * maxf(speed * speed, 1.0))
	place.origin += place.basis.x * (out + clampf(aside - out, -most, most))
	var local := _car.global_transform.affine_inverse() * place.origin
	var angle := atan2(local.x, maxf(-local.z, 0.1))
	return atan(2.0 * _car.body_size.z * Car.BASE_SHARE * sin(angle) / ahead)


func _advance_road() -> void:
	super()
	way = Way.LANE
	aside = 0.0
	_offset = 0.0
	_ask_no_more()


func _wanted_speed(speed: float) -> float:
	var wanted := minf(super(speed), _bend_pace)
	match way:
		Way.PASSING:
			wanted = minf(wanted, CREEP)
		Way.RETURN:
			wanted = 0.0
	return wanted


func _line_before(junction: int) -> float:
	if way == Way.LANE:
		return super(junction)
	return FRONT_LINE + float(graph.setbacks.get(Vector3i(road_id, int(from_a), lane), 0.0))


## Whoever stands beside others lets those go who are on their way already.
func _may_cross(junction: int, to_exit: float, speed: float) -> bool:
	if way == Way.PASSING or way == Way.RETURN:
		return false
	if way == Way.FRONT and _booked != junction:
		if graph.asked.get(junction) != self:
			return false
		for other: TrafficDriver in graph.crossing.get(junction, []):
			if _shares_lane(other):  # those of the next lane count only if their way meets his, which is looked at below
				return false
	return super(junction, to_exit, speed)


func _clear_ahead(speed: float) -> float:
	if way != Way.PASSING:
		var clear := super(speed)
		# As far as the look reaches at a standstill is no more than the room it leaves: an open road must not count as somebody there.
		var open := clear > 4.2 + speed * 1.2
		return clear - ROOM if way == Way.LANE and not open and distance < _exit_distance() and distance > _exit_distance() - FAR - 15.0 and _may_pass_here() else clear
	_probe.size.x = HALF * 2.0
	var clear := _way_beside(_query)
	_probe.size.x = 1.15
	var people := _way_beside(_wide_query)
	_walker = people if people < 6.0 else INF  # see `_pace_beside_people`
	return INF if clear >= 6.0 else clear + 2.2 - 0.4


## Close beside others it looks along its very way in short steps, and from where it is rather than from where it should be by now.
func _way_beside(query: PhysicsShapeQueryParameters3D) -> float:
	var space := _car.get_world_3d().direct_space_state
	var nose := _car.body_size.z * 0.5
	var out := _out()
	var from := _car.global_transform.orthonormalized() * Vector3(0, 0.8, -nose - 0.25)
	var clear := 0.0
	for i in 6:
		var on := nose + 0.25 + (i + 1) * 1.0
		var next := _sample(distance + on)
		if distance + on < _exit_distance():
			next = graph.lane_transform(road_id, from_a, lane, distance + on)
			next.origin += next.basis.x * move_toward(out, aside, on * 0.27)
		query.transform = Transform3D(next.basis, from)
		query.motion = next.origin + Vector3.UP * 0.8 - from
		var share := space.cast_motion(query)[0]
		clear += share
		if share < 1.0:
			break
		from = next.origin + Vector3.UP * 0.8
	return clear


# ---- past a queue ----------------------------------------------------------------------------------------------------

func _junction() -> int:
	return graph.roads[road_id].b if from_a else graph.roads[road_id].a


func _is_red() -> bool:
	return not signals.may_go(_junction(), -graph.lane_transform(road_id, from_a, lane, _exit_distance()).basis.z, road_id)


## Whether this is a road for it at all.
func _may_pass_here() -> bool:
	return signals != null and next_road >= 0 and graph.signalled.get(_junction(), false) and not graph.railed.has(road_id)


func _look_round() -> void:
	if not _may_pass_here() or distance > _exit_distance() + 1.0:
		return
	if way != Way.LANE:
		_watch_lights()
	match way:
		Way.LANE:
			var to_line := _exit_distance() - FRONT_LINE - distance
			if to_line > 7.0 and to_line < FAR and _is_red() and _yield < 0.1:
				_pull_out()
		Way.PASSING:
			if not _is_red() or _siren_near() or not _is_still_clear():
				way = Way.RETURN
			elif _exit_distance() - _line_before(0) - distance < 0.7:
				way = Way.FRONT
				_green_for = 0.0
				led += 1
		Way.FRONT:
			if _booked < 0 and (_siren_near() or not _is_red() and graph.asked.get(_junction()) != self):
				way = Way.RETURN
		Way.RETURN:
			if _is_lane_free():
				way = Way.LANE
				aside = 0.0


## Everything that stands or moves on this road near its way: see `_measure`.
func _others(to: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for group: StringName in [&"vehicles", &"trams"]:
		for node in _car.get_tree().get_nodes_in_group(group):
			var there := node as Node3D
			if there != _car and there.global_position.distance_to(_car.global_position) < to - distance + 20.0:
				var at := _measure(there, to)
				if not at.is_empty():
					out.append(at)
	return out


## Where another one is on this road: along it, half its length that way, its flanks from the middle of the lane, to the right, and its pace.
func _measure(other: Node3D, to: float) -> Dictionary:
	# From a guess along its own nose, a few steps along the road lead to the right place.
	var along := distance + (other.global_position - _car.global_position).dot(-_car.global_basis.z)
	var here := Transform3D.IDENTITY
	var offset := Vector3.ZERO
	for i in 4:
		if along < distance - 30.0 or along > to + 30.0:
			return {}
		here = graph.lane_transform(road_id, from_a, lane, along)
		offset = other.global_position - here.origin
		along -= offset.dot(here.basis.z)
	if along < distance - 16.0 or along > to + 10.0 or absf(offset.dot(here.basis.x)) > 12.0 or absf(offset.y) > 3.5:
		return {}
	var size: Vector3 = other.body_size if other is Car else Vector3(2.5, 3.0, 30.0)
	var turn := absf(other.global_basis.z.normalized().dot(here.basis.z))
	var across := sqrt(maxf(1.0 - turn * turn, 0.0))
	var half_wide := (size.x * turn + size.z * across) * 0.5
	var out := offset.dot(here.basis.x)
	return {"what": other, "along": along, "half": (size.z * turn + size.x * across) * 0.5, "left": out - half_wide, "right": out + half_wide,
		"pace": (other as Car).linear_velocity.length() if other is Car else 9.0}


## Begins to pass those who stand ahead, if there is room all the way to the front.
func _pull_out() -> void:
	if _car.speed > SLOWLY or is_instance_valid(graph.asked.get(_junction())) or _siren_near() or _work_ahead() < FAR + 20.0:
		return
	var to := _exit_distance() + 1.0
	var others := _others(to)
	var nose := distance + _car.body_size.z * 0.5
	var first := INF
	for other in others:
		if other.left < 0.6 and other.right > -0.6 and other.along > distance:
			first = minf(first, other.along - other.half)
			if other.pace > STANDS:
				return
	if first - nose > 14.0:
		return  # nobody there, or too early
	for out: float in _choices(others):
		if first - nose > absf(out) * (SWING.x + SWING.y * _car.speed) + SWING.z and _fits(out, others, distance - 3.0, to) and _is_open_road(out, first):
			way = Way.PASSING
			aside = out
			passed += 1
			return


## The lines on which there may be room: between the lanes first, then along the kerb.
func _choices(others: Array[Dictionary]) -> Array[float]:
	var road := graph.roads[road_id]
	var out: Array[float] = []
	var ahead := others.filter(func(other: Dictionary) -> bool: return other.along + other.half > distance)
	if road.lanes > 1:
		var side := 1.0 if lane < road.lanes - 1 else -1.0
		var line := road.lane_width * 0.5 * side
		var low := line - 0.7
		var high := line + 0.7
		for other in ahead:
			if (other.left + other.right) * 0.5 < line:
				low = maxf(low, other.right)
			else:
				high = minf(high, other.left)
		out.append((low + high) * 0.5)
	if lane == road.lanes - 1:
		var flank := 0.0
		for other in ahead:
			if other.left < 0.6 and other.right > 0.0:
				flank = maxf(flank, other.right)
		var line := flank + SPARE + HALF
		if line + HALF <= road.lane_width * 0.5 + EDGE:
			out.append(line)
	return out


## Whether nobody stands or drives on that line between two places on the road.
func _fits(out: float, others: Array[Dictionary], from: float, to: float) -> bool:
	for other in others:
		if other.along + other.half < from or other.along - other.half > to + 2.0:
			continue
		var beside: bool = other.right < out - HALF - SPARE + 0.01 or other.left > out + HALF + SPARE - 0.01
		if not beside:
			return false
		if other.what is Tram or other.what is Trailer or other.what is Tractor:
			return false
		if (other.left + other.right) * 0.5 > out and other.left > out + 1.6:
			continue  # parked, or on the far lane
		if other.pace > STANDS and other.right > -graph.roads[road_id].lane_width * (lane + 0.5):
			return false
		# On the right of these are doors, or a blind side.
		if other.right < out and (other.what as Car).body_size.z > LONG:
			return false
	return true


## Lamps, crates, people: whatever is no vehicle. From where it has pulled out to the front.
func _is_open_road(out: float, from: float) -> bool:
	var space := _car.get_world_3d().direct_space_state
	var mask := _query.collision_mask
	_query.collision_mask = 0b1011
	_probe.size.x = (HALF + ELBOW) * 2.0
	var free := true
	var on := from
	var end := _exit_distance()
	while on < end and free:
		var a := graph.lane_transform(road_id, from_a, lane, on)
		var b := graph.lane_transform(road_id, from_a, lane, minf(on + 5.0, end))
		_query.transform = Transform3D(a.basis, a * Vector3(out, 0.85, 0))
		_query.motion = b * Vector3(out, 0.85, 0) - _query.transform.origin
		free = space.cast_motion(_query)[0] >= 1.0
		on += 5.0
	_query.collision_mask = mask
	_probe.size.x = 1.15
	return free


func _is_still_clear() -> bool:
	var to := _exit_distance() + 1.0
	return _fits(aside, _others(to), distance + _car.body_size.z * 0.5 + 1.0, to) and _work_ahead() > FAR


## Room in the lane beside it, with whoever comes up from behind far enough away.
func _is_lane_free() -> bool:
	var nose := distance + _car.body_size.z * 0.5
	for other in _others(distance + 12.0):
		if other.right < -HALF - 0.2 or other.left > HALF + 0.2 or other.left > aside - 0.1 and aside > 0.0 or other.right < aside + 0.1 and aside < 0.0:
			continue
		var behind: float = distance - _car.body_size.z * 0.5 - other.along - other.half
		var ahead: float = other.along - other.half - nose
		if ahead < 4.5 and behind < 1.2 + other.pace * 1.8:
			return false
	return true


## Whether the others have green.
func _watch_lights() -> void:
	var junction := _junction()
	if not _is_red():
		return
	for road in graph.links[junction]:
		if road != road_id and signals.may_go(junction, graph.junctions[junction] - _far_end(road, junction), road):
			_crossed = true
			return
	_crossed = false


## At the front: asks the others for the first place, but never while the other roads have green, or they would wait for nothing.
func _go_first(delta: float) -> void:
	var junction := _junction()
	if _held > GIVES_UP:
		_ask_no_more()
	if _booked == junction or distance > _exit_distance() + 1.0:
		return  # `_advance_road` lets go of it
	if not _is_red():
		_green_for += delta
		if _green_for > GIVES_UP:
			_ask_no_more()
			way = Way.RETURN
	elif _crossed:
		_ask_no_more()
	elif not is_instance_valid(graph.asked.get(junction)):
		graph.asked[junction] = self
		_asks = junction


func _far_end(road: int, junction: int) -> Vector3:
	return graph.junctions[graph.roads[road].b if graph.roads[road].a == junction else graph.roads[road].a]


func _ask_no_more() -> void:
	if _asks >= 0 and graph.asked.get(_asks) == self:
		graph.asked.erase(_asks)
	_asks = -1
