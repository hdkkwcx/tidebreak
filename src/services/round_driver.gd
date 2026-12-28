class_name RoundDriver
extends ValetDriver
## Drives a van or a refuse lorry from stop to stop: out from the kerb once the lane behind it is clear, along a set way, and in to the kerb again.

const DRAW_OUT := 13.0  # metres over which it comes out from the kerb
const FREE_AHEAD := 13.0  # clear kerb needed before its nose to come out, and behind its tail to slide in: it is longer and wider than a car
const FREE_BEHIND := 19.0
const MIRROR := 26.0  # metres behind it in which it lets others pass first
const TIRED := 14.0  # seconds after which it pushes out all the same

var out_from := -1.0  # where along its first road it stands at the kerb, and how far to the right of the lane
var out_kerb := 0.0
var first_road := -1

var _waited := 0.0


func _ready() -> void:
	super()
	_probe.size.x = maxf(_probe.size.x, _car.body_size.x - 0.1)  # people beside the lane are nearer to it than to a car


func is_out() -> bool:
	return road_id != first_road or distance > out_from + DRAW_OUT


func _physics_process(delta: float) -> void:
	super(delta)
	if not is_instance_valid(_car) or is_queued_for_deletion():
		return
	if out_from >= 0.0 and not is_out():
		_car.indicator = -1
		if absf(_car.speed) < 0.4:
			_waited += delta


func _wanted_speed(speed: float) -> float:
	var wanted := super(speed)
	if out_from >= 0.0 and road_id == first_road and out_kerb > 1.0 and distance < out_from + 1.0 and _waited < TIRED and _someone_passes():
		return 0.0
	return wanted


func _someone_passes() -> bool:
	var lane_at := graph.lane_transform(road_id, from_a, lane, distance).affine_inverse()
	for node in _car.get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		if other == _car or other.linear_velocity.length() < 1.5:
			continue
		var local := lane_at * other.global_position
		if absf(local.x) < 1.9 and absf(local.y) < 3.0 and local.z > -_car.body_size.z and local.z < MIRROR and (lane_at.basis * other.linear_velocity).z < 0.0:
			return true
	return false


func _sample(along: float) -> Transform3D:
	var at := super(along)
	if out_from >= 0.0 and road_id == first_road and out_kerb > 0.0 and along < out_from + DRAW_OUT:
		at.origin += at.basis.x * out_kerb * (1.0 - smoothstep(out_from + 1.5, out_from + DRAW_OUT, along))
	return at


func _kerb_is_free() -> bool:
	var spot := graph.lane_transform(road_id, from_a, lane, stop_at)
	spot.origin += spot.basis.x * kerb
	var half := _car.body_size.z * 0.5
	return WayIn.is_free(_car, spot, half + FREE_AHEAD, half + FREE_BEHIND)
