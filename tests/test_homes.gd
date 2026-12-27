extends PlaceCase
## Somewhere to live: rent and locks over weeks, two homes that stay walkable whatever stands in them, what she does
## there, the trunk, and the cellar below Quayle Cottage.

const FLAT := &"flat"
const COTTAGE := &"cottage"


func _rules() -> Homes:
	var profile := Profile.new()
	profile.day = 3
	return Homes.of(profile)


func test_rent_is_paid_missed_and_made_good() -> void:
	var homes := _rules()
	var profile := homes.profile
	check(homes.is_locked(FLAT) and not homes.is_hers(FLAT), "the flat is hers for nothing")
	profile.money = 100
	check(not homes.take(FLAT) and profile.money == 100, "let to somebody without the first week")
	profile.money = 400
	check(homes.take(FLAT) and profile.money == 250, "the first week costs %d" % (400 - profile.money))
	check(not homes.take(FLAT) and not homes.is_locked(FLAT), "let twice, or locked at once")
	profile.day += 6
	check(homes.collect().is_empty(), "rent before the week is over")
	profile.day += 1
	check(homes.collect() == [&"paid", FLAT, 150] and profile.money == 100, "rent day takes %d" % (250 - profile.money))
	check(homes.collect().is_empty(), "rent twice on one day")
	# Now she is short.
	profile.day += 7
	check(homes.collect() == [&"short", FLAT, 150] and profile.money == 100, "she is not told")
	check(homes.collect().is_empty(), "told twice")
	profile.day += 6
	check(not homes.is_locked(FLAT) and homes.collect().is_empty(), "locked within the week's grace")
	profile.day += 1
	check(homes.is_locked(FLAT) and homes.collect() == [&"locked", FLAT, 150], "never locked")
	check(homes.collect().is_empty(), "told of the lock twice")
	homes.give(FLAT, &"bed_pine")
	homes.put(FLAT, &"bed", &"bed_pine")
	profile.day += 60
	check(homes.owed(FLAT) == 150, "the debt grows behind a locked door: %d" % homes.owed(FLAT))
	check(homes.has(FLAT, &"bed_pine") and homes.standing(FLAT) == {&"bed": &"bed_pine"}, "her furniture is gone")
	check(not homes.pay(FLAT), "paid with nothing")
	profile.money = 150
	check(homes.pay(FLAT) and profile.money == 0 and not homes.is_locked(FLAT), "paid and still locked")
	check(homes.days_left(FLAT) == 7, "the next rent is due in %d days" % homes.days_left(FLAT))
	# Money that comes within the grace is taken by itself.
	profile.day += 9
	check(homes.collect()[0] == &"short", "short again and not told")
	profile.money = 500
	check(homes.collect() == [&"paid", FLAT, 150], "it is not taken once she has it")


func test_a_friend_pays_less_and_has_longer() -> void:
	var homes := _rules()
	homes.profile.money = 1000
	homes.book.grow(&"ansel", 40)
	check(homes.book.rank(&"ansel") >= TownBook.CLOSE, "not a close friend yet")
	check(homes.rent(FLAT) == 135 and homes.grace() == 14, "a friend pays %d with %d days" % [homes.rent(FLAT), homes.grace()])
	homes.take(FLAT)
	homes.profile.money = 0
	homes.profile.day += 7 + 13
	check(not homes.is_locked(FLAT) and homes.owed(FLAT) == 270, "two weeks late she owes %d" % homes.owed(FLAT))
	homes.profile.day += 1
	check(homes.is_locked(FLAT) and homes.owed(FLAT) == 270, "locked, owing %d" % homes.owed(FLAT))


