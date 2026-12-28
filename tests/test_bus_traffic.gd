extends BusCase
## With Ines aboard along the waterfront at eight in the morning, through everybody else on the road. The whole ring would take
## four minutes to test; it was driven by hand on 28 Dec 2026: 628 s for 2389 m, no knock and no wheel on the pavement.


func test_four_stops_in_the_morning_traffic() -> void:
	save = "user://bus_traffic_test.save"
	await _start(0, 8.0, true)
	await physics_frames(120)
	var bus := await _send(0, 30.0)
	var player := _world.game.player
	var hits: Array[float] = []
	bus.car.impact.connect(func(strength: float, _at: Vector3) -> void: hits.append(strength) if strength > 1.0 else null)
	await _until(func() -> bool: return bus.driver.doors() >= 1.0, 30.0)
	player.place(bus.car.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 0.6)))
	var builder := RoadBuilder.new(_world.city.map)
	var served := {}
	var climbed := 0
	var short := PackedFloat32Array()
	var off := 0.0
	var ticks := 0
	while served.size() < 4 and ticks < 120 * 170 and bus in _service.real:
		await physics_frames(12)
		ticks += 12
		if bus.driver.doors() >= 1.0:
			var stop := bus.driver.stop
			if not served.has(stop.number):
				served[stop.number] = true
				short.append(snappedf(bus.driver.where() - stop.halt, 0.01))
				check(absf(bus.driver.where() - stop.halt) < 1.0, "%s: it stands %.1f m from its place" % [stop.name, bus.driver.where() - stop.halt])
				check((bus.car.global_transform.affine_inverse() * stop.spot(0.0, 0.0)).x < BusLine.HALF_WIDE + 0.4, "%s: too far from the kerb" % stop.name)
		if bus.driver._aside == 0.0:
			off = maxf(off, absf((_line.pose(bus.driver.where()).affine_inverse() * bus.car.global_position).x))
		for x: float in [-1.2, 1.2]:
			for z: float in [-2.45, 2.35]:
				climbed += int(not builder.is_tarmac(bus.car.global_transform * Vector3(x, 0, z), 0.0))
	print("     from their places: %s" % [short])
	print("     %d stops in %.0f s, %.2f m off its way at most, knocks %s" % [served.size(), ticks / 120.0, off, hits])
	check(served.size() == 4, "only %d stops in %.0f s" % [served.size(), ticks / 120.0])
	check(climbed == 0, "%d times a wheel on the pavement" % climbed)
	check(hits.is_empty(), "it has hit something: %s" % [hits])
	check(_service.rider == bus, "she is no longer aboard")
	await _end()
