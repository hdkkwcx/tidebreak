extends ShiftCase
## Kestrel Cabs: how a ride feels, a whole shift with a driver at the wheel, everyone out of the ordinary, and how a shift can end.


func test_a_ride_feels_as_it_is_driven() -> void:
	var tick := 1.0 / 120.0
	var feel := RideFeel.new()
	for i in 1200:
		feel.feel(Vector2(3.0, 4.0), tick)
	check(is_equal_approx(feel.level, 1.0), "a gentle drive is held against her: %.2f" % feel.level)
	for i in 180:
		check(feel.feel(Vector2(0.0, 10.0), tick) in [&"", &"brake"], "it is the brakes")
	check(feel.level < 0.97 and feel.level > 0.85 and feel.worst == &"brake", "an emergency stop costs %.2f" % (1.0 - feel.level))
	var before := feel.level
	for i in 240:
		feel.feel(Vector2(-9.5, 0.0), tick)
	check(feel.level < before - 0.04 and feel.worst == &"bend", "a bend at the limit costs %.2f" % (before - feel.level))
	before = feel.level
	feel._on_impact(1.4, Vector3.ZERO)
	feel.feel(Vector2.ZERO, tick)
	check(feel.knocks == 0, "a kerb counts as a knock")
	for i in 5:  # one collision, many contacts
		feel._on_impact(6.0, Vector3.ZERO)
		feel.feel(Vector2.ZERO, tick)
	check(feel.knocks == 1 and feel.level < before - 0.12, "%d knocks, down by %.2f" % [feel.knocks, before - feel.level])
	before = feel.level
	for i in 2400:
		feel.feel(Vector2.ZERO, tick)
	check(feel.level > before + 0.05, "they never come round")
	var tender := RideFeel.new()
	tender.tender = 1.7
	for i in 180:
		tender.feel(Vector2(0.0, 10.0), tick)
	check(tender.level < 0.95, "sleepers sleep through anything")


func _shift(type := &"taxi", odd: Array[StringName] = [&"", &"", &"", &""]) -> CabShift:
	var game := _world.game
	await _enter(&"cab_office")
	game.jobs.rng.seed = 11
	var drive := CabShift.new()
	drive.kind = &"cab"
	drive.type = type
	game.town.begin_drive(drive)
	drive.ended.connect((game.town.part(CabOffice) as CabOffice)._on_over)
	drive.rng.seed = 5
	drive.plan()
	for i in drive.fares.size():
		drive.fares[i].odd = odd[i]
		if odd[i] == &"lost":
			drive.fares[i].item = &"umbrella"
			drive.fares[i].back = game.jobs._kerb(drive.fares[i].to.origin, 110.0, 230.0)
	drive.begin()
	await physics_frames(60)
	return drive


## Goes to where the arrow points, sets the car down there and waits for the step to pass.
func _step_on(drive: CabShift, seconds := 4.0) -> void:
	await physics_frames(2)  # the arrow leads to the cab until she sits in it
	var index := drive.mission.index
	_move(drive.car, drive.mission.current().at)
	for i in int(seconds * 120.0):
		await physics_frames(1)
		if not is_instance_valid(drive) or not is_instance_valid(drive.mission) or drive.mission.index != index:
			return
	check(false, "step %d, %s, does not end" % [index, drive.mission.current().get("goal", "")])


