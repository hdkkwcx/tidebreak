extends SkelmarCase
## Two guests, three visits each: on different days, with something to do in between, and something left at the end.


func test_the_words() -> void:
	for who: StringName in Guests.SEATS:
		var person: Dictionary = GuestWords.ALL[who]
		check(person.visits.size() == Guests.VISITS and person.tomorrow.size() == Guests.VISITS, "%s has %d visits" % [who, person.visits.size()])
		for visit: Array in person.visits:
			for moment: Array in visit:
				check(moment.size() == 3 and moment[1][0] != moment[2][0], "%s: '%s' has no two answers" % [who, moment[0]])


## Talks a visit through, now with the first answer and now with the second.
func _talk_through(guests: Guests) -> void:
	for i in 12:
		if guests.screen._moment >= (GuestWords.ALL[guests.screen._who].visits[mini(guests.stage(guests.screen._who), 2)] as Array).size():
			break
		var before := guests.screen._moment
		var buttons := guests.screen.column.get_children().filter(func(child: Node) -> bool: return child is Button)
		(buttons[i % 2] as Button).pressed.emit()
		if guests.screen._moment == before:
			break


func _visit(guests: Guests, who: StringName, name_: String) -> void:
	await _use(GuestWords.ALL[who].place, "Talk to " + name_)
	check(guests.screen.visible, "%s does not talk" % who)
	_talk_through(guests)
	await guests.screen.leave()
	await physics_frames(4)


func test_casimir() -> void:
	await _open(10.0)
	_at(10.0, 1)
	var game := _world.game
	var guests := game.town.part(Guests) as Guests
	await _enter(&"grand_hotel")
	check(guests.is_there(&"casimir"), "nobody on the sofa")
	var spot := _find(&"grand_hotel", "Talk to the man")
	check(spot != null and _is_free(spot.at) == "", "no room to talk")
	await _visit(guests, &"casimir", "the man")
	check(guests.stage(&"casimir") == 1 and guests.mood(&"casimir") == &"waiting", "stage %d, %s" % [guests.stage(&"casimir"), guests.mood(&"casimir")])
	game.town.book.put(&"bun")
	check(guests.mood(&"casimir") == &"tomorrow", "breakfast on the same day")
	_at(10.0, 2)
	await _visit(guests, &"casimir", "Casimir")
	check(guests.stage(&"casimir") == 2 and game.town.book.has(&"bun") == 0, "he has not had the bun")
	check(guests.mood(&"casimir") == &"tomorrow", "two visits in a day")
	check(game.counters._room_price() == Counters.ROOM, "cheap before its time")
	check(game.interface.save_game() and TownBook.of(Profile.restore(_path())).guests() == game.town.book.guests(), "the save forgets him")
	_at(10.0, 4)
	await _visit(guests, &"casimir", "Casimir")
	check(guests.is_over(&"casimir") and game.counters._room_price() == Guests.PORTERS_RATE, "no badge at the desk")
	check(_find(&"grand_hotel", "Talk to") == null, "he still talks")
	check(_find(&"grand_hotel", "Look at badge") != null, "the badge is not there")
	var badge := _find(&"grand_hotel", "Look at badge")
	check(badge and _is_free(badge.at) == "", "no room before the badge")
	await _enter(&"grand_hotel")
	check(not guests.is_there(&"casimir"), "he is still there")
	await _close()


func test_philippa() -> void:
	await _open(11.0)
	_at(11.0, 1)
	var game := _world.game
	var town := game.town
	var guests := town.part(Guests) as Guests
	await _enter(&"meridian_house")
	check(guests.is_there(&"philippa"), "nobody in the lobby")
	check(_find(&"", "Look at the scratch") == null, "a scratch before she asked")
	var spot := _find(&"meridian_house", "Talk to the woman")
	check(spot != null and _is_free(spot.at) == "", "no room to talk: %s" % (_is_free(spot.at) if spot else "no spot"))
	await _visit(guests, &"philippa", "the woman")
	check(guests.mood(&"philippa") == &"waiting", "she does not wait")
	await _use(&"", "Look at the scratch")
	var up: Fixtures.Fixture = town.fixtures.found()
	check(up == null, "the scratch is read twice")
	await physics_frames(200)
	check(guests.mood(&"philippa") == &"tomorrow", "on the same day")
	await _enter(&"meridian_house")
	_at(11.0, 2)
	await _visit(guests, &"philippa", "Philippa")
	check(guests.stage(&"philippa") == 2, "stage %d" % guests.stage(&"philippa"))
	_at(11.0, 3)
	var known := game.profile.masts_found.size()
	await _visit(guests, &"philippa", "Philippa")
	check(guests.is_over(&"philippa") and game.profile.masts_found.size() == known + Guests.MASTS, "%d masts" % (game.profile.masts_found.size() - known))
	check(_find(&"meridian_house", "Look at the small cross") != null, "she left nothing")
	await _close()


func test_quiet_for_the_story() -> void:
	await _open(11.0)
	_at(11.0, 1)
	var game := _world.game
	var guests := game.town.part(Guests) as Guests
	for row: Array in [[&"casimir", &"grand_hotel", &"room_service"], [&"philippa", &"meridian_house", &"open_court"]]:
		check(Story.jobs.has(row[2]), "no job %s" % row[2])
		await _enter(row[1])
		check(guests.is_there(row[0]), "%s is not there" % row[0])
		game.director.start(row[2])
		check(guests.is_taken(row[0]), "%s does not make room" % row[0])
		check(_find(row[1], "Talk to") == null, "%s talks through the job" % row[0])
		await physics_frames(30)
		check(not guests.is_there(row[0]), "%s sits in the job" % row[0])
		game.director.abandon()
		await physics_frames(3)
	await _close()
