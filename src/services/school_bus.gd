class_name SchoolBus
extends Node3D
## The bus of Hollin Road High School. On school days it stands at the shelter before the school at eight and at a quarter past
## three, with its door open, and pupils get off or on. If Ines is about it comes along the road and drives on again like any other
## car; otherwise it is simply there. Pupils are under the protection of SchoolRule wherever they go, the bus stop included.

enum Stage { AWAY, COMING, STANDING }

## From when to when it stands there, hours of a school day. Cars and the tram behind it have to wait, so not for long: 0.3 are 36 s.
const TIMES: Array[Vector2] = [Vector2(7.86, 8.15), Vector2(15.14, 15.43)]
const SET_OUT := 0.12  # hours before that at which it may set out
const NEAR := 260.0  # metres from the school within which it matters whether it is there
const EVERY := 1.6  # seconds between two pupils at the door
const RIDERS := 10
const BY_BUS := &"by_bus"  # the group of those who came with it or are going to
const DOOR := -1.57  # of the bus, along its length

## In the space of the site, whose z runs away from the road: the shelter, and the way on foot to the main door.
const SHELTER := Vector3(-25.6, 0.0, -2.0)
const TO_SCHOOL: Array[Vector2] = [Vector2(-24.0, 0.2), Vector2(-19.5, 1.3), Vector2(-3.4, 1.8), Vector2(-0.6, 5.0), Vector2(0.4, 20.0), Vector2(0.6, 33.2)]

var game: Game
var hour := func() -> float: return 12.0
var day := func() -> int: return 0
var car: Car
var stage := Stage.AWAY

var _done := Vector2i(-1, -1)  # day and turn that are over with, whatever became of it
var _wait := 0.0
var _door := 0.0
var _riders := 0
var _next := 0.0
var _held := 0.0


## Which of the day's two turns an hour belongs to, or -1.
static func turn_at(at: float, on: int, early := 0.0) -> int:
	if DailyLife.is_weekend(on):
		return -1
	for i in TIMES.size():
		if at >= TIMES[i].x - early and at < TIMES[i].y:
			return i
	return -1


func _turn(early := 0.0) -> int:
	return turn_at(hour.call(), day.call(), early)


func _physics_process(delta: float) -> void:
	if SchoolRule.site == null:
		return
	if stage != Stage.AWAY and (not is_instance_valid(car) or car.driver != null or car.wrecked):
		_lose()
	if stage == Stage.COMING:
		_come(delta)
	elif stage == Stage.STANDING:
		_stand(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var far := game.player.global_position.distance_to(SchoolRule.site.front * SHELTER)
	if stage == Stage.AWAY:
		if _turn(SET_OUT) >= 0 and _done != Vector2i(day.call(), _turn(SET_OUT)) and far < NEAR:
			_set_out()
	elif far > NEAR * 1.3 and not game.population._in_view(car.global_position):
		car.queue_free()
		stage = Stage.AWAY


## The lane on the school's side of the road, with the door of the bus at the shelter: like WayIn.stops.
func stop() -> Dictionary:
	var front := SchoolRule.site.front
	var graph := game.graph
	for at in WayIn.stops(graph, front * SHELTER, 30.0, DOOR):
		if -graph.lane_transform(at.road, at.from_a, 0, at.along).basis.z.dot(front.basis.x) > 0.7:
			return at
	return {}


func _kerb(at: Dictionary) -> float:
	return WayIn.to_kerb(game.graph.roads[at.road], game.map.info[at.road].half_width, CarSpec.named(&"school_bus").body_size.x)


## Puts it in its place if nobody sees that, or on the road out of sight, to drive there.
func _set_out() -> void:
	var at := stop()
	if at.is_empty() or not game.dispatch.is_ready.call(at.at):
		return
	var place := game.graph.lane_transform(at.road, at.from_a, game.graph.roads[at.road].lanes - 1, at.along)
	place.origin += place.basis.x * _kerb(at)
	var population := game.population
	if _turn() >= 0 and not population._in_view(place.origin) and _is_empty(place):
		_make(place.translated(Vector3.UP * 0.2))
		car.handbrake = true
		car.engine_on = true
		stage = Stage.STANDING
		return
	var way := WayIn.search(game.graph, at, Vector2(70.0, 330.0), game.rescue._is_hidden, game.dispatch.is_ready)
	if way.is_empty():
		return
	_make(way.start)
	car.linear_velocity = -way.start.basis.z * 6.0
	var driver := ValetDriver.new()
	driver.graph = game.graph
	driver.signals = population.signals
	driver.legs = way.legs
	driver.stop_at = way.stop_at
	driver.kerb = _kerb(at)
	driver.pace = 0.85
	car.add_child(driver)
	driver.start(way.first.road, way.first.from_a, way.lane, way.along)
	stage = Stage.COMING


func _is_empty(place: Transform3D) -> bool:
	return get_tree().get_nodes_in_group("vehicles").all(func(other: Car) -> bool: return other.global_position.distance_to(place.origin) > 10.0)


func _make(at: Transform3D) -> void:
	car = Car.create(&"school_bus")
	car.transform = at
	add_child(car)
	Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(game.population.rng, &"civilian")))
	_door = 0.0
	_riders = 0
	_next = 1.5
	_held = 0.0


