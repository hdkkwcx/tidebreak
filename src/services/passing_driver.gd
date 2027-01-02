class_name PassingDriver
extends ServiceDriver
## Takes a long vehicle round what stands before it in the lane: straight back until it has room to pull out, a look for whoever comes
## the other way, then along a line drawn past the obstacle and into the lane again.

const ROOM := 12.5  # metres before the obstacle that it would like for pulling out
const BESIDE := 0.6  # metres left between the two
const HOME := 14.0  # metres in which it draws in again
const KERB := 1.3  # how far right of its lane it can go
const PATIENT := 15.0  # seconds it lets others by
const STEP_ON := 1.0
const ACROSS := 0.5  # radians off the lane: it does not merely stand at the kerb

enum Part { BACK, LOOK, ROUND }

var part := Part.BACK
var rescue: Rescue

var _line := PackedVector3Array()
var _at := 0  # the point of the line it is at
var _far := 0  # and the one where it is past
var _side := 0.0
var _clock := 0.0
var _backed := 0.0
var _halted := 0.0


func _init() -> void:
	loud = false
	pace = 4.5


func comes_by(there: Callable) -> bool:
	return _meets(_line.slice(_at), there)


func _ready() -> void:
	super()
	_car.handbrake = false


func _physics_process(delta: float) -> void:
	if _car.driver != null or _car.wrecked:
		_car.engine_on = false
		queue_free()
		return
	_clock += delta
	match part:
		Part.BACK: _go_back(delta)
		Part.LOOK: _look()
		Part.ROUND: _go_on(delta)


func _next(what: Part) -> void:
	part = what
	_clock = 0.0
	_halted = 0.0


# ---- back ------------------------------------------------------------------------------------------------------------------

func _go_back(delta: float) -> void:
	var gap := INF
	var frame := _car.global_transform.affine_inverse()
	for other in rescue.in_the_way(_car):
		for corner in _corners(other):
			gap = minf(gap, -(frame * corner).z - _car.body_size.z * 0.5)
	var here := rescue._where(_car)
	var lane := graph.lane_transform(here.road, here.from_a, 0, here.along)
	var ahead := -(lane.basis.inverse() * _car.global_basis.z)
	if absf(atan2(ahead.x, -ahead.z)) > ACROSS:  # its nose may be up against a house, which is not in its lane but lets it no further
		gap = minf(gap, _to_wall())
	_backed += maxf(-_car.speed, 0.0) * delta
	if gap >= ROOM or _backed > ROOM + 4.0 or not _is_free_behind() or _clock > 12.0:
		_hold()
		if absf(_car.speed) < 0.2:
			_draw_line()
			_next(Part.LOOK)
		return
	_car.steer = clampf(atan2(ahead.x, -ahead.z) * 2.0, -1.0, 1.0)  # brings the nose back in line
	_car.handbrake = false
	_car.throttle = 0.0
	_car.brake = 0.5 if _car.speed > -1.8 else 0.0


## Metres from its nose to the next wall, INF if there is none near.
func _to_wall() -> float:
	var basis := _car.global_basis.orthonormalized()
	var nose := _car.global_position - basis.z * _car.body_size.z * 0.5 + Vector3.UP * 1.2
	var out := INF
	for side: float in [-0.4, 0.4]:
		var from := nose + basis.x * side * _car.body_size.x + basis.z * 0.5
		var hit := _car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - basis.z * (ROOM + 0.5), 1))
		if not hit.is_empty() and hit.normal.y < 0.6:  # a slope is not a wall
			out = minf(out, from.distance_to(hit.position) - 0.5)
	return out


static func _corners(other: Car) -> Array[Vector3]:
	var half := other.body_size * 0.5
	return [other.to_global(Vector3(half.x, 0, half.z)), other.to_global(Vector3(-half.x, 0, half.z)),
			other.to_global(Vector3(half.x, 0, -half.z)), other.to_global(Vector3(-half.x, 0, -half.z))]


# ---- the line --------------------------------------------------------------------------------------------------------------

