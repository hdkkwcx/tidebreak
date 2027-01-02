extends CallCase
## A fire engine comes to a burning wreck and puts it out. The wreck waits for it, but not for ever.


func _enter_tree() -> void:
	save = "user://test_fire_engine.save"


func _call(game: Game) -> FireCall:
	return game.rescue.calls.get(&"fire_engine")


## Someone's car on the road a little way from her, on fire.
func _burn(game: Game, on := 6.0) -> Car:
	var here := game.graph.nearest_road(game.player.global_position)
	var car := Car.create(&"hatch")
	car.transform = game.graph.lane_transform(here.road, true, 0, here.along + on).translated(Vector3.UP * 0.2)
	_world.add_child(car)
	game.player.place(Transform3D(Basis.IDENTITY, game.player.global_position + Vector3(14, 0, 0)))
	await physics_frames(20)
	car.damage.ignite()
	return car


func _arrive(game: Game) -> FireCall:
	await _until(func() -> bool: return _call(game) != null, 25.0)
	var kept: Array = [_call(game)]
	if kept[0] == null:
		check(false, "nobody was sent")
		return null
	await _until(func() -> bool: return not is_instance_valid(kept[0]) or kept[0].stage != CallOut.Stage.DRIVING, 70.0)
	check(is_instance_valid(kept[0]) and kept[0].stage == CallOut.Stage.WORKING, "it did not arrive")
	return kept[0] if is_instance_valid(kept[0]) else null


func test_a_burning_wreck_is_put_out() -> void:
	var game := await _start()
	var wreck := await _burn(game)
	var kept: Array = [await _arrive(game)]
	if kept[0] == null:
		await _end()
		return
	var engine: Car = kept[0].car
	check(engine.spec.id == &"fire_engine" and engine.beacons and wreck.damage.burning, "no engine, or nothing left to put out")
	check(engine.global_position.distance_to(wreck.global_position) > VehicleDamage.BLAST_RADIUS, "it stands %.0f m from the fire" % engine.global_position.distance_to(wreck.global_position))
	var seen := {"jet": false, "hose": 0.0, "closest": INF, "cooler": true}
	var last := [wreck.damage.heat]
	var out := await _until(func() -> bool:
		if not is_instance_valid(kept[0]):
			return true
		var call: FireCall = kept[0]
		seen.jet = seen.jet or call.jet != null and call.jet.emitting
		if call.hose.mesh and call.hose.visible:
			seen.hose = maxf(seen.hose, call.hose.get_aabb().size.length())
		for who in call.crew:
			seen.closest = minf(seen.closest, who.global_position.distance_to(wreck.global_position))
		seen.cooler = seen.cooler and wreck.damage.heat <= last[0]
		last[0] = wreck.damage.heat
		return not wreck.damage.burning, 60.0)
	print("     out after %.0f s; %.1f m of hose, nobody nearer than %.1f m" % [out, seen.hose, seen.closest])
	check(out < 40.0 and seen.jet and seen.cooler, "burning %s after %.0f s, water %s" % [wreck.damage.burning, out, seen.jet])
	check(seen.hose > 4.0 and seen.closest > 5.0, "%.1f m of hose, someone %.1f m from the fire" % [seen.hose, seen.closest])
	var gone := await _until(func() -> bool: return not is_instance_valid(kept[0]), 40.0)
	check(gone < 35.0, "the crew does not leave")
	check(Occupant.of(engine) != null and engine.has_node(CallOut.MATE) and not engine.beacons, "someone was left behind, or the beacons are still on")
	check(not wreck.has_meta(Population.AWAITED), "the wreck may never be cleared away")
	var from := engine.global_position
	var past := await _until(func() -> bool: return not is_instance_valid(engine) or engine.global_position.distance_to(from) > 25.0, 45.0)
	print("     past the wreck after %.0f s" % past)
	check(past < 40.0, "it did not drive off")
	await _until(func() -> bool: return not is_instance_valid(engine) or engine.find_children("*", "ServiceDriver", false, false).is_empty(), 30.0)
	check(not is_instance_valid(engine) or engine.find_children("*", "TrafficDriver", false, false).size() == 1, "it did not join the traffic")
	await _end()


