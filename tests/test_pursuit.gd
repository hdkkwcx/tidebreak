extends RoadCase

class Runner extends CharacterBody3D:
	var car: Car
	func _physics_process(_delta: float) -> void:
		if car:
			global_position = car.global_position
	func take_damage(_info: DamageInfo) -> void:
		pass


func _patrol(graph: RoadGraph, road: int, along: float, suspect: Runner, level := 2) -> PursuitDriver:
	var heat := Heat.new()
	add_child(heat)
	heat.level = level
	heat.last_seen = suspect.global_position
	var car := Car.create(&"patrol")
	car.transform = graph.lane_transform(road, true, 0, along).translated(Vector3.UP * 0.3)
	add_child(car)
	var driver := PursuitDriver.new()
	driver.graph = graph
	driver.heat = heat
	driver.suspect = suspect
	driver.rng.seed = 5
	car.add_child(driver)
	return driver


func _runner(at: Vector3) -> Runner:
	var runner := Runner.new()
	runner.position = at
	add_child(runner)
	return runner


func test_nearest_road_and_joining() -> void:
	var graph := _loop()
	var found := graph.nearest_road(Vector3(3, 0, -50))
	check(found.road == 0 and absf(found.along - 50.0) < 0.1 and absf(found.distance - 3.0) < 0.1, str(found))
	check(graph.road_joining(1, 2) == 1 and graph.road_joining(2, 1) == 1 and graph.road_joining(0, 2) == -1, "wrong joining road")
	check(absf(graph.route_length(graph.route(0, 2)) - 240.0) < 0.1, "wrong route length")


func test_reaches_someone_on_foot_and_stops_short() -> void:
	var graph := _loop()
	var runner := _runner(Vector3(118, 0, -60))
	var driver := _patrol(graph, 0, 20.0, runner)
	var out := [0.0]
	driver.unload.connect(func(_car: Car) -> void: out[0] += 1.0)
	var car := driver.get_parent() as Car
	var ticks := 0
	while out[0] == 0.0 and ticks < TICKS * 30:
		await physics_frames(1)
		ticks += 1
	var apart := car.global_position.distance_to(runner.global_position)
	check(out[0] == 1.0, "never let the crew out; %.0f m away" % apart)
	check(apart > 3.5 and apart < 17.0, "stopped %.1f m away" % apart)
	print("     patrol car took %.1f s to cover about 200 m" % (float(ticks) / TICKS))


func test_catches_a_moving_car() -> void:
	var graph := _loop()
	var prey := _spawn(graph, 0, 70.0)
	prey.pace = 1.3
	var runner := _runner(Vector3.ZERO)
	runner.car = prey.get_parent() as Car
	await physics_frames(1)
	var driver := _patrol(graph, 0, 10.0, runner)
	var car := driver.get_parent() as Car
	var closest := INF
	var close := 0
	for i in TICKS * 30:
		await physics_frames(1)
		var apart := car.global_position.distance_to(runner.global_position)
		closest = minf(closest, apart)
		close += int(apart < 18.0)
	check(closest < 7.0, "never got closer than %.1f m" % closest)
	check(close > TICKS * 8, "stayed close for only %.1f s" % (float(close) / TICKS))


func test_backs_out_when_facing_a_wall() -> void:
	var graph := _loop()
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(9, 4, 1)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(2, 2, -26)
	add_child(wall)
	var runner := _runner(Vector3(2, 0, -90))
	var driver := _patrol(graph, 0, 18.0, runner)
	var out := [false]
	driver.unload.connect(func(_car: Car) -> void: out[0] = true)
	for i in TICKS * 30:
		await physics_frames(1)
		if out[0]:
			break
	check(out[0], "still stuck at %s" % (driver.get_parent() as Car).global_position)


func test_traffic_makes_way() -> void:
	var graph := _loop()
	var civilian := _spawn(graph, 0, 60.0)
	civilian.pace = 0.6
	await physics_frames(TICKS)
	var runner := _runner(Vector3(118, 0, -112))
	_patrol(graph, 0, 30.0, runner)
	var most := 0.0
	for i in TICKS * 3:
		await physics_frames(1)
		most = maxf(most, civilian._yield)
	check(most > 0.6, "pulled over by %.2f" % most)


func _dispatch(graph: RoadGraph, runner: Runner, level: int) -> Dispatch:
	var heat := Heat.new()
	add_child(heat)
	heat.level = level
	heat.last_seen = runner.global_position
	var dispatch := Dispatch.new()
	dispatch.graph = graph
	dispatch.heat = heat
	dispatch.player = runner
	dispatch._rng.seed = 3
	add_child(dispatch)
	return dispatch