func test_a_stand_in_drives_a_whole_shift() -> void:
	var game := (await _open()).game
	var money := game.profile.money
	var drive := await _shift()
	check(game.town.drive == drive and game.director.mission == drive.mission, "no shift")
	check(drive.car.global_basis.y.y > 0.97 and game.map.interior_at(drive.car.global_position) == &"cab_office", "the cab does not wait in the office")
	var par := 0.0
	for fare in drive.fares:
		par += fare.par
		check(not SchoolRule.is_off_limits(fare.from.origin) and not SchoolRule.is_off_limits(fare.to.origin), "a fare at the school")
	game.player.enter_car(drive.car)
	check(game.heat.level == 0, "taking the firm's cab is a crime")
	var driver := _put_at_the_wheel(drive)
	var ticks := 0
	var levels: Array[String] = []
	var results: Array[int] = [0]
	drive.ended.connect(func(done: DriveShift, finished: bool) -> void:
		results[0] = 1 if finished else -1
		results.append(done.earned)
		if not finished:
			print("CABS ended early: %s" % done.why))
	var part := -1
	while results[0] == 0 and ticks < 120 * 60 * 14:
		await physics_frames(10)
		ticks += 10
		if results[0] == 0 and is_instance_valid(drive.mission) and drive.mission.index != part:
			part = drive.mission.index
			levels.append("%s %.0f s %.2f/%d" % [drive.mission.current().get("part", ""), ticks / 120.0, drive.feel.level, drive.feel.knocks])
	var minutes := ticks / 7200.0
	check(not is_instance_valid(driver) or driver.towed < 5, "stuck %d times" % (driver.towed if is_instance_valid(driver) else 0))
	print("CABS shift: %.1f min, par %.1f min, earned %d, %.0f a minute; %s" % [minutes, par / 60.0, results.back(), results.back() / minutes, ", ".join(levels)])
	check(results[0] == 1, "the shift is not finished after %.1f minutes" % minutes)
	check(minutes > 5.0 and minutes < 11.0, "it takes %.1f minutes" % minutes)
	var a_minute: float = results.back() / minutes
	check(a_minute > 75.0 and a_minute < 145.0, "a first shift pays %.0f a minute" % a_minute)
	check(game.profile.money == money + results.back(), "paid %d for %d" % [game.profile.money - money, results.back()])
	check(Careers.done(game.town.book, &"cab") == 1 and game.town.book.warmth(&"rafe") > 0, "nobody remembers the shift")
	check(game.town.drive == null and game.director.mission == null and game.hud.shift.is_empty(), "the shift hangs on")
	check(game.player.car == null and game.profile.job.is_empty(), "she still sits in the firm's cab")


func test_everyone_out_of_the_ordinary() -> void:
	var game := (await _open()).game
	var book := game.town.book
	var drive := await _shift(&"taxi", [&"hurry", &"asleep", &"lost", &"runner"])
	game.player.enter_car(drive.car)
	# In a hurry, and in time: twice the tip.
	await _step_on(drive)
	check(drive._part == &"ride" and drive._rider.get_parent() == drive.car, "the first passenger is not in the cab")
	var earned := drive.earned
	await _step_on(drive)
	var full: float = drive.fares[0].par / 60.0 * 100.0
	check(absi(drive.earned - earned - roundi(full * (CabShift.METER + 2.0 * CabShift.TIP))) <= 2, "in time for the ferry pays %d of %.0f" % [drive.earned - earned, full])
	# Asleep, and not woken.
	await _step_on(drive)
	drive.feel.level = 1.0
	earned = drive.earned
	check(game.hud.shift.gauge_words == "Asleep", "%s" % game.hud.shift)
	await _step_on(drive)
	full = drive.fares[1].par / 60.0 * 100.0
	check(drive.earned - earned > full * (CabShift.METER + CabShift.TIP), "a sleeper pays %d of %.0f" % [drive.earned - earned, full])
	# Something is left on the seat, and taken after them.
	await _step_on(drive)
	await _step_on(drive)
	check(drive._part == &"back" and game.hud.stops.size() == 1, "nothing is left, or the next fare is not marked")
	var things := 0
	for item: StringName in book.bag():
		things += book.has(item)
	var warmth := book.warmth(&"rafe")
	await _step_on(drive)
	var after := 0
	for item: StringName in book.bag():
		after += book.has(item)
	check(after == things + 1 and book.warmth(&"rafe") > warmth and book.count(&"returned") == 1, "bringing it back brings nothing")
	check(game.hud.stops.is_empty(), "the next fare stays marked")
	# One runs, and she is quicker.
	await _step_on(drive)
	earned = drive.earned
	await _step_on(drive)
	check(drive._part == &"catch" and is_instance_valid(drive._runner), "nobody runs")
	await physics_frames(240)
	var ran := drive._runner.global_position.distance_to(drive.car.global_position)
	check(ran > 5.0, "they run %.1f m in two seconds" % ran)
	check(drive.earned == earned, "paid by someone who ran")
	game.player.leave_car()
	await physics_frames(5)
	game.player.place(Transform3D(Basis.IDENTITY, drive._runner.global_position + Vector3(0.9, 0.1, 0.0)))
	await physics_frames(4)
	check(drive.earned > earned and drive._part == &"home", "caught, and does not pay")
	game.player.enter_car(drive.car)
	await _step_on(drive)
	check(game.town.drive == null, "the shift does not end at the office")
	check(book.count(&"odd_fares") >= 4, "Rafe forgets who has been")


