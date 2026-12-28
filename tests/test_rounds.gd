extends RoundsCase
## The van that brings goods to the shops of both islands in the morning.


func _init() -> void:
	save = "user://rounds_test.save"


## One delivery near a place, from the first sight of the van to its driving off. Answers with what went wrong.
func _deliver(near: Vector3) -> String:
	await _stand(near)
	var game := _world.game
	if not await _send(&"box_van"):
		return "no van came"
	var call := _rounds.call as Delivery
	var run := [call]  # an array, because the call is freed on the way and a lambda may not hold it then
	var over := func() -> bool: return not is_instance_valid(run[0]) or run[0].stage == CallOut.Stage.OVER
	var car := call.car
	if game.population._in_view(car.global_position):
		return "it appeared in her sight"
	var drive := await _until(func() -> bool: return not is_instance_valid(run[0]) or run[0].stage != CallOut.Stage.DRIVING, 100.0)
	if not is_instance_valid(run[0]):
		return "it was gone before it got there"
	if call.stage != CallOut.Stage.WORKING:
		var about := get_tree().get_nodes_in_group("cars").filter(func(other: Car) -> bool: return other != car and other.global_position.distance_to(car.global_position) < 16.0)
		return "it did not get there: %s, at %v, %.0f m from the door, near %s" % [call.trouble, car.global_position.snappedf(0.1), car.global_position.distance_to(call.door.origin),
			about.map(func(other: Car) -> String: return "%s %v%s" % [other.spec.id, car.to_local(other.global_position).snappedf(0.1), "" if other.engine_on else " parked"])]
	var facts := game.map.info[call.way.road]
	var here := game.graph.nearest_road(car.global_position)
	if here.road != call.way.road or here.along < facts.trims[0] + 4.0 or here.along > game.graph.roads[here.road].length - facts.trims[1] - 4.0:
		return "it stands in a junction"
	if _rounds.on_rails(car.global_position):
		return "it stands on the rails"
	if car.indicator != 2 and (await _until(func() -> bool: return car.indicator == 2, 1.0)) == INF:
		return "no hazard lights"
	var wanted := call.cartons
	var opened := [0.0]
	var work := await _until(func() -> bool:
		opened[0] = maxf(opened[0], absf(car.model.extras[&"GateL"].rotation.y))
		return run[0].stage != CallOut.Stage.WORKING, 130.0)
	print("     %v: %.0f s on the way, kerb %.2f, %.0f s of work, %d of %d brought %s" % [near.snappedf(1), drive, call.kerb, work, call.brought, wanted, call.trouble])
	if work == INF or call.brought != wanted or call.trouble != "":
		return "%d of %d cartons came to the door: %s" % [call.brought, wanted, call.trouble]
	if opened[0] < 1.5 or not is_zero_approx(car.model.extras[&"GateL"].rotation.y):
		return "its doors did not open, or are open still"
	if _crews() > 0 or Occupant.of(car) == null:
		return "somebody was left behind"
	var stood := car.global_position
	var gone := [car]
	var off := await _until(func() -> bool: return over.call() and (not is_instance_valid(gone[0]) or gone[0].global_position.distance_to(stood) > 30.0), 40.0)
	if off == INF:
		return "it does not drive off"
	if not TrafficDriver.kept_clear.is_empty():
		return "room is still kept behind it"
	return ""


func _round(places: Array[Vector3]) -> void:
	for near in places:
		var wrong := await _deliver(near)
		check(wrong == "", "%v: %s" % [near.snappedf(1), wrong])
		if is_instance_valid(_rounds.call):
			_rounds.call.queue_free()
		_rounds.call = null
		await _sweep([&"box_van"])


func test_hours() -> void:
	var rounds := Rounds.new()
	for row: Array in [[8.0, 1, [&"box_van", &"refuse_lorry"]], [8.0, 6, []], [14.0, 1, []], [3.0, 2, []], [10.9, 5, [&"box_van"]], [5.7, 0, [&"box_van"]], [11.2, 3, [&"box_van"]]]:
		rounds.hour = func() -> float: return row[0]
		rounds.day = func() -> int: return row[1]
		check(Array(rounds.due()) == row[2], "%s due at %.1f on day %d" % [rounds.due(), row[0], row[1]])
	rounds.free()


func test_deliveries_in_port_maren() -> void:
	await _open(Vector3(250, 8, 270))
	await _round([Vector3(250, 8, 230), Vector3(-90, 6, 330), Vector3(-60, 25, 150), Vector3(-250, 12, 360), Vector3(330, 5, 560)])
	await _close()


func test_deliveries_on_skelmar() -> void:
	await _open(Vector3(3765, 5, -100))
	await _round([Vector3(3765, 5, -100), Vector3(4352, 43, -560), Vector3(4430, 30, -470), Vector3(2760, 14, -120), Vector3(4430, 9, 200)])
	await _close()


