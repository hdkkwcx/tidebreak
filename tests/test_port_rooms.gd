extends PortCase
## What can be had, read and seen in the rooms of Tarrowmouth.



func test_the_board_follows_the_timetable() -> void:
	await _open(13.0)
	var call: Array = TarrowTimes.SHIPS[&"liner"].calls[0]
	var early: float = call[0] + 1.0
	var rows := PortHouses.movements(0, early)  # a Monday: the liner is in
	check(rows.size() >= PortHouses.ROWS, "only %d movements in three days" % rows.size())
	for i in rows.size() - 1:
		check(rows[i][0] <= rows[i + 1][0], "the board is not in order")
	var liner := rows.filter(func(row: Array) -> bool: return row[1] == &"liner" and row[0] > 0.0)
	check(liner[0][2] == &"out" and is_equal_approx(liner[0][3], call[1]), "on Monday morning it says %s" % [liner[0]])
	liner = PortHouses.movements(1, early).filter(func(row: Array) -> bool: return row[1] == &"liner" and row[0] > 0.0)
	check(liner[0][2] == &"in" and is_equal_approx(liner[0][0], 23.0), "on Tuesday it says %s" % [liner[0]])
	var part: PortHouses = _world.game.town.part(PortHouses)
	_at(early, 0)
	await physics_frames(60)
	check(PortHouses.SHIPS[&"liner"] in part._board[1].text, "the liner is not on the board: %s" % part._board[1].text)
	check(PortHouses.clock_words(call[1]) in part._liner_words(), "the clerk says: %s" % part._liner_words())
	_at(early, 1)
	await physics_frames(60)
	check("%s tomorrow" % PortHouses.clock_words(call[0]) in part._liner_words(), "on a day without her the clerk says: %s" % part._liner_words())
	_at(9.0, 1)
	await physics_frames(60)
	var hour: Vector3 = part._hands[0].global_basis.y
	var front := _site(&"tarrow_terminal").front
	check(hour.dot(front.basis.x) > 0.95, "at nine the short hand points to %s" % (front.basis.inverse() * hour))


func test_soup_at_the_slack_water() -> void:
	await _open(13.0)
	var game := _world.game
	await _enter(TarrowTerminal.CAFE)
	check(game.town.is_open.call(TarrowTerminal.CAFE), "nobody serves at one o'clock")
	game.profile.money = 100
	game.player.health.current = 30.0
	if await _use(TarrowTerminal.CAFE, "Smoked fish soup"):
		await physics_frames(400)
		check(game.player.health.current > 70.0, "the soup mends to %.0f" % game.player.health.current)
		check(game.profile.money < 100 and game.profile.money >= 70, "%d marks left" % game.profile.money)
	game.profile.money = 3
	var poor := _find(TarrowTerminal.CAFE, "Smoked fish soup")
	check(poor != null and poor.words.call()[0] == &"", "soup without money")
	if await _use(TarrowTerminal.CAFE, "Sit down"):
		await physics_frames(60)
		check(game.player.is_seated(), "she does not sit")
		game.player.leave_seat()
		await physics_frames(60)
	_at(23.5)
	await _enter(TarrowTerminal.CAFE)
	check(not game.town.is_open.call(TarrowTerminal.CAFE), "somebody serves at half past eleven at night")
	_at(13.0)


func test_the_ticket_desk_answers() -> void:
	await _open(13.0)
	await _enter(TarrowTerminal.HALL)
	check(_world.game.town.is_open.call(TarrowTerminal.HALL), "nobody sells tickets")
	await _use(TarrowTerminal.HALL, "Ask about the liner")
	await _use(TarrowTerminal.HALL, "Read the board")


func test_the_liner_fills_the_hall() -> void:
	await _open(13.0)
	var house := _site(&"tarrow_terminal")
	await _put(house, Vector3(0, 0, 8))
	var open := func(day: int, hour: float) -> int:
		return _world.skelmar.spots_near(house.front * TarrowTerminal.HUB, 60.0).filter(func(spot: DailyLife.Spot) -> bool: return spot.open(hour, day, false)).size()
	var with_her: int = open.call(0, 12.0)
	var without: int = open.call(1, 12.0)
	check(with_her > 40, "%d people in the hall with the liner in" % with_her)
	check(with_her > without * 1.5, "%d people with the liner, %d without" % [with_her, without])
	check(open.call(0, 3.0) < 6, "%d people at three in the morning" % open.call(0, 3.0))


func test_cabs_wait_at_the_forecourt() -> void:
	await _open(13.0)
	var middle := _site(&"tarrow_forecourt").middle()
	var atlas := _world.atlas
	var cabs := 0
	for i in atlas.parking.size():
		if atlas.parking[i].origin.distance_to(middle) < 100.0 and atlas.parking_mix.get(i, &"") == &"taxi":
			cabs += 1
	check(cabs == 4, "%d cabs in the rank" % cabs)
