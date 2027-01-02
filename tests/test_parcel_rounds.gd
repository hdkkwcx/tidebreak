extends ShiftCase
## Parcel rounds from the garage: five doors in any order, against the clock, and paid by what arrives whole.


func _round(place := &"garage", seed_ := 7) -> ParcelRound:
	var game := _world.game
	game.jobs.rng.seed = seed_
	var drive := ParcelRound.new()
	drive.kind = &"parcels"
	drive.from = place
	game.town.begin_drive(drive)
	drive.begin()
	await physics_frames(60)
	return drive


func test_the_rack_gives_out_a_round() -> void:
	await try_the_fixtures([&"garage"], 1)
	var game := _world.game
	var desk := game.town.part(ParcelDesk) as ParcelDesk
	check(desk._words()[0] == &"interact", "no rounds")
	for fixture in game.town.fixtures.all:
		if fixture.place == &"garage" and fixture.use.get_method() == &"set_out":
			await _use(fixture)
	await physics_frames(60)
	var drive := game.town.drive as ParcelRound
	check(drive != null and drive.car.spec.id == &"van" and drive.car.global_basis.y.y > 0.97, "no van")
	check(desk._words()[0] == &"", "a second round on top")
	check(drive.doors.size() == ParcelRound.DOORS, "%d doors" % drive.doors.size())
	for i in drive.doors.size():
		check(not SchoolRule.is_off_limits(drive.doors[i].origin), "a parcel for the school")
		for k in i:
			check(drive.doors[i].origin.distance_to(drive.doors[k].origin) > 60.0, "doors %d and %d are next to each other" % [i, k])
	game.director.abandon()
	await physics_frames(5)
	check(game.town.drive == null and game.hud.stops.is_empty() and game.hud.shift.is_empty(), "the round hangs on")


func test_any_door_can_be_next() -> void:
	await _enter(&"garage")
	var game := _world.game
	var money := game.profile.money
	var drive := await _round()
	game.player.enter_car(drive.car)
	await physics_frames(5)
	check(drive._part == &"door" and drive.open.size() == 5 and game.hud.stops.size() == 4, "%s, %d open, %d marked" % [drive._part, drive.open.size(), game.hud.stops.size()])
	# The last on the list first, because she says so on the chart.
	game.interface.set_waypoint(drive.doors[4].origin)
	await physics_frames(3)
	check((drive.mission.current().at as Vector3).is_equal_approx(drive.doors[4].origin), "the waypoint is ignored")
	game.interface.clear_waypoint()
	var level := 1.0
	for i: int in [4, 0, 3, 1, 2]:
		var at := drive.doors[i]
		_move(drive.car, at.origin - at.basis.z * 3.0)
		await physics_frames(60)
		game.player.leave_car()
		await physics_frames(5)
		game.player.place(at.translated(Vector3.UP * 0.1))
		await physics_frames(5)
		check(drive._aim == i and drive.mission.can_use(), "door %d: led to %d" % [i, drive._aim])
		check(game.interface._wanted_by_story(), "the button belongs to somebody else at door %d" % i)
		if i == 0:  # the parcel is in the van
			_move(drive.car, at.origin + Vector3(120, 0, 0))
			await physics_frames(2)
			check(not drive.mission.can_use() and (drive.mission.current().at as Vector3).distance_to(drive.car.global_position) < 3.0, "a parcel out of thin air")
			_move(drive.car, at.origin - at.basis.z * 3.0)
			await physics_frames(5)
		if i == 3:
			drive.feel.level = 0.5
			level = 0.5
		var earned := drive.earned
		Input.action_press("interact")
		await physics_frames(130)
		Input.action_release("interact")
		var wanted := roundi(drive.par / 60.0 * ParcelRound.RATE * 0.86 / 5.0 * level)
		check(not drive.open.has(i) and absi(drive.earned - earned - wanted) <= 1, "door %d pays %d, not %d" % [i, drive.earned - earned, wanted])
		if game.player.car == null:
			game.player.enter_car(drive.car)
		await physics_frames(2)
	check(drive._part == &"home" and game.hud.stops.is_empty(), "%s after five doors" % drive._part)
	var results: Array[int] = []
	drive.ended.connect(func(one: DriveShift, finished: bool) -> void: results.assign([one.earned, 1 if finished else 0]))
	_move(drive.car, drive.mission.current().at)
	await physics_frames(120)
	check(results.size() == 2 and results[1] == 1 and game.town.drive == null, "bringing the van back ends nothing")
	check(game.profile.money == money + results[0] and Careers.done(game.town.book, &"parcels") == 1, "paid %d for %s" % [game.profile.money - money, results])


