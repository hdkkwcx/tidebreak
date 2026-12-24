extends TestCase

const TICKS := 120


## A loop of four roads with two lanes each way, on a flat floor.
func _loop(signalled := false) -> RoadGraph:
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1000, 2, 1000)
	collider.shape = shape
	collider.position.y = -1
	floor_body.add_child(collider)
	add_child(floor_body)
	var graph := RoadGraph.new()
	for at: Vector3 in [Vector3(0, 0, 0), Vector3(0, 0, -120), Vector3(120, 0, -120), Vector3(120, 0, 0)]:
		graph.add_junction(at, signalled)
	for i in 4:
		var road := RoadGraph.Road.new()
		road.a = i
		road.b = (i + 1) % 4
		road.lanes = 2
		road.points = PackedVector3Array([graph.junctions[road.a], graph.junctions[road.b]])
		graph.add_road(road)
	return graph


func _spawn(graph: RoadGraph, road: int, along: float, signals: TrafficSignals = null) -> TrafficDriver:
	var car := Car.new()
	car.transform = graph.lane_transform(road, true, 0, along).translated(Vector3.UP * 0.3)
	add_child(car)
	var driver := TrafficDriver.new()
	driver.graph = graph
	driver.signals = signals
	car.add_child(driver)
	driver.start(road, true, 0, along)
	return driver


func test_driver_laps_the_block_in_lane() -> void:
	var driver := _spawn(_loop(), 0, 20.0)
	var car: Car = driver.get_parent()
	var worst := 0.0
	var fastest := 0.0
	for i in TICKS * 60:
		await physics_frames(1)
		worst = maxf(worst, driver.off_line)
		fastest = maxf(fastest, car.speed)
	print("     %d roads in 60 s, %.2f m worst drift, %.1f m/s top" % [driver.roads_driven, worst, fastest])
	check(driver.roads_driven >= 4, "only %d roads" % driver.roads_driven)
	check(worst < 1.2, "drifted %.2f m from the lane" % worst)
	check(fastest < 15.5, "reached %.1f m/s in a 13.9 zone" % fastest)


func test_driver_stops_for_red_then_goes() -> void:
	var graph := _loop(true)
	var signals := TrafficSignals.new()
	signals.graph = graph
	while signals.may_go(1, Vector3.FORWARD):
		signals.time += 0.5
	var driver := _spawn(graph, 0, 30.0, signals)
	var car: Car = driver.get_parent()
	await physics_frames(TICKS * 14)
	check(absf(car.speed) < 0.3, "still doing %.1f m/s at a red" % car.speed)
	check(car.global_position.z > -112.0 and car.global_position.z < -95.0, "stopped at z %.1f" % car.global_position.z)
	while not signals.may_go(1, Vector3.FORWARD):
		signals.time += 0.5
	await physics_frames(TICKS * 8)
	check(driver.roads_driven == 1, "did not leave on green")


func test_driver_queues_behind_a_stopped_car() -> void:
	var graph := _loop()
	var parked := Car.new()
	parked.transform = graph.lane_transform(0, true, 0, 80.0).translated(Vector3.UP * 0.3)
	parked.handbrake = true
	add_child(parked)
	var car: Car = _spawn(graph, 0, 20.0).get_parent()
	var hits := [0]
	car.impact.connect(func(_strength: float, _at: Vector3) -> void: hits[0] += 1)
	await physics_frames(TICKS * 12)
	var gap := car.global_position.distance_to(parked.global_position) - car.body_size.z
	check(hits[0] == 0, "hit the parked car")
	check(absf(car.speed) < 0.3 and gap > 1.0 and gap < 6.0, "speed %.1f, gap %.1f m" % [car.speed, gap])


func test_day_and_night_differ() -> void:
	var cycle := DayCycle.new()
	add_child(cycle)
	for pair: Array in [[12.0, 0.0], [0.0, 1.0]]:
		cycle.hour = pair[0]
		cycle.apply()
		check(is_equal_approx(cycle.night, pair[1]), "night is %.2f at %d:00" % [cycle.night, pair[0]])
