extends PlaceCase
## Cinder Street Vinyl: twelve records, where the missing ones are, the player at home, and what music does for a night.

func test_the_shop_can_be_walked_and_used() -> void:
	var world := await _open()
	world.day.hour = 15.0
	await physics_frames(5)
	var place: Array[StringName] = [&"vinyl"]
	await walk_the_doors(place)
	await try_the_fixtures(place, 4)


func test_every_record_can_be_played() -> void:
	check(Records.ALL.size() == 12 and Records.hidden().size() == 6, "%d records, %d hidden" % [Records.ALL.size(), Records.hidden().size()])
	var world := await _open()
	for id: StringName in Records.ALL:
		var one := AudioDirector.play_record(id, world, 10.0)
		check(one != null and one.stream != null and one.stream.get_length() > 50.0, "%s cannot be played" % id)
		if one:
			one.free()
	check(AudioDirector.stations().size() == 3, "the new records are a station")


func test_the_missing_ones_lie_where_joss_says() -> void:
	var world := await _open()
	var game := world.game
	var shop: RecordShop = game.town.part(RecordShop)
	var book := game.town.book
	check(shop.rows(&"joss").any(func(row: Dictionary) -> bool: return row.title.begins_with("Ask after")), "Joss says nothing")
	for id in Records.hidden():
		check(shop._ask() != "", "no lead")
		var place: StringName = Records.ALL[id].where[0]
		await _enter(place)
		var found: Array = game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.place == place and one.use.get_method() == &"_take" and one.use.get_bound_arguments() == [id])
		check(found.size() == 1 and shop._sleeves[id].visible, "%s is not in %s" % [id, place])
		if found.is_empty():
			continue
		await _use(found[0])
		for i in 400:
			if Records.owns(book, id):
				break
			await physics_frames(1)
		await physics_frames(3)
		check(Records.owns(book, id) and not shop._sleeves[id].visible, "%s cannot be picked up" % id)
		check((found[0].words.call() as Array).is_empty(), "%s twice" % id)
	check(Records.missing(book).is_empty(), "some are still missing")


func test_buying_and_the_one_under_the_counter() -> void:
	var world := await _open()
	var game := world.game
	var shop: RecordShop = game.town.part(RecordShop)
	var book := game.town.book
	game.profile.money = 1000
	var cost := shop.price(&"rain_on_slate")
	shop._buy(&"rain_on_slate")
	shop._buy(&"rain_on_slate")
	check(game.profile.money == 1000 - cost and Records.owns(book, &"rain_on_slate"), "money %d" % game.profile.money)
	check(not shop.rows(&"joss").any(func(row: Dictionary) -> bool: return row.title.begins_with("What is under")), "anybody may look under the counter")
	book.grow(&"joss", 30)
	var under: Array = shop.rows(&"joss").filter(func(row: Dictionary) -> bool: return row.title.begins_with("What is under"))
	check(under.size() == 1, "not even a close friend may")
	if under.size() == 1:
		under[0].act.call()
	check(Records.owns(book, &"the_test_pressing"), "it stays under the counter")


func test_music_at_home_and_a_longer_night() -> void:
	var world := await _open()
	var game := world.game
	var shop: RecordShop = game.town.part(RecordShop)
	var book := game.town.book
	game.profile.money = 1000
	Records.give(book, &"last_cable_car")
	if not shop.has_player():
		check(not game.town.fixtures.all.any(func(one: Fixtures.Fixture) -> bool: return one.use.get_method() == &"_use_player"), "a player she has not bought")
		shop._buy_player()
	await physics_frames(3)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	for home: StringName in [&"safehouse", &"flat", &"cottage"]:
		if Interiors.HOMES.has(home):
			book.home(home).how = &"own"
		await _enter(home)
		var there: Array = game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.place == home and one.use.get_method() == &"_use_player")
		check(there.size() == 1, "%s: %d players" % [home, there.size()])
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.transform.origin = there[0].at + Vector3.UP * 0.95
		query.collision_mask = 1
		for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 1):
			check(false, "%s: %s stands before the player" % [home, hit.collider.name])
		_stand(there[0])
		await physics_frames(2)
		check(game.town.fixtures.found() == there[0], "%s: something else gets the button" % home)
	book.forget(&"music")
	world.day.hour = 12.0
	await physics_frames(5)
	shop.put_on(&"cottage", &"last_cable_car")
	check(shop.playing() == &"last_cable_car" and shop.rest() == 0.0, "music at noon helps the night")
	check(shop._player_words(&"cottage")[1] == "Lift the needle", "it cannot be stopped")
	world.day.hour = 20.0
	await physics_frames(5)
	shop.put_on(&"cottage", &"last_cable_car")
	check(shop.rest() == Records.LONGER, "music in the evening does nothing")
	game.player.place(Transform3D(Basis.IDENTITY, game.player.global_position + Vector3(0, 60, 0)))
	await physics_frames(3)
	check(shop.playing() == &"", "it plays on in an empty house")


func test_it_is_all_kept() -> void:
	var profile := Profile.new()
	var book := TownBook.of(profile)
	check(Records.hers(book).is_empty() and Records.missing(book).size() == 6, "an old save has records")
	Records.give(book, &"ballast")
	book.add(&"record_player")
	var path := "user://test_records_kept.save"
	profile.save(path)
	var again := TownBook.of(Profile.restore(path))
	check(Records.hers(again).size() == 1 and Records.owns(again, &"ballast") and again.count(&"record_player") == 1, "records are lost")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
