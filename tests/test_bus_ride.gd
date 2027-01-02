extends BusCase
## Ines takes the bus: a stop, the fare, a seat, and off again somewhere else.


func _init() -> void:
	save = "user://bus_ride_test.save"


func _local(bus: BusService.Bus) -> Vector3:
	return bus.car.global_transform.affine_inverse() * _world.game.player.global_position


## She walks through a door on her own feet, in or out.
func _walk(bus: BusService.Bus, x: float, z: float, seconds: float, done: Callable) -> void:
	var player := _world.game.player
	Input.action_press("move_forward")
	for tick in int(seconds * 120.0):
		var to := bus.car.global_transform * Vector3(x, 0, z) - player.global_position
		player.rig.yaw = atan2(-to.x, -to.z)
		await physics_frames(1)
		if done.call():
			break
	Input.action_release("move_forward")


func test_she_rides_for_two_stops() -> void:
	await _start(1, 11.0)
	var player := _world.game.player
	var bus := await _send(1, 45.0)
	var driver := bus.driver
	var stood := await _until(func() -> bool: return driver.doors() >= 1.0, 30.0)
	check(stood < 25.0, "it does not stop")
	var stop := _line.stops[1]
	check(absf(driver.where() - stop.halt) < 0.9, "it stands %.1f m from its place" % (driver.where() - stop.halt))
	var builder := RoadBuilder.new(_world.city.map)
	for z in BusLine.DOORS:
		check(not builder.is_tarmac(bus.car.global_transform * Vector3(1.7, 0, z), 0.0), "a door is not at the kerb")
	check(player.nearest_car() != bus.car, "she could steal it from the pavement at its back door")

	# Without a coin she is left standing.
	_world.game.profile.money = BusService.FARE - 1
	player.place(Transform3D(Basis.IDENTITY, bus.car.global_transform * Vector3(2.7, 0.3, BusLine.DOORS[1])))
	await physics_frames(20)
	await _walk(bus, 0.0, BusLine.DOORS[1], 2.0, func() -> bool: return player.aboard != null)
	check(player.aboard == null and _local(bus).x > 1.2, "she rides without paying, at %v" % _local(bus))
	_world.game.profile.money = 50
	await physics_frames(4)
	await _walk(bus, -0.1, BusLine.DOORS[1], 6.0, func() -> bool: return _local(bus).x < 0.1)
	check(_service.rider == bus and player.aboard == bus.car, "she is not aboard, at %v" % _local(bus))
	if _service.rider == null:
		await _end()
		return
	check(_world.game.profile.money == 50 - BusService.FARE, "the fare was %d" % (50 - _world.game.profile.money))
	check(player.nearest_car() == null, "she could take the wheel from the inside")

	# Standing, she stays where she is.
	await _until(func() -> bool: return not driver.stands(), 40.0)
	await physics_frames(30)
	var place := _local(bus)
	var slid := 0.0
	var health := player.health.current
	for tick in 120 * 60:
		await physics_frames(1)
		slid = maxf(slid, _local(bus).distance_to(place))
		if driver.stands():
			break
	check(driver.stands() and driver.stop == _line.stops[2], "it did not get to the next stop")
	check(slid < 0.2, "she slid %.2f m" % slid)

	# And sitting, too.
	await _until(func() -> bool: return driver.doors() >= 1.0, 5.0)
	await _walk(bus, 0.35, 1.36, 4.0, func() -> bool: return _service.seat_offered() == 11)
	check(_service.seat_offered() >= 0, "no seat is offered at %v" % _local(bus))
	_service.sit_down()
	await physics_frames(30)
	check(player.is_seated(), "she does not sit")
	await _until(func() -> bool: return not driver.stands(), 60.0)
	await physics_frames(20)
	place = _local(bus)
	slid = 0.0
	for tick in 120 * 80:
		await physics_frames(1)
		slid = maxf(slid, _local(bus).distance_to(place))
		if driver.doors() >= 1.0:
			break
	check(driver.stop == _line.stops[3] and player.is_seated() and slid < 0.2, "sitting, she moved %.2f m, next stop %s" % [slid, driver.stop.name])
	check(_world.game.profile.money == 50 - BusService.FARE, "she has paid twice")
	player.leave_seat()
	await physics_frames(20)
	check(_service.rider == bus, "she fell out of her seat, to %v" % _local(bus))
	await _walk(bus, 0.1, 0.05, 4.0, func() -> bool: return absf(_local(bus).z - 0.05) < 0.25 and _local(bus).x < 0.5)
	await _walk(bus, 4.0, 0.05, 8.0, func() -> bool: return _local(bus).x > 2.6)
	await physics_frames(30)
	check(player.aboard == null and _service.rider == null and player.rig.cabin == null, "she did not get off, at %v" % _local(bus))
	check(player.health.current >= health and player.is_on_floor(), "the ride did her no good")
	check(not Rain.in_cabin and player.platform_floor_layers != 0, "she is still treated as a passenger")
	await _end()