func test_they_get_out_if_it_is_too_much() -> void:
	var game := (await _open()).game
	var drive := await _shift(&"taxi", [&"runner", &"lost", &"runner", &""])
	game.player.enter_car(drive.car)
	await _step_on(drive)
	drive.feel.level = 0.0
	await physics_frames(30)
	check(drive._part == &"pick" and drive.earned == 0 and not drive.clean, "whoever has had enough stays, or pays: %s" % drive._part)
	# Kept what was on the seat, by driving on to the next.
	await _step_on(drive)
	await _step_on(drive)
	var held := game.town.book.has(&"umbrella")
	_move(drive.car, drive.fares[2].from.origin)
	await physics_frames(20)
	check(game.town.book.has(&"umbrella") == held + 1 and drive._part in [&"pick", &"ride"], "it is neither returned nor kept, %s" % drive._part)
	if drive._part == &"pick":
		await _step_on(drive)
	await _step_on(drive)
	var earned := drive.earned
	_move(drive.car, drive.car.global_position + Vector3(0, 0, 0))
	drive.left = 0.0
	await physics_frames(10)
	check(drive.earned > earned, "the firm carries nothing of what ran away")
	game.director.abandon()  # on the phone
	await physics_frames(5)
	check(game.town.drive == null and game.player.car == null and game.hud.shift.is_empty(), "giving up leaves the shift on")
	check(Careers.done(game.town.book, &"cab") >= 0 and game.profile.job.is_empty(), "a shift given up is kept as a job")


func test_a_shift_ends_with_the_cab_with_her_or_with_the_game() -> void:
	var game := (await _open()).game
	var done := Careers.done(game.town.book, &"cab")
	for how: String in ["wreck", "arrest", "death"]:
		var drive := await _shift()
		game.player.enter_car(drive.car)
		await _step_on(drive)
		var money := game.profile.money
		var car := drive.car
		match how:
			"wreck":
				car.wrecked = true
			"arrest", "death":
				game.defeated.emit()
		await physics_frames(10)
		check(game.town.drive == null and game.director.mission == null, "%s: the shift goes on" % how)
		check(game.profile.money == money, "%s: money is gone" % how)
		check(is_instance_valid(car) and game.player.car != car and not car.has_meta(&"on_duty"), "%s: she keeps the cab" % how)
		if how == "arrest":  # taking it afterwards is theft, and no garage takes it
			check(game.interface._is_job_car(car), "Coldwell would take the firm's cab")
			var crimes: Array[StringName] = []
			var note := func(kind: StringName, _at: Vector3, _worth: float) -> void: crimes.append(kind)
			Events.crime_committed.connect(note)
			game.player.enter_car(car)
			Events.crime_committed.disconnect(note)
			check(crimes == [&"car_theft"], "taking it afterwards: %s" % [crimes])
			game.player.leave_car()
			game.heat.clear()
			game.dispatch.stand_down()
		car.queue_free()
	check(Careers.done(game.town.book, &"cab") == done, "a shift cut short counts")
	# Saved in the middle: no job is kept, and she is where the shift began.
	var last := await _shift()
	game.player.enter_car(last.car)
	await _step_on(last)
	await _step_on(last)
	check(last.earned > 0 and game.interface.save_game(), "cannot be saved")
	var kept := Profile.restore(game.director.save_path)
	check(kept.job.is_empty() and kept.money == game.profile.money, "the save holds %s" % kept.job)
	var gate: Transform3D = game.map.interiors[&"cab_office"].door
	check(kept.position.distance_to(gate.origin) < 25.0, "she would wake %.0f m from the office" % kept.position.distance_to(gate.origin))
	game.director.abandon()
	await physics_frames(5)