func test_time_and_knocks_count() -> void:
	await _enter(&"garage")
	var game := _world.game
	var done := Careers.done(game.town.book, &"parcels")
	var drive := await _round(&"garage", 9)
	game.player.enter_car(drive.car)
	await physics_frames(5)
	drive.car.impact.emit(5.0, drive.car.global_position)
	await physics_frames(3)
	check(drive.feel.level < 0.9 and drive.feel.knocks == 1, "a knock breaks nothing: %.2f" % drive.feel.level)
	var level := drive.feel.level
	await physics_frames(240)
	check(is_equal_approx(drive.feel.level, level), "what is broken mends itself")
	drive.left = 0.02
	await physics_frames(10)
	check(game.town.drive == null and game.director.mission == null, "there is all the time in the world")
	check(Careers.done(game.town.book, &"parcels") == done, "a round cut short counts")


func test_a_stand_in_drives_a_round() -> void:
	await _enter(&"garage")
	var game := _world.game
	var drive := await _round(&"garage", 3)
	game.player.enter_car(drive.car)
	var driver := _put_at_the_wheel(drive, 13.0, 3.6)
	var results: Array[int] = []
	drive.ended.connect(func(one: DriveShift, finished: bool) -> void: results.assign([one.earned, 1 if finished else 0, roundi(one.feel.level * 100.0)]))
	var had := drive.left
	var par := drive.par
	var ticks := 0
	var walk := 0
	var words := ""
	var lost: Array[String] = []
	drive.car.impact.connect(func(push: float, _at: Vector3) -> void:
		if push > 1.6:
			lost.append("%.1f at %s after %d tows" % [push, drive.car.global_position.round(), driver.towed]))
	while results.is_empty() and ticks < 120 * 60 * 12:
		await physics_frames(10)
		ticks += 10
		if not results.is_empty() or not is_instance_valid(drive.mission):
			break
		words = "%s, %d open, %.0f s left" % [drive._part, drive.open.size(), drive.left]
		if drive._part == &"door" and game.player.car and absf(drive.car.speed) < 0.5 and drive.car.global_position.distance_to(drive.doors[drive._aim].origin) < 9.0:
			game.player.leave_car()  # what it takes to get out, over the pavement and back
			walk = 300
			game.player.place(drive.doors[drive._aim].translated(Vector3.UP * 0.1))
			Input.action_press("interact")
		elif game.player.car == null:
			walk -= 10
			if walk < 160:
				Input.action_release("interact")
			if walk <= 0:
				game.player.enter_car(drive.car)
	Input.action_release("interact")
	var minutes := ticks / 7200.0
	print("PARCELS round: %.1f min of %.1f, par %.1f, %s, lost at %s" % [minutes, had / 60.0, par / 60.0, results, lost])
	check(results.size() == 3 and results[1] == 1, "not finished: %s" % words)
	if results.size() == 3:
		check(results[0] / minutes > 60.0 and results[0] / minutes < 135.0, "%.0f marks a minute" % (results[0] / minutes))
		check(results[2] >= 75, "only %d %% of the load is whole, lost at %s" % [results[2], lost])