func test_people_get_on_and_off() -> void:
	await _start(0, 8.0, true)
	await physics_frames(240)
	var bus := await _send(0, 40.0)
	bus.full = 0.5
	var town := _world.game.population
	await _until(func() -> bool: return bus.driver.stands(), 40.0)
	await physics_frames(3)
	var waiting := _service._boarding.size()
	check(waiting > 0, "nobody waits at the stop at eight in the morning")
	var off := {}
	var inside := {}
	var open := 0
	while bus.driver.stands() and open < 120 * 60:
		await physics_frames(6)
		open += 6
		for row in _service._leaving:
			off[row[0].get_instance_id()] = true
		for person in town.people:
			if is_instance_valid(person) and bus.cabin.holds(person.global_position):
				inside[person.get_instance_id()] = true
	print("     %d waited, %d were on the step or inside, %d got off, %.1f s" % [waiting, inside.size(), off.size(), open / 120.0])
	check(_service._boarding.is_empty() and inside.size() >= waiting, "somebody was left behind")
	check(open < 120 * 22, "it stood for %.0f s" % (open / 120.0))
	await physics_frames(240)
	check(_service._leaving.is_empty(), "somebody still goes the way out of the bus")
	for person in town.people:
		check(not bus.cabin.holds(person.global_position), "somebody hangs in the bus as it drives")
	await _end()


func _bystander(at: Vector3) -> Pedestrian:
	var person := Pedestrian.new()
	_world.game.population.add_child(person)
	person.set_physics_process(false)
	person.global_position = at
	return person


## The list of passers-by is tidied only now and then. Whoever was deleted in between must not keep the others from getting on or off.
func test_somebody_deleted_does_not_hold_up_a_stop() -> void:
	await _start(0, 11.0)
	var bus := await _send(0, 40.0)
	await _until(func() -> bool: return bus.driver.stands(), 40.0)
	await physics_frames(3)
	var town := _world.game.population
	var waits := _bystander(_line.stops[0].spot(-3.0, 0.8))
	waits.pose = &"Stand"
	var steps := _bystander(bus.cabin.by_door(0, 1.2))
	steps._door = bus.cabin.by_door(0, 0.3)
	var aboard := _bystander(bus.cabin.global_transform * Vector3(0, BusCabin.FLOOR + 0.1, 0))
	var gone := _bystander(waits.global_position)
	check(bus.cabin.holds(aboard.global_position) and bus.cabin.in_door(steps.global_position), "the test stands them in the wrong places")
	town.people.assign([gone, waits, steps, aboard])
	gone.free()
	_service._boarding.clear()
	_service._reached_stop(bus)
	check(_service._boarding.size() == 1, "%d get ready to board" % _service._boarding.size())
	_service._boarding.clear()
	bus.let_out = true
	bus.driver.doing = BusDriver.Doing.OPEN
	_service._board()
	check(bus.driver.held_open, "the doors would shut on somebody")
	_service._left_stop(bus)
	check(not aboard in town.people and steps in town.people, "whoever is inside is no passenger")
	await _end()
