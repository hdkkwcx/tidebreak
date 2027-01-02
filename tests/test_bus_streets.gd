extends BusCase
## What the driver of a bus does about other cars, a siren and a closed street.


const MOUTHS: Array[int] = [2, 9, 13]  # with lights, over the widest, and in the narrowest street; all eleven that go straight on were tried on 1 Jan 2027


func _init() -> void:
	save = "user://bus_streets_test.save"


func _gap(a: Car, b: Car) -> float:
	var pa := TramLines._outline(a.global_transform, a.body_size.x * 0.5, -a.body_size.z * 0.5, a.body_size.z * 0.5)
	var pb := TramLines._outline(b.global_transform, b.body_size.x * 0.5, -b.body_size.z * 0.5, b.body_size.z * 0.5)
	if not Geometry2D.intersect_polygons(pa, pb).is_empty():
		return 0.0
	var best := INF
	for i in 4:
		for k in 4:
			var near := Geometry2D.get_closest_points_between_segments(pa[i], pa[(i + 1) % 4], pb[k], pb[(k + 1) % 4])
			best = minf(best, near[0].distance_to(near[1]))
	return best


func test_it_goes_round_a_parked_car() -> void:
	await _start(9, 11.0)  # the narrowest of its streets, one lane each way
	var bus := await _send(9, 78.0)
	var from := bus.driver.where()
	var car := await _park(&"saloon", from + 38.0, 0.3)
	var least := INF
	var took := 0
	while took < 120 * 60 and fposmod(bus.driver.where() - from, _line.track.length) < 52.0:
		await physics_frames(6)
		took += 6
		least = minf(least, _gap(bus.car, car))
	print("     past it after %.0f s, %.2f m between them" % [took / 120.0, least])
	check(took < 120 * 40, "it is held up for good")
	check(least > 0.2, "it comes within %.2f m of the parked car" % least)
	await physics_frames(240)
	check(bus.driver._aside == 0.0, "it stays on the wrong side")

	# One in its stop: the doors open a little before it.
	var stop := _line.stops[9]
	var other := await _park(&"van", stop.halt + 3.0, 0.2)
	var stood := await _until(func() -> bool: return bus.driver.doors() >= 1.0, 60.0)
	var short := stop.halt - bus.driver.where()
	check(stood < 60.0 and short > 1.0 and short < BusDriver.SHORT, "with a van in its place it stands %.1f m before it" % short)
	check(_gap(bus.car, other) > 0.3, "it has run into the van")
	var past := await _until(func() -> bool: return bus.driver.where() > stop.halt + 14.0, 60.0)
	check(past < 60.0, "it does not get past the van in its stop")
	await _end()


## One left right at the mouth of a junction, where there is no room to get back into the lane before it.
func test_it_goes_round_a_car_at_the_mouth_of_a_junction() -> void:
	for leg: int in MOUTHS:
		await _start(0, 11.0)
		var gate := _line.gates[leg]
		var edge := gate.enter + BusLine.NOSE
		var spot := _line.pose(edge - 40.0).origin
		_world.load_around(spot)
		_world.game.player.place(Transform3D(Basis.IDENTITY, spot + _line.pose(edge - 40.0).basis.x * 6.0 + Vector3.UP * 0.3))
		await physics_frames(5)
		var car := await _park(&"saloon", edge - 3.0, 0.3)
		var bus := await _put(edge - 48.0)
		var from := bus.driver.where()
		var least := INF
		var took := 0
		while took < 120 * 75 and fposmod(bus.driver.where() - from, _line.track.length) < 75.0:
			await physics_frames(6)
			took += 6
			least = minf(least, _gap(bus.car, car))
		print("     over %s after %.0f s, %.2f m between them" % [gate.name, took / 120.0, least])
		check(took < 120 * 75, "%s: it is held up for good" % gate.name)
		check(least > 0.2, "%s: it comes within %.2f m of the parked car" % [gate.name, least])
		await physics_frames(240)
		check(bus.driver._aside == 0.0 and bus in _service.real, "%s: it stays on the wrong side" % gate.name)
		await _end()


func test_it_waits_in_a_jam_and_makes_way_for_a_siren() -> void:
	await _start(9, 11.0)
	var bus := await _send(9, 78.0)
	var from := bus.driver.where()
	var cars: Array[Car] = []
	for out: float in [0.0, -3.0]:  # from kerb to kerb
		cars.append(await _park(&"saloon", from + 40.0, out))
	await physics_frames(120 * 14)
	check(bus.car.speed < 0.2 and _gap(bus.car, cars[0]) > 0.8, "it stands %.1f m behind a jam, at %.1f m/s" % [_gap(bus.car, cars[0]), bus.car.speed])
	var side := (_line.pose(bus.driver.where()).affine_inverse() * bus.car.global_position).x
	for car in cars:
		car.queue_free()
	var off := await _until(func() -> bool: return bus.car.speed > 3.0, 12.0)
	check(off < 10.0, "it does not drive on")

	# A siren behind it.
	var ambulance := await _park(&"ambulance", bus.driver.where() - 30.0, -2.6)
	ambulance.handbrake = false
	RouteDriver.sirens.append(ambulance)
	var most := 0.0
	for i in 40:
		ambulance.linear_velocity = -ambulance.global_basis.z * 6.0
		await physics_frames(6)
		most = maxf(most, (_line.pose(bus.driver.where()).affine_inverse() * bus.car.global_position).x)
	RouteDriver.sirens.erase(ambulance)
	check(most > side + 0.1 and bus.driver._yield > 0.5, "it does not move over for a siren: %.2f m" % most)
	ambulance.queue_free()
	await _end()


func test_a_closed_street() -> void:
	await _start(0, 11.0)
	var bus := await _send(0, 5.0)
	await _until(func() -> bool: return not bus.driver.stands() and bus.driver.where() > _line.stops[0].halt + 5.0, 40.0)
	var gate := _line.gates[0]
	var player := _world.game.player
	var watch := func(back: float, turn: float) -> void:
		player.place(Transform3D(Basis.IDENTITY, bus.car.global_transform * Vector3(4.5, 0.3, back)))
		player.rig.yaw = bus.car.global_rotation.y + turn
	_world.game.graph.shut_road(_line.legs[1].road, true)
	watch.call(14.0, 0.0)
	var stood := await _until(func() -> bool: return bus.car.speed < 0.1 and bus.driver.where() > gate.enter - 12.0, 40.0)
	check(stood < 40.0 and bus.driver.where() < gate.enter, "it does not wait before a closed street, at %.0f of %.0f m" % [bus.driver.where(), gate.enter])
	# She looks at it: it stays. She looks away: it is gone.
	watch.call(14.0, 0.0)
	await physics_frames(120 * 9)
	check(bus in _service.real, "it vanished before her eyes")
	watch.call(45.0, PI)
	await physics_frames(120 * 9)
	check(not bus in _service.real, "it stands before the closed street for ever")
	_world.game.graph.shut_road(_line.legs[1].road, false)
	await _end()
