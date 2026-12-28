extends RoundsCase
## What can come between the refuse lorry and its bins: Ines, a race, and a car on its way to her. For the traffic see test_refuse_traffic.


func _init() -> void:
	save = "user://refuse_trouble_test.save"


## Ines gets in while a bin hangs on the comb: driver and loader run, the bin falls into the street, and the tail comes down.
func test_the_lorry_can_be_taken() -> void:
	for ride: bool in [false, true]:  # with the loader in the street, and on his step
		await _open(Vector3(250, 8, 230))  # anew each time: a theft frightens the crew of the next one
		check(await _send(&"refuse_lorry"), "no lorry came")
		var call := _rounds.call as RefuseRound
		var car := call.car
		if not await _until_round(call, func() -> bool: return call._lift > 0.9 if not ride else call.served == 1 and car.speed > 2.0, 150.0):
			await _close()
			continue
		check(call._lift > 0.9 or ride and call.stage == CallOut.Stage.DRIVING, "it never got that far")
		var before := _runners()
		var bins := call.put_out.duplicate()
		car.linear_velocity = Vector3.ZERO
		_world.game.player.enter_car(car)
		await physics_frames(120)
		check(car.driver == _world.game.player and not is_instance_valid(call), "taking it went wrong")
		check(is_zero_approx(car.model.extras[&"Lift"].rotation.x) and not car.beacons, "its tail is up still, or its lamps flash")
		check(_runners() - before == 2, "%d of two run away" % (_runners() - before))
		check(car.get_node_or_null(CallOut.MATE) == null, "the loader is on his step still")
		check(_crews() == 0, "somebody is at work still")
		check(TrafficDriver.kept_clear.is_empty(), "room is kept behind it still")
		check(bins.all(func(bin: Variant) -> bool: return not is_instance_valid(bin) or not bin.held and bin.collision_layer != 0 and bin.get_parent() == _world.game.rescue), "a bin hangs in the air")
		check(car.find_children("*", "TrafficDriver", false, false).is_empty(), "somebody else is still at its wheel")
		_world.game.player.leave_car()
		await _close()


func _runners() -> int:
	return get_tree().get_nodes_in_group("pedestrians").filter(func(who: Node) -> bool: return (who as Pedestrian).mood == Pedestrian.Mood.FLEE and not who.is_queued_for_deletion()).size()


## A race is called in the middle of a round: the lorry gets out of the way, with its loader.
func test_it_makes_way_for_a_race() -> void:
	await _open(Vector3(250, 8, 230))
	check(await _send(&"refuse_lorry"), "no lorry came")
	var call := _rounds.call as RefuseRound
	if not await _until_round(call, func() -> bool: return call.crew.size() == 1 and call._taken != null, 100.0):
		await _close()
		return
	_world.game.races.running = &"test"
	var gone := await _until(func() -> bool: return not is_instance_valid(_rounds.call) or _rounds.call.stage == CallOut.Stage.OVER, 60.0)
	check(gone < 60.0 and _crews() == 0 and TrafficDriver.kept_clear.is_empty(), "it is still in the way of the race")
	_world.game.races.running = &""
	await _close()


## A car is being driven to her and cannot get past the lorry at work: the crew packs up instead of keeping it there.
func test_it_makes_way_for_her_car() -> void:
	await _open(Vector3(250, 8, 230))
	check(await _send(&"refuse_lorry"), "no lorry came")
	var call := _rounds.call as RefuseRound
	if not await _until_round(call, func() -> bool: return call.stage == CallOut.Stage.WORKING and call.crew.size() == 1, 100.0):
		await _close()
		return
	var delivery := _world.game.delivery
	var here := call.stand()
	var road := _world.game.graph.roads[here.road]
	var from: float = here.along - 24.0
	var start := _world.game.graph.lane_transform(here.road, here.from_a, road.lanes - 1, from)
	var car := Car.create(&"hatch")
	car.transform = start.translated(Vector3.UP * 0.3)
	_world.add_child(car)
	var first := {"road": here.road, "from_a": here.from_a}
	delivery._send(car, {"first": first, "legs": [] as Array[Dictionary], "lane": road.lanes - 1, "along": from, "road": here.road, "stop_at": here.along + 14.0, "stop": call.car.global_position})
	check(_rounds.is_busy(), "another round could begin while a car is on its way to her")
	check(not delivery.waits_behind(call.car), "they are to make way before it has waited")
	TrafficDriver.kept_clear.append(call.car)  # as when it stands in the lane
	var gone := await _until(func() -> bool: return not is_instance_valid(_rounds.call) or _rounds.call.stage == CallOut.Stage.OVER, 45.0)
	check(gone > CarDelivery.BEHIND_CREW * 0.8 and gone < 45.0, "the crew makes way after %.0f s" % gone)
	check(_crews() == 0 and TrafficDriver.kept_clear.is_empty(), "somebody is at work still")
	await _close()


