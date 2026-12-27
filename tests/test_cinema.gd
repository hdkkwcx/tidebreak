extends PlaceCase
## Lamplight Cinema: the hours, four films to the end, the poster, the projection room, the roof and the sign.

func test_the_programme() -> void:
	for day in 5:
		var seen: Array[StringName] = []
		for i in Cinema.SHOWS.size():
			var film := Cinema.film_of(day, i)
			if not film in seen:
				seen.append(film)
			check(Cinema.next_show(day, Cinema.SHOWS[i] + 0.1).film == film and is_equal_approx(Cinema.next_show(day, Cinema.SHOWS[i] + 0.1).into, 0.1), "late for show %d" % i)
			if i > 0:
				check(Cinema.SHOWS[i] >= Cinema.SHOWS[i - 1] + Cinema.RUNS, "shows overlap")
		check(seen.size() == 4, "not all four on day %d" % day)
	check(Cinema.next_show(1, 14.3).start == 15.5 and Cinema.next_show(1, 23.8).is_empty() and Cinema.next_show(1, 0.2).is_empty(), "the hours are wrong")
	var reel := FilmReel.new()
	for film in FilmReel.ORDER:
		reel.film = film
		var long := 0.0
		for shot: Array in reel.shots():
			long += shot[0]
		check(is_equal_approx(long, FilmReel.LONG), "%s runs for %.0f s" % [film, long])


func test_the_house_can_be_walked_and_used() -> void:
	var world := await _open()
	world.day.hour = 20.0
	await physics_frames(5)
	var place: Array[StringName] = [&"cinema"]
	await walk_the_doors(place)
	await try_the_fixtures(place, 9)


func test_all_four_films_and_the_poster() -> void:
	var world := await _open()
	var game := world.game
	var cinema: Cinema = game.town.part(Cinema)
	var book := game.town.book
	game.profile.money = 1000
	await _enter(&"cinema")
	for i in 4:
		world.day.hour = Cinema.SHOWS[i] - 0.5
		await physics_frames(5)
		var film := Cinema.film_of(game.profile.day, i)
		var seat: Fixtures.Fixture = game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.use.get_method() == &"_watch")[i % 3]
		if i == 0:
			check(cinema._seat_words()[0] == &"", "a seat without a ticket")
		check(cinema._buy() != "" and book.count(&"ticket") == 1, "no ticket")
		_stand(seat)
		await physics_frames(2)
		check(game.town.fixtures.found() == seat, "she is offered something else than the seat")
		game.counters.use(game.counters.offered())
		for k in 1200:
			if cinema.view.visible:
				break
			await physics_frames(1)
		check(cinema.view.visible and cinema.view.film == film, "%s does not start" % film)
		for k in int(FilmReel.LONG / 5.0) + 1:  # every shot is painted
			cinema.view.time = minf(k * 5.0, FilmReel.LONG - 0.5)
			await get_tree().process_frame
		cinema.view.time = FilmReel.LONG
		for k in 1200:
			if not cinema.is_busy():
				break
			await get_tree().process_frame
		check(not cinema.is_busy() and book.count(StringName("stub_%s" % film)) == 1 and book.count(&"ticket") == 0, "no stub for %s" % film)
		game.player.leave_seat()
		await physics_frames(60)
	for home: StringName in HomePieces.SPOTS:
		check(game.town.life.homes.has(home, &"picture_lamplight"), "no poster for %s" % home)


func test_leaving_early_leaves_no_stub() -> void:
	var world := await _open()
	var cinema: Cinema = world.game.town.part(Cinema)
	var before := cinema.stubs()
	cinema.view.run(&"door", 10.0, Vector3.ZERO)
	await get_tree().process_frame
	var seen := []
	cinema.view.finished.connect(func(end: bool, _s: float) -> void: seen.append(end), CONNECT_ONE_SHOT)
	cinema.view._stop(false)
	for i in 30:
		await get_tree().process_frame
	check(seen == [false] and not cinema.view.visible and not get_tree().paused and cinema.stubs() == before, "she cannot leave")


func test_projection_room_roof_and_sign() -> void:
	var world := await _open()
	var game := world.game
	var cinema: Cinema = game.town.part(Cinema)
	var book := game.town.book
	var door := await _enter(&"cinema")
	world.day.hour = 20.0
	while book.has(&"pick") > 0:
		book.take(&"pick")
	check(cinema._door_words()[0] == &"", "anybody may go in")
	book.grow(&"nadia", 30)
	check(book.rank(&"nadia") >= TownBook.CLOSE and cinema._door_words()[0] == &"interact", "a close friend may not")
	await _enter(&"cinema")
	game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(3.3, 0.05, 4.95)))
	await cinema._try_door()
	await physics_frames(150)
	check(cinema._open >= 1.0 and cinema._shape.disabled, "the door stays shut")
	await cinema._climb()
	await physics_frames(60)
	var here := door.affine_inverse() * game.player.global_position
	check(cinema.is_on_roof(game.player.global_position) and game.player.is_on_floor(), "she is not on the roof: %s" % here)
	check(cinema.ease_of_search() == Curios.HIDDEN, "they look for her up there")
	game.profile.money = 0
	for one: Fixtures.Fixture in game.town.fixtures.all.filter(func(f: Fixtures.Fixture) -> bool: return f.place == &"cinema" and f.use.get_method() == &"_mend"):
		await _use(one)
		for i in 900:
			if (one.words.call() as Array).is_empty() and not game.town.is_busy():
				break
			await physics_frames(1)
	check(book.count(&"sign") == 3, "%d letters mended" % book.count(&"sign"))
	check(cinema._letters.values().all(func(letter: Label3D) -> bool: return letter.modulate.r > 2.0), "a letter is dark at eight in the evening")
	cinema._be_paid()
	cinema._be_paid()
	check(game.profile.money == Cinema.PAID, "paid %d" % game.profile.money)
	var down: Fixtures.Fixture = game.town.fixtures.all.filter(func(f: Fixtures.Fixture) -> bool: return f.place == &"cinema" and (f.words.call() as Array).has("Go down"))[0]
	await _use(down)
	for i in 600:
		if game.map.interior_at(game.player.global_position) == &"cinema" and not game.town.is_busy():
			break
		await physics_frames(1)
	check(game.map.interior_at(game.player.global_position) == &"cinema", "no way down")