func test_a_wreck_waits_for_the_engine_but_not_for_ever() -> void:
	var game := await _start()
	game.rescue.process_mode = Node.PROCESS_MODE_DISABLED
	var alone := await _burn(game)
	var awaited := await _burn(game, -18.0)
	awaited.damage.awaited = true
	await physics_frames(TICKS * 26)
	check(not alone.damage.burning, "a wreck nobody comes for burns too long")
	check(awaited.damage.burning, "it went out before anybody could come")
	awaited.damage._fuse = -VehicleDamage.BURNS_AWAITED + 1.0
	await physics_frames(TICKS * 2)
	check(not awaited.damage.burning, "it burns for ever")
	await _end()


func test_shots_send_the_crew_down_and_theft_sends_them_off() -> void:
	var game := await _start()
	await _burn(game)
	var call := await _arrive(game)
	if call == null:
		await _end()
		return
	var kept: Array = [call]
	await _until(func() -> bool: return not is_instance_valid(kept[0]) or kept[0].jet != null, 30.0)
	if not is_instance_valid(kept[0]) or call.jet == null:
		check(false, "the crew never got to work")
		await _end()
		return
	Events.shot_fired.emit(call.car.global_position + Vector3(0, 0, 9), [] as Array[Dictionary], &"pistol")
	await physics_frames(30)
	check(not call.jet.emitting and call.crew.all(func(who: CrewMember) -> bool: return who.ducks), "they go on under fire")
	await physics_frames(TICKS * 10)
	check(call.jet.emitting, "they never went on")
	var crew := call.crew.duplicate()
	var crimes: Array[float] = []
	var count := func(kind: StringName, _at: Vector3, severity: float) -> void:
		if kind == &"car_theft":
			crimes.append(severity)
	Events.crime_committed.connect(count)
	game.player.enter_car(call.car)
	await physics_frames(4)
	Events.crime_committed.disconnect(count)
	check(crimes == [3.0], "counted as %s" % [crimes])
	check(crew.all(func(who: CrewMember) -> bool: return is_instance_valid(who) and who.mood == Pedestrian.Mood.FLEE), "the crew does not run")
	check(_call(game) == null, "the call goes on without its engine")
	game.player.leave_car()
	await _end()


## Waiting cars must not close up behind it, or it has no room to back away from the wreck.
func test_it_gets_round_the_wreck_with_a_queue_behind_it() -> void:
	var game := await _start()
	var graph := game.graph
	var here := graph.nearest_road(game.player.global_position)
	game.player.place(Transform3D(Basis.IDENTITY, game.player.global_position + Vector3(14, 0, 0)))
	var road := graph.roads[here.road]
	var along := clampf(here.along, 60.0, road.length - 60.0)
	var place := func(kind: StringName, on: float) -> Car:
		var car := Car.create(kind)
		car.transform = graph.lane_transform(here.road, true, road.lanes - 1, along + on).translated(Vector3.UP * 0.25)
		game.population.add_child(car)
		return car
	var wreck: Car = place.call(&"hatch", 13.0)
	wreck.rotate_y(0.5)
	wreck.handbrake = true
	var engine: Car = place.call(&"fire_engine", 0.0)
	Occupant.seat(engine, CharacterModel.create(CharacterModel.random_look(game.population.rng, &"firefighter")))
	for on: float in [-16.0, -23.0]:
		var car: Car = place.call(&"saloon", on)
		var driver := TrafficDriver.new()
		driver.graph = graph
		driver.signals = game.population.signals
		car.add_child(driver)
		driver.start(here.road, true, road.lanes - 1, along + on)
	var knocks: Array[float] = []
	engine.impact.connect(func(strength: float, _at: Vector3) -> void: knocks.append(strength))
	TrafficDriver.kept_clear.append(engine)
	engine.handbrake = true
	await physics_frames(TICKS * 2)
	knocks.clear()
	TrafficDriver.kept_clear.erase(engine)  # as a call does when it is over
	game.rescue.send_off(engine)
	var from := engine.global_position
	var on_way: Array[float] = [0.0]
	var ahead := -engine.global_basis.z
	var past := await _until(func() -> bool:
		on_way[0] = minf(on_way[0], -engine.global_basis.z.dot(ahead) - 1.0)
		return (engine.global_position - from).dot(ahead) > 26.0, 60.0)
	print("     past the wreck after %.0f s, turned %.0f degrees at most, %d knocks" % [past, rad_to_deg(acos(on_way[0] + 1.0)), knocks.size()])
	check(past < 35.0, "it does not get round the wreck")
	check(on_way[0] > -0.35, "it turned about in the road")
	check(knocks.is_empty(), "it hit something: %s" % [knocks])
	await _until(func() -> bool: return not engine.find_children("*", "TrafficDriver", false, false).is_empty(), 20.0)
	check(engine.find_children("*", "TrafficDriver", false, false).size() == 1 and not TrafficDriver.kept_clear.has(engine), "it did not join the traffic")
	await _end()