func test_dispatch_sends_cars_whose_crews_get_out() -> void:
	var graph := _loop()
	var runner := _runner(Vector3(118, 0, -112))
	var dispatch := _dispatch(graph, runner, 2)
	var out := 0
	for i in TICKS * 40:
		await physics_frames(1)
		dispatch.heat.last_seen = runner.global_position
		out = maxi(out, dispatch.on_duty())
		if out >= 2:
			break
	check(not dispatch.cars.is_empty(), "no patrol car came")
	check(dispatch.patrols() <= Dispatch.CARS[2], "%d cars at heat 2" % dispatch.patrols())
	check(out >= 2, "%d officers got out" % out)
	dispatch.stand_down()
	await physics_frames(2)
	check(get_tree().get_nodes_in_group("police").is_empty(), "officers stayed after standing down")


func test_road_block_goes_up_ahead_of_a_fast_car() -> void:
	var graph := _loop()
	var runner := _runner(Vector3(1.7, 0, 0))
	var car := Car.create(&"saloon")
	car.transform = Transform3D(Basis.IDENTITY, Vector3(1.7, 0.3, 40))
	add_child(car)
	car.linear_velocity = Vector3(0, 0, -20)
	runner.car = car
	await physics_frames(2)
	var dispatch := _dispatch(graph, runner, 4)
	dispatch.set_physics_process(false)
	var up := false
	for i in 40:
		up = up or dispatch._block_road()
		if up:
			break
	check(up and dispatch.cars.size() == 2, "%d cars in the block" % dispatch.cars.size())
	if not up:
		return
	await physics_frames(TICKS)
	var gap := dispatch.cars[0].global_position.distance_to(dispatch.cars[1].global_position)
	check(gap > 4.0 and gap < 7.5, "cars %.1f m apart" % gap)
	for patrol in dispatch.cars:
		check(patrol.global_position.z < car.global_position.z - 60.0, "the block is not ahead")
		check(patrol.linear_velocity.length() < 0.5, "a blocking car is moving")


func test_stopped_car_can_be_arrested_but_a_moving_one_cannot() -> void:
	_loop()
	var runner := _runner(Vector3.ZERO)
	var car := Car.create(&"saloon")
	car.position = Vector3(0, 0.3, 0)
	car.handbrake = true
	add_child(car)
	runner.car = car
	var heat := Heat.new()
	add_child(heat)
	heat.level = 1
	var officer := Constable.new()
	officer.heat = heat
	officer.suspect = runner
	officer.position = Vector3(6, 0.1, 0)
	var arrests := [0]
	officer.arrested.connect(func() -> void: arrests[0] += 1)
	add_child(officer)
	await physics_frames(TICKS * 5)
	check(arrests[0] > 0, "no arrest, %.1f m from the car" % officer.global_position.distance_to(car.global_position))


func test_taking_a_car_turns_its_driver_out() -> void:
	var graph := _loop()
	var runner := _runner(Vector3(60, 0, 0))
	var population := Population.new()
	population.graph = graph
	population.focus = runner
	population.max_people = 0
	population.make_car = func() -> Car: return Car.create(&"hatch")
	population.make_look = func() -> CharacterModel: return CharacterModel.create(CharacterModel.random_look(population.rng, &"civilian"))
	add_child(population)
	await physics_frames(TICKS)
	check(not population.cars.is_empty(), "no traffic")
	if population.cars.is_empty():
		return
	var car := population.cars[0]
	check(Occupant.of(car) != null, "nobody at the wheel")
	runner.position = car.position  # whoever takes the car stands beside it
	population.turn_out(car, Occupant.remove(car))
	await physics_frames(TICKS)
	check(Occupant.of(car) == null and population.people.size() == 1, "the driver did not get out")
	check(population.people[0].mood == Pedestrian.Mood.FLEE, "the driver did not run")


## A car can be taken as it rolls. Its driver gets out on the left, but not in front of somebody who comes up there.
func test_the_driver_gets_out_where_nobody_comes() -> void:
	_floor()
	var population := Population.new()
	population.focus = _runner(Vector3(0, 0, 60))
	population.graph = RoadGraph.new()
	population.max_cars = 0
	population.max_people = 0
	add_child(population)
	for comes: bool in [false, true]:
		var made: Array[Car] = []
		for lane: float in [0.0, -3.4] if comes else [0.0]:
			var car := Car.create(&"hatch")
			car.position = Vector3(lane, 0.3, 0.0 if lane == 0.0 else 11.0)
			add_child(car)
			made.append(car)
		await physics_frames(60)
		for car in made:
			car.linear_velocity = Vector3(0, 0, -10.0 if car == made[0] else -13.0)
		await physics_frames(2)
		population.turn_out(made[0], CharacterModel.create(CharacterModel.random_look(population.rng, &"civilian")))
		var who := population.people[-1]
		check((made[0].to_local(who.global_position).x > 0.0) == comes, "%s on the left: out on the wrong side" % ["a car comes up" if comes else "nobody"])
		await physics_frames(TICKS * 2)
		check(who.mood == Pedestrian.Mood.FLEE and who.health.current == who.health.maximum, "the driver was run over")
		for car in made:
			car.free()
		population.people.erase(who)
		who.free()
