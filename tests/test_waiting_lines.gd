extends BusCase
## Whatever drives in the traffic waits clear of a bus that turns, however long and heavy it is.

const JUNCTION := 22  # the bus turns here in front of a road that comes downhill
const ROAD := 19


func test_every_nose_stays_behind_the_turning_bus() -> void:
	save = "user://waiting_lines_test.save"
	await _start(1, 8.0)
	var graph := _world.game.graph
	var road := graph.roads[ROAD]
	var from_a := road.b == JUNCTION
	var back: float = graph.setbacks.get(Vector3i(ROAD, int(from_a), road.lanes - 1), 0.0)
	check(back > 5.0, "cars wait only %.1f m back here" % back)
	var there := graph.junctions[JUNCTION]
	_world.load_around(there)
	_world.game.player.place(Transform3D(Basis.IDENTITY, graph.lane_transform(ROAD, from_a, road.lanes - 1, 20.0) * Vector3(9, 1, 0)))
	await physics_frames(5)
	# Somebody who is on the way across for as long as this takes.
	var crossing := TrafficDriver.new()
	for x in range(-12, 13, 2):
		for z in range(-12, 13, 2):
			crossing._way.append(there + Vector3(x, 0, z))
	graph.crossing[JUNCTION] = [crossing]
	var leg := _line.legs[_line.gates.find_custom(func(one: BusLine.Gate) -> bool: return one.junction == JUNCTION)]
	var gate := _line.gates[_line.legs.find(leg)]
	crossing._came_from = Vector2i(leg.road * 2 + int(leg.forward), graph.roads[leg.road].lanes - 1)  # so the bus need not wait for it
	var ids := {&"refuse_lorry": true}
	for mix: Dictionary in CarSpec.MIXES.values():
		ids.merge(mix)
	for id: StringName in ids:
		var car := Car.create(id)
		car.transform = graph.lane_transform(ROAD, from_a, road.lanes - 1, road.length - 75.0).translated(Vector3.UP * 0.4)
		_world.add_child(car)
		Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(_world.game.population.rng, &"civilian")))
		var driver := TrafficDriver.new()
		driver.graph = graph
		car.add_child(driver)
		driver.start(ROAD, from_a, road.lanes - 1, road.length - 75.0)
		var stood := 0
		for i in 250:
			await physics_frames(12)
			stood = stood + 1 if absf(car.speed) < 0.1 and i > 20 else 0
			if stood > 10:
				break
		var over := driver.distance + car.body_size.z * 0.5 - (road.length - TrafficDriver.INSET - 2.5 - back)
		print("     %s stands with its nose %.1f m past the place for a car's middle" % [id, over])
		check(stood > 10 and driver.road_id == ROAD, "%s did not wait" % id)
		check(over < 4.3, "%s stands %.1f m too far out" % [id, over - 4.3])
		check(over > -1.0, "%s stops %.1f m short" % [id, -over])
		if id in [&"saloon", &"box_van", &"lorry", &"refuse_lorry"]:
			var bus := await _put(gate.enter - 22.0)
			var past := 0.0
			while past < 30.0 and is_instance_valid(bus.car) and fposmod(bus.driver.where() - gate.enter + 30.0, _line.track.length) < 52.0:
				await physics_frames(12)
				past += 0.1
			print("     the bus is past it after %.0f s" % past)
			check(past < 20.0, "the bus does not get past %s" % id)
		car.queue_free()
		await physics_frames(3)
	graph.crossing.erase(JUNCTION)
	crossing.free()
	await _end()


## Told to make room on a hill, it goes back up. The bus used to roll down into the crew it was to make room for.
func test_it_backs_up_a_hill() -> void:
	save = "user://waiting_lines_test.save"
	await _start(9, 8.0)
	var graph := _world.game.graph
	var spot := graph.nearest_road(Vector3(-140, 25, 171))
	var road := graph.roads[spot.road]
	var from_a := graph.lane_transform(spot.road, true, 0, spot.along).basis.z.y > 0.0  # nose down the hill
	var along: float = spot.along if from_a else road.length - spot.along
	var at := graph.lane_transform(spot.road, from_a, road.lanes - 1, along)
	check(at.basis.z.y > 0.05, "no hill here: %.3f" % at.basis.z.y)
	_world.game.player.place(Transform3D(Basis.IDENTITY, at * Vector3(12, 1.5, 0)))
	for id: StringName in [&"city_bus", &"refuse_lorry", &"lorry", &"box_van", &"farm_truck", &"saloon", &"delivery_cart"]:
		var car := Car.create(id)
		car.transform = at.translated(Vector3.UP * 0.3)
		_world.add_child(car)
		Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(_world.game.population.rng, &"civilian")))
		var driver := TrafficDriver.new()
		driver.graph = graph
		car.add_child(driver)
		driver.start(spot.road, from_a, road.lanes - 1, along)
		car.linear_velocity = Vector3.ZERO
		driver._backing = 3.0
		var from := driver.distance
		var furthest := from
		for i in 100:
			await physics_frames(12)
			furthest = maxf(furthest, driver.distance)
			if driver._backing <= 0.0:
				break
		var back := from - driver.distance
		print("     %s goes back %.1f m, after rolling %.1f m down" % [id, back, furthest - from])
		check(back > 2.0 and furthest - from < 0.5, "%s goes back %.1f m, after rolling %.1f m down" % [id, back, furthest - from])
		car.queue_free()
		await physics_frames(3)
	await _end()