func _come(delta: float) -> void:
	var driver: ValetDriver = null
	for child in car.get_children():
		if child is ValetDriver and not child.is_queued_for_deletion():
			driver = child
	_held = _held + delta if absf(car.speed) < 0.4 else 0.0
	if driver and driver.is_there():
		driver.free()
		car.engine_on = true
		stage = Stage.STANDING
	elif driver == null or _held > 45.0 and not game.population._in_view(car.global_position):
		car.queue_free()  # it tries again
		stage = Stage.AWAY


func _stand(delta: float) -> void:
	car.throttle = 0.0
	car.brake = 0.0
	car.steer = 0.0
	car.handbrake = true
	car.indicator = 2
	var turn := _turn(SET_OUT)
	_door = move_toward(_door, 1.0 if turn >= 0 else 0.0, delta / 1.1)
	car.model.slide_door(_door)
	if turn >= 0:
		if _door >= 1.0 and _turn() >= 0:
			_board(delta, turn == 0)
	elif _door <= 0.0:
		_done = Vector2i(day.call(), 0 if hour.call() < 12.0 else 1)
		car.handbrake = false
		car.indicator = 0
		game.rescue.send_off(car)
		car = null
		stage = Stage.AWAY


## Pupils get off in the morning and walk in; in the afternoon they come out of the school and get on.
func _board(delta: float, morning: bool) -> void:
	_next -= delta
	var population := game.population
	if _next > 0.0 or _riders >= RIDERS or population.people.size() >= population.max_people + RIDERS:  # the campus alone fills the streets
		return
	_next = EVERY * population.rng.randf_range(0.8, 1.5)
	var front := SchoolRule.site.front
	var step := car.to_global(Vector3(car.body_size.x * 0.5 + 0.5, 0.0, DOOR))
	var path := PackedVector3Array([Vector3(step.x, front.origin.y + 0.1, step.z)])
	for p in TO_SCHOOL:
		path.append(front * Vector3(p.x, 0.1, p.y))
	if not morning:
		path.reverse()
		path = path.slice(1 if _riders > 3 else 2 + _riders % 3)  # the first are half way there already
		if population._noticed(path[0]):
			return  # nobody steps out of thin air in front of her
	_riders += 1
	var person := Pedestrian.new()
	person.rng.seed = population.rng.randi()
	person.model = population.make_look_of.call(&"pupil")
	person.path = path
	person.goes = &"once"
	person.position = path[0] + Vector3.UP * 0.1
	person.gone.connect(func(who: Pedestrian) -> void:
		population.people.erase(who)
		who.queue_free())
	person.add_to_group(BY_BUS)
	population.add_child(person)
	population.people.append(person)


## Somebody has taken it, or it is a wreck: no other comes in its place this time.
func _lose() -> void:
	_done = Vector2i(day.call(), maxi(_turn(SET_OUT), 0))
	if is_instance_valid(car):
		car.model.slide_door(0.0)
		car.indicator = 0
		car.reparent(game.population)
		game.population.cars.append(car)
	car = null
	stage = Stage.AWAY
