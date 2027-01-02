extends RaceCase
## The two hairpins of Low Water, where two rivals close together used to push each other off the road and stand there.

const BENDS: Array[float] = [560.0, 1500.0]  # metres along the course, 170 before the bend
const BEYOND := 230.0
const PAIRS := 10  # at each bend
const EVERY := 60  # tenths of a second from one pair to the next, so that they do not meet
const LAST := 300  # tenths of a second a pair may take
const KINDS: Array[StringName] = [&"pickup", &"coupe", &"saloon", &"tourer"]


## Each pair has a start of its own: kinds, gap, pace, side and skill. The same physics goes another way on another machine, so one fixed
## start proves little.
func test_rivals_get_round_the_hairpins_without_standing() -> void:
	await _open("user://test_races_skelmar_bends.save", 10.4, Vector3(4480, 3, 1000))
	var races := _world.game.races
	var line := races.line_of(&"low_water")
	_world.game.population.max_cars = 0
	races.set_physics_process(false)
	races.running = &"low_water"
	races.line = line
	races._close_roads()  # as in a race: otherwise lorries come the other way
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for from in BENDS:
		_world.load_around(line.at(from + 170.0).origin)
		_world.game.player.place(line.at(from + 190.0).translated_local(Vector3(40, 2, 0)))
		await physics_frames(60)
		var pairs: Array[Dictionary] = []
		for i in PAIRS * EVERY + LAST:
			if i % EVERY == 0 and pairs.size() < PAIRS:
				pairs.append(_pair(line, from, pairs.size(), rng))
			await physics_frames(12)
			for pair in pairs:
				_watch(pair, from)
			if pairs.size() == PAIRS and pairs.all(func(pair: Dictionary) -> bool: return pair.cars.is_empty()):
				break
		for pair in pairs:
			print("     %s at %.0f: stood %.1f s" % [pair.what, from, pair.most])
			check(pair.cars.is_empty(), "%s at %.0f never get round" % [pair.what, from])
			check(pair.most < 1.0, "%s at %.0f: one stands for %.1f s in all, %s" % [pair.what, from, pair.most, pair.where])
			for driver: RaceDriver in pair.cars:
				driver.get_parent().queue_free()
		await physics_frames(3)
	races._clear()
	races.running = &""
	await _close()


## Past the hairpins a low wall begins at the edge of the road. Who came round too wide ran his nose into its end and stood there for seconds.
## So he takes them wider than the line does, on the tarmac, and slows down when the wheel is at its stop and the car does not turn enough.
func test_he_takes_hairpins_as_a_car_can() -> void:
	await _open("user://test_races_skelmar_bends.save", 10.4, Vector3(4480, 3, 1000))
	var line := _world.game.races.line_of(&"low_water")
	var driver := _send(line, &"pickup", 0.0, 0.0, 0.0, 1.0)
	driver.set_physics_process(false)
	var half: float = line.gates[0].half - 0.7  # from the middle of the road to its edge
	for bend: float in [732.0, 1671.0]:
		var tight := INF
		var eased := INF
		var out := 0.0
		for i in range(line.along.bsearch(bend - 30.0), line.along.bsearch(bend + 30.0)):
			tight = minf(tight, driver._radius(i))
			var a := (driver._path[i] - driver._path[i - 1]) * Vector3(1, 0, 1)
			var b := (driver._path[i + 1] - driver._path[i]) * Vector3(1, 0, 1)
			eased = minf(eased, (a.length() + b.length()) * 0.5 / maxf(a.angle_to(b), 0.001))
			out = maxf(out, absf((line.at(line.along[i]).affine_inverse() * driver._path[i]).x + RaceDriver.OUT))
		print("     at %.0f: radius %.1f m, he drives %.1f m, %.1f m from the middle of the road" % [bend, tight, eased, out])
		check(eased > tight + 0.25, "at %.0f he turns as tightly as the line, %.1f m" % [bend, eased])
		check(out + driver._car.body_size.x * 0.5 < half + 0.1, "at %.0f he leaves the tarmac, %.1f m from the middle" % [bend, out])
	var car := driver._car
	for turned: float in [0.55, 0.1]:
		car.linear_velocity = -car.global_basis.z * 10.0
		await physics_frames(2)
		driver._steer_to(car.global_transform * Vector3(sin(turned) * 6.0, 0, -cos(turned) * 6.0), 20.0, 1.0 / 120.0)
		if turned > 0.5:
			check(car.throttle == 0.0 and car.brake > 0.2, "the wheel is at its stop, and he keeps his speed")
		else:
			check(car.throttle > 0.2 and car.brake == 0.0, "he brakes for a slight turn")
	car.queue_free()
	await _close()


func _pair(line: RaceLine, from: float, number: int, rng: RandomNumberGenerator) -> Dictionary:
	var first := KINDS[number % KINDS.size()]
	var second := KINDS[rng.randi() % KINDS.size()]
	var gap := rng.randf_range(1.0, 5.0 if number % 2 == 0 else 14.0)  # every other one close behind, where they touch
	var pace := rng.randf_range(14.0, 21.0)
	var cars: Array[RaceDriver] = [_send(line, first, from, rng.randf_range(0.3, 1.2), pace, rng.randf_range(0.9, 1.0)),
		_send(line, second, from - gap, rng.randf_range(-3.0, -2.2), pace, rng.randf_range(0.9, 1.0))]
	return {"what": "%s and %s, %.0f m apart" % [first, second, gap], "cars": cars, "stood": {}, "most": 0.0, "where": ""}


## Adds up how long each one stands, and takes away who is round the bend.
func _watch(pair: Dictionary, from: float) -> void:
	for driver: RaceDriver in pair.cars.duplicate():
		var car := driver._car
		if driver.progress > from + BEYOND:
			pair.cars.erase(driver)
			car.queue_free()
			continue
		if absf(car.speed) < 1.0:
			pair.stood[car] = pair.stood.get(car, 0.0) + 0.1
		if pair.stood.get(car, 0.0) > pair.most:
			pair.most = pair.stood[car]
			pair.where = _state(car)


func _send(line: RaceLine, kind: StringName, from: float, side: float, pace: float, skill: float) -> RaceDriver:
	var car := Car.create(kind)
	var spot := line.at(from)
	car.transform = spot.translated_local(Vector3(side, 0.5, 0))
	_world.game.add_child(car)
	car.linear_velocity = -spot.basis.z * pace
	var driver := RaceDriver.new()
	driver.line = line
	driver.skill = skill
	driver.graph = _world.game.graph
	driver.tidy = true
	driver.waiting = false
	driver.progress = from
	car.add_child(driver)
	driver._path = driver._path.slice(line.along.bsearch(from))
	driver._best = from
	return driver
