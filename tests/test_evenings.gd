extends PlaceCase
## Friends after work: the table of who sits where, that they are there and nowhere else, what they say, and an hour together.

func _is_within(hours: Vector2, hour: float) -> bool:
	return hour >= hours.x and hour <= hours.y if hours.x < hours.y else hour >= hours.x or hour <= hours.y


func test_the_table() -> void:
	for who: StringName in AfterHours.PLAN:
		var own: StringName = Townsfolk.ALL[who].place
		check(Shopkeepers.FACES[own] == who, "%s has another face" % who)
		for one: Array in AfterHours.PLAN[who]:
			check(AfterHours.SEATS[one[1]].has(one[2]) and one[4] - one[3] >= 1.5, "%s has no seat, or no time" % who)
			check(one[1] != &"basalt" or who in [&"cass", &"vesper", &"penrose"], "%s would not go to the club" % who)
	for day in 7:
		for step in 24 * 12:
			var hour := step / 12.0
			var taken := {}
			for who: StringName in AfterHours.PLAN:
				var there := AfterHours.out(who, day, hour)
				if there.is_empty():
					continue
				var seat := "%s/%s" % [there.place, there.seat]
				check(not taken.has(seat), "day %d, %.2f: %s and %s on one seat" % [day, hour, who, taken.get(seat)])
				taken[seat] = who
				check(AfterHours.who_is(there.place, there.seat, day, hour) == who, "%s is not the one who sits there" % who)
				check(not _is_within(Shopkeepers.HOURS[Townsfolk.ALL[who].place], hour), "day %d, %.2f: %s should be at work" % [day, hour, who])
				check(_is_within(Shopkeepers.HOURS[there.place], hour), "day %d, %.2f: %s sits in a shut %s" % [day, hour, who, there.place])
	# After midnight it is still last night, also from Sunday to Monday.
	check(AfterHours.out(&"suvi", 6, 1.0).place == &"bar" and AfterHours.out(&"suvi", 5, 1.0).is_empty(), "midnight sends Suvi home")
	check(AfterHours.out(&"wenna", 7, 23.0).place == &"bar" and AfterHours.out(&"wenna", 1, 0.5).place == &"bar", "the second week is unlike the first")


func test_what_they_say_is_said_nowhere_else() -> void:
	for who: StringName in AfterHours.PLAN:
		var words: Dictionary = AfterHours.WORDS[who]
		check(words.lines.size() >= 3, "%s has %d things to say" % [who, words.lines.size()])
		for line: String in words.lines + [words.hails, words.after, words.tells]:
			check(not Townsfolk.ALL[who].lines.any(func(one: Array) -> bool: return one[1] == line), "%s says it in the shop too" % who)


func test_no_seat_is_taken_twice() -> void:
	var world := await _open()
	for place: StringName in AfterHours.SEATS:
		var door: Transform3D = world.city.map.interiors[place].door
		for seat: StringName in AfterHours.SEATS[place]:
			var one: Dictionary = AfterHours.SEATS[place][seat]
			for at: Array in [one.sits, one.hers]:
				var spot := Vector3(at[0], 0, at[2])
				for other: Array in Shopkeepers.COMPANY[place]:
					check(spot.distance_to(Vector3(other[0], 0, other[2])) > 0.65, "%s, %s: a guest sits there" % [place, seat])
				for fixture in world.game.town.fixtures.all:
					if fixture.place == place and fixture.use.get_method() in [&"_sit", &"_watch", &"_sit_at_piano"]:
						var to := door.affine_inverse() * fixture.toward
						check(spot.distance_to(Vector3(to.x, 0, to.z)) > 0.65, "%s, %s: that is a seat of hers" % [place, seat])