## After a jam it may stand across the pavement with its nose to a house: nothing in its lane to go round, but no way on either.
func test_it_backs_away_from_a_wall() -> void:
	var game := await _start()
	for place: Vector2 in [Vector2(37.0, 15.5), Vector2(37.0, 21.0)]:  # in front of the block at x = 33, on the pavement of the road at x = 50
		for turn: float in [90.0, 110.0]:
			var engine := Car.create(&"fire_engine")
			engine.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(place.x + 0.5, 0.3, place.y))
			game.population.add_child(engine)
			Occupant.seat(engine, CharacterModel.create(CharacterModel.random_look(game.population.rng, &"firefighter")))
			await physics_frames(TICKS)
			check(game.rescue._is_askew(engine), "it stands in line with the road, which is no test")
			game.rescue.send_off(engine)
			var kept: Array = [engine]  # out of her sight it is taken away once it is under way
			var from := engine.global_position
			var off := await _until(func() -> bool: return not is_instance_valid(kept[0]) or kept[0].global_position.distance_to(from) > 30.0, 60.0)
			print("     away from the wall after %.0f s" % off)
			check(off < 45.0, "at %s, turned %.0f degrees: it pushes against the house for ever" % [place, turn])
			await _until(func() -> bool: return not is_instance_valid(kept[0]) or not kept[0].find_children("*", "TrafficDriver", false, false).is_empty(), 20.0)
			if is_instance_valid(kept[0]):
				check(not engine.find_children("*", "TrafficDriver", false, false).is_empty(), "it did not join the traffic")
				game.population.cars.erase(engine)
				engine.queue_free()
			await physics_frames(TICKS)
	await _end()


## A call whose engine stands there already, and which does nothing by itself.
func _standing_call(game: Game, at: Vector3) -> FireCall:
	var engine := Car.create(&"fire_engine")
	engine.position = at
	engine.handbrake = true
	_world.add_child(engine)
	Occupant.seat(engine, CharacterModel.create(CharacterModel.random_look(game.population.rng, &"firefighter")))
	var call := FireCall.new()
	call.game = game
	call.rescue = game.rescue
	call.car = engine
	call.process_mode = Node.PROCESS_MODE_DISABLED
	game.rescue.add_child(call)
	call._seat_mate(CharacterModel.create(CharacterModel.random_look(game.population.rng, &"firefighter")))
	return call


