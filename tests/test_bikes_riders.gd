extends TestCase
## Riders in the traffic: how many there are, that they stay up, and what becomes of one who is hit or pulled off.

const TICKS := 120

var _world: Node
var _game: Game


func _start(cars := 0) -> Game:
	_world = (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	_game = _world.game
	_game.director.save_path = "user://test_bikes_riders.save"
	add_child(_world)
	_game.population.max_cars = cars
	_game.population.max_people = 0
	await physics_frames(30)
	return _game


func _end() -> void:
	_world.queue_free()
	await physics_frames(3)


## Somebody on a motorcycle in the traffic, as Population puts them there.
func _rider(type: StringName, away := 40.0) -> Bike:
	var graph := _game.graph
	var best := -1
	for id in graph.roads.size():
		if graph.roads[id].length > 90.0 and (best < 0 or graph.roads[id].points[0].distance_to(_game.player.global_position) < graph.roads[best].points[0].distance_to(_game.player.global_position)):
			best = id
	var spot := graph.lane_transform(best, true, 0, away)
	var bike := Car.create(type) as Bike
	bike.transform = spot.translated(Vector3.UP * 0.3)
	_game.population.add_child(bike)
	bike.linear_velocity = -spot.basis.z * 6.0
	var driver := RiderDriver.new()
	driver.graph = graph
	driver.signals = _game.population.signals
	bike.add_child(driver)
	driver.start(best, true, 0, away)
	Occupant.seat(bike, CharacterModel.create(CharacterModel.random_look(_game.population.rng, &"civilian")))
	_game.population.cars.append(bike)
	await physics_frames(TICKS)
	return bike


func test_their_share_of_the_traffic() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for mix: StringName in BikeSpec.TRAFFIC:
		var seen := {}
		for i in 4000:
			var which := BikeSpec.or_car(rng, mix)
			seen[which] = seen.get(which, 0) + 1
		for which: StringName in BikeSpec.KINDS:
			var share: float = seen.get(which, 0) / 4000.0
			check(absf(share - BikeSpec.TRAFFIC[mix][which]) < 0.012, "%s: %.3f of the traffic is a %s" % [mix, share, which])
	check(BikeSpec.TRAFFIC.has(&"town") and CarSpec.MIXES.keys().all(func(mix: StringName) -> bool: return BikeSpec.TRAFFIC.has(mix)), "a mix knows no motorcycles")


func test_they_ride_stop_and_stay_up() -> void:
	await _start()
	for type in BikeSpec.KINDS:
		var bike := await _rider(type)
		var driver := bike.find_children("*", "RiderDriver", false, false)[0] as RiderDriver
		var hits := [0]
		bike.impact.connect(func(_strength: float, _at: Vector3) -> void: hits[0] += 1)
		var furthest := 0.0
		var leaned := 0.0
		for i in 60 * 12:
			await physics_frames(10)
			if not is_instance_valid(driver) or bike.fallen:
				break
			furthest = maxf(furthest, driver.off_line)
			leaned = maxf(leaned, absf(bike.lean))
		check(not bike.fallen and is_instance_valid(driver), "the %s fell over by itself" % type)
		if bike.fallen:
			continue
		print("     %-10s %d roads, at most %.2f m off its line and %.0f degrees over" % [type, driver.roads_driven, furthest, rad_to_deg(leaned)])
		check(driver.roads_driven >= 3, "%s: %d roads in a minute" % [type, driver.roads_driven])
		check(furthest < 1.0 and hits[0] == 0, "%s: %.2f m off its line, %d knocks" % [type, furthest, hits[0]])
		check(leaned > 0.05 and leaned < deg_to_rad(32.0), "%s leans %.0f degrees" % [type, rad_to_deg(leaned)])
		# Made to stand, it puts a foot down.
		driver.pace = 0.0
		await physics_frames(TICKS * 8)
		check(bike.speed < 0.3 and bike.foot_down > 0.9 and not bike.fallen and absf(bike.lean) < 0.2, "%s stands badly" % type)
		bike.free()
	await _end()


func _ram(bike: Bike, pace: float, by: Node3D) -> Car:
	var driver := bike.find_children("*", "RiderDriver", false, false)[0] as RiderDriver
	driver.pace = 0.0
	await physics_frames(TICKS * 6)
	var car := Car.create(&"saloon")
	car.transform = bike.global_transform * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(3.2, 0.15, 0))
	_world.add_child(car)
	car.driver = by
	await physics_frames(4)
	car.linear_velocity = -car.global_basis.z * pace
	return car


func _thrown() -> ThrownRider:
	for person in _game.population.people:
		if person is ThrownRider:
			return person
	return null


