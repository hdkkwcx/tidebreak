extends SkelmarCase
## The articulated lorry at a junction with others who want to cross.

const TICKS := 120


## A van comes the other way and stops at its line with something in front of it, while the lorry wants to turn left across it.
## Neither may wait for the other for ever, whoever has booked the junction first.
func test_no_stand_off_with_a_van_opposite() -> void:
	await _open(11.0)
	var lorries := _world.lorries
	lorries.set_physics_process(false)  # it would take the lorry away, unseen, after 40 s
	var atlas := _world.atlas
	var graph := _world.game.graph
	for case in 5:  # the van is there before the lorry, and after it; and then behind a parked car at the line, so that it cannot cross
		var first := case != 1
		var from := atlas.road_between("S.T1", "S.S1")
		var opposite := atlas.road_between("S.S6", "S.S1")
		var into := atlas.road_between("S.S1", "S.S2")
		var key := Vector2i(from, int(graph.roads[from].a == atlas.names["S.T1"]))
		var ahead := graph.roads[opposite].a == atlas.names["S.S6"]
		var start := graph.lane_transform(from, key.y == 1, 0, graph.roads[from].length - (75.0 if first else 40.0))
		_world.load_around(start.origin)
		_world.game.player.set_physics_process(false)
		_world.game.player.place(start.translated(Vector3.UP * 40.0))
		await physics_frames(5)
		var pair := lorries.put(key, graph.roads[from].length - (75.0 if first else 40.0), true)
		var route: Dictionary[Vector2i, Array] = lorries.net.duplicate()
		route[key] = (lorries.net[key] as Array).filter(func(turn: LongWay.Turn) -> bool: return turn.into == into)
		pair.driver.net = route
		pair.driver.start(key.x, key.y == 1, 0, graph.roads[from].length - (75.0 if first else 40.0))
		check(pair.driver.next_road == into, "it does not want to turn left")
		var van := Car.create(&"van")
		var along := graph.roads[opposite].length - (48.0 if case == 1 else 32.0 if case == 0 else 40.0)
		van.transform = graph.lane_transform(opposite, ahead, 0, along).translated(Vector3.UP * 0.1)
		_world.add_child(van)
		var driver := TrafficDriver.new()
		driver.graph = graph
		driver.signals = _world.game.population.signals
		van.add_child(driver)
		driver.start(opposite, ahead, 0, along)
		driver.next_road = from  # straight on, across the lorry's way
		driver.next_from_a = graph.roads[from].a == atlas.names["S.S1"]
		driver.next_lane = 0
		var parked: Car = null
		if case > 1:
			parked = Car.create(&"hatch")
			parked.handbrake = true
			parked.transform = graph.lane_transform(opposite, ahead, 0, graph.roads[opposite].length - [13.5, 15.0, 17.0][case - 2]).translated(Vector3.UP * 0.1)
			_world.add_child(parked)
		var frames := 0
		var both := 0.0
		var longest := 0.0
		while frames < TICKS * 90 and is_instance_valid(pair.driver) and pair.driver.roads_driven == 0:
			await physics_frames(12)
			frames += 12
			both = both + 0.1 if pair.tractor.speed < 0.3 and van.speed < 0.3 else 0.0
			longest = maxf(longest, both)
		print("     case %d: the lorry is round after %.0f s, both stood for %.0f s" % [case, frames / float(TICKS), longest])
		if pair.driver.roads_driven == 0:
			print("     van: %.1f m to its exit, line %.1f, booked %d, %.1f m free; lorry: %.1f to its exit, line %.1f, %.1f m free, asks %d" % [driver._exit_distance() - driver.distance, driver._line_before(0), driver._booked,
				driver._clear_ahead(0.0), pair.driver._exit_distance() - pair.driver.distance, pair.driver._line_before(0), pair.driver._clear_ahead(0.0), pair.driver._asks])
		check(pair.driver.roads_driven > 0, "the lorry never gets round")
		check(longest < 20.0, "both stand for %.0f s" % longest)
		lorries.remove(pair)
		van.queue_free()
		if parked:
			parked.queue_free()
		await physics_frames(10)
	await _close()
