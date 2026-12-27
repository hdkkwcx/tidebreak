extends SkelmarCase
## Contesting what stands in Sergeant Tamm's book, and working it off in the archive.


func _profile(crimes: Dictionary) -> Profile:
	var profile := Profile.new()
	var book := TownBook.of(profile)
	for kind: StringName in crimes:
		for i in crimes[kind]:
			Record.add(book, kind)
	return profile


## Hears one entry with these answers and returns the outcome.
func _hear(profile: Profile, kind: StringName, page: StringName, show: StringName, last: StringName) -> StringName:
	var rules := Hearing.of(profile)
	rules.begin(kind)
	for what: StringName in [page if page != &"right" else rules.flaw(), show, last]:
		check(rules.choices().any(func(one: Array) -> bool: return one[0] == what and one[3]), "'%s' cannot be said" % what)
		rules.say(what)
	var how := rules.outcome()
	rules.close()
	return how


func test_it_follows_from_what_she_knows_and_has_done() -> void:
	# A stranger with sharp eyes, in clothes nobody has written down, first time.
	check(_hear(_profile({&"theft": 1}), &"theft", &"right", &"clothes", &"once") == &"struck", "a good case is lost")
	check(_hear(_profile({&"theft": 1}), &"theft", &"right", &"nothing", &"silent") == &"halved", "a found flaw alone is worth nothing")
	# The same page answered badly.
	var careless := _profile({&"theft": 3})
	TownBook.of(careless).note_look(Wardrobe.worn(careless))
	var wrong: StringName = &"hour" if _flaw(careless, &"theft") != &"hour" else &"place"
	check(_hear(careless, &"theft", wrong, &"clothes", &"once") == &"upheld", "three wrong answers win")
	check(Record.owed(TownBook.of(careless)) == 480, "a lost hearing changes the fine")
	# A killing takes more than that, and a friend who writes a letter.
	check(_hear(_profile({&"killing": 1}), &"killing", &"right", &"nothing", &"silent") == &"upheld", "a killing is halved for one good eye")
	var friend := _profile({&"killing": 1})
	TownBook.of(friend).grow(&"tamm", 9)
	check(_hear(friend, &"killing", &"right", &"tamm", &"once") == &"struck", "Tamm's letter does not help")
	# The story: before chapter two nobody speaks of the register, then Vail is there, then his chair is empty.
	var profile := _profile({&"assault": 4})
	var rules := Hearing.of(profile)
	for stage: Array in [[[], &""], [[&"closed_session"], &"register"], [[&"closed_session", &"open_court"], &"names"]]:
		profile.finished.assign(stage[0])
		rules.begin(&"assault")
		rules.say(&"none")
		rules.say(&"nothing")
		var said := rules.choices().map(func(one: Array) -> StringName: return one[0])
		for word: StringName in [&"register", &"names"]:
			check(said.has(word) == (word == stage[1]), "after %s: '%s' %s" % [stage[0], word, said])


func _flaw(profile: Profile, kind: StringName) -> StringName:
	var rules := Hearing.of(profile)
	rules.begin(kind)
	return rules.flaw()


func test_the_same_life_ends_the_same_way() -> void:
	var seen := {}
	for kind: StringName in Record.FINES:
		for times in range(1, 9):
			var a := _profile({kind: times})
			var b := _profile({kind: times})
			check(_flaw(a, kind) == _flaw(b, kind), "luck decides on the page")
			seen[_flaw(a, kind)] = true
			var rules := Hearing.of(a)
			rules.begin(kind)
			check(Hearing.PAGES[rules.flaw()].has(rules.page()), "the page does not show its flaw")
	check(seen.size() == Hearing.FLAWS.size(), "only the flaws %s" % [seen.keys()])


## Nothing can be heard twice, and what was paid is closed.
func test_an_entry_is_heard_once() -> void:
	var profile := _profile({&"theft": 2, &"assault": 1})
	var book := TownBook.of(profile)
	var rules := Hearing.of(profile)
	check(rules.matters() == ([&"theft", &"assault"] as Array[StringName]), "to be heard: %s" % [rules.matters()])
	var owed := Record.owed(book)
	_hear(profile, &"theft", &"right", &"clothes", &"work_off")
	check(Record.owed(book) == owed - 320 and rules.matters() == ([&"assault"] as Array[StringName]), "theft is heard again: %d of %d" % [Record.owed(book), owed])
	Record.settle(book)
	rules.close_paid()
	Record.add(book, &"vandalism")
	check(rules.matters() == ([&"vandalism"] as Array[StringName]), "what was paid comes back: %s" % [rules.matters()])
	check(Hearing.of(Profile.new()).matters().is_empty(), "an old save has a case")


