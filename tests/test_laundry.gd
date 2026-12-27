extends PlaceCase
## Greywater Laundry: what the constables write down, how it fades and washes out, and where four notes lead.

func test_an_outfit_is_remembered_for_three_days() -> void:
	var profile := Profile.new()
	var book := TownBook.of(profile)
	check(book.known_looks().is_empty(), "they know something already")
	book.note_look(&"field")
	profile.day += 2
	check(book.knows_look(&"field") and not book.knows_look(&"harbour"), "forgotten too soon, or the wrong one")
	profile.day += 1
	check(not book.knows_look(&"field"), "never forgotten")
	book.note_look(&"field")
	book.clean_look(&"field")
	check(not book.knows_look(&"field"), "it does not wash out")


func test_a_reported_crime_sticks_to_what_she_wears() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var at := await _enter(&"laundry") * Vector3(0, 0, -5)
	var worn := Wardrobe.worn(game.profile)
	town._feel()
	var ease := game.heat.ease
	var patience: float = game.heat.patience.call(at)
	game.heat.report(&"theft", at, 1.0)
	check(town.book.knows_look(worn), "nobody writes it down")
	game.heat.clear()
	town._feel()
	check(is_equal_approx(game.heat.ease, ease * Laundry.KNOWN), "a search ends as soon as ever: %.2f, %.2f" % [game.heat.ease, ease])
	check(game.heat.patience.call(at) < patience, "witnesses take their time")
	# Another outfit, and nobody knows her.
	var other: StringName = Wardrobe.OUTFITS.keys().filter(func(id: StringName) -> bool: return id != worn)[0]
	game.profile.wardrobe.append(other)
	var shop := HomeLife.OwnClothes.new()
	shop.profile = game.profile
	shop.player = game.player
	shop.buy(other)
	check(Wardrobe.worn(game.profile) == other and not town._is_described(), "changing does not help")
	shop.buy(worn)
	check(town._is_described(), "changing back does not matter")
	game.dispatch.stand_down()
	Record.settle(town.book)


func test_washing_clears_it_and_turns_out_four_pockets() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var book := town.book
	await _enter(&"laundry")
	await physics_frames(60)
	check(town.is_open.call(&"laundry"), "Wenna is not there at eight in the evening")
	var worn := Wardrobe.worn(game.profile)
	book.note_look(worn)
	game.profile.money = 1000
	check(_rows_of(&"wenna").size() >= 1, "Wenna washes nothing")
	for i in Laundry.NOTES.size():
		var money := game.profile.money
		var price := town.laundry.price()
		await town.laundry._run_drum(worn)
		check(game.profile.money == money - price, "a wash costs %d, not %d" % [money - game.profile.money, price])
		check(not book.knows_look(worn), "it is still written down")
		var note := Laundry.NOTES[i]
		check(book.has(note) == 1, "no note %s" % note)
		check(town.laundry.next_note() == &"", "the next note before this one is settled")
		check(_rows_of(&"halina").all(func(row: Dictionary) -> bool: return not row.title.contains(Goods.title(note))), "%s can be given away" % note)
		await _settle(note)
		check(book.has(note) == 0 and book.count(&"notes_done") == i + 1, "%s is not settled" % note)
	check(town.laundry.next_note() == &"", "a fifth note")
	check(game.profile.wardrobe.has(&"oilskin") and book.has(&"barometer") == 1 and book.warmth(&"halina") >= 6, "the notes bring too little")


func _rows_of(who: StringName) -> Array:
	_world.game.town.host.who = who
	return _world.game.town._rows()


func _settle(note: StringName) -> void:
	var town := _world.game.town
	match note:
		&"note_step":
			var line: PackedVector3Array = _world.city.map.stairs[Laundry.STAIRS]
			_world.city.load_around(line[1])
			_world.game.player.place(Transform3D(Basis.IDENTITY, line[1] + Vector3.UP * 0.1))
			await physics_frames(30)
			await _use(_worded("Feel behind"))
		&"note_locker":
			await _enter(FerryHall.PLACE)
			await _use(_worded("number 9"))
		_:
			var who: StringName = &"penrose" if note == &"note_ticket" else &"halina"
			var rows := town.laundry.rows_elsewhere(who)
			check(rows.size() == 1, "%s knows nothing of %s" % [who, note])
			if rows.size() == 1:
				check(rows[0].act.call() != "", "%s says nothing" % who)
	for i in 2000:
		if not town.is_busy():
			break
		await physics_frames(1)


func _worded(words: String) -> Fixtures.Fixture:
	for fixture in _world.game.town.fixtures.all:
		var said: Array = fixture.words.call()
		if said.size() == 2 and said[1].contains(words):
			return fixture
	check(false, "nobody offers '%s'" % words)
	return null


func test_folding_pays_once_a_day() -> void:
	var world := await _open()
	var game := world.game
	await _enter(&"laundry")
	await physics_frames(60)
	var money := game.profile.money
	await _use(_worded("Fold a basket"))
	for i in 2000:
		if not game.town.is_busy():
			break
		await physics_frames(1)
	check(game.profile.money == money + Laundry.FOLDING, "folding pays %d" % (game.profile.money - money))
	check(game.town.laundry._fold_words() == [], "a second basket on the same day")


func test_the_new_rooms_have_people_and_free_spots() -> void:
	var world := await _open()
	var game := world.game
	world.day.hour = 11.0
	game.profile.hour = 11.0
	for place: StringName in [&"dovecote", &"laundry"]:
		var door := await _enter(place)
		game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.1, 2.0)))
		await physics_frames(80)
		check(game.town.keeper.call(place) != null, "nobody serves in %s" % place)
		check(game.places.has(place) and Places.TITLES.has(place) and Townsfolk.ALL.has(game.town.host_of(place)), "%s is not finished" % place)
		var shape := CapsuleShape3D.new()
		shape.radius = 0.3
		shape.height = 1.7
		var spots := 0
		for fixture in game.town.fixtures.all:
			if fixture.place != place:
				continue
			spots += 1
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.transform = Transform3D(Basis.IDENTITY, fixture.at + Vector3.UP * 0.95)
			query.collision_mask = 1
			var at := door.affine_inverse() * fixture.at
			check(game.player.get_world_3d().direct_space_state.intersect_shape(query).is_empty(), "%s: something stands at %.2f, %.2f" % [place, at.x, at.z])
		check(spots >= 5, "%s has only %d things to use" % [place, spots])
	world.day.hour = 20.0
	game.profile.hour = 20.0