## The lane from here on in steps of a metre, shifted to one side where something stands.
func _draw_line() -> void:
	_path.clear()
	_line.clear()
	_at = 0
	var way := rescue.way_past(_car)
	lay(graph, way, 0.0)
	var lane := PackedVector3Array([_path[0]])
	for i in range(1, _path.size()):
		var steps := maxi(roundi(_path[i - 1].distance_to(_path[i]) / STEP_ON), 1)
		for k in steps:
			lane.append(_path[i - 1].lerp(_path[i], float(k + 1) / steps))
	var half := _car.body_size * 0.5
	var off := _beside(lane, _car.global_position)
	var near := INF
	var far := 0.0
	var left := INF
	var right := -INF
	for other in rescue.in_the_way(_car):
		for corner in _corners(other):
			var there := _beside(lane, corner)
			near = minf(near, there.x)
			far = maxf(far, there.x)
			left = minf(left, there.y)
			right = maxf(right, there.y)
	_side = left - half.x - BESIDE
	if right + half.x + BESIDE < KERB:
		_side = right + half.x + BESIDE
	if near == INF:
		_side = 0.0
		near = off.x + ROOM
	var out := maxf(near - half.z - off.x, 4.0)
	_far = ceili(far + half.z + 0.8)
	for i in range(maxi(floori(off.x), 0), lane.size()):
		var shift := lerpf(off.y, _side, smoothstep(0.0, 1.0, clampf((i - off.x) / out, 0.0, 1.0)))
		if i > _far:
			shift = lerpf(_side, 0.0, smoothstep(0.0, 1.0, clampf((i - _far) / HOME, 0.0, 1.0)))
		_line.append(lane[i] + _right(lane, i) * shift)
	_far -= maxi(floori(off.x), 0)


static func _right(lane: PackedVector3Array, i: int) -> Vector3:
	var on := lane[mini(i + 1, lane.size() - 1)] - lane[maxi(i - 1, 0)]
	return on.slide(Vector3.UP).normalized().cross(Vector3.UP)


## Metres along the lane, and metres to the right of it.
static func _beside(lane: PackedVector3Array, at: Vector3) -> Vector2:
	var best := 0
	for i in lane.size():
		if lane[i].distance_squared_to(at) < lane[best].distance_squared_to(at):
			best = i
	var right := _right(lane, best)
	var gap := at - lane[best]
	return Vector2(best + gap.dot(Vector3.UP.cross(right)), gap.dot(right))


# ---- out and past ----------------------------------------------------------------------------------------------------------

func _look() -> void:
	_hold()
	_car.indicator = -1 if _side < 0.0 else 1
	if _clock > 1.0 and (_clock > PATIENT or not _somebody_comes()):
		_next(Part.ROUND)


func _somebody_comes() -> bool:
	var frame := _car.global_transform.affine_inverse()
	for node in get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		var local := frame * other.global_position
		if other != _car and other.engine_on and local.z < 0.0 and local.z > -55.0 and absf(local.x - _side) < 2.6 and other.linear_velocity.dot(_car.global_basis.z) > 1.0:
			return true
	return false


func _go_on(delta: float) -> void:
	while _at < _line.size() - 1 and _line[_at + 1].distance_squared_to(_car.global_position) <= _line[_at].distance_squared_to(_car.global_position):
		_at += 1
	if _at >= mini(_far + int(HOME), _line.size() - 4):
		arrived = true
		_car.indicator = 0
		return
	_car.indicator = (-1 if _side < 0.0 else 1) if _at < _far else (1 if _side < 0.0 else -1)
	_ahead_query.exclude = _passed()
	var limit := minf(pace, minf(_for_people(), _for_cars()))
	# Steered by the rear axle, which would otherwise cut the corner.
	var base := _car.body_size.z * 0.61
	var aim := _line[mini(_at + ceili(base * 0.5 + 3.0), _line.size() - 1)]
	var local := _car.global_transform.affine_inverse() * aim + Vector3(0, 0, -base * 0.5)
	var angle := atan2(local.x, -local.z)
	_car.steer = clampf(atan(2.0 * base * sin(angle) / maxf(Vector2(local.x, local.z).length(), 3.0)) / _car.max_steer, -1.0, 1.0)
	var error := limit - maxf(_car.speed, 0.0)
	_car.handbrake = limit < 0.3 and _car.speed < 0.8
	_car.throttle = clampf(error * 0.4 + 0.1, 0.0, 0.7) if error > 0.0 else 0.0
	_car.brake = clampf(-error * 0.3, 0.0, 1.0) if error < -0.4 else 0.0
	_halted = _halted + delta if absf(_car.speed) < 0.3 else 0.0
	if _halted > 7.0:  # wedged, or somebody will not give way: back, and once more
		_backed = 0.0
		_next(Part.BACK)


## What it goes round is no reason to brake.
func _passed() -> Array[RID]:
	var out: Array[RID] = [_car.get_rid()]
	for other in rescue.in_the_way(_car):
		out.append(other.get_rid())
	return out
