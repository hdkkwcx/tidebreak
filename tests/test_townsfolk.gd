extends PlaceCase
## What the people of the rooms offer, pay and remember, asked through the same rows a player presses.


func _row(title: String) -> Dictionary:
	for row: Dictionary in _world.game.town._rows():
		if (row.title as String).begins_with(title):
			return row
	return {}


func test_friends_gifts_and_prizes() -> void:
	var game := (await _open()).game
	var town := game.town
	var book := town.book
	town.host.who = &"pim"
	check(not _row("Tin ferry").is_empty() and not _row("Tin ferry").live, "a prize without tickets")
	book.add(&"tickets", 480)
	_row("Tin ferry").act.call()
	check(book.has(&"tin_ferry") == 1 and book.count(&"tickets") == 480 - Town.PRIZES[&"tin_ferry"], "the prize was not handed over")
	_row("The Sundry").act.call()
	check(&"sundry" in game.profile.wardrobe and _row("The Sundry").is_empty(), "the jacket can be had twice, or never")
	for who: StringName in Town.HOSTS:
		town.host.who = who
		check(not town._rows().is_empty(), "%s has nothing to offer" % who)
		check(Townsfolk.line(who, book) != "", "%s has nothing to say" % who)
	town.host.who = &"halina"
	book.put(&"tin_ferry")
	var before := book.warmth(&"halina")
	_row("Give the tin").act.call()
	check(book.warmth(&"halina") > before, "a gift leaves Halina cold")
	check(_row("Give the tin").is_empty() or not _row("Give the tin").live, "two gifts in a day")
	town.host.who = &"suvi"
	var full: int = NoodleBar.price(&"red", book)
	book.grow(&"suvi", 9)
	check(NoodleBar.price(&"red", book) < full, "a friend pays the full price")


func test_games_pay_as_they_say() -> void:
	var game := (await _open()).game
	var town := game.town
	game.profile.money = 100
	town._on_darts(&"dow", true)
	check(game.profile.money == 100 + 2 * Darts.RIVALS[&"dow"].stake, "a won game of darts pays %d" % (game.profile.money - 100))
	town._on_darts(&"dow", true)
	town.host.who = &"halina"
	check(not _row("Darts against Dow").live, "Dow can be plucked all day")
	var tickets := town.book.count(&"tickets")
	town._on_game_over(&"skerry", Skerry.TO_BEAT + 100)
	check(town.book.best(&"skerry") == Skerry.TO_BEAT + 100 and town.book.count(&"tickets") > tickets, "a record is not kept")
	var money := game.profile.money
	town._on_game_over(&"skerry", Skerry.TO_BEAT + 200)
	check(game.profile.money == money, "Pim pays for every record")
	for i in 40:
		check(town._headline() != "", "an empty paper")


func test_the_piano_song_can_be_learnt() -> void:
	var town := (await _open()).game.town
	town.piano.play(false)
	town.piano.hum(0)
	for i in PianoScreen.SONG.size():
		var guard := 0
		while not town.piano._showing.is_empty() and guard < 900:
			guard += 1
			await get_tree().process_frame
		for key: int in PianoScreen.SONG[i]:
			town.piano.strike(key)
	check(town.piano.knows and town.book.count(&"song") == 1, "the song is never learnt")
	town.piano.leave()
	await physics_frames(5)
	check(not get_tree().paused, "the game stands still after the piano")


func test_every_screen_opens_draws_and_closes() -> void:
	var game := (await _open()).game
	for what: String in ["arcade:skerry", "arcade:deadweight", "darts:wick", "piano", "host:cass", "barber", "phone:bag", "phone:people", "phone:person:pim"]:
		game.interface.show_screen(what)
		await physics_frames(4)
		check(not Screen.showing.is_empty(), "%s does not open" % what)
		while not Screen.showing.is_empty():
			Screen.showing.back().close()
		await physics_frames(2)
		check(not get_tree().paused, "%s leaves the game standing still" % what)


func test_the_bag_can_be_eaten_from() -> void:
	var game := (await _open()).game
	game.town.book.put(&"bun")
	game.player.health.current = 30.0
	check(game.town.eat_from_bag(&"bun") != "" and game.player.health.current > 60.0, "a bun mends nothing")
	game.player.health.current = game.player.health.maximum
	game.town.book.put(&"bun")
	check(game.town.eat_from_bag(&"bun") == "" and game.town.book.has(&"bun") == 1, "she eats while she is not hungry")
