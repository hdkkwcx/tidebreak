extends DealerCase
## Copperline Motors: the week's cars and what is wrong with them, buying, papers, and trading in.


## No game needed: only the rules.
func test_the_stock_of_five_hundred_weeks() -> void:
	var seen := {}
	for week in 500:
		var cars := CarStock.of_week(week)
		check(cars.size() == 4 and var_to_str(cars) == var_to_str(CarStock.of_week(week)), "week %d is drawn differently each time" % week)
		var types := {}
		for offer in cars:
			types[offer.type] = true
			seen[offer.type] = true
			var full := CarSpec.named(offer.type).price
			check(not CarSpec.ON_CALL.has(offer.type) and full >= 6200 and full <= 142000, "%s is for sale" % offer.type)
			if offer.new:
				check(offer.price == full and offer.health == 1.0 and offer.worn.is_empty() and CarStock.faults(offer).is_empty(), "a new %s with faults" % offer.type)
			else:
				check(CarStock.faults(offer).size() in [1, 2, 3], "%s has %d faults" % [offer.type, CarStock.faults(offer).size()])
				check(offer.price < full and offer.price >= full * CarStock.LEAST - 30, "a used %s costs %d of %d" % [offer.type, offer.price, full])
			# However she mends it, it cannot be handed in for more than it cost.
			check(CarStock.worth({"paid": offer.price, "papers": true, "health": 1.0}) <= offer.price * CarStock.PAYS, "a profit on the %s" % offer.type)
		check(types.size() == 4 and cars.filter(func(offer: Dictionary) -> bool: return offer.new).size() == 2, "week %d has %s" % [week, types.keys()])
	for never: StringName in [&"patrol", &"ambulance", &"fire_engine", &"school_bus", &"field_car", &"troop_lorry", &"armoured_car", &"supercar", &"rocket_truck", &"city_bus"]:
		check(not seen.has(never), "%s is for sale" % never)
	check(seen.has(&"farm_truck") and seen.has(&"sports") and seen.size() >= 9, "only ever %s" % [seen.keys()])
	check(CarStock.week_of(6) == 0 and CarStock.week_of(7) == 1, "a week is not seven days")


func test_the_room() -> void:
	await _noon()
	await walk_the_doors([PLACE])
	await try_the_fixtures([PLACE], 7)
	await _enter(PLACE)
	for slot in 4:
		check(_dealer._on_floor(slot), "no car on spot %d" % slot)
		if not _dealer._on_floor(slot):
			continue
		var stand := _dealer._shown[slot]
		check(stand is StaticBody3D and not stand.is_in_group("cars") and stand.get_child_count() > 2, "the car on spot %d can be driven off, or walked through" % slot)
	check(Burglary.LOCKS.get(PLACE, 0) == 2 and Burglary.TILLS[PLACE][4] == 140, "there is no lock or no till")
	var world := _world
	world.day.hour = 23.0
	await physics_frames(30)
	check(not world.keepers.is_open(PLACE), "it is open at night")
	check(_dealer._bonnet_words(0).is_empty(), "at night a bonnet offers a sale")


func test_buying_a_used_car() -> void:
	var game := await _noon()
	var offer := _dealer.stock()[2]
	check(not _dealer.has_looked(offer) and CarStock.faults(offer).size() > 0, "she knows its faults from the door")
	var spots := game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.place == PLACE and "bonnet" in str(one.words.call()))
	check(spots.size() == 2, "%d bonnets to look under" % spots.size())
	await _use(spots[0])
	await physics_frames(120 * 4)
	check(_dealer.has_looked(offer) and _dealer.screen.visible, "she looked and learned nothing")
	_dealer.screen.close()
	var cost := _dealer.price(offer)
	game.profile.money = cost - 1
	check(_dealer.refusal(offer) != "", "sold on credit")
	_dealer.buy(offer)
	check(game.profile.garage.is_empty() and game.profile.money == cost - 1, "bought without the money")
	game.profile.money = cost + 500
	_dealer.buy(offer)
	await _settle()
	check(game.profile.money == 500 and game.profile.garage.size() == 1, "%d marks left and %d cars" % [game.profile.money, game.profile.garage.size()])
	var kept := game.profile.garage[0]
	check(kept.papers and kept.paid == cost and kept.out, "the papers are wrong: %s" % kept)
	var car := _dealer._out(kept)
	check(car != null, "no car at the kerb")
	if car == null:
		return
	check(car.global_position.distance_to(_door.origin) < 45.0 and car.global_transform.basis.y.y > 0.95 and _door.affine_inverse().origin != Vector3.ZERO and (_door.affine_inverse() * car.global_position).z < 0.0, "it stands %.0f m off" % car.global_position.distance_to(_door.origin))
	check(Tuning.of(car).worn == offer.worn and absf(car.health / car.spec.health - offer.health) < 0.02, "it has other faults than she saw: %s, %.2f" % [Tuning.of(car), car.health / car.spec.health])
	if offer.worn.has(&"engine"):
		check(car.engine_power < car.spec.engine_power * 0.85, "the tired engine pulls like a new one")
	check(_dealer.is_sold(offer) and not _dealer._on_floor(2) and _dealer.refusal(offer) == "Sold.", "it is still for sale")
	# Saved, loaded, sold still, and the car back in its bay.
	game.interface.save_game()
	var back := Profile.restore(game.director.save_path)
	check(back.garage.size() == 1 and back.garage[0].papers and back.garage[0].paid == cost and not back.garage[0].get("out", false), "the save has %s" % [back.garage])
	var mine := game.profile
	game.profile = back
	check(_dealer.is_sold(offer) and _dealer.has_looked(offer), "after loading it is for sale again")
	game.profile = mine
	game.profile.day += 7
	check(not _dealer.is_sold(_dealer.stock()[2]), "next week's car is sold already")


