extends RoadCase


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


func test_driver_sees_a_car_stopped_on_a_fast_bend() -> void:
	var graph := _loop()
	var bend := RoadGraph.Road.new()
	bend.a = graph.add_junction(Vector3(-200, 0, 0))
	bend.b = graph.add_junction(Vector3(-40, 0, -160))
	bend.speed_limit = 22.2
	bend.lane_width = 3.7
	for i in 41:
		var angle := PI * 0.5 * i / 40.0
		bend.points.append(Vector3(-40 - cos(angle) * 160.0, 0, -sin(angle) * 160.0))
	var id := graph.add_road(bend)
	var stopped := Car.new()
	stopped.transform = graph.lane_transform(id, true, 0, 200.0).translated(Vector3.UP * 0.3)
	stopped.handbrake = true
	add_child(stopped)
	var car: Car = _spawn(graph, id, 20.0).get_parent()
	var hits := [0]
	stopped.impact.connect(func(_strength: float, _at: Vector3) -> void: hits[0] += 1)
	var fastest := 0.0
	for i in 20:
		await physics_frames(TICKS)
		fastest = maxf(fastest, car.speed)
	check(fastest > 15.0, "only reached %.1f m/s" % fastest)
	check(hits[0] == 0 and absf(car.speed) < 0.3, "hit the stopped car %d times" % hits[0])


func test_day_and_night_differ() -> void:
	var cycle := DayCycle.new()
	add_child(cycle)
	for pair: Array in [[12.0, 0.0], [0.0, 1.0]]:
		cycle.hour = pair[0]
		cycle.apply()
		check(is_equal_approx(cycle.night, pair[1]), "night is %.2f at %d:00" % [cycle.night, pair[0]])
