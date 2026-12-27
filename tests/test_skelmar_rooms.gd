extends SkelmarCase
## The rooms of Skelmar join the town once, whenever the island comes, and keep quiet while a job of the story plays in one of them.

const NEW: Array[StringName] = [&"bank", &"law_courts", &"library", &"market_hall"]


func _count() -> void:
	var town := _world.game.town
	for place in NEW:
		check(_fixtures(place).size() >= 2, "%s has %d things to do" % [place, _fixtures(place).size()])
		var spots := {}
		for one in _fixtures(place):
			var key := one.at.snappedf(0.02)
			check(not spots.has(key), "%s: twice the same at %s" % [place, key])
			spots[key] = true
	check(town.doors.is_locked(&"bank") == false or town.is_shut.call(&"bank"), "the bank is locked in its hours")


func test_the_rooms_join_when_the_island_comes_late() -> void:
	await _open()
	_count()
	await _close()


func test_the_rooms_join_when_the_game_was_saved_over_there() -> void:
	await _open(11.0, true)
	_count()
	await _close()


## Every step of chapters two and three that names one of the rooms, with whatever it sets up there.
func test_the_story_has_the_rooms_to_itself() -> void:
	await _open(11.0, false, true)
	var game := _world.game
	var town := game.town
	game.profile.town[&"counts"] = {&"owed": 500, &"crime_theft": 2, &"bank_plan": 3, &"bank_tea": 1}
	Hearing.of(game.profile).enter_in_list(&"theft")
	var walked := 0
	var probes := {}  # something in each room that would always answer
	for place in Town.STORY_ROOMS:
		if game.map.interiors.has(place):
			var door: Transform3D = game.map.interiors[place].door
			probes[place] = town.fixtures.add(place, door * Vector3(0, 0, 1.6), door * Vector3(0, 0, 3.0), func() -> Array: return [&"interact", "Probe"], func() -> void: pass)
			await _enter(place)
			await _stand(probes[place])
			check(town.fixtures.found() == probes[place], "%s: the probe does not answer without a job" % place)
	check(probes.size() == Town.STORY_ROOMS.size(), "rooms: %s" % [probes.keys()])
	for id: StringName in Story.jobs:
		var steps: Array = Story.jobs[id].steps
		var rooms := {}
		for step: Dictionary in steps:
			for key: String in ["place", "room"]:
				if step.get(key, &"") in Town.STORY_ROOMS:
					rooms[step[key]] = true
		if rooms.is_empty():
			continue
		game.director.start(id)
		check(game.director.mission != null, "%s does not start" % id)
		if game.director.mission == null:
			continue
		for place: StringName in rooms:
			check(town.is_story_room(place), "%s: the town forgets %s" % [id, place])
		for i in steps.size():
			var step: Dictionary = steps[i]
			var place: StringName = step.get("room", step.get("place", &""))
			if not place in Town.STORY_ROOMS or not game.map.interiors.has(place):
				continue
			walked += 1
			await _enter(place)
			game.director.mission.begin(i)
			await physics_frames(5)
			for one in _fixtures(place):
				await _stand(one)
				check(town.fixtures.found() == null or town.fixtures.found().place != place, "%s, step %d: %s offers something of its own" % [id, i, place])
			if game.director.mission == null:
				break
			if step.has("sentries"):
				check(game.director.guards.size() == (step.sentries as Array).size(), "%s, step %d: %d guards for %d" % [id, i, game.director.guards.size(), (step.sentries as Array).size()])
			check(town.part(BankJob).guards.is_empty(), "%s: the bank's men are about" % id)
		game.director.abandon()
		await physics_frames(5)
		check(rooms.keys().all(func(place: StringName) -> bool: return not town.is_story_room(place)), "%s: the rooms stay shut after the job" % id)
	print("steps in the rooms: %d" % walked)
	check(walked >= 6, "only %d steps found" % walked)
	game.heat.clear()
	_at(11.0, 1)
	await _enter(&"law_courts")
	check(_find(&"law_courts", "Ask what is written") != null, "the courts are quiet for good")
	await _close()
