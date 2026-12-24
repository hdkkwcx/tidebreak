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
