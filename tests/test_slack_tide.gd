extends PlaceCase
## The Basalt Room and Slack Tide: who gets in, that the odds are what they should be, and that a night has an end.

const HANDS := 6000


## Plays many hands by a rule and returns what they brought, as a share of the stakes.
func _share(rule: Callable, number: int) -> float:
	var table := SlackTide.new()
	table.rng.seed = 4000 + number
	var sum := 0
	for i in HANDS:
		table.deal(20)
		table.change(table.best_change(0))
		table.bet(rule.call(table))
		sum += table.won - table.paid[0]
	return sum / float(HANDS * 20)


func test_a_hand_adds_up() -> void:
	var table := SlackTide.new()
	table.rng.seed = 11
	for i in 400:
		table.deal(20)
		check(table.tide >= SlackTide.LOW and table.tide <= SlackTide.HIGH, "a tide of %d" % table.tide)
		var before: Array = table.hands[0].duplicate()
		table.change(i % 4 - 1)
		var same := range(3).filter(func(k: int) -> bool: return table.hands[0][k] == before[k]).size()
		check(same >= (3 if i % 4 == 0 else 2), "more than one card changed")
		var raise: bool = table.is_raised()
		table.bet([&"stay", &"raise", &"leave"][i % 3])
		check(table.paid[0] == (40 if i % 3 == 1 or raise and i % 3 == 0 else 20), "she paid %d" % table.paid[0])
		for who in table.winners:
			check(not table.left[who] and table.gap(who) >= 0, "somebody wins from under water")
			for other in 4:
				check(table.left[other] or table.gap(other) < 0 or table.gap(other) >= table.gap(who), "the closest does not win")
		check((table.won > 0) == table.winners.has(0), "she is paid %d" % table.won)
		check(table.won * maxi(table.winners.size(), 1) <= table.pot() * (1.0 - SlackTide.HOUSE) + 0.01, "the house gives money away")


func test_the_odds() -> void:
	var careless := _share(func(t: SlackTide) -> StringName: return &"stay" if t.gap(0) >= 0 else &"leave", 1)
	var plain := _share(func(t: SlackTide) -> StringName: return &"leave" if t.gap(0) < 0 or t.gap(0) > 5 else (&"raise" if t.gap(0) <= 2 else &"stay"), 2)
	var sharp := _share(func(t: SlackTide) -> StringName:
		if t.gap(0) < 0:
			return &"leave"
		var limit := 3.0
		for i in 3:
			limit += 1.0 if t.tells[i] else 0.0
			if t.raised[i + 1]:
				limit -= 0.45 if i == 1 else 1.0
		return &"raise" if t.gap(0) <= maxf(1.0, limit - 1.0) else (&"stay" if t.gap(0) <= limit + 1.5 else &"leave"), 3)
	print("     Slack Tide: careless %+.1f%%, plain %+.1f%%, watching the others %+.1f%%" % [careless * 100.0, plain * 100.0, sharp * 100.0])
	check(careless < -0.05, "careless play pays")
	check(plain > -0.08 and plain < 0.04, "plain play is not about even")
	check(sharp > plain + 0.02 and sharp < 0.13, "watching the others is worth nothing, or too much")


func test_somebody_has_to_speak_for_her() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	world.day.hour = 22.0
	await physics_frames(5)
	var club: BasaltRoom = town.part(BasaltRoom)
	town.book.add(&"basalt_word", -1)
	await _enter(&"basalt")
	check(town.doors.is_locked(&"basalt"), "anybody may walk in")
	check(not club._door_words().is_empty() and club._door_words()[0] == &"", "the door says nothing")
	check(club.rows(&"halina").is_empty(), "Halina speaks for a stranger")
	town.book.grow(&"halina", 12)
	var rows := club.rows(&"halina")
	check(rows.size() == 1, "Halina does not speak for a friend")
	if not rows.is_empty():
		rows[0].act.call()
	check(club.is_welcome() and club.rows(&"halina").is_empty(), "the word is not given, or given twice")
	await physics_frames(5)
	check(not town.doors.is_locked(&"basalt"), "still locked")
	var place: Array[StringName] = [&"basalt"]
	await walk_the_doors(place)
	await try_the_fixtures(place, 3)


func test_an_evening_at_the_table() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var club: BasaltRoom = town.part(BasaltRoom)
	world.day.hour = 22.0
	town.book.add(&"basalt_word")
	await _enter(&"basalt")
	await physics_frames(5)
	game.profile.money = 100
	check(club.rows(&"isaura").filter(func(row: Dictionary) -> bool: return row.live and row.title.begins_with("Slack")).size() == 1, "she can sit down at stakes she cannot pay")
	game.profile.money = 5000
	await club._start(20)
	check(club.screen.visible and town.is_busy(), "no table")
	var hands := 0
	for i in 600:
		if not club.screen.visible or hands >= 12:
			break
		var table := club.screen.table
		match table.step:
			SlackTide.Step.CHANGE: club.screen.choose(table.best_change(0) if table.best_change(0) >= 0 else 3)
			SlackTide.Step.BET:
				var money := game.profile.money
				club.screen.choose(1)
				hands += 1
				check(game.profile.money == money + table.won - table.paid[0], "a hand is not settled")
			_: club.screen.choose(club.screen.choices().size() - 1)
		await physics_frames(1)
	check(hands == 12, "%d hands" % hands)
	check(game.profile.money == 5000 + club.tonight(), "tonight is %d, but she has %d" % [club.tonight(), game.profile.money])
	club.screen._get_up()
	await physics_frames(5)
	check(not club.screen.visible and not town.is_busy(), "she cannot get up")
	# Whoever gets up in the middle of a hand leaves the stake.
	await club._start(20)
	var had := game.profile.money
	club.screen._get_up()
	check(game.profile.money == had - 20, "getting up costs %d" % (had - game.profile.money))
	# A night has an end, and the next one starts afresh, also after midnight.
	town.book.add(&"tide_won", SlackTide.MOST - club.tonight())
	check(club.rows(&"isaura").all(func(row: Dictionary) -> bool: return not row.live or not row.title.begins_with("Slack")), "she can go on winning")
	check(not club.screen.may_go_on(), "another hand after enough")
	game.profile.day += 1
	game.profile.hour = 1.0
	check(club.tonight() != 0, "midnight wipes the slate")
	game.profile.hour = 22.0
	check(club.tonight() == 0, "the next night is over before it begins")


func test_an_old_save_knows_nothing_of_it() -> void:
	var book := TownBook.of(Profile.new())
	check(book.count(&"basalt_word") == 0 and book.best(&"tide_night") == 0, "an old save is welcome there")