## Ines stands on top of a bin. The loader leaves that one alone, and a bin that is taken all the same does not fling her across the city.
func test_ines_on_a_bin() -> void:
	await _open(Vector3(330, 5, 560))
	check(await _send(&"refuse_lorry"), "no lorry came")
	var call := _rounds.call as RefuseRound
	var player := _world.game.player
	var bin := call.bins[0]
	if not await _until_round(call, func() -> bool: return call.stage == CallOut.Stage.WORKING and call.crew.size() == 1, 100.0):
		await _close()
		return
	player.place(Transform3D(Basis.IDENTITY, bin.global_position + Vector3.UP * 1.1))
	await physics_frames(30)
	check(bin.bears(), "she does not stand on it")
	if not await _until_round(call, func() -> bool: return call.left_full == 1 or bin.held, 30.0):
		await _close()
		return
	check(call.left_full == 1 and not bin.held and bin.has_meta(&"full"), "the bin under her feet was taken")
	var stood := player.global_position
	var loader := call.crew[0]
	loader.way.clear()
	call._steps[loader] = [{"clip": &"Interact", "seconds": 0.1, "finish": func() -> void: call._give(bin, loader)}]
	await physics_frames(60)
	var flat := Vector2(player.global_position.x - stood.x, player.global_position.z - stood.z).length()
	check(flat < 1.0, "she was flung %.0f m" % flat)
	bin.reparent(_world.game.rescue)
	bin.hold(false)
	await _close()


## She waits where the bins are put out, and looks at the sky: none comes up under her feet.
func test_no_bin_comes_up_at_her_feet() -> void:
	await _open(Vector3(330, 5, 560))
	var graph := _world.game.graph
	var player := _world.game.player
	var here := graph.nearest_road(player.global_position)
	var stops := _rounds.plan(here.road, true, 3) + _rounds.plan(here.road, false, 3)
	check(not stops.is_empty(), "no bins were put out at all")
	var places: Array[Vector3] = []
	for stop in stops:
		places.append((stop.bins[0] as StreetThing).global_position)
	_rounds._take_away(stops)
	var most := 0
	for at in places.slice(0, 4):
		player.place(Transform3D(Basis.IDENTITY, at + Vector3(0.9, 0.2, 0.9)))
		player.rig.pitch = 1.0
		await physics_frames(30)
		var nearest := INF
		for i in 6:
			var again := _rounds.plan(here.road, true, 3) + _rounds.plan(here.road, false, 3)
			most = maxi(most, again.size())
			for stop in again:
				for bin: StreetThing in stop.bins:
					nearest = minf(nearest, bin.global_position.distance_to(player.global_position))
			_rounds._take_away(again)
			await physics_frames(2)
		print("     the nearest new bin is %.1f m from her" % nearest)
		check(nearest > 5.0, "a bin comes up %.1f m from her" % nearest)
	check(most > 0, "none is put out anywhere now")
	await _close()


## Whoever brings an emptied bin back needs room for it behind the lorry. One stood beside the tail, and was left in the road.
func test_every_bin_can_be_brought_back() -> void:
	const ROOM := 0.42  # as wide as the loader is with a bin in his hands
	const ASTRAY := 0.35  # metres by which the lorry may miss its mark
	await _open(Vector3(250, 8, 230))
	var graph := _world.game.graph
	var size := CarSpec.named(&"refuse_lorry").body_size
	var bins := 0
	var tightest := INF
	for base in WayIn.stops(graph, _world.game.player.global_position, 260.0):
		var stops := _rounds.plan(base.road, base.from_a, 5)
		for stop in stops:
			var road := graph.roads[stop.road]
			var stand := graph.lane_transform(stop.road, stop.from_a, road.lanes - 1, stop.stop_at)
			stand = stand.translated(stand.basis.x * WayIn.to_kerb(road, _world.game.map.info[stop.road].half_width, size.x))
			for bin: StreetThing in stop.bins:
				var handle := stand.affine_inverse() * (bin.global_transform * Vector3(0.0, 0.05, RefuseRound.REACH))
				var behind := handle.z - size.z * 0.5 - ASTRAY
				var beside := handle.x - size.x * 0.5
				tightest = minf(tightest, maxf(behind, beside))
				bins += 1
		_rounds._take_away(stops)
	print("     %d bins, the tightest has %.2f m beside or behind the lorry" % [bins, tightest])
	check(bins > 40, "only %d bins were put out" % bins)
	check(tightest > ROOM, "a bin has only %.2f m of room" % tightest)
	await _close()
