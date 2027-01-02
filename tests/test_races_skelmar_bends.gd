extends RaceCase
## The two hairpins of Low Water, where two rivals side by side used to push each other off the road and stand there.

const BENDS: Array[float] = [560.0, 1500.0]  # metres along the course, 170 before the bend
const BEYOND := 230.0
const SECONDS := 25.0


func test_rivals_get_round_the_hairpins_without_standing() -> void:
	await _open("user://test_races_skelmar_bends.save", 10.4, Vector3(4480, 3, 1000))
	var line := _world.game.races.line_of(&"low_water")
	_world.game.population.max_cars = 0
	for from in BENDS:
		_world.load_around(line.at(from + 170.0).origin)
		_world.game.player.place(line.at(from + 190.0).translated_local(Vector3(40, 2, 0)))
		await physics_frames(60)
		for kind: StringName in [&"pickup", &"coupe", &"saloon", &"tourer"]:
			var two: Array[RaceDriver] = [_send(line, kind, from, 1.0), _send(line, &"saloon", from - 7.0, -2.4)]
			var stood: Array[float] = [0.0, 0.0]
			var wide: Array[float] = [0.0, 0.0]
			for i in int(SECONDS * 10):
				await physics_frames(12)
				for n in 2:
					if two[n].progress < from + 100.0 or two[n].progress > from + BEYOND:
						continue
					stood[n] += 0.1 if absf(two[n]._car.speed) < 1.0 else 0.0
					wide[n] = maxf(wide[n], absf((line.at(two[n].progress).affine_inverse() * two[n]._car.global_position).x))
				if two.all(func(driver: RaceDriver) -> bool: return driver.progress > from + BEYOND):
					break
			for n in 2:
				var who := "%s with a %s at %.0f" % [["the first", "the second"][n], kind, from]
				print("     %s: stood %.1f s, %.1f m off the line" % [who, stood[n], wide[n]])
				check(two[n].progress > from + BEYOND, "%s never gets round" % who)
				check(stood[n] < 1.0, "%s stands for %.1f s" % [who, stood[n]])
				two[n].get_parent().queue_free()
			await physics_frames(3)
	await _close()


func _send(line: RaceLine, kind: StringName, from: float, side: float) -> RaceDriver:
	var car := Car.create(kind)
	var spot := line.at(from)
	car.transform = spot.translated_local(Vector3(side, 0.5, 0))
	_world.game.add_child(car)
	car.linear_velocity = -spot.basis.z * 18.0
	var driver := RaceDriver.new()
	driver.line = line
	driver.skill = 0.96
	driver.graph = _world.game.graph
	driver.tidy = true
	driver.waiting = false
	driver.progress = from
	car.add_child(driver)
	driver._path = driver._path.slice(line.along.bsearch(from))
	driver._best = from
	return driver