func test_buying_and_giving_up() -> void:
	var homes := _rules()
	var profile := homes.profile
	profile.money = 40000
	check(not homes.take(COTTAGE), "the cottage is let")
	check(homes.buy(COTTAGE) and profile.money == 12000, "the cottage costs %d" % (40000 - profile.money))
	check(not homes.buy(COTTAGE), "bought twice")
	profile.day += 100
	check(homes.collect().is_empty() and not homes.is_locked(COTTAGE), "rent for a house she owns")
	homes.give(COTTAGE, &"clock_lens")
	homes.give_up(COTTAGE)
	check(profile.money == 12000 + 22400 and homes.is_locked(COTTAGE), "it brings %d" % (profile.money - 12000))
	check(homes.has(COTTAGE, &"clock_lens"), "the lens went with it")
	homes.take(FLAT)
	profile.money = 0
	profile.day += 8
	profile.money = 6150
	check(homes.owed(FLAT) == 150 and homes.buy(FLAT) and profile.money == 0 and homes.owed(FLAT) == 0, "bought with rent owing: %d left" % profile.money)


func test_every_piece_has_a_spot_and_a_sensible_price() -> void:
	for id: StringName in HomePieces.ALL:
		var piece: Dictionary = HomePieces.ALL[id]
		check(HomePieces.KINDS.has(piece.kind), "%s is of no kind" % id)
		check(piece.get("gift", false) or piece.price >= 40 and piece.price <= 900, "%s costs %d" % [id, piece.price])
		check(piece.comfort > 0 and piece.title != "" and piece.detail != "", "%s is not finished" % id)
	for home: StringName in HomePieces.SPOTS:
		for kind: StringName in HomePieces.SPOTS[home]:
			var many := HomePieces.of_kind(kind).filter(func(id: StringName) -> bool: return not HomePieces.ALL[id].get("gift", false)).size()
			check(many >= 3 and many <= 5, "%d pieces of %s" % [many, kind])
	check(HomePieces.SPOTS[FLAT].size() == 10 and HomePieces.SPOTS[COTTAGE].size() == 14, "spots are missing")


func test_a_home_opens_to_her_alone() -> void:
	var world := await _open()
	var game := world.game
	for home in Interiors.HOMES:
		var door := await _enter(home)
		check(game.places.has(home) and Places.TITLES.has(home), "%s is not on the map" % home)
		game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.05, -1.0)))
		await physics_frames(60)
		check(game.town.doors.is_locked(home), "%s stands open to anybody" % home)
		var prompt := game.town.fixtures.prompt()
		check(prompt.size() == 2 and prompt[0] == &"" and prompt[1].contains("Dovecote"), "the door of %s says %s" % [home, prompt])
		check(await _walk(door * Vector3(0, 0.1, -1.6), door * Vector3(0, 0, 3.0)) == false, "%s can be walked into" % home)
		game.town.book.home(home).how = &"own"
		game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.05, -1.0)))
		await physics_frames(100)
		check(not game.town.doors.is_locked(home), "%s stays shut to her" % home)
		check(await _walk(door * Vector3(0, 0.1, -1.6), door * Vector3(0, 0, 3.0)), "she cannot walk into %s" % home)
		if home == COTTAGE:  # in from the pavement, through the gate of a wall that holds
			check(await _walk(door * Vector3(0, 0.3, -7.0), door * Vector3(0, 0, -1.6)), "the garden gate is shut")
			check(not await _walk(door * Vector3(4.0, 0.3, -7.0), door * Vector3(4.0, 0, -3.0)), "the garden wall lets her through")


func test_every_spot_can_be_reached_whatever_stands_there() -> void:
	var world := await _open()
	var game := world.game
	var life := game.town.life
	for home in Interiors.HOMES:
		var door := await _enter(home)
		game.town.book.home(home).how = &"own"
		game.town.book.add(&"hatch")
		for round_ in 5:
			for kind: StringName in HomePieces.SPOTS[home]:
				var pieces := HomePieces.of_kind(kind)
				life.homes.give(home, pieces[mini(round_, pieces.size() - 1)])
				life.homes.put(home, kind, pieces[mini(round_, pieces.size() - 1)])
			life.refresh(home)
			check(is_instance_valid(life._stand.get(home, {}).get("node")), "%s: nothing is drawn" % home)
			await physics_frames(3)
			var ways := PackedVector2Array()
			for fixture in game.town.fixtures.all:
				if fixture.place != home:
					continue
				var at := door.affine_inverse() * fixture.at
				check(_is_free(fixture.at), "%s, set %d: something stands at %.2f, %.2f" % [home, round_, at.x, at.z])
				if home == FLAT or at.z < HomeRooms.CELLAR_Z:
					ways.append(Vector2(at.x, at.z))
			for way in ways:
				check(_leads_to(door, way, home), "%s, set %d: no way to %.2f, %.2f" % [home, round_, way.x, way.y])


