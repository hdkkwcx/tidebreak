class_name ServiceDriver
extends RouteDriver
## Takes an ambulance or a fire engine along a way that is laid out for it, with its siren on, and draws in to the kerb at the end.

const PACE := 17.0
const HARD := 3.6  # m/s2 it brakes with at the end
const DRAW_IN := 24.0
const CLOSE := 1.3
const FULL_STOP := 0.35

## Where it comes to rest.
var stand := Transform3D.IDENTITY
var pitch := 1.0  # of the siren
var arrived := false
var tired := 0.0  # seconds without getting on

var _probe := BoxShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()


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


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	top_speed = PACE
	corner_grip = 4.2
	_probe.size = Vector3(_car.body_size.x + 0.5, 1.0, 0.4)
	_query.shape = _probe
	_query.collision_mask = 0b10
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
		_reverse(delta)
		return
	var room := left() - FULL_STOP
	var limit := minf(_bend_speed(), sqrt(2.0 * HARD * maxf(room, 0.0)))
	limit = minf(limit, _for_people())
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


## It cannot get any further.
func is_jammed() -> bool:
	return _tries >= 5 or tired > 22.0


## Siren off at the scene; the beacons stay on for those who come by.
func quiet() -> void:
	_sound(false)
	_car.beacons = true
