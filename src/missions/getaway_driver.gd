class_name GetawayDriver
extends RouteDriver
## Someone fleeing Ines by car. Heads for one far junction after another, picking ways that lead away from her, and eases
## off a little when she falls behind, so that a mistake costs ground instead of the whole chase.

signal stopped  # gave up, was pinned or lost the car

const SPEED := 25.0  # m/s, on an open road
const NEAR := 28.0  # with her this close he drives as hard as he can
const FAR := 110.0  # and from here on he believes he is clear
const REPLAN := 1.6
const TOUGH := 1.9  # his car takes this many times the usual knocks, or one good shunt would end the chase
const GIVES_UP := 0.42  # share of a car's usual health at which he pulls over
const PINNED := 4.0  # seconds stuck with her beside him
const PINNED_RANGE := 11.0

var chaser: Node3D
var off := false  # has set off

var _target := Vector3.INF
var _pinned := 0.0
var _over := false


func _ready() -> void:
	_car = get_parent() as Car
	_car.engine_on = true
	_car.health = _car.spec.health * TOUGH
	_hold()


## Pulls away.
func set_off() -> void:
	off = true


func has_stopped() -> bool:
	return _over


## How much more he will take before he gives up, from 1 to 0.
func nerve() -> float:
	return clampf((_car.health / _car.spec.health - GIVES_UP) / (TOUGH - GIVES_UP), 0.0, 1.0)


## Distance to her, in metres.
func lead() -> float:
	return _car.global_position.distance_to(chaser.global_position)


func _physics_process(delta: float) -> void:
	if _over or _car.wrecked or not off:
		_hold()
		if _car.wrecked:
			_stop()
		return
	_pinned = _pinned + delta if absf(_car.speed) < 1.2 and lead() < PINNED_RANGE else 0.0
	if nerve() <= 0.0 or _car.flooded > 1.0 or _pinned > PINNED:
		_stop()
		return
	if _back > 0.0:
		_reverse(delta)
		return
	if not _target.is_finite() or _car.global_position.distance_to(_target) < 45.0:
		_target = _pick()
		_plan_wait = 0.0
	_plan_wait -= delta
	if _plan_wait <= 0.0:
		_plan_wait = REPLAN
		_plan(_target)
	var speed := SPEED * pace(lead())
	_steer_past(_ahead(5.0 + maxf(_car.speed, 0.0) * 0.55), minf(speed, _bend_speed()), delta)
	_check_stuck(delta)


## Share of his usual speed for a lead of so many metres.
static func pace(gap: float) -> float:
	return lerpf(1.06, 0.42, smoothstep(NEAR, FAR, gap))


func _goal() -> Vector3:
	return _target if _target.is_finite() else _car.global_position


func _stop() -> void:
	if _over:
		return
	_over = true
	_car.engine_on = false
	_car.indicator = 2
	_hold()
	stopped.emit()


## A junction well away, reached without turning back past her.
func _pick() -> Vector3:
	var at := _car.global_position
	var heading := -_car.global_basis.z
	var from_her := (at - chaser.global_position).normalized()
	var near := graph.roads_near(at, 900.0)
	var best := graph.junctions[graph.nearest_junction(at)]
	var most := -INF
	for attempt in 24:
		var road := graph.roads[near[rng.randi_range(0, near.size() - 1)]]
		if road.district == &"sound":
			continue  # nobody flees onto a bridge that may be shut
		var spot := graph.junctions[road.a if rng.randf() < 0.5 else road.b]
		var way := spot - at
		var far := way.length()
		if far < 120.0:
			continue
		way /= far
		var worth := way.dot(heading) * 1.4 + way.dot(from_her) - absf(far - 420.0) / 420.0 + rng.randf() * 0.5
		if worth > most:
			most = worth
			best = spot
	return best