func test_the_catalogue_shows_before_it_sells() -> void:
	var world := await _open()
	var game := world.game
	var life := game.town.life
	var rules := life.homes
	await _enter(FLAT)
	game.town.book.home(FLAT).how = &"own"
	game.profile.money = 500
	life.screen.furnish(FLAT)
	life.screen._show_pieces(&"bed")
	life.screen._try(&"bed_captain")
	check(life._stand[FLAT].wanted.get(&"bed") == &"bed_captain" and not rules.has(FLAT, &"bed_captain"), "it does not stand there to be looked at")
	life.screen._order(&"bed_captain")
	check(not rules.has(FLAT, &"bed_captain") and game.profile.money == 500, "bought without the money")
	life.screen._order(&"bed_pine")
	check(rules.has(FLAT, &"bed_pine") and game.profile.money == 240 and rules.standing(FLAT)[&"bed"] == &"bed_pine", "the bed is not bought")
	life.screen._order(&"bed_cot")
	life.screen._order(&"bed_pine")
	check(game.profile.money == 150, "swapping back costs money: %d" % game.profile.money)
	life.screen._try(&"bed_iron")
	life.screen.leave()
	await physics_frames(3)
	check(life._wanted(FLAT).get(&"bed") == &"bed_pine", "what she only looked at stays")
	check(game.player.visible and get_viewport().get_camera_3d() == game.player.rig.camera, "she does not get her eyes back")


func test_giving_up_a_home_takes_two_words() -> void:
	var world := await _open()
	var town := world.game.town
	await _enter(&"dovecote")
	town.book.home(FLAT).how = &"own"
	var before := world.game.profile.money
	for go in 2:  # the first word is forgotten once she leaves the desk
		town._talk(&"ansel")
		town.life._give_up(FLAT)
		check(town.life.homes.is_hers(FLAT), "gone at the first word")
		town.host.close()
		await physics_frames(3)
	town._talk(&"ansel")
	town.life._give_up(FLAT)
	town.life._give_up(FLAT)
	town.host.close()
	check(not town.life.homes.is_hers(FLAT) and world.game.profile.money == before + 4800, "it brings %d" % (world.game.profile.money - before))


func test_a_day_at_home() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	var rules := game.town.life.homes
	await _enter(FLAT)
	book.home(FLAT).how = &"own"
	for kind: StringName in [&"bed", &"stove"]:
		rules.give(FLAT, HomePieces.of_kind(kind)[1])
		rules.put(FLAT, kind, HomePieces.of_kind(kind)[1])
	game.town.life.refresh(FLAT)
	await physics_frames(3)
	var offered := {}
	for fixture in game.town.fixtures.all:
		if fixture.place == FLAT and not (fixture.words.call() as Array).is_empty():
			offered[fixture.words.call()[1]] = fixture
	check(offered.size() == 6, "at home she can: %s" % [offered.keys()])
	# Cooking heals a little, and not again at once.
	game.profile.money = 100
	game.player.health.current = 30.0
	await _use(_named(offered, "Cook"))
	await _until(func() -> bool: return not game.town.is_busy())
	check(game.profile.money == 88 and game.player.health.current >= 54.0, "a meal: %d left, health %.0f" % [game.profile.money, game.player.health.current])
	check(_named(offered, "Cook").words.call()[0] == &"", "she cooks again at once")
	# A shower.
	book.feel(&"tipsy", 3.0)
	await _use(_named(offered, "shower"))
	await _until(func() -> bool: return not game.town.is_busy())
	check(not book.feels(&"tipsy") and book.feels(&"fresh"), "the shower does nothing")
	# Sleep.
	await _use(_named(offered, "Sleep"))
	await _until(func() -> bool: return not game.town.is_busy())
	check(book.feels(&"rested") and game.player.health.recovers_to > 0.55, "a furnished night does no good: %.2f" % game.player.health.recovers_to)
	# The wardrobe holds what she owns, and nothing to buy.
	await _use(_named(offered, "Change"))
	var shop := game.interface.shop_screen.shop
	check(shop is HomeLife.OwnClothes and not shop.items().is_empty(), "the wardrobe is empty")
	check(shop.items().all(func(entry: Dictionary) -> bool: return entry.state != &"buy"), "the wardrobe sells clothes")
	game.interface.shop_screen.close()


