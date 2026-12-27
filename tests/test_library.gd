extends SkelmarCase
## Old papers at the library: what is in them, the leads they leave, and the quiet that is asked for.

const LEADS: Array[StringName] = [&"third_chair", &"eleven_years", &"nine_years", &"forty_one", &"neighbours_song", &"margins", &"too_green", &"keeper"]


func test_the_papers() -> void:
	check(LibraryPapers.ALL.size() >= 12, "%d papers" % LibraryPapers.ALL.size())
	var leads: Array[StringName] = []
	var numbers := {}
	for id: StringName in LibraryPapers.ALL:
		var one: Dictionary = LibraryPapers.ALL[id]
		var lead := LibraryPapers.lead_of(id)
		if lead != &"":
			leads.append(lead)
		check((lead != &"") == one.has("ask"), "%s says where to ask without a lead, or the other way round" % id)
		check(not numbers.has(one.number), "two papers with number %d" % one.number)
		numbers[one.number] = true
		check(one.text.size() == 2 and one.small.size() == 2, "%s is not laid out" % id)
	leads.sort()
	var wanted := LEADS.duplicate()
	wanted.sort()
	check(leads == wanted, "leads: %s" % [leads])


## Every paper has to fit on its sheet.
func test_the_papers_fit() -> void:
	var screen := PaperScreen.new()
	add_child(screen)
	for id: StringName in LibraryPapers.ALL:
		screen.show_paper(id)
		await get_tree().process_frame
		await get_tree().process_frame
		for child in screen._sheet.get_children():
			var box := child as Control
			check(box.position.y + box.get_combined_minimum_size().y <= PaperScreen.SIZE.y - 34.0, "%s runs off the sheet by %.0f" % [id, box.position.y + box.get_combined_minimum_size().y - PaperScreen.SIZE.y + 34.0])
			check(box.position.x + box.get_combined_minimum_size().x <= PaperScreen.SIZE.x - PaperScreen.MARGIN + 1.0, "%s is too wide" % id)
		screen.close()
	screen.queue_free()


func test_reading() -> void:
	await _open(11.0)
	_at(11.0, 2)
	var game := _world.game
	var town := game.town
	var library := town.part(Library) as Library
	await _enter(&"library")
	check(_world.keepers.is_open(&"library"), "no Osmund at eleven")
	for one in _fixtures(&"library"):
		check(_is_free(one.at) == "", "%s stands where she should" % _is_free(one.at))
	await _use(&"library", "Read the old papers")
	check(library.screen.visible, "no papers")
	check(LEADS.all(func(id: StringName) -> bool: return town.book.count(StringName("lead_" + id)) == 0), "a lead before anything was read")
	library.read(&"tram", library.screen.show_list.bind(&"tram"))
	check(library.paper.visible, "the paper does not open")
	library.paper.put_back()
	check(not library.paper.visible and library.screen.visible, "it does not go back to the drawer")
	library.read(&"keeper")
	check(town.book.count(&"lead_keeper") == 1, "no lead")
	await library.paper.leave()
	library.read(&"keeper")
	check(town.book.count(&"lead_keeper") == 1, "the lead counts %d times" % town.book.count(&"lead_keeper"))
	await library.paper.leave()
	await library.screen.leave()
	await physics_frames(5)
	# Osmund hands over one after another until she has read them all.
	for i in LibraryPapers.ALL.size():
		await _use(&"library", "Ask Osmund for a paper")
		while library.paper.visible or library.screen.visible:
			await (library.paper if library.paper.visible else library.screen as Screen).leave()
		await physics_frames(3)
	check(LibraryPapers.ALL.keys().all(library.has_read), "Osmund keeps some back")
	for id in LEADS:
		check(town.book.count(StringName("lead_" + id)) == 1, "%s: %d leads" % [id, town.book.count(StringName("lead_" + id))])
	check(game.interface.save_game() and TownBook.of(Profile.restore(_path())).count(&"lead_margins") == 1, "a lead is forgotten")
	# In the evening nobody is there to ask.
	_at(21.0)
	check(_world.keepers.is_shut(&"library"), "open at nine in the evening")
	await _close()


func test_quiet_please() -> void:
	await _open(11.0)
	_at(11.0, 3)
	var game := _world.game
	var library := game.town.part(Library) as Library
	await _enter(&"library")
	var desk := _find(&"library", "Read the old papers")
	await _stand(desk)
	# Walking and jogging trouble nobody, a few steps at a run get a word, more of them the door.
	for pace: Array in [[Player.JOG, 4.0, false], [Player.SPRINT, 0.6, false], [Player.SPRINT, 1.8, true]]:
		library._ran = 0.0
		game.player.set_physics_process(false)
		game.player.velocity = Vector3(pace[0], 0, 0)
		for i in int(pace[1] * 60.0):
			library._physics_process(1.0 / 60.0)
		game.player.velocity = Vector3.ZERO
		game.player.set_physics_process(true)
		check(library.is_sent_out() == pace[2], "%.1f m/s for %.1f s: sent out %s" % [pace[0], pace[1], library.is_sent_out()])
	check(_find(&"library", "Read the old papers") == null and _find(&"library", "Osmund has shut the papers") != null, "the desk is still open to her")
	_at(11.0, 4)
	check(_find(&"library", "Read the old papers") != null, "the desk is shut for good")
	# A shot is enough by itself, but not while the story has the room.
	game.director.start(&"missing_page")
	check(game.town.is_story_room(&"library"), "the job does not use the room")
	Events.noise_made.emit(game.player.global_position, 0.1, game.player)
	check(not library.is_sent_out(), "Osmund throws the story out")
	game.director.abandon()
	await physics_frames(3)
	await _stand(desk)
	Events.noise_made.emit(game.player.global_position, 0.1, self)
	check(not library.is_sent_out(), "she is blamed for somebody else")
	Events.noise_made.emit(game.player.global_position, 0.1, game.player)
	check(library.is_sent_out(), "a noise is nothing to him")
	await _close()
