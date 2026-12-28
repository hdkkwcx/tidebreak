extends PlaceCase
## A rider at a red light: past the standing cars to the front, off before them and back into the lane. And where that must not be.

const TICKS := 120


## Lights as this test wants them.
class Lights extends TrafficSignals:
	enum { NOBODY, OURS, THEIRS }
	var turn := NOBODY
	var ours := -1

	func may_go(junction: int, _heading: Vector3, road := -1) -> bool:
		return not graph.signalled.get(junction, false) or turn == OURS and road == ours or turn == THEIRS and road != ours


var _lights: Lights
var _road := -1
var _from_a := true
var _rider: Bike
var _driver: RiderDriver
var _knocks := 0


## A road that ends at lights, with so many lanes each way.
func _find(lanes: int, long := 85.0) -> bool:
	var graph := _world.atlas.graph
	for id in graph.roads.size():
		var road := graph.roads[id]
		if road.lanes != lanes or road.length < long or _world.atlas.info[id].half_width < road.lanes * road.lane_width + 0.3:
			continue
		for from_a: bool in [true, false]:
			var junction := road.b if from_a else road.a
			if graph.signalled.get(junction, false) and graph.links[junction].size() > 2:
				_road = id
				_from_a = from_a
				return true
	return false


func _car(type: StringName, lane: int, before: float, drives := true) -> Car:
	var graph := _world.atlas.graph
	var along := graph.roads[_road].length - TrafficDriver.INSET - before
	var car := Car.create(type)
	car.transform = graph.lane_transform(_road, _from_a, lane, along).translated(Vector3.UP * 0.25)
	_world.game.population.add_child(car)
	if drives:
		var driver := RiderDriver.new() if car is Bike else TrafficDriver.new()
		driver.graph = graph
		driver.signals = _lights
		car.add_child(driver)
		driver.start(_road, _from_a, lane, along)
		Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(_world.game.population.rng, &"civilian")))
	return car


## The red light, with the cars given as [type, lane, metres before the end], and a rider who comes from behind.
func _queue(lanes: int, cars: Array, lane: int, type := &"scooter") -> bool:
	await _open()
	if not _find(lanes):
		return false
	var graph := _world.atlas.graph
	_lights = Lights.new()
	_lights.graph = graph
	_lights.ours = _road
	var middle := graph.lane_transform(_road, _from_a, 0, graph.roads[_road].length - 40.0)
	_world.load_around(middle.origin)
	_world.game.player.place(Transform3D(Basis.IDENTITY, _world.atlas.frontage(_road, 1.0, graph.roads[_road].length * 0.5).origin + Vector3.UP * 0.2))
	await physics_frames(20)
	for one: Array in cars:
		_car(one[0], one[1], one[2])
	await physics_frames(TICKS * 4)
	_rider = _car(type, lane, 68.0) as Bike
	_driver = _rider.find_children("*", "RiderDriver", false, false)[0]
	_knocks = 0
	_rider.impact.connect(func(_strength: float, _at: Vector3) -> void: _knocks += 1)
	return true


func _watch(seconds: float, until: Callable) -> bool:
	for i in int(seconds * 20.0):
		await physics_frames(6)
		if until.call():
			return true
	return false


func _clear() -> void:
	TrafficDriver.kept_clear.clear()
	for child in _world.game.population.get_children():
		if child is Car:
			child.queue_free()
	_world.atlas.graph.crossing.clear()
	_world.atlas.graph.asked.clear()
	await physics_frames(5)


