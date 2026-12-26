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
	await _until(func() -> bool: return call.jet != null, 30.0)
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
