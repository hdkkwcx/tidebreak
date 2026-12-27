extends PlaceCase
## Tidewrack Books: what is on the shelves, two evenings with each, what it leaves, and the chart of secrets.

func _open_by_day() -> PortMaren:
	var world := await _open()
	world.day.hour = 15.0
	await physics_frames(5)
	return world


func test_the_shop_can_be_walked_and_used() -> void:
	await _open_by_day()
	var place: Array[StringName] = [&"books"]
	await walk_the_doors(place)
	await try_the_fixtures(place, 5)


func test_books_are_bought_once_and_read_over_two_evenings() -> void:
	var world := await _open_by_day()
	var game := world.game
	var shop: BookShop = game.town.part(BookShop)
	var book := game.town.book
	game.profile.money = 5000
	check(shop.rows(&"maud").size() == Books.ALL.size() + 1, "%d rows" % shop.rows(&"maud").size())
	check(shop.rows(&"halina").is_empty(), "Halina sells books")
	check(Books.open_one(book) == &"", "a book at home before she has bought one")
	var money := game.profile.money
	var price := shop.price(&"locks")
	shop._buy(&"locks")
	shop._buy(&"locks")
	check(game.profile.money == money - price, "it cost %d, not %d" % [money - game.profile.money, price])
	shop._buy(&"hand")
	# By day it stays shut, by night it opens once.
	check(shop._reading_words(&"safehouse")[0] == &"", "read by day")
	world.day.hour = 21.0
	await physics_frames(5)
	check(shop._reading_words(&"safehouse")[0] == &"interact", "not read by night: %s" % [shop._reading_words(&"safehouse")])
	check(shop._reading_words(&"flat").is_empty(), "read in a flat that is not hers")
	var first := Books.open_one(book)
	await shop._read()
	check(Books.evenings(book, first) == 1 and not Books.knows(book, first), "an evening is not an evening")
	check(is_equal_approx(snappedf(game.profile.hour, 0.1), 22.5), "it is %.1f" % game.profile.hour)
	await shop._read()
	check(Books.evenings(book, first) == 1, "two evenings in one")
	check(Books.open_one(book) == first, "another book before this one is finished")
	game.profile.day += 1
	await shop._read()
	check(Books.knows(book, first) and Books.open_one(book) != first, "never finished")
	# A close friend of Maud's needs one evening.
	book.grow(&"maud", 30)
	game.profile.day += 1
	var second := Books.open_one(book)
	await shop._read()
	check(Books.knows(book, second), "a close friend reads no faster")
	check(shop.price(&"sleep") < Books.ALL[&"sleep"].price, "friends pay the full price")


func test_each_book_leaves_something() -> void:
	var world := await _open_by_day()
	var game := world.game
	var town := game.town
	var book := town.book
	var learn := func(id: StringName) -> void:
		while not Books.knows(book, id):
			Books.read(book, id)
	for id: StringName in Books.ALL:
		book.add(Books._key(id), -5)
	town._feel()
	var ease := game.heat.ease
	learn.call(&"unseen")
	town._feel()
	check(is_equal_approx(game.heat.ease, ease * Books.UNSEEN), "a search takes as long as ever")
	var asked := town.dearer(&"noodles", 1000)
	learn.call(&"asking")
	check(town.dearer(&"noodles", 1000) < asked, "nobody asks less")
	check(town.dearer(&"noodles", 1) == 1, "something for nothing")
	# A dressing goes on working.
	book.forget(&"warm")
	learn.call(&"dressings")
	game.profile.money = 1000
	game.player.health.current = 20.0
	game.counters.use(&"hospital")
	check(book.feels(&"warm") and book.hours_left(&"warm") <= Books.AFTERCARE, "a dressing is as it was")
	# Her own cooking.
	book.forget(&"fed")
	game.player.health.current = 10.0
	learn.call(&"supper")
	await town.life._cook()
	check(game.player.health.current >= 10.0 + HomeLife.MEAL_HEALS + Books.SUPPER - 0.5, "supper mends %.0f" % (game.player.health.current - 10.0))
	# Repairs.
	var shop := CarShop.new()
	shop.profile = game.profile
	shop.car = Car.create(&"saloon")
	shop.car.position = Vector3(0, 500, 0)
	add_child(shop.car)
	shop.car.take_damage(DamageInfo.make(300.0, &"blunt", shop.car.global_position + Vector3.BACK * 2.0, Vector3.FORWARD))
	var full := shop.repair_price()
	learn.call(&"engines")
	check(full > 0 and shop.repair_price() < full, "repairs cost %d and then %d" % [full, shop.repair_price()])
	shop.car.queue_free()


func test_the_chart_gives_up_one_thing_a_week() -> void:
	var world := await _open_by_day()
	var game := world.game
	var shop: BookShop = game.town.part(BookShop)
	var book := game.town.book
	await _enter(&"books")
	check(shop._chart_words()[0] == &"", "the chart is free")
	game.profile.money = 500
	shop._buy_chart()
	check(book.count(&"secret_chart") == 1 and game.profile.money == 500 - BookShop.MAP, "the chart is not hers")
	check(shop._chart_words()[0] == &"interact", "it cannot be unfolded")
	var found := shop.secret()
	check(found.size() == 2 and shop.secret()[0] == found[0], "another thing at every look")
	await shop._open_chart()
	check(shop._chart_words()[0] == &"", "two in one week")
	game.profile.day += BookShop.WEEK
	check(shop._chart_words()[0] == &"interact", "nothing the week after")
	for i in LettersText.ALL.size():
		if not game.profile.letters.has(i):
			game.profile.letters.append(i)
	check(shop.secret().is_empty() or shop.secret()[1].contains("Skelmar"), "a letter box that is open already")
	game.profile.letters.clear()


func test_it_is_all_kept() -> void:
	var world := await _open_by_day()
	var game := world.game
	var book := game.town.book
	Books.buy(book, &"sleep")
	Books.read(book, &"sleep")
	var kept := Books.evenings(book, &"sleep")
	var path := "user://test_books_kept.save"
	game.profile.save(path)
	var again := TownBook.of(Profile.restore(path))
	check(Books.owns(again, &"sleep") and Books.evenings(again, &"sleep") == kept, "a book is lost")
	check(again.count(&"secret_chart") == book.count(&"secret_chart"), "the chart is lost")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var older := TownBook.of(Profile.new())
	check(Books.open_one(older) == &"" and not Books.knows(older, &"locks"), "an old save knows books")


func test_there_is_somewhere_to_read_in_every_home() -> void:
	var world := await _open()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	world.game.profile.money = 500
	if not Books.owns(world.game.town.book, &"sleep"):
		(world.game.town.part(BookShop) as BookShop)._buy(&"sleep")
	await physics_frames(3)
	for home: StringName in [&"flat", &"cottage", &"safehouse"]:
		await _enter(home)
		var there := world.game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.place == home and one.use.get_method() == &"_read")
		check(there.size() == 1, "%s has %d places to read" % [home, there.size()])
		for one: Fixtures.Fixture in there:
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = one.at + Vector3.UP * 0.95
			query.collision_mask = 1
			check(world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), "%s: something stands where she reads" % home)