func _goes_through(lanes: int, cars: Array, lane: int, type: StringName) -> void:
	var what := "%s in lane %d of %d" % [type, lane, lanes]
	if not await _queue(lanes, cars, lane, type):
		check(false, "no road with %d lanes and lights" % lanes)
		return
	var began := await _watch(20.0, func() -> bool: return _driver.way == RiderDriver.Way.PASSING)
	check(began, "%s: never pulls out" % what)
	var there := await _watch(30.0, func() -> bool: return _driver.way == RiderDriver.Way.FRONT and _rider.speed < 0.2)
	check(there, "%s: never comes to the front, %.0f m before it" % [what, _driver._exit_distance() - _driver.distance])
	if not there:
		await _clear()
		return
	var road := _world.atlas.graph.roads[_road]
	var middle := _world.atlas.graph.lane_transform(_road, _from_a, 0, _driver.distance)
	check((_rider.global_position - middle.origin).dot(middle.basis.x) > -road.lane_width * 0.5 + 0.4, "%s: it stands on the wrong side of the road" % what)
	check(_rider.foot_down > 0.9 and not _rider.fallen, "%s: no foot down at the front" % what)
	check(_driver.distance + _rider.body_size.z * 0.5 < _driver._exit_distance() + 0.2, "%s: its nose is over the line" % what)
	# The others have their green, then nobody, then it is this road's turn.
	_lights.turn = Lights.THEIRS
	await physics_frames(TICKS * 2)
	check(not is_instance_valid(graph_asked()), "%s: it holds up those who have green" % what)
	_lights.turn = Lights.NOBODY
	await physics_frames(TICKS)
	check(graph_asked() == _driver, "%s: it does not ask to go first" % what)
	_lights.turn = Lights.OURS
	var over := await _watch(20.0, func() -> bool: return _driver.roads_driven > 0)
	check(over, "%s: it does not get away" % what)
	check(not is_instance_valid(graph_asked()), "%s: the others wait for it still" % what)
	await _watch(4.0, func() -> bool: return _driver.distance > TrafficDriver.INSET + 9.0)
	check(_driver.off_line < 0.6 and _driver.aside == 0.0 and not _rider.fallen, "%s: %.2f m off its lane behind the junction" % [what, _driver.off_line])
	var behind := _world.game.population.get_children().filter(func(one: Node) -> bool:
		if not one is Car or one == _rider:
			return false
		var drivers := one.find_children("*", "TrafficDriver", false, false)
		return not drivers.is_empty() and (drivers[0] as TrafficDriver).roads_driven > 0 and (drivers[0] as TrafficDriver).distance > _driver.distance and (drivers[0] as TrafficDriver).road_id == _driver.road_id)
	check(behind.is_empty(), "%s: a car was away before it" % what)
	check(_knocks == 0, "%s: touched something %d times" % [what, _knocks])
	await _clear()


func graph_asked() -> Variant:
	var road := _world.atlas.graph.roads[_road]
	return _world.atlas.graph.asked.get(road.b if _from_a else road.a)


func test_between_the_lanes_and_first_away() -> void:
	var both := [[&"saloon", 0, 2.6], [&"hatch", 0, 9.5], [&"estate", 0, 16.5], [&"saloon", 1, 2.6], [&"van", 1, 10.0]]
	await _goes_through(2, both, 0, &"scooter")
	await _goes_through(2, both, 1, &"road_bike")


## It stays behind the others here: seen to the end of the red light.
func _stays(what: String, lanes: int, cars: Array, lane: int, before := Callable()) -> void:
	if not await _queue(lanes, cars, lane):
		check(false, "%s: no such road" % what)
		return
	if before.is_valid():
		before.call()
	var began := await _watch(16.0, func() -> bool: return _driver.way != RiderDriver.Way.LANE)
	check(not began, "%s: it pulls out all the same, %.2f m aside" % [what, _driver.aside])
	check(_rider.speed < 0.3 and not _rider.fallen and _knocks == 0, "%s: it does not stand quietly behind them" % what)
	await _clear()


func test_where_it_stays_in_the_queue() -> void:
	var one := [[&"saloon", 0, 2.6], [&"hatch", 0, 9.5]]
	await _stays("behind a car whose way is wide", 1, [[&"lorry", 0, 2.6], [&"saloon", 0, 13.0]], 0)
	var graph := _world.atlas.graph
	graph.railed[_road] = true
	await _stays("over rails", 1, one, 0, func() -> void: graph.railed[_road] = true)
	graph.railed.erase(_road)
	# A crew at work on this road.
	await _stays("past a crew", 2, [[&"saloon", 0, 2.6], [&"hatch", 0, 9.5], [&"saloon", 1, 2.6]], 0, func() -> void:
		TrafficDriver.kept_clear.append(_world.game.population.get_children().filter(func(node: Node) -> bool: return node is Car)[0]))
	# A bus on the left has its doors where a rider would come along the kerb, and between two lorries there is no room.
	await _stays("on the door side of a bus", 2, [[&"city_bus", 1, 6.0], [&"saloon", 1, 17.0], [&"lorry", 0, 4.0]], 1)


func test_green_comes_too_early() -> void:
	var both := [[&"saloon", 0, 2.6], [&"hatch", 0, 9.5], [&"estate", 0, 16.5], [&"saloon", 1, 2.6], [&"van", 1, 10.0]]
	check(await _queue(2, both, 0), "no such road")
	check(await _watch(20.0, func() -> bool: return _driver.way == RiderDriver.Way.PASSING and absf(_driver._offset) > 0.8), "never pulls out")
	_lights.turn = Lights.OURS
	check(await _watch(3.0, func() -> bool: return _driver.way == RiderDriver.Way.RETURN), "it goes on past cars that drive")
	check(await _watch(25.0, func() -> bool: return _driver.way == RiderDriver.Way.LANE), "it never finds back into the lane")
	check(await _watch(25.0, func() -> bool: return _driver.roads_driven > 0), "it does not get over the junction")
	check(_knocks == 0 and not _rider.fallen, "touched something %d times" % _knocks)
	await _clear()