## A stand-in files as fast as somebody who reads: a paper in two and a half seconds, one in ten wrong.
func test_filing_is_fair() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for who: Array in [["a careful hand", 2.6, 0.08, 95, 144], ["a slow one", 5.0, 0.05, 60, 120], ["a guess", 1.0, 0.67, 0, 55]]:
		var sum := 0
		for i in 300:
			var filing := Filing.make(rng)
			while not filing.is_over():
				filing.step(who[1])
				if not filing.is_over():
					var right := filing.drawer_of(filing.papers[filing.at])
					filing.put(right if rng.randf() > who[2] else posmod(right + rng.randi_range(1, 2), 3))
			sum += filing.worked_off()
		print("filing, %s: %d marks a go" % [who[0], sum / 300])
		check(sum / 300 >= who[3] and sum / 300 <= who[4], "%s works off %d" % [who[0], sum / 300])
	for i in 50:  # the rule must leave something for each drawer
		var one := Filing.make(rng)
		var used := {}
		for paper in one.papers:
			used[one.drawer_of(paper)] = true
		check(used.size() >= 2, "all in one drawer")


func test_a_day_at_the_courts() -> void:
	await _open(11.0)
	_at(11.0, 1)
	var game := _world.game
	var town := game.town
	var courts := town.part(Courts) as Courts
	await _enter(&"law_courts")
	for one in _fixtures(&"law_courts"):
		check(_is_free(one.at) == "", "%s stands where she should" % _is_free(one.at))
	check(_world.keepers.is_open(&"law_courts"), "no clerk at eleven")
	for kind: StringName in [&"theft", &"assault", &"vandalism"]:
		Record.add(town.book, kind)
	check(_find(&"law_courts", "Answer") == null, "she is called without a listing")
	await _use(&"law_courts", "Ask what is written")
	check(courts.screen.visible, "nobody answers")
	courts.screen._enter(&"theft")
	await courts.screen.leave()
	# A Sunday, the evening, and then a proper hour.
	_at(11.0, 6)
	check(_find(&"law_courts", "The court does not sit") != null, "the court sits on a Sunday")
	_at(17.0, 1)
	check(_find(&"law_courts", "The court sits from") != null, "the court sits at five")
	_at(11.0, 1)
	var owed := Record.owed(town.book)
	await _use(&"law_courts", "Answer the list: theft")
	await physics_frames(3)
	var screen := courts.screen
	check(screen.visible and screen._case != null, "no hearing")
	screen.go_back()
	check(screen.visible, "she can walk out in the middle")
	screen._say(screen._case.flaw())
	screen._say(&"clothes")
	screen._say(&"work_off")
	check(Record.owed(town.book) == owed - 160, "%d owed after %d" % [Record.owed(town.book), owed])
	await screen.leave()
	await physics_frames(5)
	courts.hearing().enter_in_list(&"assault")
	check(_find(&"law_courts", "One hearing a day") != null, "two hearings on one day")
	# The archive, twice.
	for i in Filing.GOES:
		owed = Record.owed(town.book)
		await _use(&"law_courts", "Ask what is written")
		await physics_frames(3)
		courts.go_filing()
		await physics_frames(8)
		check(courts.table.visible, "no papers")
		var filing := courts.table.filing
		while not filing.is_over():
			courts.table.put(filing.drawer_of(filing.papers[filing.at]))
		for k in 200:
			await physics_frames(1)
			if screen.visible:
				break
		check(screen.visible and not courts.table.visible, "nobody says how it went")
		check(Record.owed(town.book) == maxi(owed - Filing.PAPERS * Filing.PAY, 0), "filing takes %d off %d" % [owed - Record.owed(town.book), owed])
		await screen.leave()
		await physics_frames(5)
	check(courts.goes_left() == 0, "the archive has no end")
	# All of it lasts.
	game.profile.position = game.player.global_position
	check(game.profile.save(_path()) == OK, "cannot save")
	var again := Profile.restore(_path())
	check(Hearing.of(again).matters() == courts.hearing().matters() and TownBook.of(again).court() == town.book.court(), "the court forgets")
	await _close()
