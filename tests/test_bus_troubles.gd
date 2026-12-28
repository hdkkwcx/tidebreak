extends BusCase
## Shots, theft, wrecks and races, and that no bus comes or goes before her eyes.


func _init() -> void:
	save = "user://bus_troubles_test.save"


func _people_near(at: Vector3) -> int:
	return _world.game.population.people.filter(func(person: Pedestrian) -> bool: return is_instance_valid(person) and person.global_position.distance_to(at) < 40.0).size()


func test_a_shot_empties_it_and_then_it_drives_on() -> void:
	await _start(1, 11.0)
	var bus := await _send(1, 70.0)
	bus.full = 0.6
	await physics_frames(120)
	Events.noise_made.emit(bus.car.global_position + Vector3(6, 1, 0), 90.0, _world.game.player)
	await _until(func() -> bool: return bus.driver.doors() >= 1.0, 20.0)
	check(bus.driver.doors() >= 1.0 and bus.car.speed < 0.2, "it does not stop for a shot")
	await physics_frames(120 * 7)
	check(bus.full < 0.1, "%.0f%% of its places are still taken" % (bus.full * 100.0))
	check(_people_near(bus.car.global_position) >= 3 and _world.game.population.people.any(func(person: Pedestrian) -> bool: return person.mood == Pedestrian.Mood.FLEE), "nobody runs from it")
	var on := await _until(func() -> bool: return bus.car.speed > 3.0, 30.0)
	check(on < 28.0 and bus in _service.real, "it does not drive on when all is quiet again")
	await _end()


func test_she_steals_it() -> void:
	await _start(1, 11.0)
	var player := _world.game.player
	var bus := await _send(1, 40.0)
	bus.full = 0.5
	await _until(func() -> bool: return bus.driver.stands(), 30.0)
	var car := bus.car
	var crimes: Array[StringName] = []
	var note := func(kind: StringName, _at: Vector3, _by: Variant = null) -> void: crimes.append(kind)
	Events.crime_committed.connect(note)
	player.place(Transform3D(Basis.IDENTITY, car.global_transform * (car.spec.get_in + Vector3.UP * 0.4)))
	await physics_frames(10)
	check(player.nearest_car() == car, "she does not get at the wheel from the driver's door")
	player.enter_car(car)
	await _until(func() -> bool: return car.driver == player, 5.0)
	await physics_frames(70)
	Events.crime_committed.disconnect(note)
	check(car.driver == player and &"car_theft" in crimes, "no theft: %s" % [crimes])
	check(not bus in _service.real and car in _world.game.population.cars and car.get_parent() == _world.game.population, "the line still thinks it has it")
	check(Occupant.of(car) == null, "its driver is still in the seat")
	await _until(func() -> bool: return bus.full <= 0.0, 12.0)
	await physics_frames(60)
	check(bus.full <= 0.0 and not is_instance_valid(bus.cabin), "the passengers are still in it")
	Input.action_press("accelerate")
	await physics_frames(120 * 5)
	Input.action_release("accelerate")
	check(car.speed > 3.0, "it does not go: %.1f m/s" % car.speed)
	car.linear_velocity = Vector3.ZERO
	player.leave_car()
	await physics_frames(60)
	check(player.car == null and player.aboard == null, "she does not get out")
	await _end()


func test_without_a_driver_wrecked_or_swept_away() -> void:
	await _start(1, 11.0)
	var bus := await _send(1, 60.0)
	bus.full = 0.3
	Occupant.remove(bus.car)
	await physics_frames(90)
	check(not bus in _service.real and bus.driver == null, "a bus without a driver is still in service")
	await _until(func() -> bool: return bus not in _service.ended, 20.0)
	check(not bus in _service.ended and bus.car.speed < 0.5, "it rolls on, or nobody gets off")
	bus.car.queue_free()

	# In flames with her aboard: she ends up outside.
	bus = await _send(1, 20.0)
	var player := _world.game.player
	await _until(func() -> bool: return bus.driver.doors() >= 1.0, 30.0)
	player.place(bus.car.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 0.5)))
	await physics_frames(10)
	check(_service.rider == bus, "she is not aboard")
	player.health.maximum = 9999.0
	player.health.current = 9999.0
	bus.car.damage.explode()
	await physics_frames(120)
	check(_service.rider == null and player.aboard == null, "she is still in the wreck")
	check(not bus in _service.real and not bus in _service.ended, "the wreck is still in service")

	# Taken off the street by something else, with her in it.
	bus = await _send(2, 20.0)
	await physics_frames(20)
	bus.car.queue_free()
	await physics_frames(60)
	check(not bus in _service.real and not is_instance_valid(bus.cabin), "it does not notice that a bus is gone")
	await _end()


func test_a_race_has_the_streets_to_itself() -> void:
	await _start(0, 8.0)
	_service._resting = 0.0
	check(_service.runs.size() == 6, "%d buses in the morning" % _service.runs.size())
	var races := _world.game.races
	var way := RaceLine.new()
	way.roads[_line.legs[0].road] = true
	var was := races.line
	races.line = way
	races.running = &"test"
	_world.game.player.rig.yaw += PI
	await physics_frames(120)
	await _until(func() -> bool: return _service.real.is_empty(), 20.0)
	check(_service.held, "a race on its street does not hold the line")
	for bus in _service.real:
		check(_service._seen(bus.car.global_transform), "a bus runs through the race unseen")
	races.running = &""
	races.line = was
	await physics_frames(90)
	check(not _service.held and _service.runs.size() == 6, "the line does not start again")
	await _end()


## Half a minute at a stop, turning round all the time: every bus that appears or goes does so out of her sight.
func test_none_comes_or_goes_before_her_eyes() -> void:
	await _start(3, 8.0)
	var known := {}
	var came := 0
	var went := 0
	await physics_frames(120 * 3)
	for bus in _service.real:
		known[bus] = bus.car.global_transform
	var camera := _world.game.player.rig.camera
	for tick in 120 * 50:
		_world.game.player.rig.yaw += 0.004
		await physics_frames(1)
		for bus in _service.real:
			if not known.has(bus):
				came += 1
				check(not _service._seen(bus.car.global_transform), "one appeared %.0f m away" % bus.car.global_position.distance_to(camera.global_position))
			known[bus] = bus.car.global_transform
		for bus: BusService.Bus in known.keys():
			if not bus in _service.real:
				went += 1
				check(not _service._seen(known[bus]), "one vanished")
				known.erase(bus)
	print("     %d came and %d went, %d are real" % [came, went, _service.real.size()])
	check(not _service.real.is_empty(), "no bus near a stop in the morning")
	await _end()
