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


## Roads 0 and 1 are the course: whoever comes along it goes on, whoever comes from the side waits until the race is through.
func test_side_roads_wait_for_a_race() -> void:
	var graph := _crossing()
	var course: Dictionary[int, bool] = {0: true, 1: true}
	graph.raced[0] = course
	var aside := _towards(graph, 2, 40.0, 3)
	var car: Car = aside.get_parent()
	await physics_frames(TICKS * 12)
	check(aside.roads_driven == 0 and absf(car.speed) < 0.3, "it drove on to the course")
	check(car.global_position.x < -9.0 and car.global_position.x > -16.0, "it waits at x %.1f" % car.global_position.x)
	graph.asked[0] = aside  # as a lorry does that has waited long
	var along := _towards(graph, 0, 40.0, 1)
	await physics_frames(TICKS * 10)
	check(is_instance_valid(along) and along.roads_driven == 1, "a car on the course waits for one that may not go")
	graph.asked.clear()
	graph.raced.clear()
	await physics_frames(TICKS * 8)
	check(is_instance_valid(aside) and aside.roads_driven == 1, "it does not drive on after the race")


## A car that has just set off over its line would stand in the way of the race if it stopped again.
func test_whoever_is_over_the_line_gets_out_before_a_race() -> void:
	var graph := _crossing()
	var driver := _towards(graph, 2, 90.5, 3)
	await physics_frames(20)
	check(driver._booked == 0 and driver.distance < driver._exit_distance() - 0.5, "it is not just setting off")
	var course: Dictionary[int, bool] = {0: true, 1: true}
	graph.raced[0] = course
	await physics_frames(TICKS * 8)
	check(is_instance_valid(driver) and driver.roads_driven == 1, "it stopped over its line")
	# The same without having booked its way.
	var late := _towards(graph, 2, 91.3, 3)
	await physics_frames(TICKS * 8)
	check(is_instance_valid(late) and late.roads_driven == 1, "it waits where it stands in the way")


func test_nobody_appears_too_late_to_stop_for_a_race() -> void:
	var graph := _crossing()
	var streets := Population.new()
	streets.graph = graph
	streets.max_cars = 0
	streets.max_people = 0
	streets.car_ring = Vector2(0, 500)
	streets.make_car = func() -> Car: return Car.new()
	var her := Node3D.new()
	add_child(her)
	streets.focus = her
	add_child(streets)
	await physics_frames(2)
	var nearest: Array[float] = [INF, INF]  # on the way to the junction: without a race, and with one
	for race in 2:
		if race == 1:
			var course: Dictionary[int, bool] = {0: true, 1: true}
			graph.raced[0] = course
		for i in 400:
			streets._near_roads = PackedInt32Array([2])
			if not streets._spawn_car():
				continue
			var car: Car = streets.cars.pop_back()
			var driver: TrafficDriver = car.get_children().filter(func(one: Node) -> bool: return one is TrafficDriver)[0]
			if not driver.from_a:
				nearest[race] = minf(nearest[race], driver._exit_distance() - driver.distance)
			car.free()
	check(nearest[0] < 5.0, "without a race the nearest is %.1f m off: this shows nothing" % nearest[0])
	check(nearest[1] > 14.0 and nearest[1] < 40.0, "one appears %.1f m before the race" % nearest[1])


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


## A car on the wrong side of the road, nose to nose with one that is where it should be, and a third behind that one.
func test_cars_nose_to_nose_get_free_again() -> void:
	var graph := _loop()
	var right := _spawn(graph, 0, 60.0)
	var behind := _spawn(graph, 0, 46.0)
	var wrong := _spawn(graph, 0, 120.0 - 66.0, null, false)
	var stray := wrong.get_parent() as Car
	stray.global_position = graph.lane_transform(0, true, 0, 66.0).origin + Vector3(0.3, 0.3, 0)
	var cars: Array[Car] = [right.get_parent(), stray, behind.get_parent()]
	var from := cars.map(func(car: Car) -> Vector3: return car.global_position)
	var knocks := [0.0]
	for car in cars:
		car.impact.connect(func(strength: float, _at: Vector3) -> void: knocks[0] = maxf(knocks[0], strength))
	var free := INF
	for tick in TICKS * 60:
		await physics_frames(1)
		if free == INF and range(3).all(func(i: int) -> bool: return cars[i].global_position.distance_to(from[i]) > 25.0):
			free = float(tick) / TICKS
	print("     free after %.0f s" % free)
	check(free < 45.0, "they still stand nose to nose after a minute")
	check(knocks[0] < 2.0, "they ran into each other, %.1f m/s" % knocks[0])


