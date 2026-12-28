class_name FieldForces
extends Node
## What the garrison drives and flies: a car on its round, and in an alarm the cars that bring more men, the armoured car and the helicopter.

const PATROL_WAITS := 12  # looks after which a patrol that cannot go on is taken off
const PATROL := [Vector2(-190, 200), Vector2(-190, -300), Vector2(-380, -380), Vector2(-376, 300)]
const YARD := Vector2(-190, 100)
const RING := Vector2(80.0, 330.0)
const FIRST := 5.0  # seconds from the alarm to the first car
const AGAIN := 26.0
const ARMOUR := 34.0
const WINGS := 14.0  # to the helicopter, or at once when she flies
const MOST_CARS := 3
const FAR := 420.0

var garrison: Garrison
var patrol: Car
var _patrol_waits := 0  # looks in a row at which it stood where the ground ends
var cars: Array[Car] = []
var chaser: Aircraft
var pilot: ChasePilot

var _rng := RandomNumberGenerator.new()
var _wait := 0.0
var _alarm := 0.0
var _car_wait := FIRST
var _armour_sent := false
var _wings_sent := false


func _ready() -> void:
	_rng.randomize()
	garrison.changed.connect(func(state: Garrison.State) -> void:
		if state == Garrison.State.ALARM:
			_alarm = 0.0
			_car_wait = FIRST
			_armour_sent = false
			_wings_sent = is_instance_valid(chaser) and not chaser.wrecked)


func _physics_process(delta: float) -> void:
	var on := garrison.state == Garrison.State.ALARM
	if on:
		_alarm += delta
		_car_wait -= delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.3
	var game := garrison.base.game
	var here := Aircraft.below(game.player)
	_recycle(here)
	if not on:
		if patrol == null and garrison.is_on_base(here):
			_start_patrol(here)
		return
	var flies := game.player.car is Aircraft and (game.player.car as Aircraft).is_airborne()
	if not _wings_sent and (_alarm > WINGS or flies and _alarm > 2.0):
		_wings_sent = true
		_send_wings()
	if not garrison.is_on_base(here) or flies:
		return
	if _alarm > ARMOUR and not _armour_sent:
		_armour_sent = _send(&"armoured_car", here)
	elif _car_wait < 0.0 and cars.size() < MOST_CARS and garrison.soldiers.size() < Garrison.MOST - 4 and _send(&"field_car", here):
		_car_wait = AGAIN


func _recycle(here: Vector3) -> void:
	var seen: Callable = garrison.base.game.population._in_view
	for car: Variant in cars.duplicate():
		if not is_instance_valid(car):
			cars.erase(car)
		elif car.driver != null:
			cars.erase(car)  # hers now
		elif car.global_position.distance_to(here) > FAR or not garrison.base.is_solid.call(car.global_position) \
				or garrison.state == Garrison.State.CALM and car.global_position.distance_to(here) > 60.0 and not seen.call(car.global_position):
			cars.erase(car)
			car.queue_free()
	if patrol and (not is_instance_valid(patrol) or patrol.driver != null or patrol.wrecked):
		patrol = null
	elif patrol and patrol.global_position.distance_to(here) > FAR:
		patrol.queue_free()
		patrol = null
	if patrol:
		patrol.freeze = not garrison.base.is_solid.call(patrol.global_position)  # it waits where the ground ends
		_patrol_waits = _patrol_waits + 1 if patrol.freeze else 0
		if _patrol_waits > PATROL_WAITS and not seen.call(patrol.global_position):
			patrol.queue_free()  # another one may find a way round
			patrol = null
	if chaser and not is_instance_valid(chaser):
		chaser = null
	if chaser and chaser.driver != null:
		chaser.freeze = false
		chaser = null
	if chaser and not chaser.wrecked:
		chaser.freeze = not chaser.engine_on and not garrison.base.is_solid.call(chaser.global_position)
	if chaser and garrison.state != Garrison.State.ALARM and not chaser.engine_on and chaser.global_position.distance_to(here) > 220.0 and not seen.call(chaser.global_position):
		chaser.queue_free()
		chaser = null
	if chaser and chaser.wrecked and chaser.global_position.distance_to(here) > 900.0:
		chaser.queue_free()
		chaser = null


# --- On the roads -------------------------------------------------------------------------------------------------------

