class_name ValetDriver
extends TrafficDriver
## Drives one of Ines's cars to her through the traffic: along a set way, to a set spot, drawn in to the kerb if there is room.

const DRAW_IN := 24.0  # metres before the stop over which the car moves to the kerb
const NEAR_STOP := 8.0  # someone in the road, or a queue, may keep it from the last few metres
const TAIL_ROOM := 13.0  # clear kerb needed behind the stop, to slide in forwards

## The roads still to drive, in order: {road, from_a}. Set before `start`, without the first one.
var legs: Array[Dictionary] = []
var stop_at := 0.0  # distance along the last road
var kerb := 0.0  # how far the kerb is to the right of the lane, for a car this wide; 0 to stop in the lane

var _last := false  # on the road with the stop
var _drawn := false  # the kerb has been looked at


## True once the car stands at its stop.
func is_there() -> bool:
	return _last and distance > stop_at - NEAR_STOP and absf(_car.speed) < 0.4


func _physics_process(delta: float) -> void:
	if _last and not _drawn and stop_at - distance < DRAW_IN + 8.0:
		_drawn = true
		if not _kerb_is_free():
			kerb = 0.0
	_car.indicator = 1 if _last and stop_at - distance < DRAW_IN + 8.0 else 0
	super(delta)


func _may_change() -> bool:
	return false  # its way is set


func _choose_next() -> void:
	if legs.is_empty():
		next_road = -1
		_last = true
		return
	var leg: Dictionary = legs.pop_front()
	next_road = leg.road
	next_from_a = leg.from_a
	var lanes := graph.roads[next_road].lanes
	next_lane = lanes - 1 if legs.is_empty() else mini(lane, lanes - 1)


func _wanted_speed(speed: float) -> float:
	var room := INF
	if _last:
		room = stop_at - distance
	elif legs.is_empty():  # the stop is on the next road, perhaps just round the corner
		room = _exit_distance() - distance + _gap() + stop_at - INSET
	return minf(super(speed), _speed_to_stop(room - 0.4))


func _sample(along: float) -> Transform3D:
	var at := super(along)
	if _last and _drawn and kerb > 0.0:
		at.origin += at.basis.x * kerb * smoothstep(stop_at - DRAW_IN, stop_at - 7.0, along)
	return at


## Whether no parked car stands where this one would draw in.
func _kerb_is_free() -> bool:
	var spot := graph.lane_transform(road_id, from_a, lane, stop_at)
	spot.origin += spot.basis.x * kerb
	for node in _car.get_tree().get_nodes_in_group("cars"):
		var other := node as Car
		if other == _car:
			continue
		var local := spot.affine_inverse() * other.global_position
		if absf(local.x) < 1.9 and absf(local.y) < 3.0 and local.z > -_car.body_size.z - 1.0 and local.z < TAIL_ROOM + 2.0:
			return false
	return true
