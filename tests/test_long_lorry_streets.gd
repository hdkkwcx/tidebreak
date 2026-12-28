extends SkelmarCase
## The articulated lorry in traffic: which junctions it may use, and that it keeps to what was worked out for them.

const TICKS := 120
const LOOP: Array[String] = ["T1", "S1", "S2", "S3", "T3", "T2"]  # four corners and two crossings of Landfall

static var _map: SkelmarMap


func test_every_way_it_may_take_fits() -> void:
	_map = SkelmarMap.plan(7)
	var way := LongWay.new(_map)
	var net := LongWay.net(_map)
	var count := 0
	var worst := Vector3(-1, -1, -1)
	for list: Array in net.values():
		for turn: LongWay.Turn in list:
			var all := way.measure(turn)
			worst = worst.max(all)
			count += 1
			check(LongWay.fits(all), "it does not fit from road %d into %d: %v" % [turn.from, turn.into, all])
			check(net.has(LongWay.onto(_map.graph, turn)), "a way that ends nowhere")
	print("     %d ways, the body at most %.2f m over the kerb and %.2f m over the middle" % [count, maxf(worst.y + LongWay.OVER_KERB, 0.0), maxf(worst.z, 0.0)])
	check(count > 60, "only %d ways" % count)
	for chain: Array in [LongWay.WAYS[0]]:
		for i in range(1, chain.size()):
			var road := _map.road_between(chain[i - 1], chain[i])
			check(net.has(Vector2i(road, 0)) and net.has(Vector2i(road, 1)), "%s to %s is not open both ways" % [chain[i - 1], chain[i]])
	var back := LongWay.hold_back(_map.graph, net)
	for at in back:
		check(back[at] < 12.0 and back[at] < _map.graph.roads[at.x].length * 0.3, "others wait %.1f m further back" % back[at])
	print("     others wait further back in %d lanes, at most %.1f m" % [back.size(), back.values().max() if not back.is_empty() else 0.0])
	# Another island has no such roads, and the great bridge is not among these.
	check(not net.has(Vector2i(_map.road_between("T0", "T1"), 0)), "it goes on to the great bridge")


func _route(names: Array[String]) -> Dictionary[Vector2i, Array]:
	var out: Dictionary[Vector2i, Array] = {}
	var atlas := _world.atlas
	for i in names.size():
		var a := "S." + names[i]
		var b := "S." + names[(i + 1) % names.size()]
		var c := "S." + names[(i + 2) % names.size()]
		var road := atlas.road_between(a, b)
		var key := Vector2i(road, int(atlas.graph.roads[road].a == atlas.names[a]))
		var next := atlas.road_between(b, c)
		out[key] = _world.lorries.net.get(key, []).filter(func(turn: LongWay.Turn) -> bool: return turn.into == next)
		check(out[key].size() == 1, "no way from %s by %s to %s" % [names[i], b, c])
	return out


func test_it_goes_round_in_landfall() -> void:
	await _open(11.0)
	var lorries := _world.lorries
	lorries.stopped = true
	var route := _route(LOOP)
	var first: Vector2i = route.keys()[0]
	var spot := _world.game.graph.lane_transform(first.x, first.y == 1, 0, 60.0).origin
	_world.load_around(spot)
	_world.game.player.set_physics_process(false)
	_world.game.player.place(Transform3D(Basis.IDENTITY, spot + Vector3.UP * 40.0))
	await physics_frames(5)
	var pair := lorries.put(first, 60.0, true)
	pair.driver.net = route
	pair.driver.start(first.x, first.y == 1, 0, 60.0)
	var builder := RoadBuilder.new(_world.skelmar.map)
	var hits := [0]
	pair.trailer.impact.connect(func(strength: float, _at: Vector3) -> void: hits[0] += int(strength > 1.0))
	pair.tractor.impact.connect(func(strength: float, _at: Vector3) -> void: hits[0] += int(strength > 1.0))
	var off := 0
	var wide := 0.0
	var seconds := 0.0
	var slowest := 0.0
	var moved := 0.0
	var stood := 0.0
	var most := 0.0
	while pair.driver.roads_driven < LOOP.size() + 1 and seconds < 420.0 and is_instance_valid(pair.driver):
		await physics_frames(12)
		seconds += 0.1
		moved += pair.tractor.speed * 0.1
		most = maxf(most, pair.tractor.speed)
		stood = stood + 0.1 if pair.tractor.speed < 0.3 else 0.0
		slowest = maxf(slowest, stood)
		wide = maxf(wide, pair.driver.off_line)
		if int(seconds * 10.0) % 20 == 0:
			_world.load_around(pair.tractor.global_position)
			_world.game.player.place(Transform3D(Basis.IDENTITY, pair.tractor.global_position + Vector3.UP * 40.0))
		for one: Car in [pair.tractor, pair.trailer]:
			for wheel in one.spec.wheel_positions:
				if not builder.is_tarmac(one.global_transform * wheel, 0.05):
					off += 1
					if off < 6:
						print("     off the road: %s wheel %v at %v, road %d, %.0f m" % [one.spec.id, wheel, one.global_position, pair.driver.road_id, pair.driver.distance])
	print("     once round in %.0f s, %.0f m, up to %.0f km/h; off its line %.2f m, longest wait %.0f s, %d wheels off, %d hits" % [seconds, moved, most * 3.6, wide, slowest, off, hits[0]])
	check(pair.driver.roads_driven > LOOP.size(), "it does not get round: %d roads in %.0f s" % [pair.driver.roads_driven, seconds])
	check(off == 0, "%d times a wheel off the road" % off)
	check(hits[0] == 0, "it touches something %d times" % hits[0])
	check(wide < 0.8, "%.2f m off its line" % wide)
	lorries.remove(pair)
	await _close()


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