func _start_patrol(here: Vector3) -> void:
	var spot := _place(here, Vector2(110.0, 380.0), _points(PATROL))
	if spot == Transform3D.IDENTITY:
		return
	patrol = _car(&"field_car", spot)
	var driver := FieldDriver.new()
	driver.garrison = garrison
	driver.stops = _points(PATROL)
	driver.rng.seed = _rng.randi()
	patrol.add_child(driver)
	if not driver.set_out():
		patrol.queue_free()
		patrol = null  # another place, next time


func _send(type: StringName, here: Vector3) -> bool:
	var spot := _place(here, RING, _points([YARD]))
	if spot == Transform3D.IDENTITY:
		return false
	var car := _car(type, spot)
	var driver := FieldDriver.new()
	driver.garrison = garrison
	driver.armed = type == &"armoured_car"
	driver.crew = 2
	driver.rng.seed = _rng.randi()
	car.add_child(driver)
	cars.append(car)
	return true


func _car(type: StringName, at: Transform3D) -> Car:
	var car := Car.create(type)
	car.transform = at
	garrison.base.game.add_child(car)
	car.paint = car.spec.paints[0]
	car.set_meta(&"field", true)
	Occupant.seat(car, _soldier())
	return car


func _soldier() -> CharacterModel:
	return CharacterModel.create(CharacterModel.random_look(_rng, &"soldier"))


func _points(from: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector2 in from:
		var at := SollenMap.at(p)
		out.append(Vector3(at.x, SollenMap.LEVEL, at.y))
	return out


## A place on one of the base's roads that she cannot see, the nearer to one of `wanted` the better.
func _place(here: Vector3, ring: Vector2, wanted: Array[Vector3]) -> Transform3D:
	var game := garrison.base.game
	var graph := game.graph
	var near := Array(graph.roads_near(here, ring.y)).filter(func(id: int) -> bool: return graph.barred.has(id) and graph.roads[id].length > 24.0)
	var best := Transform3D.IDENTITY
	var least := INF
	for attempt in 16 if not near.is_empty() else 0:
		var id: int = near[_rng.randi() % near.size()]
		var along := _rng.randf_range(10.0, graph.roads[id].length - 10.0)
		var spot := graph.lane_transform(id, _rng.randf() < 0.5, 0, along)
		var away := spot.origin.distance_to(here)
		if away < ring.x or away > ring.y or not garrison.is_on_base(spot.origin) or not garrison.base.is_solid.call(spot.origin) or game.population._in_view(spot.origin):
			continue
		if cars.any(func(car: Car) -> bool: return is_instance_valid(car) and car.global_position.distance_to(spot.origin) < 14.0):
			continue
		var gap := INF
		for goal in wanted:
			gap = minf(gap, goal.distance_to(spot.origin))
		if gap < least:
			least = gap
			best = spot.translated(Vector3.UP * 0.35)
	return best


# --- In the air ---------------------------------------------------------------------------------------------------------

## It starts from the last pad if she does not look, or else comes in from over the sea.
func _send_wings() -> void:
	var game := garrison.base.game
	var pad := SollenMap.at(Airfield.pads()[3])
	var home := Vector3(pad.x, SollenMap.LEVEL + 0.14, pad.y)
	var here := game.player.global_position
	var from := home
	var up: bool = home.distance_to(here) > 200.0 or not garrison.base.is_solid.call(home)
	if up:
		from = home + Vector3.UP * 30.0
	if game.population._in_view(from) and from.distance_to(here) < 420.0:
		var way := ((here - home) * Vector3(1, 0, 1)).normalized()
		from = here + way.rotated(Vector3.UP, 0.6) * 380.0
		from.y = 60.0
		if game.population._in_view(from):
			from = here - way * 380.0
			from.y = 60.0
		up = true
	chaser = Car.create(&"dipper") as Aircraft
	var look := (here - from) * Vector3(1, 0, 1)
	chaser.transform = Transform3D(Basis.looking_at(look.normalized() if look.length() > 1.0 else Vector3.LEFT, Vector3.UP), from)
	game.add_child(chaser)
	chaser.paint = chaser.spec.paints[0]
	chaser.set_meta(&"field", true)
	chaser.spool = 1.0 if up else 0.55
	Occupant.seat(chaser, _soldier())
	pilot = ChasePilot.new()
	pilot.garrison = garrison
	pilot.home = home
	pilot.rng.seed = _rng.randi()
	pilot.gunner = _soldier()
	chaser.add_child(pilot.gunner)
	pilot.gunner.position = Vector3(0.62, 0.74, 0.35)
	pilot.gunner.move(0.0)
	chaser.add_child(pilot)
