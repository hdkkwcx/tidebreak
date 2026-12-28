extends DealerCase
## The two motorcycles at Copperline Motors: always there, always new, bought, tried and handed in like the cars.


func test_both_kinds_in_every_week() -> void:
	for week in 200:
		var bikes := CarStock.bikes_of(week)
		check(bikes.size() == 2 and var_to_str(bikes) == var_to_str(CarStock.bikes_of(week)), "week %d is drawn differently each time" % week)
		for offer in bikes:
			var spec := CarSpec.named(offer.type)
			check(spec is BikeSpec and offer.new and offer.price == spec.price and CarStock.faults(offer).is_empty(), "week %d: a %s with faults" % [week, offer.type])
			check(spec.paints.has(offer.paint) and offer.slot >= CarStock.SLOTS.size(), "week %d: the %s in slot %d" % [week, offer.type, offer.slot])
			check(CarStock.worth({"type": offer.type, "paid": offer.price, "papers": true, "health": 1.0}) <= offer.price * CarStock.PAYS, "a profit on the %s" % offer.type)
	check(CarSpec.named(&"scooter").price < 6200 and CarSpec.named(&"road_bike").price < 31000, "a bike costs as much as a car")


func test_one_is_looked_over_and_bought() -> void:
	var game := await _noon()
	await _enter(PLACE)
	var offers := _dealer.on_offer()
	check(offers.size() == 6, "%d things on the floor" % offers.size())
	for slot: int in [4, 5]:
		check(_dealer._on_floor(slot), "no bike on spot %d" % slot)
	var spots := game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool:
		return one.place == PLACE and offers.slice(4).any(func(offer: Dictionary) -> bool: return CarSpec.named(offer.type).display_name in str(one.words.call())))
	check(spots.size() == 2, "%d bikes to look over" % spots.size())
	await _use(spots[0])
	await physics_frames(30)
	check(_dealer.screen.visible, "nothing is said about it")
	_dealer.screen.close()
	for offer in offers.slice(4):
		_free_garage()
		await physics_frames(5)
		var money := game.profile.money
		_dealer.buy(offer)
		await _settle()
		check(game.profile.garage.size() == 1 and game.profile.money == money - offer.price, "the %s was not sold" % offer.type)
		check(_dealer.is_sold(offer) and not _dealer._on_floor(offer.slot), "the %s stands there still" % offer.type)
		var kept: Dictionary = game.profile.garage[0]
		var bike := _dealer._out(kept) as Bike
		check(bike != null and not bike.fallen, "no %s at the kerb, or it lies there" % offer.type)
		if bike == null:
			continue
		game.player.enter_car(bike)
		await physics_frames(60)
		check(game.heat.level == 0 and game.player.car == bike and not bike.fallen, "she cannot ride off on the %s" % offer.type)
		game.player.leave_car()
		await physics_frames(60)
		_dealer.trade(kept)
		check(game.profile.garage.is_empty() and game.profile.money > money - offer.price and game.profile.money < money, "handed in for %d" % (game.profile.money - money + offer.price))


func test_one_is_tried_out() -> void:
	var game := await _noon(1000)
	var offer: Dictionary = _dealer.on_offer()[4 if _dealer.is_sold(_dealer.on_offer()[5]) else 5]
	if _dealer.is_sold(offer):
		_dealer._page().erase("sold")
	_dealer.try_out(offer)
	await _settle()
	var trial := _dealer.trial
	check(trial != null and game.player.car == trial.car and trial.car is Bike and CarShop.is_lent(trial.car), "she is not in the saddle")
	if trial == null:
		return
	game.player.leave_car()
	await _settle()
	check(_dealer.trial == null and _dealer.owes() == 0 and game.profile.money == 1000, "bringing it back cost %d" % (1000 - game.profile.money))
	check(_dealer._on_floor(offer.slot), "it is not back on the floor")


func test_what_a_bike_is_no_use_for() -> void:
	var game := await _noon()
	var bike := Car.create(&"road_bike") as Bike
	game.population.add_child(bike)
	bike.global_transform = game.player.global_transform.translated(Vector3.UP * 0.3)
	game.player.enter_car(bike)
	await physics_frames(5)
	check(not (game.town.part(MarketHall) as MarketHall)._can_carry(bike), "crates of coffee go on a bike")
	for id in Races.RACES:
		if not Races.course(id).get("boat", false):
			check("two wheels" in game.races.refusal(id), "%s: %s" % [id, game.races.refusal(id)])
	game.player.leave_car()
	bike.queue_free()
