extends BusCase
## The bus and those who work in the street: no crew stops where a bus does, and one that keeps Ines's bus waiting makes way.


func _init() -> void:
	save = "user://bus_crews_test.save"


func test_no_crew_works_at_a_stop() -> void:
	await _start(1, 8.0)
	_world.game.dispatch.is_ready = func(_at: Vector3) -> bool: return true
	var spec := CarSpec.named(&"box_van")
	var looked := 0
	var elsewhere := 0
	for leg in _line.legs:
		var road := _world.game.graph.roads[leg.road]
		for from_a: bool in [true, false]:
			for along in range(10, int(road.length) - 10, 5):
				var at := _world.game.graph.lane_transform(leg.road, from_a, road.lanes - 1, along).origin
				var place := _world.rounds.stop_on(leg.road, from_a, along, spec, true)
				if _service.is_stop(at):
					looked += 1
					check(place.is_empty(), "a crew may stand in a bus stop at %s" % at.round())
				elif not place.is_empty():
					elsewhere += 1
	check(looked > 30 and elsewhere > 30, "%d places at stops and %d elsewhere looked at" % [looked, elsewhere])
	await _end()


func test_her_bus_is_not_kept_waiting() -> void:
	await _start(1, 11.0)
	var bus := await _send(1, 75.0)
	var lorry := await _park(&"refuse_lorry", fposmod(_line.stops[1].halt - 38.0, _line.track.length), 0.0)
	TrafficDriver.kept_clear.append(lorry)
	check(not BusService.is_behind(bus, lorry), "it has not waited yet")
	var behind := await _until(func() -> bool: return BusService.is_behind(bus, lorry), 40.0)
	check(behind < 40.0, "it never counts as waiting")
	var room := bus.car.global_position.distance_to(lorry.global_position) - (bus.car.body_size.z + lorry.body_size.z) * 0.5
	check(room > 3.0, "it stands %.1f m behind the lorry, where the crew works" % room)
	check(not _service.waits_behind(lorry), "a bus without her makes the crew hurry")
	_service.rider = bus
	check(_service.waits_behind(lorry), "her own bus does not")
	_service.rider = null
	TrafficDriver.kept_clear.erase(lorry)
	await _end()
