extends PlaceCase
## The five things that happen, when they may, what each answer does, and the two friendships that can become more.

func test_when_and_where() -> void:
	var days := 0
	for day in 400:
		days += 1 if Happenings.is_due(day) else 0
	check(days > 180 and days < 260, "something happens on %d of 400 days" % days)
	for kind in Happenings.KINDS:
		check(Happenings.SPOTS[kind].size() >= 2, "%s has only one place" % kind)
	check(Happenings.suited(&"bar", 0) == &"brawl" and Happenings.suited(&"noodles", 0) == &"power" and Happenings.suited(&"noodles", 1) == &"inspector" and Happenings.suited(&"flat", 0) == &"", "the turns are wrong")


func test_every_spot_is_free() -> void:
	var world := await _open()
	var game := world.game
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.78
	var by_place := {}
	for kind: StringName in Happenings.SPOTS:
		for place: StringName in Happenings.SPOTS[kind]:
			by_place.get_or_add(place, []).append(kind)
	for place: StringName in by_place:
		await _enter(place)
		var door: Transform3D = world.city.map.interiors[place].door
		for kind: StringName in by_place[place]:
			var at: Array = Happenings.SPOTS[kind][place]
			var spots := [Vector3(at[0], 0.95, at[1])]
			if kind in [&"inspector", &"offer"]:
				spots.append(Vector3(at[2], 0.95, at[3]))
			if kind == &"brawl":
				spots.append_array([Vector3(at[2], 0.95, at[3] - 0.55), Vector3(at[2], 0.95, at[3] + 0.55)])
			for spot: Vector3 in spots:
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = capsule
				query.transform.origin = door * spot
				query.collision_mask = 1 | 2
				query.exclude = [game.player.get_rid()]
				for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 2):
					check(false, "%s in %s: %s stands at %.1f, %.1f" % [kind, place, hit.collider.name, spot.x, spot.z])


func test_each_can_be_begun_and_answered() -> void:
	var world := await _open()
	var game := world.game
	var part: Happenings = game.town.part(Happenings)
	world.day.hour = 18.0
	for kind in Happenings.KINDS:
		for place: StringName in Happenings.SPOTS[kind]:
			await _enter(place)
			game.profile.money = 500
			part.begin(kind, place)
			await physics_frames(3)
			_stand(part._fixture)
			await physics_frames(2)
			check(game.town.fixtures.found() == part._fixture, "%s in %s: she is offered something else" % [kind, place])
			if kind == &"power":
				check(game.town._is_dark(place), "%s stays lit" % place)
			else:
				part._fixture.use.call()
				await get_tree().process_frame
				check(part.ask.visible, "%s in %s asks nothing" % [kind, place])
				await part.ask.leave()
			part.end()
			check(not game.town._is_dark(place) and part.kind == &"" and not game.town.fixtures.all.has(part._fixture), "%s in %s does not end" % [kind, place])
			await physics_frames(2)


func test_what_the_answers_do() -> void:
	var world := await _open()
	var game := world.game
	var part: Happenings = game.town.part(Happenings)
	var book := game.town.book
	await _enter(&"noodles")
	Pasts.learn(book, &"noodles")
	for kind: StringName in [&"inspector", &"offer", &"child", &"brawl"]:
		var place: StringName = &"noodles" if Happenings.SPOTS[kind].has(&"noodles") else &"arcade"
		var many := 9
		var i := 0
		while i < many:
			part.begin(kind, place)
			game.profile.money = 500
			game.player.health.heal(100.0)
			var given: Array = []
			var spy := func(_t: String, _o: String, _x: String, answers: Array) -> void: given.assign(answers)
			part.ask.free()
			part.ask = _Quiet.new()
			(part.ask as _Quiet).heard = spy
			part.add_child(part.ask)
			part._fixture.use.call()
			many = given.size()
			check(many >= 3, "%s has %d answers" % [kind, many])
			var says: String = given[i].act.call()
			check(says != "" and part.kind == &"" or kind == &"child" and says == "" and part.kind == kind, "%s, answer %d: nothing comes of it" % [kind, i])
			check(absi(game.profile.money - 500) <= Happenings.BRIBE, "%s, answer %d is worth %d" % [kind, i, game.profile.money - 500])
			part.end()
			i += 1
	await physics_frames(3)


class _Quiet extends AskScreen:
	var heard: Callable

	func put_to_her(title: String, over: String, text: String, answers: Array) -> void:
		heard.call(title, over, text, answers)


func test_it_waits_its_turn() -> void:
	var world := await _open()
	var game := world.game
	var part: Happenings = game.town.part(Happenings)
	part.end()
	var day := game.profile.day
	while not Happenings.is_due(day):
		day += 1
	game.profile.day = day
	world.day.hour = 16.0
	var door := await _enter(&"laundry")
	game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.05, 2.6)))
	game.town.drive = DriveShift.new()
	await physics_frames(900)
	check(part.kind == &"", "it begins during a shift")
	game.town.drive.free()
	game.town.drive = null
	for i in 1200:
		if part.kind != &"":
			break
		await physics_frames(1)
	check(part.kind != &"" and part.place == &"laundry", "nothing happens on a day when it should")
	part.end()
	await physics_frames(900)
	check(part.kind == &"", "it happens twice in a day")


func test_more_than_friends() -> void:
	var world := await _open()
	var game := world.game
	var part: Closeness = game.town.part(Closeness)
	var book := game.town.book
	world.day.hour = 18.0
	await physics_frames(5)
	check(part.rows(&"cass").is_empty() and part.rows(&"suvi").is_empty(), "a stranger may stay")
	for who: StringName in Closeness.TALKS:
		book.grow(who, 30)
	for i in 5:
		var row: Dictionary = part.rows(&"cass")[0]
		check(row.live and row.act.call() == Closeness.TALKS[&"cass"][i][1], "evening %d goes wrong" % i)
		check(not part.rows(&"cass")[0].live, "twice in one evening")
		check(part.rows(&"nadia").is_empty() == (i >= 2), "Nadia does not know where she stands after %d" % i)
		game.profile.day += 1
	check(Closeness.are_together(book, &"cass") and part.rows(&"cass")[0].act.call() != "", "they are not together")
	book.add(Closeness._key(&"cass"), -3)
	check(part.rows(&"cass")[-1].act.call().begins_with("Good.") and part.rows(&"cass").is_empty() and not part.rows(&"nadia").is_empty(), "there is no way back to being friends")