func _wall(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	body.add_child(collider)
	body.position = at + Vector3.UP * size.y * 0.5
	_world.add_child(body)


## The blast pushes parked cars about. Beside one of them there may be room to stand, but no way out.
func test_the_crew_gets_out_where_it_can_get_away() -> void:
	var game := await _start()
	var call := _standing_call(game, Vector3(50, 0.2, 10))
	await physics_frames(60)
	var engine := call.car
	var door := call._beside(1.0) - engine.global_position
	_wall(engine.global_position + Vector3(door.x + 0.75, 0, door.z), Vector3(0.3, 2, 4))
	for end: float in [-1.0, 1.0]:
		_wall(engine.global_position + Vector3(door.x, 0, door.z + end * 1.3), Vector3(1.2, 2, 0.3))
	await physics_frames(3)
	check(call._has_room(call._beside(1.0)) and not call._leads_on(call._beside(1.0)) and call._leads_on(call._beside(-1.0)), "the pen is none")
	check(call._step_out(), "the first stays in")
	call._out = 1
	check(call._step_out(), "the second stays in")
	check(call.crew.size() == 2 and call.crew.all(func(who: CrewMember) -> bool: return engine.to_local(who.global_position).x < 0.0), "somebody got out where there is no way out")
	check(call.crew.size() == 2 and call.crew[0].global_position.distance_to(call.crew[1].global_position) > 0.6, "they stand in one another")
	call.free()
	engine.free()
	await _end()


## However the blast has turned the wreck, whoever holds the hose keeps away from all of it, not only from the flames.
func test_nobody_stands_close_to_a_turned_wreck() -> void:
	var game := await _start()
	var call := _standing_call(game, Vector3(50, 0.2, 10))
	var wreck := Car.create(&"hatch")
	wreck.position = Vector3(48, 0.2, 24)
	_world.add_child(wreck)
	call.target = wreck
	for i in 8:
		wreck.rotation.y = i * TAU / 8.0
		await physics_frames(3)
		for at: Vector3 in call._places_to_stand():
			var gap := Vector2(at.x - wreck.global_position.x, at.z - wreck.global_position.z).length()
			check(gap > 6.0 and at.distance_to(call._fire()) < 9.0, "turned %d degrees: %.1f m from its middle, %.1f m from the flames" % [i * 45, gap, at.distance_to(call._fire())])
	var engine := call.car
	call.free()
	engine.free()
	await _end()


## What stands beside the lane with room to spare is passed like anything else: on a straight, and behind a bend where it stands straight ahead.
func test_what_is_beside_the_lane_is_not_in_the_way() -> void:
	var game := await _start()
	var road := RoadGraph.Road.new()
	road.a = 0
	road.b = 1
	road.points = PackedVector3Array([Vector3(400, 0, 300), Vector3(400, 0, 200), Vector3(385, 0, 185), Vector3(330, 0, 185)])
	var id := game.graph.add_road(road)
	var van := Car.create(&"box_van")
	_world.add_child(van)
	var parked := Car.create(&"scooter")
	_world.add_child(parked)
	await physics_frames(3)
	var half := van.body_size.x * 0.5
	# Metres along the road the van stands at, and the scooter further on, to the right of the lane. Turned across or not. Whether it is in the way.
	for case: Array in [[20.0, 20.0, half + 1.6, 90.0, false], [20.0, 20.0, half + 0.4, 90.0, true], [20.0, 20.0, 2.3, 0.0, false], [20.0, 20.0, 0.0, 0.0, true],
			[88.0, 22.0, 2.5, 0.0, false], [88.0, 22.0, 0.0, 0.0, true], [20.0, -12.0, 0.0, 0.0, false]]:
		van.global_transform = game.graph.lane_transform(id, true, 0, case[0]).translated(Vector3.UP * 0.1)
		parked.global_transform = game.graph.lane_transform(id, true, 0, case[0] + case[1]).translated_local(Vector3(case[2], 0.1, 0)).rotated_local(Vector3.UP, deg_to_rad(case[3]))
		check(game.rescue.in_the_way(van).has(parked) == case[4], "%.0f m on, %.1f m aside, turned %.0f degrees: in the way %s" % [case[1], case[2], case[3], not case[4]])
	van.free()
	parked.free()
	await _end()
