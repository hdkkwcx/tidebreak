extends TestCase
## Shots at people at the wheel and in the saddle: they are hit through the glass, not through the door, and what becomes of them then.

const SAVE := "user://test_shots_in_seats.save"

var _world: Node
var _game: Game
var _crimes: Array[StringName] = []


func _start() -> void:
	_world = (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	_game = _world.game
	_game.director.save_path = SAVE
	add_child(_world)
	_game.population.max_cars = 0
	_game.population.max_people = 0
	_crimes.clear()
	Events.crime_committed.connect(_note)
	await physics_frames(30)


func _note(kind: StringName, _at: Vector3, _how: float) -> void:
	_crimes.append(kind)


func _end() -> void:
	Events.crime_committed.disconnect(_note)
	_world.queue_free()
	await physics_frames(3)


## Somebody in the traffic, as Population puts them there.
func _traffic(type: StringName, away := 40.0) -> Car:
	var graph := _game.graph
	var best := 0
	for id in graph.roads.size():
		if graph.roads[id].length > graph.roads[best].length:
			best = id
	var spot := graph.lane_transform(best, true, 0, away)
	_game.player.place(spot.translated_local(Vector3(9.0, 0.1, 30.0)))
	var car := Car.create(type)
	car.transform = spot.translated(Vector3.UP * 0.3)
	_game.population.add_child(car)
	car.linear_velocity = -spot.basis.z * 6.0
	var driver := RiderDriver.new() if car is Bike else TrafficDriver.new()
	driver.graph = graph
	driver.signals = _game.population.signals
	car.add_child(driver)
	driver.start(best, true, 0, away)
	Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(_game.population.rng, &"civilian")))
	_game.population.cars.append(car)
	await physics_frames(60)
	return car


## One shot from beside the vehicle, straight across it at a height over the hips of whoever sits there.
func _shoot(car: Car, over: float, kind := &"pistol") -> Dictionary:
	var weapon := Weapon.make(kind)
	weapon.spread = 0.0
	weapon.heat = 0.0
	weapon.pellets = 1
	var lean := Basis(Vector3.RIGHT, deg_to_rad(car.spec.recline))
	var at := car.to_global(car.spec.seat + lean * Vector3(0, over, 0))
	var from := at - car.global_basis.x * 8.0
	var traces := Ballistics.fire(weapon, car.get_world_3d().direct_space_state, from, at - from, _game.player, RandomNumberGenerator.new())
	_game._on_shot(traces)
	return traces[0]


func test_the_place_is_where_they_sit() -> void:
	await _start()
	for type: StringName in [&"saloon", &"van", &"lorry", &"patrol", &"scooter", &"road_bike"]:
		var car := Car.create(type)
		car.position = Vector3(0, 60, 0)
		car.freeze = true
		_world.add_child(car)
		var person := CharacterModel.create(CharacterModel.random_look(_game.population.rng, &"civilian"))
		person.always_near = true  # else the clip stands still out here
		Occupant.seat(car, person)
		car.add_child(RiderDriver.new() if car is Bike else TrafficDriver.new())
		for child in car.get_children():
			if child is TrafficDriver:
				child.set_physics_process(false)
		await physics_frames(40)
		var bones := person.skeleton
		var head := bones.global_transform * bones.get_bone_global_pose(bones.find_bone("Head")).origin
		check(Occupant.met(car, head - car.global_basis.x * 5.0, head + car.global_basis.x * 5.0).is_finite(), "%s: a shot at the head passes by" % type)
		var over := head + Vector3.UP * 0.5
		check(not Occupant.met(car, over - car.global_basis.x * 5.0, over + car.global_basis.x * 5.0).is_finite(), "%s: a shot over the head hits" % type)
		car.free()
	await _end()


func test_a_driver_is_hit_through_the_glass() -> void:
	await _start()
	var car := await _traffic(&"saloon")
	check(car.speed > 3.0, "it does not drive")
	var low := _shoot(car, -0.1)
	check(low.collider == car and not low.get("person", false) and Occupant.of(car) != null and not &"assault" in _crimes, "a shot at the door goes through it")
	var shots := 0
	while Occupant.of(car) and shots < 6:
		var trace := _shoot(car, 0.55)
		shots += 1
		check(trace.get("person", false), "shot %d passes through the driver" % shots)
		if shots == 1:
			check(Occupant.of(car) != null and &"assault" in _crimes, "one shot is the end, or no crime: %s" % [_crimes])
	check(shots == 3, "it took %d shots" % shots)
	check(&"killing" in _crimes, "nobody minds: %s" % [_crimes])
	check(car.get_node_or_null(Occupant.FALLEN) != null, "the driver is gone from the seat")
	await physics_frames(120 * 8)
	check(absf(car.speed) < 0.3 and car.handbrake and not car.engine_on, "it drives on by itself at %.1f m/s" % car.speed)
	# Whoever wants the car finds the seat free, and the driver beside it.
	_crimes.clear()
	var people := _game.population.people.size()
	_game.player.enter_car(car)
	await physics_frames(150)
	check(_game.player.car == car and car.get_node_or_null(Occupant.FALLEN) == null, "two in one seat")
	check(_game.population.people.size() == people + 1 and _game.population.people[-1].mood == Pedestrian.Mood.DOWN, "nobody lies beside it")
	check(&"car_theft" in _crimes and not &"killing" in _crimes, "taking it: %s" % [_crimes])
	await _end()


func test_a_rider_is_shot_off() -> void:
	await _start()
	var bike := await _traffic(&"road_bike") as Bike
	var before := bike.health
	var trace := _shoot(bike, 0.5)
	check(trace.hit and trace.get("person", false), "the shot goes through the rider")
	check(Occupant.of(bike) == null and bike.fallen and bike.health == before, "the rider stays in the saddle, or the bike took it")
	await physics_frames(5)
	var thrown := _game.population.people.filter(func(person: Pedestrian) -> bool: return person is ThrownRider)
	check(thrown.size() == 1 and thrown[0].health.current < 60.0 and not thrown[0].health.dead, "nobody came off")
	check(&"assault" in _crimes, "no crime: %s" % [_crimes])
	await physics_frames(120 * 6)
	check(thrown[0].is_up() and thrown[0].mood == Pedestrian.Mood.FLEE, "the rider does not get up and run")
	await _end()


func test_who_is_spared() -> void:
	await _start()
	var car := await _traffic(&"saloon")
	for child in car.get_children():
		if child is TrafficDriver:
			child.free()
	var job := ValetDriver.new()
	car.add_child(job)
	job.set_physics_process(false)
	check(not _shoot(car, 0.55).get("person", false), "one who brings her a car is hit")
	var other := await _traffic(&"patrol", 70.0)
	_shoot(other, 0.55)
	check(&"assaulting_constable" in _crimes, "a constable at the wheel is anybody: %s" % [_crimes])
	await _end()
