extends PlaceCase
## The eight small stories from the first word to the last, and what the houses remember.

func test_each_story_goes_through_the_town() -> void:
	check(Quests.ALL.size() == 8, "%d stories" % Quests.ALL.size())
	for id: StringName in Quests.ALL:
		var one: Dictionary = Quests.ALL[id]
		var places: Array[StringName] = []
		for step: Dictionary in one.steps:
			if not Quests.place_of(step) in places:
				places.append(Quests.place_of(step))
			check(step.get("goal", "") != "" and (step.has("who") and step.says != "" and step.row != "" or step.has("at") and step.finds != "" and step.prompt != ""), "%s has an empty step" % id)
		check(places.size() >= 3, "%s only goes to %s" % [id, places])
		check(one.marks > 0 and one.marks <= 500 and one.done != "", "%s ends badly" % id)


func test_everything_to_look_at_can_be_reached() -> void:
	var world := await _open()
	var game := world.game
	var stories: SideStories = game.town.part(SideStories)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	world.day.hour = 22.0
	var spots: Array = game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.use.get_object() == stories)
	var wanted := Pasts.ALL.keys().filter(func(place: StringName) -> bool: return world.city.map.interiors.has(place)).size()
	check(wanted == Pasts.ALL.size() - 1, "only the bank stands on the other island, not %d houses" % (Pasts.ALL.size() - wanted))
	for id: StringName in Quests.ALL:
		wanted += Quests.ALL[id].steps.filter(func(step: Dictionary) -> bool: return step.has("place")).size()
	check(spots.size() == wanted, "%d of %d spots stand" % [spots.size(), wanted])
	var last := &""
	for spot: Fixtures.Fixture in spots:
		if spot.place != last:
			await _enter(spot.place)
			last = spot.place
		var door: Transform3D = world.city.map.interiors[spot.place].door
		var at := door.affine_inverse() * spot.at
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule
		query.transform.origin = spot.at + Vector3.UP * 0.95
		query.collision_mask = 1 | 2
		query.exclude = [game.player.get_rid()]
		for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 3):
			check(false, "%s: %s stands on the spot at %.1f, %.1f" % [spot.place, hit.collider.name, at.x, at.z])
		var ground := PhysicsRayQueryParameters3D.create(spot.at + Vector3.UP * 0.9, spot.at + Vector3.DOWN * 0.6, 1)
		check(not world.get_world_3d().direct_space_state.intersect_ray(ground).is_empty(), "%s: no floor at %.1f, %.1f" % [spot.place, at.x, at.z])
		var bound := spot.use.get_bound_arguments()
		if bound.size() == 2:  # a story that has come just so far
			game.town.book.add(Quests._key(bound[0]), int(bound[1]) - Quests.step_of(game.town.book, bound[0]))
		_stand(spot)
		await physics_frames(2)
		var found := game.town.fixtures.found()
		check(found == spot, "%s: at %.1f, %.1f she is offered %s" % [spot.place, at.x, at.z, found.words.call() if found else "nothing"])
		check(game.counters.offered() == &"town", "%s: another counter gets the button at %.1f, %.1f" % [spot.place, at.x, at.z])
	for id: StringName in Quests.ALL:
		game.town.book.add(Quests._key(id), -100)


func test_every_story_to_its_end() -> void:
	var world := await _open()
	var game := world.game
	var book := game.town.book
	var stories: SideStories = game.town.part(SideStories)
	world.day.hour = 22.0
	await _enter(&"bar")
	for id: StringName in Quests.ALL:
		var one: Dictionary = Quests.ALL[id]
		game.profile.money = 1000
		var spent := 0
		if one.steps[0].has("who") and book.rank(one.steps[0].who) < int(one.rank):
			check(not Quests.is_open(book, id), "%s is told to a stranger" % id)
			Quests.lead(book, id)
		check(Quests.is_open(book, id), "%s does not begin" % id)
		for i: int in one.steps.size():
			var step: Dictionary = one.steps[i]
			if step.has("who"):
				if step.has("best"):
					check(_rows_of(stories, step, one.title).all(func(row: Dictionary) -> bool: return not row.live), "%s goes on without the points" % id)
					book.record(step.best[0], step.best[1])
				var rows := _rows_of(stories, step, one.title)
				check(rows.size() == 1 and rows[0].live, "%s: %s has nothing to say at step %d" % [id, step.who, i])
				if step.has("cost"):
					spent += int(step.cost)
				check(rows[0].act.call() == step.says, "%s: wrong words at step %d" % [id, i])
			else:
				await stories._look(id, i)
			check(Quests.step_of(book, id) == i + 1, "%s hangs at step %d" % [id, i])
			await stories._look(id, i) if step.has("place") else null
			check(Quests.step_of(book, id) == i + 1, "%s: step %d counts twice" % [id, i])
		check(Quests.is_done(book, id) and not Quests.is_open(book, id) and game.profile.money == 1000 - spent + int(one.marks), "%s ends with %d marks" % [id, game.profile.money])
	check(stories.finished() == 8, "%d are over" % stories.finished())


func _rows_of(stories: SideStories, step: Dictionary, title: String) -> Array:
	return stories.rows(step.who).filter(func(row: Dictionary) -> bool: return row.detail == title)


func test_what_the_houses_remember() -> void:
	var world := await _open()
	var game := world.game
	var stories: SideStories = game.town.part(SideStories)
	for who: StringName in Town.HOSTS:
		check(Pasts.ALL.has(Town.HOSTS[who]), "%s remembers nothing" % Town.HOSTS[who])
	game.profile.money = 0
	for place: StringName in Pasts.ALL:
		stories._find(place)
		stories._find(place)
	check(Pasts.known(game.town.book) == Pasts.ALL.size() and game.profile.money == Pasts.REWARD, "%d found, %d marks" % [Pasts.known(game.town.book), game.profile.money])
	for home: StringName in HomePieces.SPOTS:
		check(game.town.life.homes.has(home, &"picture_town"), "no picture for %s" % home)
	for page: Callable in [game.interface.phone.show_jobs, game.interface.phone.show_stories, game.interface.phone.show_pasts]:
		game.interface.phone.open()
		page.call()
		await get_tree().process_frame
	game.interface.phone.leave()
	await physics_frames(5)


func test_hours_and_old_saves() -> void:
	var late := {"hours": [17.0, 4.0]}
	check(Quests.suits(late, 18.0) and Quests.suits(late, 2.0) and not Quests.suits(late, 12.0) and Quests.suits({}, 12.0), "the hours are wrong")
	var profile := Profile.new()
	var book := TownBook.of(profile)
	check(Pasts.known(book) == 0 and Quests.ALL.keys().all(func(id: StringName) -> bool: return Quests.step_of(book, id) == 0), "an old game knows too much")
	Quests.lead(book, &"margins")
	Quests.advance(book, &"margins")
	Pasts.learn(book, &"bar")
	var path := "user://test_quests_kept.save"
	profile.save(path)
	var again := TownBook.of(Profile.restore(path))
	check(Quests.is_begun(again, &"margins") and Pasts.knows(again, &"bar"), "stories are lost")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