func test_one_who_is_knocked_down_gets_up_and_runs() -> void:
	await _start()
	var bike := await _rider(&"scooter")
	var crimes: Array[StringName] = []
	var note := func(kind: StringName, _at: Vector3, _severity: float) -> void: crimes.append(kind)
	Events.crime_committed.connect(note)
	var car := await _ram(bike, 6.5, null)
	await physics_frames(TICKS)
	var person := _thrown()
	check(bike.fallen and not bike.engine_on and Occupant.of(bike) == null, "a car at 23 km/h leaves him in the saddle")
	check(person != null and not person.is_up(), "nobody lies there")
	if person == null:
		return
	check(person.health.current < person.health.maximum and not person.health.dead, "%.0f of %.0f left" % [person.health.current, person.health.maximum])
	await physics_frames(TICKS * 9)
	check(person.is_up() and person.collision_layer != 0 and person.is_in_group("pedestrians"), "he does not get up")
	check(person.global_basis.y.y > 0.99 and person.model.ragdoll == null and person.model.position.length() < 0.01, "he stands askew")
	check(crimes.is_empty(), "a crime of nobody's: %s" % [crimes])
	# The empty one can be picked up.
	car.queue_free()
	await physics_frames(5)
	_game.player.enter_car(bike)
	await physics_frames(TICKS * 2)
	check(not bike.fallen and _game.player.car == bike, "nobody can pick it up")
	_game.player.leave_car()
	Events.crime_committed.disconnect(note)
	await _end()


func test_killing_one_is_what_running_somebody_over_is() -> void:
	await _start()
	var bike := await _rider(&"road_bike")
	var crimes: Array[StringName] = []
	var note := func(kind: StringName, _at: Vector3, _severity: float) -> void: crimes.append(kind)
	Events.crime_committed.connect(note)
	await _ram(bike, 17.0, _game.player)
	await physics_frames(TICKS * 2)
	var person := _thrown()
	check(person != null and person.health.dead, "he walks away from 61 km/h")
	check(crimes == [&"killing"], "the police think of it as %s" % [crimes])
	await physics_frames(TICKS * 9)
	check(is_instance_valid(person) and person.mood == Pedestrian.Mood.DOWN, "he got up after all")
	Events.crime_committed.disconnect(note)
	await _end()


func test_pulling_one_off() -> void:
	await _start()
	var bike := await _rider(&"scooter")
	var crimes: Array[StringName] = []
	var note := func(kind: StringName, _at: Vector3, _severity: float) -> void: crimes.append(kind)
	Events.crime_committed.connect(note)
	(bike.find_children("*", "RiderDriver", false, false)[0] as RiderDriver).pace = 0.0
	await physics_frames(TICKS * 6)
	_game.player.place(Transform3D(Basis.IDENTITY, bike.exit_position()))
	await physics_frames(5)
	check(_game.player.nearest_car() == bike, "she cannot reach it")
	_game.player.enter_car(bike)
	await physics_frames(TICKS)
	check(crimes == [&"car_theft"], "the police think of it as %s" % [crimes])
	check(Occupant.of(bike) == null and _game.population.people.size() == 1 and _game.population.people[0].mood == Pedestrian.Mood.FLEE, "he does not run")
	check(not bike.fallen and bike.driver == _game.player and bike.find_children("*", "RiderDriver", false, false).is_empty(), "two ride it")
	Events.crime_committed.disconnect(note)
	await _end()


## A car on its way to a junction sees a bike that stands at the line, from wherever it looks. It once looked past it, to the road round
## the corner.
func test_a_narrow_one_at_the_line_is_seen() -> void:
	await _start()
	var graph := _game.graph
	var looks := 0
	for road in graph.roads.size():
		if graph.roads[road].length < 60.0:
			continue
		var last := graph.roads[road].length - TrafficDriver.INSET
		var bike := Car.create(&"scooter") as Bike
		bike.transform = graph.lane_transform(road, true, 0, last - 1.5).translated(Vector3.UP * 0.15)
		bike.freeze = true
		_game.population.add_child(bike)
		var car := Car.create(&"saloon")
		car.freeze = true
		_game.population.add_child(car)
		var driver := TrafficDriver.new()
		driver.graph = graph
		car.add_child(driver)
		driver.set_physics_process(false)
		for away: float in [8.0, 10.0, 12.0, 14.0]:
			car.global_transform = graph.lane_transform(road, true, 0, last - 1.5 - away).translated(Vector3.UP * 0.3)
			await physics_frames(2)
			driver.start(road, true, 0, last - 1.5 - away)
			var gap := away - (car.body_size.z + bike.body_size.z) * 0.5
			var seen := driver._clear_ahead(6.1)
			looks += 1
			check(seen < gap + 0.8, "road %d: from %.0f m it sees %.1f m of free road, and there are %.1f" % [road, away, seen, gap])
		car.free()
		bike.free()
	print("    %d looks" % looks)
	check(looks >= 16, "only %d looks" % looks)
	await _end()