## A car on its way round a corner comes up against one that waits at the line there. They do not point straight at each other, and used
## to stand like that until somebody took one of them away.
func test_whoever_turns_and_whoever_waits_at_the_line_get_past_each_other() -> void:
	for closed_in: bool in [false, true]:  # with somebody right behind the one that turns, the other has to make room
		var graph := _crossing()
		var turns := _towards(graph, 0, 91.0, 3)
		var waits := _towards(graph, 3, 91.0, 2)
		var turner := turns.get_parent() as Car
		var waiter := waits.get_parent() as Car
		var nose := waiter.global_position - waiter.global_basis.z * (waiter.body_size.z * 0.5 + 0.35)
		var heading := Vector3(sin(deg_to_rad(22.0)), 0.0, -cos(deg_to_rad(22.0)))  # half round to the east, 112 degrees from the way the other points
		turner.global_transform = Transform3D(Basis.looking_at(heading), nose - heading * (turner.body_size.z * 0.5 + 0.35))
		turns.distance = 96.0
		turner.linear_velocity = Vector3.ZERO
		waiter.linear_velocity = Vector3.ZERO
		var cars: Array[Car] = [turner, waiter]
		var behind: Car
		if closed_in:
			behind = Car.new()
			behind.handbrake = true
			behind.transform = Transform3D(turner.global_basis, turner.global_position - heading * (turner.body_size.z + 1.0))
			add_child(behind)
		var from := cars.map(func(car: Car) -> Vector3: return car.global_position)
		var knocks := [0.0]
		for car in cars:
			car.impact.connect(func(strength: float, _at: Vector3) -> void: knocks[0] = maxf(knocks[0], strength))
		var free := INF
		for tick in TICKS * 45:
			await physics_frames(1)
			if range(2).all(func(i: int) -> bool: return not is_instance_valid(cars[i]) or cars[i].global_position.distance_to(from[i]) > 20.0):
				free = float(tick) / TICKS
				break
		print("     free after %.0f s%s" % [free, ", closed in from behind" if closed_in else ""])
		check(free < 40.0, "they stand nose to side for good%s" % (", closed in from behind" if closed_in else ""))
		check(knocks[0] < 2.0, "they ran into each other, %.1f m/s" % knocks[0])
		for child in get_children():
			child.queue_free()
		await physics_frames(3)


## Backing up is not for a mere queue, and nobody backs into whoever stands behind.
func test_nobody_backs_up_in_a_queue_or_into_somebody() -> void:
	var graph := _loop()
	var first := _spawn(graph, 0, 60.0)
	var second := _spawn(graph, 0, 52.0)
	var third := _spawn(graph, 0, 44.0)
	var wall := Car.new()  # parked across the lane, for good
	wall.transform = graph.lane_transform(0, true, 0, 67.0).translated(Vector3.UP * 0.3)
	wall.handbrake = true
	add_child(wall)
	var back := 0.0
	var starts := {}
	for tick in TICKS * 24:
		await physics_frames(1)
		for driver: TrafficDriver in [first, second, third]:
			var car := driver.get_parent() as Car
			if tick == TICKS * 4:
				starts[driver] = car.global_position
			elif tick > TICKS * 4:
				back = maxf(back, (car.global_position - starts[driver]).dot(car.global_basis.z))
	check(back < 0.4, "one of the queue backed up %.1f m" % back)
	first._backing = 6.0
	var knocks := [0.0]
	(second.get_parent() as Car).impact.connect(func(strength: float, _at: Vector3) -> void: knocks[0] = maxf(knocks[0], strength))
	await physics_frames(TICKS * 5)
	check(knocks[0] == 0.0, "it backed into the car behind")


## After ten seconds over its line others no longer wait for a car, a tram among them. So it has to wait for them before it goes on,
## unless they stand there because of it.
func test_a_car_that_overstayed_lets_the_others_through() -> void:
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
	var car := first.get_parent() as Car
	await physics_frames(TICKS * 12)
	check(first._booked == 0 and first._held > TrafficDriver.OVERSTAYED, "it was not held up over its line")
	var pass_ := Tram.Pass.new()  # a tram has asked for its way across, from the west to the east
	pass_.book(graph, 0, PackedVector3Array([Vector3(-9, 0, 1), Vector3(-6, 0, 1), Vector3(-3, 0, 1), Vector3(0, 0, 1), Vector3(3, 0, 1), Vector3(6, 0, 1)]))
	check(pass_.is_first(), "the tram has to wait for a car that is stuck")
	post.free()
	var from := car.global_position
	await physics_frames(TICKS * 6)
	check(car.global_position.distance_to(from) < 0.5, "it drove %.1f m into the way of a tram" % car.global_position.distance_to(from))
	pass_.stood = TrafficDriver.OVERSTAYED + 1.0  # now the tram stands there, perhaps because of this very car
	await physics_frames(TICKS * 5)
	check(car.global_position.distance_to(from) > 4.0, "each waits for the other")
	pass_.leave()
	pass_.free()


## One that has backed up past the start of its road still knows where it is, and drives on from there.
func test_a_car_behind_the_start_of_its_road_finds_back() -> void:
	var graph := _loop()
	var driver := _spawn(graph, 0, 10.0)
	var car := driver.get_parent() as Car
	car.global_position += car.global_basis.z * 14.0
	car.linear_velocity = Vector3.ZERO
	car.handbrake = true
	driver._backing = 3.0
	var least := 0.0
	for tick in TICKS * 3:
		await physics_frames(1)
		least = minf(least, driver.distance)
	check(least > -1.0, "it believes to be %.0f m behind the start" % -least)
	await physics_frames(TICKS * 9)
	check(driver.road_id == 0 and driver.distance > 20.0 and driver.off_line < 0.6, "after 12 s it is at %.0f m, %.1f m off its lane" % [driver.distance, driver.off_line])


## Out of a sharp bend a car swings wide, and its nose came up against a post at the far kerb. It pushed on, and everybody behind it stood too.
func test_a_car_against_a_post_backs_off_and_goes_round() -> void:
	var graph := _loop()
	var driver := _spawn(graph, 0, 14.0)
	var car := driver.get_parent() as Car
	car.global_position -= car.global_basis.x * 4.5
	var post := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 4.0, 0.3)
	shape.shape = box
	post.add_child(shape)
	post.position = car.global_position + car.global_basis * Vector3(-0.35, 1.5, -car.body_size.z * 0.5 - 0.3)
	add_child(post)
	var from := car.global_position
	await physics_frames(TICKS * 3)
	check(car.global_position.distance_to(from) < 0.8, "it is not held up by the post")
	await physics_frames(TICKS * 20)
	print("     %.0f m on after 23 s" % car.global_position.distance_to(from))
	check(car.global_position.distance_to(from) > 25.0 or driver.road_id != 0, "it still stands before the post")
