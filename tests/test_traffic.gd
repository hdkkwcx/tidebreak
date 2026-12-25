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


## Four roads that meet at the origin, without lights: 0 from the south, 1 to the north, 2 from the west, 3 to the east.
func _crossing() -> RoadGraph:
	_floor()
	var graph := RoadGraph.new()
	var middle := graph.add_junction(Vector3.ZERO)
	for at: Vector3 in [Vector3(0, 0, 100), Vector3(0, 0, -100), Vector3(-100, 0, 0), Vector3(100, 0, 0)]:
		var road := RoadGraph.Road.new()
		road.a = middle
		road.b = graph.add_junction(at)
		road.points = PackedVector3Array([Vector3.ZERO, at])
		graph.add_road(road)
	return graph


func _towards(graph: RoadGraph, road: int, along: float, out: int) -> TrafficDriver:
	var driver := _spawn(graph, road, along, null, false)
	driver.next_road = out
	driver.next_from_a = true
	return driver


func test_crossing_cars_take_turns() -> void:
	var graph := _crossing()
	var hits := [0]
	var drivers: Array[TrafficDriver] = [_towards(graph, 0, 40.0, 1), _towards(graph, 2, 40.0, 3), _towards(graph, 3, 40.0, 2)]
	var together := 0
	for driver in drivers:
		(driver.get_parent() as Car).impact.connect(func(_strength: float, _at: Vector3) -> void: hits[0] += 1)
	for i in TICKS * 16:
		await physics_frames(1)
		var inside := drivers.filter(func(one: TrafficDriver) -> bool: return is_instance_valid(one) and (one.get_parent() as Car).global_position.length() < 5.0)
		together = maxi(together, int(drivers[0] in inside and inside.size() > 1))
	check(hits[0] == 0 and together == 0, "%d knocks, crossed together: %d" % [hits[0], together])
	check(drivers.all(func(one: TrafficDriver) -> bool: return one.roads_driven == 1), "not everyone got across")
	check((graph.crossing.get(0, []) as Array).is_empty(), "the junction is still booked")


func test_nobody_enters_a_junction_without_room_beyond() -> void:
	var graph := _crossing()
	var stopped := Car.new()
	stopped.transform = graph.lane_transform(1, true, 0, 11.0).translated(Vector3.UP * 0.3)
	stopped.handbrake = true
	add_child(stopped)
	var car: Car = _towards(graph, 0, 40.0, 1).get_parent()
	await physics_frames(TICKS * 12)
	check(absf(car.speed) < 0.3 and car.global_position.z > 8.0, "stopped at z %.1f, in the way of the others" % car.global_position.z)
	stopped.queue_free()
	await physics_frames(TICKS * 8)
	check(car.global_position.z < -8.0, "did not go once there was room")


## Two who each wait for the other would close the junction for good.
func test_a_blocked_car_gives_up_the_junction() -> void:
	var graph := _crossing()
	var first := _towards(graph, 0, 60.0, 1)
	for i in TICKS * 10:
		await physics_frames(1)
		if first._booked == 0:
			break
	check(first._booked == 0, "it never booked its way")
	var stopped := Car.new()
	stopped.transform = graph.lane_transform(0, false, 0, 92.5).translated(Vector3.UP * 0.3)
	stopped.handbrake = true
	add_child(stopped)
	var other := _towards(graph, 2, 40.0, 3)
	await physics_frames(TICKS * 14)
	check((first.get_parent() as Car).global_position.z > 8.0 and first.roads_driven == 0, "the first was not held up")
	check(is_instance_valid(other) and other.roads_driven == 1, "the other still waits for a car that cannot go")
	stopped.queue_free()
	await physics_frames(TICKS * 8)
	check(first.roads_driven == 1, "it did not go once its way was clear")


## Past its line it keeps the junction, as it stands in the way itself, but not for ever.
func test_a_car_stuck_over_its_line_does_not_close_the_junction() -> void:
	var graph := _crossing()
	var post := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.4, 0.5)
	shape.shape = box
	post.add_child(shape)
	post.collision_layer = 0b100
	post.position = graph.lane_transform(0, false, 0, 100.0).origin + Vector3(0, 0.8, 4.2)
	add_child(post)
	var first := _towards(graph, 0, 92.0, 1)
	await physics_frames(TICKS)
	check(first._booked == 0, "it has not booked its way")
	var other := _towards(graph, 2, 60.0, 3)
	await physics_frames(TICKS * 6)
	check(other.roads_driven == 0, "the other did not wait at all")
	await physics_frames(TICKS * 14)
	check(is_instance_valid(other) and other.roads_driven == 1, "the other waits for good")
	check(first.roads_driven == 0, "the first was not held up")


## The light it sees next is not that of the junction its tail is still in.
func test_a_red_light_ahead_does_not_open_the_junction_behind() -> void:
	var graph := _crossing()
	var ahead := graph.roads[1].b
	graph.signalled[ahead] = true
	var road := RoadGraph.Road.new()
	road.a = ahead
	road.b = graph.add_junction(Vector3(0, 0, -200))
	road.points = PackedVector3Array([Vector3(0, 0, -100), Vector3(0, 0, -200)])
	graph.add_road(road)
	var signals := TrafficSignals.new()
	signals.graph = graph
	var driver := _towards(graph, 0, 60.0, 1)
	driver.signals = signals
	var tail := TrafficDriver.INSET + (driver.get_parent() as Car).body_size.z * 0.5 - 1.0
	var seen := 0
	for i in TICKS * 14:
		while signals.may_go(ahead, Vector3.FORWARD, 1):
			signals.time += 0.5
		await physics_frames(1)
		if driver.road_id == 1 and driver.distance < tail - 0.3:
			seen += 1
			if driver._booked != 0:
				check(false, "it gave up the junction %.1f m before its tail was out" % (tail - driver.distance))
				return
	check(seen > 5, "it never came through")


func test_a_road_that_closes_ahead_is_not_entered() -> void:
	var graph := _crossing()
	var driver := _towards(graph, 0, 60.0, 1)
	await physics_frames(20)
	graph.shut_road(1, true)
	await physics_frames(TICKS * 10)
	check(driver.roads_driven == 1 and driver.road_id in [2, 3], "it is on road %d" % driver.road_id)
	check((graph.crossing.get(0, []) as Array).is_empty(), "the junction is still booked")


func test_nobody_picks_a_turn_no_car_can_make() -> void:
	var graph := RoadGraph.new()
	var middle := graph.add_junction(Vector3.ZERO)
	for at: Vector3 in [Vector3(0, 0, 100), Vector3(60, 0, 80), Vector3(0, 0, -100)]:  # the second lies back beside the first
		var road := RoadGraph.Road.new()
		road.a = middle
		road.b = graph.add_junction(at)
		road.points = PackedVector3Array([Vector3.ZERO, at])
		graph.add_road(road)
	var driver := TrafficDriver.new()
	driver.graph = graph
	for i in 40:
		driver.rng.seed = i
		driver.start(0, false, 0, 50.0)
		check(driver.next_road == 2, "took road %d" % driver.next_road)
	graph.shut_road(2, true)
	driver.start(0, false, 0, 50.0)
	check(driver.next_road == 1, "stands still where there is no other way")
	driver.free()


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
