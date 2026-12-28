class_name LongDriver
extends TrafficDriver
## Drives a tractor with its trailer in traffic. It goes only where LongWay found that the pair fits round, by the curve found there, keeps
## its rear axle on that, never backs up, and brakes and takes bends as a heavy load asks for.

const BRAKES := 1.7  ## m/s2 it uses for all that it sees coming.
const SIDEWAYS := 1.1  ## m/s2 in a bend.
const FASTEST := 18.0
const LINE := 13.15  ## Metres from a junction to its middle when its nose stops where a car's would.
const BEHIND := 10.35  ## From its middle to the trailer's doors.
const ASKS_AFTER := 12.0  ## Seconds at the line, after which the others leave it a gap.
const LOOK_EVERY := 12  ## Ticks between two looks at the bends ahead.

var net: Dictionary[Vector2i, Array] = {}  ## See LongWay.
var turn: LongWay.Turn
var waited := 0.0

var _asks := -1
var _bend_pace := FASTEST


func _ready() -> void:
	super()
	braking = BRAKES
	var both := (_car as Tractor).bodies()
	_query.exclude = both
	_room_query.exclude = both
	_room.size.z = (_car as Tractor).whole_length() + 2.0


func _exit_tree() -> void:
	super()
	_ask_no_more()


func _physics_process(delta: float) -> void:
	super(delta)
	if is_queued_for_deletion():
		return
	_car.throttle = minf(_car.throttle * 1.5, 1.0)  # a full load needs all of it uphill
	_ask(delta)
	_car.indicator = 0
	if turn and absf(turn.angle) > 0.45 and _exit_distance() - distance < 38.0:
		_car.indicator = 1 if turn.angle > 0.0 else -1


func _tail() -> float:
	return BEHIND + 3.0


## The rear axle stays on the curve.
func _wheel(speed: float) -> float:
	var in_turn := distance > _exit_distance() - 5.0 or distance < INSET + 16.0
	var ahead := 3.2 + speed * (0.3 if in_turn else 0.7)
	var aim := _sample(distance + ahead)
	var local := _car.global_transform.affine_inverse() * (aim * Vector3(0.45 * _yield, 0, LongWay.REAR)) - Vector3(0, 0, LongWay.REAR)
	var reach := maxf(Vector2(local.x, local.z).length(), 1.0)
	return atan(2.0 * LongWay.BASE * sin(atan2(local.x, maxf(-local.z, 0.1))) / reach)


func _wanted_speed(speed: float) -> float:
	if Engine.get_physics_frames() % LOOK_EVERY == get_instance_id() % LOOK_EVERY:
		_bend_pace = _pace_in_bends()
	return minf(super(speed), _bend_pace)


## What the bends of the next metres allow, for the trailer still in the last one too.
func _pace_in_bends() -> float:
	var most := FASTEST
	var on := -9.0
	while on < 70.0:
		var from := maxf(distance + on, 2.5)
		var bend := _sample(from).basis.z.angle_to(_sample(from + 5.0).basis.z) / 5.0
		most = minf(most, sqrt(SIDEWAYS / maxf(bend, 0.0001) + 2.0 * BRAKES * 0.8 * maxf(on, 0.0)))
		on += 5.0 if on < 20.0 else 10.0
	return maxf(most, 2.5)


## It cannot: the trailer is in the way.
func _room_behind(_reach: float) -> float:
	return 0.0


func _is_nose_to_nose(_speed: float) -> bool:
	return false


# --- Junctions -----------------------------------------------------------------------------------------------------

func _choose_next() -> void:
	turn = null
	next_road = -1
	var open := (net.get(Vector2i(road_id, int(from_a)), []) as Array).filter(func(one: LongWay.Turn) -> bool: return graph.is_open(one.into))
	if open.is_empty():
		return
	turn = open[rng.randi_range(0, open.size() - 1)]
	next_road = turn.into
	next_from_a = graph.roads[next_road].a == turn.junction
	next_lane = LongWay.lane_of(graph.roads[next_road])


func _line_before(_junction: int) -> float:
	return maxf(LINE - turn.leaves, 1.0) + float(graph.setbacks.get(Vector3i(road_id, int(from_a), lane), 0.0)) if turn else 3.0


func _way_over() -> PackedVector3Array:
	return turn.swept if turn else PackedVector3Array()


func _exit_distance() -> float:
	return maxf(graph.roads[road_id].length - (turn.leaves if turn else INSET) + LongWay.REAR, INSET)


func _gap() -> float:
	return turn.length if turn else 0.0


## The middle of the tractor, `along` its way, where the rear axle is on the curve.
func _sample(along: float) -> Transform3D:
	var axle := along - LongWay.REAR
	var leaves := _exit_distance() - LongWay.REAR
	var at: Transform3D
	if turn == null or axle <= leaves:
		at = graph.lane_transform(road_id, from_a, lane, clampf(axle, 0.1, leaves + 2.0))
	elif axle >= leaves + turn.length:
		at = graph.lane_transform(next_road, next_from_a, next_lane, turn.joins + axle - leaves - turn.length)
	else:
		var on := (axle - leaves) / turn.length * (turn.curve.size() - 1)
		var i := clampi(floori(on), 0, turn.curve.size() - 2)
		var way := turn.curve[mini(i + 2, turn.curve.size() - 1)] - turn.curve[maxi(i - 1, 0)]
		at = Transform3D(Basis.looking_at(way, Vector3.UP), turn.curve[i].lerp(turn.curve[i + 1], on - i))
	return at.translated_local(Vector3(0, 0, -LongWay.REAR))


func _advance_road() -> void:
	var over := distance - _exit_distance() - _gap()
	distance = turn.joins + LongWay.REAR + over
	road_id = next_road
	from_a = next_from_a
	lane = next_lane
	roads_driven += 1
	_path = PackedVector3Array()
	_choose_next()


## Asks for a gap once it has stood at the head of the queue for long, as the bus does.
func _ask(delta: float) -> void:
	var junction := turn.junction if turn else -1
	var stuck := turn != null and _car.speed < 0.5 and _booked != junction and distance < _exit_distance() \
			and _exit_distance() - _line_before(junction) - distance < 3.0 and _clear_ahead(0.0) > 3.0
	waited = waited + delta if stuck else 0.0
	if waited > ASKS_AFTER and _room_beyond():
		if not is_instance_valid(graph.asked.get(junction)):
			graph.asked[junction] = self
			_asks = junction
	elif _asks >= 0 and waited == 0.0:
		_ask_no_more()


func _ask_no_more() -> void:
	if _asks >= 0 and graph.asked.get(_asks) == self:
		graph.asked.erase(_asks)
	_asks = -1