func test_everyone_is_met_where_they_say() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var out: Evenings = town.part(Evenings)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	town.book.add(&"basalt_word")
	for who: StringName in AfterHours.PLAN:
		town.book.grow(who, -40)
		for i: int in AfterHours.PLAN[who].size():
			var plan: Array = AfterHours.PLAN[who][i]
			game.profile.day += posmod(plan[0] - game.profile.day, 7)
			world.day.hour = plan[3] + 0.1 if plan[3] < 23.8 else 23.9
			var door := await _enter(plan[1])
			await physics_frames(60)
			var name := "%s, %s" % [who, plan[1]]
			if i == 0:
				check(not is_instance_valid(out.people.get(who)), "%s: she hardly knows them" % name)
				town.book.grow(who, 9)
				await physics_frames(60)
			var person: Pedestrian = out.people.get(who) if is_instance_valid(out.people.get(who)) else null
			check(person != null, "%s: nobody there" % name)
			if person == null:
				continue
			var sits: Array = AfterHours.SEATS[plan[1]][plan[2]].sits
			check(person.global_position.distance_to(door * Vector3(sits[0], sits[1], sits[2])) < 0.15, "%s: slid off the seat" % name)
			check(not is_instance_valid(town.keeper.call(Townsfolk.ALL[who].place)), "%s: also behind the counter" % name)
			check(person in game.population.indoors.call(), "%s: sees nothing" % name)
			var fixture: Fixtures.Fixture = town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.place == plan[1] and one.use.get_method() == &"_talk" and one.use.get_object() == out and one.toward.distance_to(door * Vector3(sits[0], 0, sits[2])) < 0.1)[0]
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = fixture.at + Vector3.UP * 0.95
			query.collision_mask = 1 | 2
			query.exclude = [game.player.get_rid()]
			for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 3):
				check(false, "%s: %s stands where she would" % [name, hit.collider.name])
			await _use(fixture)
			check(out.talk.visible and out.talk.who == who, "%s: no word from them" % name)
			var lines: Array = AfterHours.WORDS[who].lines
			check(out.talk._line in lines, "%s says: %s" % [name, out.talk._line])
			out.talk.close()
			game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -130)))
			await physics_frames(60)
			check(not is_instance_valid(out.people.get(who)), "%s: sits there with nobody near" % name)


func test_an_hour_together() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var out: Evenings = town.part(Evenings)
	game.profile.money = 100
	town.book.grow(&"ansel", 40)
	out.visit(&"ansel")
	await physics_frames(60)
	check(is_instance_valid(out.people.get(&"ansel")), "Ansel is not there")
	town.book.grow(&"ansel", -25)
	town.book.once_today(&"ansel_visit")
	out._talk(&"bar", &"booth")
	var rows := out._rows()
	check(rows[0].live and rows[1].act.call() != out.talk._line, "the same line twice")
	var warmth := town.book.warmth(&"ansel")
	var hour := game.profile.hour
	out.talk.close()
	await out._sit_together(&"ansel", &"bar")
	check(is_equal_approx(game.profile.hour, hour + 1.0), "%.2f hours" % (game.profile.hour - hour))
	check(town.book.warmth(&"ansel") == warmth + Evenings.WARMTH and game.profile.money == 100 - int(AfterHours.ROUND[&"bar"][1]), "it brings %d and costs %d" % [town.book.warmth(&"ansel") - warmth, 100 - game.profile.money])
	check(game.player.is_seated() and not town.is_busy(), "she does not sit, or never gets up")
	check(not out._rows()[0].live, "twice in one evening")
	await out._sit_together(&"ansel", &"bar")
	check(town.book.warmth(&"ansel") == warmth + Evenings.WARMTH, "twice in one evening, all the same")
	game.player.leave_seat()
	# Nobody calls out or answers in the middle of something else.
	check(not out._words(&"bar", &"booth").is_empty(), "Ansel has gone quiet")
	var job := Mission.new()
	game.director.mission = job
	check(out._words(&"bar", &"booth").is_empty(), "Ansel talks through a job")
	game.director.mission = null
	job.free()
	game.heat.level = 1
	check(out._words(&"bar", &"booth").is_empty(), "Ansel talks through a chase")
	game.heat.level = 0
	town.begin_shift(&"bar")
	check(out._words(&"bar", &"booth").is_empty(), "Ansel talks through a shift")
	if town.shift:
		town.shift.stop(false)
	# Hours later, behind a curtain, the bench is empty.
	await town.pass_time(4.0, func() -> void: pass)
	await physics_frames(40)
	check(not is_instance_valid(out.people.get(&"ansel")), "Ansel sits there at midnight")


func test_she_can_find_out_where_they_are() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var out: Evenings = town.part(Evenings)
	town.book.add(&"basalt_word", -town.book.count(&"basalt_word"))
	town.book.grow(&"cass", -40)
	check(out.rows(&"cass").is_empty() and out.rows(&"pim").is_empty(), "a stranger is told")
	town.book.grow(&"cass", 12)
	var said: String = out.rows(&"cass")[0].act.call()
	check(said.contains("Saturday") and said.contains("Pilot's Rest") and not said.contains("Basalt"), "Cass says: %s" % said)
	town.book.add(&"basalt_word")
	check(out.told(&"cass").contains("Basalt Room"), "the club has no name for a guest")
	for who: StringName in AfterHours.PLAN:
		town.book.grow(who, 12)
		game.interface.show_screen("phone:person:%s" % who)
		await physics_frames(3)
		check(game.interface.phone.column.get_children().any(func(one: Node) -> bool: return one is Label and (one as Label).text.begins_with("After work")), "the phone does not say where %s is" % who)
		while not Screen.showing.is_empty():
			Screen.showing.back().close()


func test_an_old_save_has_no_evenings() -> void:
	var book := TownBook.of(Profile.new())
	check(book.count(&"evenings") == 0 and book.rank(&"wenna") == TownBook.STRANGER, "an old save has been out")