func test_the_trunk_is_the_same_everywhere_and_nobody_searches_it() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	await _enter(&"safehouse")
	await physics_frames(60)
	var trunks := game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.words.call() == [&"interact", "Open the trunk"])
	check(trunks.any(func(one: Fixtures.Fixture) -> bool: return one.place == &"safehouse"), "no trunk in the safehouse")
	book.put(&"hot_ring", 2)
	book.stow(&"hot_ring", true)
	check(book.has(&"hot_ring") == 1 and book.trunk() == {&"hot_ring": 1}, "the trunk holds %s" % [book.trunk()])
	game.heat.raise_to(2, game.player.global_position)
	game._on_arrested()
	check(book.has(&"hot_ring") == 0 and book.trunk() == {&"hot_ring": 1}, "they searched the trunk: %s" % [book.trunk()])
	book.stow(&"hot_ring", true)
	check(book.trunk() == {&"hot_ring": 1}, "one ring becomes two")
	book.stow(&"hot_ring", false)
	check(book.has(&"hot_ring") == 1 and book.trunk().is_empty(), "it does not come out again")
	book.take(&"hot_ring")
	book.evidence().clear()
	game.heat.clear()


func test_the_safehouse_gives_the_button_to_each_in_its_place() -> void:
	var world := await _open()
	var game := world.game
	await _enter(&"safehouse")
	await physics_frames(60)
	var spots := 0
	for fixture in game.town.fixtures.all:
		if fixture.place != &"safehouse":
			continue
		spots += 1
		check(_is_free(fixture.at), "safehouse: something stands where she should: %s" % [fixture.words.call()])
		_stand(fixture)
		await physics_frames(2)
		check(game.town.fixtures.found() == fixture and game.counters.offered() == &"town", "safehouse: %s is not offered, but %s" % [fixture.words.call(), game.counters.offered()])
	check(spots == 4, "%d things to do in the safehouse" % spots)


func test_the_keepers_cellar() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	var life := game.town.life
	for name: StringName in [&"hatch", &"plate", &"logbook", &"hoard"]:
		book._page(&"counts").erase(name)
	var door := await _enter(COTTAGE)
	book.home(COTTAGE).how = &"own"
	var hatch := _near(COTTAGE, HomeRooms.HATCH.x, 6.85)
	check(hatch.words.call()[0] == &"", "the hatch turns without the figures")
	life._read_log()
	check(book.count(&"logbook") == 0, "she finds the figures without the year")
	life._read_plate()
	life._read_log()
	check(hatch.words.call() == [&"interact", "Turn the dial on the hatch"], "the figures are no use: %s" % [hatch.words.call()])
	await _use(hatch)
	await physics_frames(3)
	var work := game.town.work
	check(work.visible and work.dial.numbers == HomeLife.DIAL, "the hatch has another dial: %s" % [work.dial.numbers])
	for i in 12000:
		if work.dial.is_open():
			break
		var left := work.dial.ahead()
		work.advance(1.0 / 60.0, false, 0.0 if left == 0 else work.dial.way() * (1.0 if left > 6 else 0.35))
	await _until(func() -> bool: return not game.town.is_busy() and life.is_hidden(game.player.global_position))
	check(book.count(&"hatch") == 1, "the hatch is not open")
	var before := game.profile.money
	await _use(_near(COTTAGE, -3.1, HomeRooms.CELLAR_Z + 1.25))
	await _until(func() -> bool: return not game.town.is_busy())
	check(game.profile.money == before + HomeLife.HOARD and life.homes.has(COTTAGE, &"clock_lens"), "the chest is empty")
	check(_near(COTTAGE, -3.1, HomeRooms.CELLAR_Z + 1.25).words.call() == [], "the chest fills again")
	game.heat.raise_to(2, door * Vector3(0, 0, -20))
	await physics_frames(70)
	check(game.heat.ease > 2.5, "hiding there helps %.1f" % game.heat.ease)
	game.heat.clear()
	await _use(_near(COTTAGE, HomeLife.LANDING.x, HomeLife.LANDING.z))
	await _until(func() -> bool: return not game.town.is_busy() and not life.is_hidden(game.player.global_position))
	check(game.map.interior_at(game.player.global_position) == COTTAGE, "the ladder leads elsewhere")