func test_full_bays_and_other_reasons() -> void:
	var game := await _noon()
	var offer := _dealer.stock()[1]
	for i in CarShop.ROOM:
		game.profile.garage.append({"type": &"van", "paint": Color.RED, "health": 1.0, "tyres": &"harbour"})
	var money := game.profile.money
	check("bay" in _dealer.refusal(offer), "full bays: %s" % _dealer.refusal(offer))
	_dealer.screen.show_offer(offer)
	var said := ""
	for label: Label in _dealer.screen.find_children("*", "Label", true, false):
		said += label.text
	check("full" in said, "the paper does not say that the bays are full")
	_dealer.screen.close()
	await _dealer.buy(offer)
	check(game.profile.garage.size() == 4 and game.profile.money == money, "bought a fifth car")
	# What was in the garage before has no papers: nothing to hand in, and all the rest as ever.
	check(_dealer.tradable().is_empty() and CarStock.worth(game.profile.garage[0]) == 0, "a car without papers can be sold")
	game.profile.garage.clear()
	check(_dealer.refusal(offer) == "", "no reason, but: %s" % _dealer.refusal(offer))
	game.heat.report(&"car_theft", game.player.global_position, 3.0)
	check(_dealer.refusal(offer) != "" and _dealer.why_no_try(offer) != "", "she sells to a wanted woman")
	game.heat.clear()


func test_trading_in() -> void:
	var game := await _noon()
	var offer := _dealer.stock()[0]
	var start := game.profile.money
	_dealer.buy(offer)
	await _settle()
	var kept := game.profile.garage[0]
	var cost: int = kept.paid
	var car := _dealer._out(kept)
	car.global_position += Vector3(0, 0, 300)
	check(_dealer._why_no_trade(kept) != "", "handed in from across the town")
	car.global_position -= Vector3(0, 0, 300)
	car.health = car.spec.health * 0.6
	_dealer.trade(kept)
	await physics_frames(5)
	check(game.profile.garage.is_empty() and not is_instance_valid(car), "the car or its bay is still there")
	var got := game.profile.money - (start - cost)
	check(absi(got - int(cost * 0.3)) <= 10, "for one 60%% sound she gave %d of %d" % [got, cost])
	check(_dealer.is_sold(offer), "she sells it a second time in the same week")


## Every way round costs money: a loop that does not is a mint.
func test_no_way_round_makes_money() -> void:
	var game := await _noon()
	game.profile.money = 5000000
	while game.town.book.rank(&"lotte") < TownBook.CLOSE:  # at her best price
		game.town.book.grow(&"lotte", 5)
	for week in 12:
		for slot in 4:
			game.profile.day = week * 7
			var offer := _dealer.stock()[slot]
			var before := game.profile.money
			var cost := _dealer.price(offer)
			var kept := {"type": offer.type, "paint": offer.paint, "health": offer.health, "tyres": offer.tyres, "papers": true, "paid": cost}
			kept.merge(Tuning.read(offer))
			game.profile.money -= cost
			game.profile.garage.append(kept)
			match week % 3:
				1:  # wrecked and built up again first
					kept.merge({"wreck": true, "health": 0.0}, true)
					check(CarStock.worth(kept) == 0, "a wreck is worth %d" % CarStock.worth(kept))
					check(game.delivery.have_rebuilt(kept) == "" and kept.health == 1.0, "not rebuilt")
				2:  # every fault mended by herself, for nothing
					kept.merge({"health": 1.0, "worn": []}, true)
			_dealer.trade(kept)
			check(game.profile.garage.is_empty() and game.profile.money <= before - cost * 0.49, "week %d, %s: %d marks up" % [week, offer.type, game.profile.money - before + cost])


func test_a_friend_pays_less_and_a_close_one_sees_next_week() -> void:
	var game := await _noon()
	var offer := _dealer.stock()[0]
	var stranger := _dealer.price(offer)
	check(not _dealer.rows(&"lotte").any(func(row: Variant) -> bool: return "next week" in str(row)), "a stranger sees next week's cars")
	while game.town.book.rank(&"lotte") < TownBook.CLOSE:
		game.town.book.grow(&"lotte", 5)
	check(absf(_dealer.price(offer) / float(stranger) - 0.95) < 0.01, "a friend pays %d instead of %d" % [_dealer.price(offer), stranger])
	check(_dealer.rows(&"lotte").any(func(row: Variant) -> bool: return "next week" in str(row)), "a close friend does not see next week's cars")
	_dealer.screen.show_next()
	await get_tree().process_frame
	_dealer.screen.close()
	var next := _dealer.stock(1)[1]
	_dealer.buy(next)
	await _settle()
	check(game.profile.garage.size() == 1 and game.profile.garage[0].type == next.type, "next week's car was not sold")
	game.profile.day += 7
	check(_dealer.is_sold(_dealer.stock()[1]), "a week later it is for sale again")