func test_grades_bring_better_cars_and_the_bridge() -> void:
	var game := (await _open()).game
	var book := game.town.book
	var office := game.town.part(CabOffice) as CabOffice
	var tally := Careers.tally(&"cab")
	var had := book.count(tally)
	for grade in 4:
		book.add(tally, Careers.FROM[grade] - book.count(tally))
		var rows := office.rows(&"rafe")
		check(rows[0].detail.contains(CarSpec.named(CabShift.CARS[grade]).display_name), "grade %d drives %s" % [grade, rows[0].detail])
		check(rows.size() == [1, 2, 2, 3][grade], "%d rows at grade %d" % [rows.size(), grade])
	check(not office.rows(&"rafe")[2].live, "over a bridge that is shut")
	book.add(tally, had - book.count(tally))
	# A book from before there were cabs knows nothing of them, and that does no harm.
	var old := TownBook.of(Profile.new())
	check(Careers.grade(old, &"cab") == 0 and Careers.done(old, &"parcels") == 0 and old.count(&"odd_fares") == 0 and not old.feels(&"streets") and old.has(CabOffice.LOCKER[0]) == 0, "an old book is not empty")
	# Friends get more for the same way, close friends an envelope for a clean shift.
	var drive := await _shift(&"estate")
	check(drive.car.spec.id == &"estate" and drive.car.paint.is_equal_approx(CabShift.LIVERY), "no estate in the firm's colour")
	drive._fare = drive.fares[0]
	book.grow(&"rafe", -40)
	var plain := drive.worth()
	book.grow(&"rafe", 9)
	check(drive.worth() > plain * 1.1, "friends get the same fares")
	book.grow(&"rafe", 20)
	drive.clean = true
	var earned := drive.earned
	drive._finish_up()
	check(drive.earned == earned + CabShift.CLEAN, "no envelope")
	game.director.abandon()
	await physics_frames(5)


func test_a_fare_in_three_is_out_of_the_ordinary() -> void:
	var game := (await _open()).game
	var drive := CabShift.new()
	drive.game = game
	drive.rng.seed = 3
	var odd := 0
	var seen := {}
	for i in 300:
		for one in drive._odd_ones(CabShift.FARES):
			if one != &"":
				odd += 1
				seen[one] = true
				game.town.book.add(&"odd_fares")
	check(absf(odd / 1200.0 - 1.0 / 3.0) < 0.04 and seen.size() == 4, "%d of 1200, %s" % [odd, seen.keys()])
	drive.free()
	var worst := 0
	for i in 12:
		var one := CabShift.new()
		one.game = game
		one.rng.seed = i
		game.jobs.rng.seed = i
		var began := Time.get_ticks_msec()
		one.plan()
		worst = maxi(worst, Time.get_ticks_msec() - began)
		var par := 0.0
		for fare in one.fares:
			par += fare.par
		check(par > 280.0 and par < 660.0, "seed %d: a shift of %.0f s" % [i, par])
		one.free()
	print("CABS a plan takes up to %d ms" % worst)


func test_the_office_has_people_and_things_to_do() -> void:
	await _open()
	for car: Node in get_tree().get_nodes_in_group("cars"):  # left in the lane by the tests before
		car.queue_free()
	await walk_the_doors([&"cab_office"])
	await try_the_fixtures([&"cab_office"], 7)
	var game := _world.game
	var office := game.town.part(CabOffice) as CabOffice
	var book := game.town.book
	office._read_board()
	office._sit_down()
	await physics_frames(5)
	check(game.player.is_seated(), "she cannot sit with the drivers")
	game.player.leave_seat()
	await physics_frames(5)
	var money := game.profile.money
	for act: Callable in [office._learn_map, office._drink_tea, office._tune]:
		act.call()
		for i in 1200:
			if not game.town.is_busy():
				break
			await physics_frames(1)
		await physics_frames(3)
	check(book.feels(&"streets") and book.done_today(&"cab_tea") and game.profile.money == money + CabOffice.TUNING, "map, tea or bonnet leave nothing")
	check(office._tune_words().is_empty() and office._tea_words().is_empty(), "twice on one day")
	office._open_locker()
	check(book.has(CabOffice.LOCKER[0]) > 0, "an empty locker")
