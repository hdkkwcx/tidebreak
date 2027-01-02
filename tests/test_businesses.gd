extends PlaceCase
## Owning a business: what it brings to three sorts of owner, that sleeping brings nothing, the ledger, the phone and the
## till, and what becomes of robbing a shop that is one's own.

const DAYS := 60


## Sixty days of one owner. Returns {share: of the price a day, back: day on which it has paid for itself, or 0}.
func _own(place: StringName, manner: StringName, number: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + number
	var profile := Profile.new()
	profile.money = 500000
	TownBook.of(profile).grow(Trades.ALL[place].who, 40)
	var trade := Trade.of(profile, place)
	check(trade.buy(), "%s cannot be bought" % place)
	var price: int = trade.what.price
	var began := profile.money
	var back := 0
	var names: Array = trade.what.staff.keys()
	if manner != &"careless":
		trade.hire(_best_staff(trade) if manner == &"careful" else names[number % 3])
	for day in DAYS:
		var wet := rng.randf() < 0.3
		for hour in 16:
			trade.work(1.0, wet)
		if day % {&"careless": 5, &"plain": 2, &"careful": 2}[manner] == 1:
			trade.collect()
			var question := trade.question()
			if not question.is_empty() and (manner != &"careless" or rng.randf() < 0.5):
				var order: Array = range(question.answers.size())
				order.sort_custom(func(a: int, b: int) -> bool: return _worth(question.answers[a]) > _worth(question.answers[b]))
				trade.answer(order[0] if manner == &"careful" else order[-1] if manner == &"careless" else rng.randi() % order.size())
			if manner == &"careful":
				trade.order(Trade.FULL if trade.what.spoils == 0.0 else 3.0)
			elif manner == &"plain" or trade.level() == &"none":
				trade.order(Trade.NORMAL)
		check(trade.till() >= 0, "%s: the till owes money" % place)
		if back == 0 and profile.money + trade.till() - began >= price:
			back = day + 1
		profile.day += 1
	return {"share": (profile.money + trade.till() + (trade.stock() - Trade.NORMAL) * Trade.GOODS * price - began) / float(price * DAYS), "back": back}


## In days of clean takings.
func _worth(answer: Dictionary) -> float:
	var days: float = answer.get("days", 0)
	return 1.4 * (answer.get("draw", 1.0) - 1.0) * days - 0.6 * (answer.get("uses", 1.0) - 1.0) * days - answer.get("cost", 0.0) + 0.5 * answer.get("stock", 0.0)


func _best_staff(trade: Trade) -> StringName:
	var best := &""
	for who: StringName in trade.what.staff:
		trade.page().staff = who
		var sum := 0.0
		for day in 7:
			trade.profile.day += 1
			sum += trade.clean(day % 3 == 0)
		trade.profile.day -= 7
		trade.page().sum = maxf(sum, trade.page().get("sum", 0.0))
		if trade.page().sum == sum:
			best = who
	trade.page().staff = &""
	return best


func test_sixty_days_of_each() -> void:
	for place: StringName in Trades.ALL:
		var line := "     %-8s" % place
		for manner: StringName in [&"careless", &"plain", &"careful"]:
			var sum := 0.0
			var back := 0.0
			for i in 9:
				var one := _own(place, manner, i)
				sum += one.share / 9.0
				back += one.back / 9.0 if one.back > 0 else 0.0
			line += "  %s %.2f%% a day%s" % [manner, sum * 100.0, ", back after %.0f days" % back if manner != &"careless" else ""]
			match manner:
				&"careless": check(sum > 0.0 and sum < 0.02, "%s: carelessness brings %.2f%%" % [place, sum * 100.0])
				&"plain": check(sum > 0.025 and sum < 0.034 and back >= 30.0 and back <= 45.0, "%s: plain keeping brings %.2f%%, back after %.0f days" % [place, sum * 100.0, back])
				&"careful": check(sum > 0.030 and sum < 0.040, "%s: care brings %.2f%%" % [place, sum * 100.0])
		print(line)


func test_every_answer_is_told_and_none_is_a_trap() -> void:
	for place: StringName in Trades.ALL:
		var trade := Trade.of(Profile.new(), place)
		check(trade.what.asks.size() >= 4 and trade.what.staff.size() == 3, "%s has too little to decide" % place)
		for ask: Dictionary in trade.what.asks:
			check(ask.answers.size() in [2, 3], "%s: %d answers" % [ask.title, ask.answers.size()])
			for given: Dictionary in ask.answers:
				check(trade.told(given) != "" and given.then != "" and _worth(given) > -0.4 and _worth(given) < 0.8, "%s, %s: worth %.2f days" % [ask.title, given.say, _worth(given)])
	var worst := ""
	for place: StringName in Trades.ALL:  # each of the three has a time at which he or she is the right one
		var trade := Trade.of(Profile.new(), place)
		var best := {}
		for stock: float in [0.3, 2.0]:
			for wet: bool in [false, true]:
				for open: float in [0.0, 30.0]:
					for uses: float in [1.0, 1.3]:
						trade.page().merge({"stock": stock, "open": open, "on": [{"draw": 1.0, "uses": uses, "left": 9.0, "words": ""}]}, true)
						trade.profile.day = 1
						var most := -1
						for who: StringName in trade.what.staff:
							trade.page().staff = who
							if trade.clean(wet) > most:
								most = trade.clean(wet)
								best.now = who
						best[best.now] = true
		best.erase("now")
		if best.size() < 2:
			worst += "%s: always %s. " % [place, best.keys()]
	check(worst == "", worst)


func test_the_till_has_a_day_and_an_end() -> void:
	var profile := Profile.new()
	profile.money = 100000
	var trade := Trade.of(profile, &"arcade")
	trade.work(5.0)
	check(trade.till() == 0 and not trade.is_hers(), "somebody else's shop fills her till")
	check(not trade.buy(), "a stranger can buy it")
	TownBook.of(profile).grow(&"pim", 19)
	check(not trade.buy(), "a friend, but not a close one, can buy it")
	TownBook.of(profile).grow(&"pim", 1)
	check(trade.buy() and profile.money == 74000 and not trade.buy(), "it is not sold, or sold twice")
	check(Trade.hers(profile).size() == 1 and Trade.hers(profile)[0] == &"arcade", "she owns %s" % [Trade.hers(profile)])
	trade.work(24.0)
	var one := trade.till()
	check(one > 0 and is_equal_approx(trade.page().open, Trade.DAY), "a day has %.1f hours" % trade.page().open)
	trade.work(5.0)
	check(trade.till() == one, "more than a day in a day")
	for i in 9:
		profile.day += 1
		trade.work(16.0)
	check(trade.is_full() and is_equal_approx(trade.page().open, Trade.MOST * Trade.DAY), "the till has no bottom")
	var full := trade.till()
	check(full < trade.what.price * 0.2 and full > one, "three days bring %d" % full)
	var money := profile.money
	check(trade.collect() == full and profile.money == money + full and trade.till() == 0 and not trade.is_full(), "she is paid wrongly")
	profile.day += 1
	trade.page().stock = 0.0
	trade.work(16.0)
	check(trade.till() > 0 and trade.till() < one, "empty shelves sell as well as ever")
	check(trade.level() == &"none" and trade.order(Trade.FULL) and trade.level() == &"full" and not trade.order(Trade.NORMAL), "the order does not come")
	# With wages and nothing to sell the till does not go below nothing.
	trade.hire(&"lomax")
	trade.page().stock = 0.0
	trade.page().till = 0.0
	trade.page().on = [{"draw": 0.1, "uses": 1.0, "left": 40.0, "words": "Nobody comes"}]
	profile.day += 1
	trade.work(16.0)
	check(trade.till() >= 0 and trade.page().till >= 0.0, "it costs her more than what is in the till")


func test_a_decision_comes_waits_and_is_kept() -> void:
	var profile := Profile.new()
	profile.money = 100000
	TownBook.of(profile).grow(&"suvi", 40)
	var trade := Trade.of(profile, &"noodles")
	trade.buy()
	for i in 3:
		trade.work(16.0)
		profile.day += 1
	check(not trade.question().is_empty(), "nobody asks anything in three days")
	trade.page().waits = 0.0
	var before := trade.pace()
	trade.page().waits = Trade.DAY + 1.0
	check(trade.pace() < before, "waiting costs nothing")
	profile.money = 0
	check(trade.answer(0).is_empty() and not trade.question().is_empty(), "an answer she cannot pay")
	profile.money = 5000
	var first: String = trade.question().title
	var given := trade.answer(0)
	check(profile.money == 5000 - trade.price_of(given) and trade.question().is_empty() and trade.going_on().size() == 1, "the answer does nothing")
	check(trade.going_on()[0].draw == given.draw, "the effect is not what was told")
	var path := "user://test_businesses_kept.save"
	profile.save(path)
	var again := Profile.restore(path)
	var kept := Trade.of(again, &"noodles")
	check(kept.is_hers() and kept.till() == trade.till() and kept.staff() == trade.staff() and kept.going_on() == trade.going_on(), "the ledger is lost")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	kept.collect()
	for i in 9:
		kept.work(16.0)
		kept.collect()
		again.day += 1
	check(kept.going_on().is_empty(), "it lasts for ever")
	check(not kept.question().is_empty() and kept.question().title != first, "the same question again")


func test_an_old_save_owns_nothing() -> void:
	var profile := Profile.new()
	check(Trade.hers(profile).is_empty(), "an old save owns a business")
	for place: StringName in Trades.ALL:
		var trade := Trade.of(profile, place)
		check(not trade.is_hers() and trade.till() == 0 and trade.question().is_empty() and trade.going_on().is_empty(), "%s: an old save trips over it" % place)


func _give(place: StringName) -> Trade:
	var game := _world.game
	var trade := Trade.of(game.profile, place)
	game.town.book.grow(trade.what.who, 40)
	if not trade.is_hers():
		game.profile.earn(trade.what.price)
		check(trade.buy(), "%s is not sold" % place)
	return trade


func test_only_waking_hours_count() -> void:
	var world := await _open()
	var game := world.game
	world.day.hour = 9.0
	await physics_frames(70)
	var trade := _give(&"cinema")
	await game.town.pass_time(6.0, func() -> void: pass)
	await game.town.pass_time(8.0, func() -> void: pass)
	await game.counters._sleep()
	await physics_frames(70)
	check(trade.till() == 0 and trade.page().open < 0.01, "asleep she earns %d" % trade.till())
	world.day.hours_per_second = 0.08
	world.day.hour = 10.0
	await physics_frames(1200)
	check(trade.till() == 0 and trade.page().open < 0.01, "a cinema that is shut takes %d" % trade.till())
	world.day.hour = 14.0
	await physics_frames(70)
	var from: float = trade.page().open
	await physics_frames(1200)
	var awake := trade.till()
	var counted: float = trade.page().open - from
	check(awake > 0 and absf(counted - 0.8 * Businesses.share(&"cinema")) < 0.1, "awake for 0.8 h, counted %.2f" % counted)
	game.town.jail.take_in()
	await physics_frames(70)
	awake = trade.till()
	await physics_frames(600)
	check(game.town.jail.is_held() and trade.till() == awake, "she earns in the cell")
	world.day.hours_per_second = 0.0
	await game.town.jail.wait_it_out()
	check(trade.till() == awake, "a night in the cell pays")
	world.day.hours_per_second = 0.0


## What she takes in a whole day is what the rules and the balance are made for, however long a shop is open.
func test_a_whole_day_is_a_day_of_trade() -> void:
	for place: StringName in Trades.ALL:
		var hours := 0.0
		for minute in 24 * 60:
			if Shopkeepers.keeps_open(place, minute / 60.0):
				hours += Businesses.share(place) / 60.0
		check(absf(hours - Trade.DAY) < 0.1, "%s: %.2f hours of trade in a day" % [place, hours])
	check(Shopkeepers.keeps_open(&"arcade", 0.5) and not Shopkeepers.keeps_open(&"arcade", 5.0) and not Shopkeepers.keeps_open(&"noodles", 23.9), "the hours over midnight are wrong")


func test_the_offer_and_the_ledger() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var own: Businesses = town.part(Businesses)
	world.day.hour = 20.0
	await _enter(&"laundry")
	town.host.who = &"wenna"
	town.book.grow(&"wenna", -40)
	game.profile.money = 13000
	check(own.rows(&"wenna").is_empty(), "she sells to a stranger")
	town.book.grow(&"wenna", 9)
	check(own.rows(&"wenna").size() == 1 and not own.rows(&"wenna")[0].live, "a friend is not told, or already sold to")
	town.book.grow(&"wenna", 20)
	check(not own.rows(&"wenna")[0].live, "she can ask without the money")
	game.profile.money = 20000
	own.rows(&"wenna")[0].act.call()
	await physics_frames(12)
	check(own.screen.visible, "no offer")
	check(game.profile.money == 20000 and get_viewport().gui_get_focus_owner() is Button and (get_viewport().gui_get_focus_owner() as Button).text == "Not today", "one press too many buys it")
	own.screen._buy()
	check(own.is_hers(&"laundry") and game.profile.money == 6000, "it is not hers")
	var trade := own.trade(&"laundry")
	var spent := game.profile.money
	own.screen._order(Trade.FULL, "full")
	own.screen._show_staff()
	own.screen._hire(&"lunn")
	check(trade.level() == &"full" and trade.staff() == &"lunn" and game.profile.money < spent, "nothing is ordered, nobody hired")
	for i in trade.what.asks.size():
		for k: int in trade.what.asks[i].answers.size():
			trade.page().ask = i
			own.screen._show_question()
			await physics_frames(1)
			var warmth := town.book.warmth(&"wenna")
			var given: Dictionary = trade.what.asks[i].answers[k]
			own.screen._answer(k)
			check(trade.question().is_empty() and town.book.warmth(&"wenna") == clampi(warmth + given.get("warm", 0), 0, 40), "%s, %d: not answered as told" % [trade.what.asks[i].title, k])
	trade.page().till = 321.5
	spent = game.profile.money
	own.screen._collect()
	check(game.profile.money == spent + 321 and trade.till() == 0, "the till is not hers")
	own.screen.leave()
	await physics_frames(8)
	check(not get_tree().paused, "the ledger stays open")
	check((own.rows(&"wenna")[0].title as String) == "The ledger", "no way back to the ledger")
	check(not town._rows().is_empty(), "Wenna no longer serves")


## Whatever is written in a row has to fit into it, at the sizes ShopRow draws.
func test_the_words_fit() -> void:
	var fits := func(title: String, detail: String, right: String, wide: float) -> void:
		var head := UiStyle.strong().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + UiStyle.body().get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 20.0
		var under := UiStyle.body().get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		check(head <= wide and under <= wide, "too long by %.0f: %s / %s" % [maxf(head, under) - wide, title, detail])
	var ledger := LedgerScreen.WIDTH - 116.0 - 40.0
	for place: StringName in Trades.ALL:
		var trade := Trade.of(Profile.new(), place)
		for who: StringName in trade.what.staff:
			fits.call(trade.what.staff[who].name, trade.what.staff[who].good, "Works here, 999", ledger)
			trade.page().staff = who
			for ask: Dictionary in trade.what.asks:
				fits.call("Suvi asks: " + ask.title, "", "Decide", ledger)
				for given: Dictionary in ask.answers:
					fits.call(given.say, trade.told(given), "", ledger)
	fits.call("Greywater Laundry", "12 days ago. Stock normal. A decision waits", "Full, 7 200", 540.0 - 52.0 - 40.0)


func test_the_phone_knows_and_speaks_once_a_day() -> void:
	var world := await _open()
	var game := world.game
	var own: Businesses = game.town.part(Businesses)
	for place: StringName in Trades.ALL:
		_give(place)
	own.trade(&"laundry").page().open = Trade.MOST * Trade.DAY
	own.trade(&"laundry").page().till = 900.0
	own.trade(&"noodles").page().ask = 2
	game.interface.show_screen("phone:jobs")
	await physics_frames(3)
	game.interface.phone.show_businesses()
	await physics_frames(3)
	var rows := game.interface.phone.column.get_children().filter(func(one: Node) -> bool: return one is ShopRow)
	check(rows.size() == 4 and rows.all(func(row: ShopRow) -> bool: return row.entry.state == &"owned"), "the phone knows of %d" % rows.size())
	check(rows.any(func(row: ShopRow) -> bool: return row.entry.why == "Full, 900") and rows.any(func(row: ShopRow) -> bool: return (row.entry.detail as String).contains("decision")), "it says neither what waits nor what is asked")
	while not Screen.showing.is_empty():
		Screen.showing.back().close()
	game.profile.day += 1
	game.hud._notes.clear()
	own._remind(Trade.hers(game.profile))
	own._remind(Trade.hers(game.profile))
	check(game.hud._notes.size() == 1, "%d notes in a day" % game.hud._notes.size())
	game.town.book.add(&"held")
	check(own.may_speak(), "never quiet")
	game.town.book.add(&"held", -1)
	var job := Mission.new()
	game.director.mission = job
	check(not own.may_speak(), "it speaks in the middle of a job")
	game.director.mission = null
	job.free()


func test_her_own_shop_by_night() -> void:
	var world := await _open()
	var game := world.game
	var town := game.town
	var book := town.book
	for place: StringName in Trades.ALL:
		var trade := _give(place)
		trade.page().till = 400.0
		world.day.hour = 5.5
		var door := await _enter(place)
		await physics_frames(90)  # until the door has swung to
		check(town.burglary.is_dark(place), "%s is open at half past five" % place)
		while book.has(&"pick") > 0:
			book.take(&"pick")
		var words := town.burglary.door_words(place)
		check(words.size() == 2 and words[0] == &"interact" and (words[1] as String).contains("key"), "%s: no key: %s" % [place, words])
		game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.05, -0.8)))
		await town.burglary.pick_door(place)
		await physics_frames(100)
		check(not town.doors.is_locked(place), "%s: her key does not fit" % place)
		var till: Fixtures.Fixture = town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.place == place and one.use.get_method() == &"_empty_till")[0]
		var warmth := book.warmth(trade.what.who)
		var money := game.profile.money
		_stand(till)
		await physics_frames(30)
		town.burglary.visit.seen = true  # somebody saw her, and it does not matter
		await _use(till)
		check(game.profile.money == money + 400 and trade.till() == 0, "%s: %d out of her own till" % [place, game.profile.money - money])
		check(game.heat.level == 0 and book.count(&"burglaries") == 0, "she has robbed herself")
		game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -60)))
		await physics_frames(60)
		check(town.burglary.visit == null and not town.is_closed(place) and book.warmth(trade.what.who) == warmth and not book.feels(StringName("cross_" + trade.what.who)), "%s: somebody holds it against her" % place)
		check(not town.doors.forced.has(place), "%s: nobody locks up" % place)
	check(town.burglary.door_words(&"barber").is_empty() or not (town.burglary.door_words(&"barber")[1] as String).contains("key"), "she has a key to everything")


func test_work_in_a_house_of_her_own() -> void:
	var world := await _open()
	var game := world.game
	world.day.hour = 20.0
	await _enter(&"noodles")
	await physics_frames(60)
	var book := game.town.book
	var plain := Shift.begin(&"noodles", game)
	var trade := _give(&"noodles")
	var own := Shift.begin(&"noodles", game)
	check(own.round_.pay_rate > plain.round_.pay_rate, "her own house pays no better")
	book.add(&"shifts_noodles", 20)
	var best := Shift.begin(&"noodles", game)
	check(is_equal_approx(best.round_.pay_rate, ShiftRound.GRADES[-1][2]), "more than the best earn")
	for one: Shift in [plain, own, best]:
		one.free()
	book.add(&"shifts_noodles", -20)
	await work_a_shift(&"noodles", 480)  # her own house pays 1.2 times as much
	check(trade.going_on().any(func(one: Dictionary) -> bool: return one.words == "You lent a hand"), "nobody noticed that she helped")
