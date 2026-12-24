extends TestCase
## Roads on two levels: a street under a raised road, with drivers, people and constables on both.

const TICKS := 120

var _block: OverpassBlock


func _start(cars := 0, people := 0) -> OverpassBlock:
	_block = OverpassBlock.new()
	_block.game.population.max_cars = cars
	_block.game.population.max_people = people
	add_child(_block)
	await physics_frames(10)
	return _block


func _end() -> void:
	_block.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://overpass.save" + suffix):
			DirAccess.remove_absolute("user://overpass.save" + suffix)


func _below(at: Vector3) -> float:
	var hit := _block.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 40.0, 1))
	return hit.position.y if not hit.is_empty() else -INF


func test_both_levels_are_solid_and_found() -> void:
	var map := (await _start()).map
	var over := map.road_between("N", "S")
	var under := map.road_between("W", "E")
	check(absf(_below(Vector3(2, 14, 0)) - OverpassMap.DECK) < 0.05, "the deck is at %.2f" % _below(Vector3(2, 14, 0)))
	check(absf(_below(Vector3(2, 8, 2)) - OverpassMap.LEVEL) < 0.05, "the street is at %.2f" % _below(Vector3(2, 8, 2)))
	var up := PhysicsRayQueryParameters3D.create(Vector3(2, 5, 2), Vector3(2, 20, 2), 1)
	var hit := _block.get_world_3d().direct_space_state.intersect_ray(up)
	check(not hit.is_empty() and hit.position.y > OverpassMap.LEVEL + 5.0, "headroom %s" % (hit.position.y - OverpassMap.LEVEL if hit else INF))
	for case: Array in [[Vector3(3, 11.5, 2), over], [Vector3(1, 4.2, 3), under], [Vector3(6, 4.1, 5), under]]:
		check(map.graph.nearest_road(case[0]).road == case[1], "nearest_road at %s" % case[0])
		check(Course.nearest_on_road(map.graph, case[0]).road == case[1], "Course at %s" % case[0])
	check(is_equal_approx(map.height(0, 0), OverpassMap.LEVEL), "the deck shaped the ground: %.2f" % map.height(0, 0))
	# No step anywhere along the deck, nor where it meets the street.
	var road := map.graph.roads[over]
	var last := INF
	var along := 2.0
	while along < road.length - 2.0:
		var at := map.graph.lane_transform(over, true, 0, along).origin
		var found := _below(at + Vector3.UP * 1.5)
		check(absf(found - at.y) < 0.12, "%.2f m off the deck %.0f m along" % [found - at.y, along])
		check(last == INF or absf(found - last) < 0.25, "a step of %.2f m, %.0f m along" % [found - last, along])
		last = found
		along += 2.0
	await _end()


func test_traffic_keeps_to_its_level() -> void:
	var map := (await _start()).map
	var over := map.road_between("N", "S")
	var under := map.road_between("W", "E")
	var cars: Array[Array] = []
	for case: Array in [[over, true, 40.0], [over, false, 60.0], [under, true, 30.0], [under, false, 50.0]]:
		var car := Car.new()
		car.transform = map.graph.lane_transform(case[0], case[1], 0, case[2]).translated(Vector3.UP * 0.3)
		_block.add_child(car)
		var driver := TrafficDriver.new()
		driver.graph = map.graph
		car.add_child(driver)
		driver.start(case[0], case[1], 0, case[2])
		cars.append([car, driver, case[0]])
	var worst := 0.0
	var crossed := {}
	for i in 26 * TICKS / 10:
		await physics_frames(10)
		for entry in cars:
			var car: Car = entry[0]
			var driver: TrafficDriver = entry[1]
			worst = maxf(worst, absf(car.global_position.y - driver._sample(driver.distance).origin.y))
			if driver.road_id == entry[2] and Vector2(car.global_position.x, car.global_position.z).length() < 12.0:
				crossed[car] = roundf(car.global_position.y)
	check(worst < 0.7, "a car was %.2f m from the height of its lane" % worst)
	check(crossed.size() == 4, "%d of 4 cars passed the middle" % crossed.size())
	var levels := crossed.values()
	levels.sort()
	check(levels.size() == 4 and levels[1] < 6.0 and levels[2] > 10.0, "they passed at %s" % [levels])
	await _end()


func test_someone_walks_over_and_someone_under() -> void:
	var map := (await _start()).map
	var walkers: Array[Pedestrian] = []
	for path in map.footpaths:
		var middle := path[path.size() / 2]
		if Vector2(middle.x, middle.z).length() > 20.0:
			continue
		var person := Pedestrian.new()
		var first := path.size() / 2 - 3
		person.path = path
		person.step = first + 1
		person.position = path[first] + Vector3.UP * 0.1
		_block.add_child(person)
		walkers.append(person)
	check(walkers.size() == 4, "%d pavements cross the middle" % walkers.size())
	await physics_frames(TICKS * 24)
	for person in walkers:
		var at := person.path[person.step]
		check(person.global_position.distance_to(at) < 14.0 and absf(person.global_position.y - _below(person.global_position + Vector3.UP)) < 0.3,
			"at %s, heading for %s" % [person.global_position.snappedf(0.1), at.snappedf(0.1)])
	await _end()


func test_police_come_up_onto_the_deck() -> void:
	var block := await _start()
	var map := block.map
	var game := block.game
	game.dispatch.process_mode = Node.PROCESS_MODE_DISABLED  # its cars would meet this one head on
	var spot := map.graph.lane_transform(map.road_between("N", "S"), true, 0, 200.0)
	var car := Car.create(&"saloon")
	car.transform = spot.translated(Vector3.UP * 0.4)
	block.add_child(car)
	await physics_frames(10)
	game.player.enter_car(car)
	var patrol := Car.create(&"patrol")
	patrol.transform = map.graph.lane_transform(map.road_between("W", "E"), true, 0, 60.0).translated(Vector3.UP * 0.3)
	block.add_child(patrol)
	var driver := PursuitDriver.new()
	driver.graph = map.graph
	driver.heat = game.heat
	driver.suspect = game.player
	patrol.add_child(driver)
	var nearest := INF
	for i in 70 * TICKS / 30:
		game.heat.raise_to(2, game.player.global_position)
		game.heat.spotted(game.player.global_position)
		game.player.health.heal(100.0)
		await physics_frames(30)
		if absf(patrol.global_position.y - game.player.global_position.y) < 2.5:
			nearest = minf(nearest, patrol.global_position.distance_to(game.player.global_position))
		if nearest < 16.0:
			break
	check(nearest < 16.0, "the patrol car came no nearer than %.0f m on her level; it is at %s" % [nearest, patrol.global_position.snappedf(0.1)])
	await _end()


func test_nobody_is_arrested_through_the_deck() -> void:
	var block := await _start()
	var game := block.game
	game.dispatch.process_mode = Node.PROCESS_MODE_DISABLED
	game.player.place(Transform3D(Basis.IDENTITY, Vector3(1, OverpassMap.DECK + 0.2, 0)))
	var constable := Constable.new()
	constable.heat = game.heat
	constable.suspect = game.player
	constable.position = Vector3(1, OverpassMap.LEVEL + 0.1, 0.5)
	block.add_child(constable)
	var caught := [false]
	constable.arrested.connect(func() -> void: caught[0] = true)
	for i in 16:
		game.heat.raise_to(1, game.player.global_position)
		constable._sees = true
		constable._look_wait = 10.0
		await physics_frames(TICKS / 4)
	check(not caught[0], "arrested by a constable %.0f m below" % (game.player.global_position.y - constable.global_position.y))
	await _end()