func test_an_older_game_and_a_saved_one() -> void:
	var old := Profile.new()
	old.town = {}
	var homes := Homes.of(old)
	check(homes.collect().is_empty() and homes.comfort(FLAT) == 0 and homes.book.trunk().is_empty() and homes.book.known_looks().is_empty(), "an older game stumbles")
	old.money = 1000
	homes.take(FLAT)
	homes.give(FLAT, &"rug_red")
	homes.put(FLAT, &"rug", &"rug_red")
	homes.book.put(&"token")
	homes.book.stow(&"token", true)
	var copy := Profile.new()
	copy.day = old.day
	copy.town = bytes_to_var(var_to_bytes(old.town))
	var again := Homes.of(copy)
	check(again.how(FLAT) == &"rent" and again.days_left(FLAT) == 7 and again.standing(FLAT) == {&"rug": &"rug_red"} and again.book.trunk() == {&"token": 1}, "it is not saved: %s" % [copy.town])


# ---- hands -----------------------------------------------------------------------------------------------------------

func _named(offered: Dictionary, words: String) -> Fixtures.Fixture:
	for key: String in offered:
		if key.contains(words):
			return offered[key]
	check(false, "nobody offers '%s'" % words)
	return null


func _near(place: StringName, x: float, z: float) -> Fixtures.Fixture:
	var spot: Vector3 = (_world.city.map.interiors[place].door as Transform3D) * Vector3(x, 0, z)
	for fixture in _world.game.town.fixtures.all:
		if fixture.place == place and fixture.at.distance_to(spot) < 0.02:
			return fixture
	check(false, "nothing to use in %s at %.2f, %.2f" % [place, x, z])
	return null


func _until(done: Callable) -> void:
	for i in 3000:
		if done.call():
			return
		await physics_frames(1)
	check(false, "it never ends")


func _is_free(at: Vector3, radius := 0.3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.95)
	query.collision_mask = 1
	return _world.game.player.get_world_3d().direct_space_state.intersect_shape(query).is_empty()


## Whether somebody of her size gets from one point to the other in a straight line.
func _walk(from: Vector3, to: Vector3) -> bool:
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.31
	shape.height = 1.78
	collider.shape = shape
	collider.position.y = 0.89
	body.add_child(collider)
	add_child(body)
	body.global_position = from
	await physics_frames(1)
	for i in 240:
		var way := to - body.global_position
		way.y = 0.0
		if way.length() < 0.2:
			break
		body.velocity = way.normalized() * 3.0 + Vector3.DOWN
		body.move_and_slide()
	var there := Vector2(body.global_position.x - to.x, body.global_position.z - to.z).length() < 0.4
	body.queue_free()
	return there


var _grids := {}

## Whether there is a way from the door to a spot, on a grid of quarter metres.
func _leads_to(door: Transform3D, spot: Vector2, home: StringName) -> bool:
	const STEP := 0.25
	var stamp := "%s %d" % [home, Engine.get_physics_frames()]
	if not _grids.has(stamp):
		_grids.clear()
		var seen := {Vector2i(0, 4): true}
		var todo: Array[Vector2i] = [Vector2i(0, 4)]
		while not todo.is_empty():
			var here: Vector2i = todo.pop_back()
			for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next := here + way
				if seen.has(next) or next.y < 2 or next.y > 48 or absi(next.x) > 28:
					continue
				if _is_free(door * Vector3(next.x * STEP, 0.0, next.y * STEP), 0.27):
					seen[next] = true
					todo.append(next)
		_grids[stamp] = seen
	for cell: Vector2i in _grids[stamp]:
		if (Vector2(cell) * STEP).distance_to(spot) < 0.3:
			return true
	return false