## Ines gets in while the driver is at the door: he runs, his carton lies where he let go of it, and nothing is left behind.
func test_the_van_can_be_taken() -> void:
	await _open(Vector3(250, 8, 230))
	check(await _send(&"box_van"), "no van came")
	var call := _rounds.call as Delivery
	var car := call.car
	if not await _until_round(call, func() -> bool: return call._carton != null, 60.0):
		await _close()
		return
	await physics_frames(TICKS)
	check(call._carton != null and call.crew.size() == 1, "the driver has nothing in hand")
	var driver := call.crew[0]
	_world.game.player.enter_car(car)
	await physics_frames(90)
	check(car.driver == _world.game.player and not is_instance_valid(call), "taking it went wrong")
	check(is_zero_approx(car.model.extras[&"GateL"].rotation.y), "it drives with its doors open")
	check(is_instance_valid(driver) and not driver.on_duty and driver.mood == Pedestrian.Mood.FLEE, "the driver does not run")
	check(TrafficDriver.kept_clear.is_empty() and _crews() == 0, "something is left of the round")
	var things := _world.game.rescue.get_children().filter(func(node: Node) -> bool: return node is StreetThing)
	check(things.size() == 1 and not (things[0] as StreetThing).held, "the carton hangs in the air")
	check(car.find_children("*", "TrafficDriver", false, false).is_empty(), "somebody else is still at its wheel")
	_world.game.player.leave_car()
	await _close()


## Nothing sets out during a job or a race, or where the streets are kept empty; and what is there makes way for a race.
func test_it_keeps_out_of_jobs_and_races() -> void:
	await _open(Vector3(250, 8, 230))
	check(_rounds.is_busy(), "it comes into empty streets")
	_world.game.population.max_cars = 1
	check(not _rounds.is_busy() and &"box_van" in _rounds.due(), "it never comes")
	_world.game.races.running = &"test"
	check(_rounds.is_busy(), "it sets out during a race")
	_world.game.races.running = &""
	_world.game.population.max_cars = 0
	check(await _send(&"box_van"), "no van came")
	await physics_frames(60)
	_world.game.races.running = &"test"
	var gone := await _until(func() -> bool: return not is_instance_valid(_rounds.call) or _rounds.call.stage == CallOut.Stage.OVER, 90.0)
	check(gone < 90.0 and TrafficDriver.kept_clear.is_empty(), "it is still in the way of the race")
	_world.game.races.running = &""
	await _close()


## Where the ground is not loaded yet, nobody is sent across: a van once fell out of the world there. Ambulances and fire engines
## look for their way in the same place.
func test_no_way_leads_over_missing_ground() -> void:
	await _open(Vector3(250, 8, 230))
	var game := _world.game
	var hidden := func(at: Vector3) -> bool: return at.distance_to(game.player.global_position) > 60.0
	var there := func(_at: Vector3) -> bool: return true
	var found := 0
	var kept_off := 0
	for stop in WayIn.stops(game.graph, Vector3(250, 8, 230), 90.0):
		var free := WayIn.search(game.graph, stop, Rounds.LENGTHS, hidden, there)
		if free.is_empty():
			continue
		var middle: Vector3 = (free.start.origin + stop.at) * 0.5
		for hole: Vector3 in [middle, free.start.origin]:
			var solid := func(at: Vector3) -> bool: return at.distance_to(hole) > 25.0
			kept_off += int(not _is_solid_all_along(free, solid))
			var way := WayIn.search(game.graph, stop, Rounds.LENGTHS, hidden, solid)
			if not way.is_empty():
				found += 1
				check(_is_solid_all_along(way, solid), "the way from %v to %v leads over a hole at %v" % [way.start.origin.snappedf(1), stop.at.snappedf(1), hole.snappedf(1)])
	check(found > 5 and kept_off > 5, "%d ways found, %d would have led over a hole" % [found, kept_off])
	await _close()


func _is_solid_all_along(way: Dictionary, solid: Callable) -> bool:
	var graph := _world.game.graph
	var legs: Array[Dictionary] = [way.first]
	legs.append_array(way.legs)
	for i in legs.size():
		var road := graph.roads[legs[i].road]
		var from: float = way.along if i == 0 else TrafficDriver.INSET
		var to: float = way.stop_at if i == legs.size() - 1 else road.length - TrafficDriver.INSET
		for along in range(int(from), int(to), 10):
			if not solid.call(graph.lane_transform(legs[i].road, legs[i].from_a, road.lanes - 1, along).origin):
				return false
	return true


## The van chooses a free kerb. Cars that came to stand there while it was on its way kept it in the lane, and past two long ones
## its driver found no way to the shop.
func test_nobody_parks_where_the_van_is_to_stand() -> void:
	await _open(Vector3(3765, 5, -100))
	var shop := Vector3(4289.9, 45.4, -602.7)  # in a street full of places to park
	var all := _rounds.shops
	_rounds.shops = func(at: Vector3, reach: float) -> Array: return (all.call(at, reach) as Array).filter(func(door: Transform3D) -> bool: return door.origin.distance_to(shop) < 3.0)
	await _stand(Vector3(4352, 43, -560))
	check(await _send(&"box_van"), "no van came")
	var call := _rounds.call as Delivery
	if call and await _until_round(call, func() -> bool: return call.stage == CallOut.Stage.WORKING, 150.0):
		var car := call.car
		var parked := get_tree().get_nodes_in_group("cars").filter(func(other: Car) -> bool: return other != car and not other.engine_on)
		var beside := parked.filter(func(other: Car) -> bool:
			var at := car.to_local(other.global_position)
			return absf(at.x) < 4.0 and absf(at.z) < car.body_size.z * 0.5 + 4.0)
		var kerb := call.kerb_at(call.way.road)
		print("     kerb %.2f of %.2f, %d cars parked about, %d beside the van" % [call.kerb, kerb, parked.size(), beside.size()])
		check(kerb > 1.0 and is_equal_approx(call.kerb, kerb), "it stands %.1f m from the lane, not %.1f" % [call.kerb, kerb])
		check(beside.is_empty(), "%d cars were parked beside it" % beside.size())
		check(parked.size() > 3, "nobody parks anywhere now")
	await _close()
