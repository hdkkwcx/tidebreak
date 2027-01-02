extends SkelmarCase
## Trade over the bridge: the prices, a stand-in who lives by them for sixty days, the load in the boot and what becomes of it.

const LEG := 5050.0  # metres of road from one counter to the other
const PACE := 15.0  # metres a second with lights, tolls and other people
const DEALING := 35.0  # seconds at a counter
const LEGS := 3  # a day: the market shuts at half past two


func _profile(money := 100000) -> Profile:
	var out := Profile.new()
	out.money = money
	return out


func _minutes() -> float:
	return (LEG / PACE + DEALING) / 60.0


## Sixty days of driving to and fro with this car. Returns marks a real minute, the tolls paid.
func _trade(type: StringName, sensible: bool, rng: RandomNumberGenerator) -> float:
	var profile := _profile()
	var rules := Freight.of(profile)
	var began := profile.money
	var minutes := 0.0
	for day in range(0, 60):
		profile.day = day
		for leg in LEGS:
			var side := Market.SIDES[leg % 2]
			var other := Market.across(side)
			var load_id := 0
			if sensible:  # reads the board, and fills the boot crate by crate with what brings most over there
				var gain := 0
				var picked := {}
				for crate in Market.boot(type):
					var best := &""
					var most := 2
					for good in Market.sold_at(side):
						if Market.GOODS[good].has("unstamped") and Market.checks(day) != Vector2.ZERO:
							continue
						var brings := Market.pays(good, other, day, day, rules.sold_today(good, other) + picked.get(good, 0)) - Market.price(good, side, day)
						if brings > most:
							most = brings
							best = good
					if best == &"":
						break
					gain += most
					picked[best] = picked.get(best, 0) + 1
				if gain < BridgeGates.TOLL and leg == LEGS - 1:
					continue
				for good: StringName in picked:
					load_id = rules.buy(load_id, type, good, side, picked[good])
			else:  # whatever is on the counter, until the boot is full
				var good: StringName = Market.sold_at(side)[rng.randi() % 3]
				load_id = rules.buy(0, type, good, side, Market.boot(type))
				if Market.checks(day) != Vector2.ZERO and rng.randf() < 0.5:
					rules.seize(load_id)
			profile.money -= BridgeGates.TOLL
			minutes += _minutes()
			for good in rules.goods(load_id):
				rules.sell(load_id, good, other, rules.count(load_id, good))
	check(rules.loads().is_empty(), "%s: crates left over" % type)
	return (profile.money - began) / minutes


## What a race brings a minute, once its first prize has been halved, for somebody who wins every time.
func _races() -> float:
	var sum := 0.0
	var all := Races.RACES.keys() + SkelmarRaces.RACES.keys()
	for id: StringName in all:
		var race := Races.course(id)
		var metres: float = {&"quay_dash": 1798, &"exchange_blocks": 1888, &"high_road": 1190, &"ashworks_ring": 1632, &"long_way": 4883, &"skerries": 2607, &"old_runway": 3447, &"seven_bridges": 2270,
			&"low_water": 3712, &"night_timetable": 3735, &"graveyard_shift": 1938, &"both_shores": 5629, &"cold_side": 3519}[id]
		sum += (race.prizes[0] * 0.5 - race.fee) / (metres * race.laps / 24.0 / 60.0 + 1.2)
	return sum / all.size()


func test_a_stand_in_trades_for_sixty_days() -> void:
	var races := _races()
	print("trade: a leg takes %.1f minutes, the races bring %.0f marks a minute" % [_minutes(), races])
	var kinds: Array[StringName] = [&"sports", &"hatch", &"saloon", &"estate", &"pickup", &"van", &"lorry"]
	var got := {}
	for sensible in [false, true]:
		for type in kinds:
			var sum := 0.0
			for go in (1 if sensible else 12):
				var rng := RandomNumberGenerator.new()
				rng.seed = go * 37 + 5
				sum += _trade(type, sensible, rng) / (1.0 if sensible else 12.0)
			got[[type, sensible]] = sum
			print("trade: %s with a %s of %d crates, %.0f marks a minute" % ["sensible" if sensible else "careless", type, Market.boot(type), sum])
	var careless := 0.0
	for type in kinds:
		careless += got[[type, false]] / kinds.size()
	print("trade: careless over all these cars, %.0f marks a minute" % careless)
	check(careless < 20.0 and careless > -50.0, "careless trade brings %.0f a minute" % careless)
	for type: StringName in [&"van", &"lorry"]:
		check(got[[type, true]] >= 100.0 and got[[type, true]] <= 160.0, "sensible trade with a %s brings %.0f a minute" % [type, got[[type, true]]])
	for type in kinds:
		check(got[[type, true]] >= 80.0 and got[[type, true]] <= 160.0, "sensible trade with a %s brings %.0f a minute" % [type, got[[type, true]]])
		check(got[[type, true]] <= races * 2.0, "%s: %.0f a minute against %.0f for the races" % [type, got[[type, true]], races])
		check(got[[type, true]] > got[[type, false]], "%s: care does not pay" % type)


func test_prices_follow_the_day_alone() -> void:
	check(Market.GOODS.size() == 6, "%d goods" % Market.GOODS.size())
	var told := 0
	for day in range(0, 200):
		for good: StringName in Market.GOODS:
			for side in Market.SIDES:
				var now := Market.price(good, side, day)
				check(now == Market.price(good, side, day) and now > 0, "%s changes its mind" % good)
				var usual: int = Market.GOODS[good].near if Market.GOODS[good].home == side else Market.GOODS[good].far
				check(absf(now - Market.price(good, side, day + 1)) < usual * 0.16, "%s jumps on day %d" % [good, day])
		for one in Market.news(day):
			told += 1
			check((Market.swing(one[0], one[1], day) > 0.0) == one[2] and one[3] != "", "the news of day %d are wrong" % day)
		var hours := Market.checks(day)
		check(hours == Vector2.ZERO or Market.is_checked(day, hours.x + 0.1) and not Market.is_checked(day, hours.y + 0.1), "the hours of day %d" % day)
	check(told > 150, "only %d pieces of news in 200 days" % told)
	for type: StringName in CarSpec.IDS:
		check(Market.BOOTS.has(type), "nobody knows the boot of a %s" % type)
	check(Market.boot(&"supercar") < Market.boot(&"hatch") and Market.boot(&"hatch") < Market.boot(&"van") and Market.boot(&"van") < Market.boot(&"lorry"), "the boots are out of order")


func test_what_a_crate_brings() -> void:
	var profile := _profile(1000)
	profile.day = 4
	var rules := Freight.of(profile)
	check(rules.buy(0, &"hatch", &"brass", Market.SKELMAR, 1) == 0, "Skelmar sells brass")
	check(Freight.of(_profile()).buy(0, &"hatch", &"eels", Market.SKELMAR, Market.boot(&"hatch") + 1) == 0, "a hatch takes more than its boot holds")
	var many := rules.can_buy(0, &"lorry", &"eels", Market.SKELMAR)
	check(many * Market.price(&"eels", Market.SKELMAR, 4) <= 1000, "more than she can pay")
	var load_id := rules.buy(0, &"hatch", &"eels", Market.SKELMAR, 4)
	check(load_id > 0 and rules.count(load_id) == 4 and rules.can_buy(load_id, &"hatch", &"eels", Market.SKELMAR) <= 1, "the boot does not fill")
	# At home a crate brings less than it cost, so nothing is to be had by standing still.
	for good: StringName in Market.GOODS:
		check(Market.pays(good, Market.GOODS[good].home, 4, 4, 0) < Market.price(good, Market.GOODS[good].home, 4), "%s: money for nothing" % good)
	var fresh := rules.worth(load_id, &"eels", Market.MAREN, 1)
	var before := profile.money
	var one := rules.sell(load_id, &"eels", Market.MAREN, 1)
	check(one == fresh and profile.money == before + one, "paid %d, promised %d" % [one, fresh])
	check(rules.worth(load_id, &"eels", Market.MAREN, 1) < fresh, "the second is worth as much as the first")
	profile.day = 5
	check(rules.sold_today(&"eels", Market.MAREN) == 0, "the price remembers yesterday")
	check(rules.worth(load_id, &"eels", Market.MAREN, 1) < Market.pays(&"eels", Market.MAREN, 5, 5, 0), "eels do not age")
	check(rules.sell(load_id, &"eels", Market.MAREN, 9) == 0, "sells what she has not got")
	rules.sell(load_id, &"eels", Market.MAREN, 3)
	check(not rules.has(load_id), "an empty load is kept")


func _put_car(type: StringName, at: Vector3) -> Car:
	var car := Car.create(type)
	car.transform.origin = at + Vector3.UP * 0.4
	car.handbrake = true
	_world.game.add_child(car)
	return car


## A place on the road near a counter.
func _kerb(place: StringName) -> Vector3:
	var near := Course.nearest_on_road(_world.game.graph, _world.atlas.places[place].origin)
	var road := _world.game.graph.roads[near.road]
	return _world.game.graph.lane_transform(near.road, true, road.lanes - 1, near.along).origin


func test_over_the_counter_and_into_the_boot() -> void:
	await _open(10.0)
	_at(10.0, 4)
	var game := _world.game
	var town := game.town
	var hall := town.part(MarketHall) as MarketHall
	game.profile.money = 5000
	await _enter(&"market_hall")
	for one in _fixtures(&"market_hall"):
		check(_is_free(one.at) == "", "%s stands where she should" % _is_free(one.at))
	await _use(&"market_hall", "Read the price board")
	check(hall.screen.visible, "no board")
	await hall.screen.leave()
	await _use(&"market_hall", "Trade with Bettine")
	check(hall.screen.visible and hall.car_at(Market.SKELMAR) == null, "a car from nowhere")
	check(not hall.buy(Market.SKELMAR, &"eels", 1), "crates into no car")
	await hall.screen.leave()
	var kerb := _kerb(&"market_hall")
	var van := _put_car(&"van", kerb)
	van.paint = Color(0.2, 0.4, 0.5)
	await physics_frames(20)
	game.player.enter_car(van)
	await physics_frames(3)
	game.player.leave_car()
	await physics_frames(3)
	await _use(&"market_hall", "Trade with Bettine")
	check(hall.car_at(Market.SKELMAR) == van, "Bettine does not see the van, %.0f m away" % van.global_position.distance_to(_world.atlas.interiors[&"market_hall"].counter.origin))
	hall.screen._deal(&"eels", 6, true, 0)
	hall.screen._deal(&"honey", 2, true, 0)
	hall.screen._how_many(&"eels", false, 0)
	hall.screen._advise(0)
	await hall.screen.leave()
	await physics_frames(5)
	var rules := hall.freight()
	var load_id := MarketHall.load_of(van)
	check(rules.count(load_id) == 8, "%d crates in the van" % rules.count(load_id))
	# The phone knows.
	game.interface.phone.open()
	game.interface.phone.show_jobs()
	game.interface.phone.show_market()
	game.interface.phone.leave()
	await physics_frames(8)
	# Saved and loaded, it stands there again with everything in it, once.
	van.health = van.spec.health * 0.8
	var stood := van.global_position
	check(game.interface.save_game(), "cannot save")
	var again := Profile.restore(_path())
	check(Freight.of(again).count(load_id) == 8 and Freight.of(again).cars()[load_id].at.origin.distance_to(stood) < 1.0, "the load is not in the save")
	van.free()
	game.profile.town = again.town
	await physics_frames(60)
	var back := hall._loaded()
	check(back.size() == 1, "%d vans came back" % back.size())
	if back.size() == 1:
		check(back[0].spec.id == &"van" and back[0].paint == Color(0.2, 0.4, 0.5) and absf(back[0].health / back[0].spec.health - 0.8) < 0.02, "it is another van")
		check(back[0].global_position.distance_to(stood) < 2.0, "it stands %.1f m away" % back[0].global_position.distance_to(stood))
		check(hall.car_at(Market.SKELMAR) == back[0], "Bettine does not know it again")
		check(rules.count(MarketHall.load_of(back[0])) == 8, "%d crates came back" % rules.count(MarketHall.load_of(back[0])))
		# She goes far away, and it is cleared like any other car, until she comes again.
		var counter := game.player.global_transform
		game.player.place(counter.translated(Vector3(-240, 30, 0)))
		game.player.set_physics_process(false)
		await physics_frames(70)
		check(hall._loaded().is_empty() and rules.count(load_id) == 8, "it stands there with nobody near")
		game.player.set_physics_process(true)
		game.player.place(counter)
		await physics_frames(70)
		back = hall._loaded()
		check(back.size() == 1 and rules.count(load_id) == 8, "%d vans the second time" % back.size())
		# Into the garage and out again, and mended.
		var kept := CarShop.describe(back[0])
		game.profile.garage.append(kept)
		back[0].free()
		await physics_frames(60)
		check(hall._loaded().is_empty() and rules.count(load_id) == 8 and not hall.where(load_id).is_finite(), "the garage does not keep the crates")
		game.profile.garage.clear()
		var out := CarShop.bring_out(kept, Transform3D(Basis.IDENTITY, stood + Vector3.UP * 0.4), game)
		var shop := CarShop.new()
		shop.car = out
		shop.player = game.player
		shop._renew()
		await physics_frames(40)
		check(rules.count(MarketHall.load_of(shop.car)) == 8, "mended without the crates")
		# Burnt, and the crates with it.
		shop.car.wrecked = true
		await physics_frames(40)
		check(rules.loads().is_empty() and rules.cars().is_empty(), "crates out of a wreck")
	await _close()


func test_the_desk_in_the_ferry_terminal() -> void:
	await _open(10.0)
	_at(10.0, 5)
	var game := _world.game
	var hall := game.town.part(MarketHall) as MarketHall
	await _enter(&"ferry_terminal")
	await _use(&"ferry_terminal", "Trade with Corin Bray")
	check(hall.screen.visible, "nobody at the freight desk")
	await hall.screen.leave()
	var van := _put_car(&"van", _kerb(&"ferry_terminal"))
	game.profile.money = 4000
	hall._last = van
	check(hall.car_at(Market.MAREN) == van, "he does not see the van")
	check(hall.buy(Market.MAREN, &"lamp_oil", 3) and hall.buy(Market.MAREN, &"oranges", 2), "he sells nothing")
	var load_id := MarketHall.load_of(van)
	# The gate: nothing happens on other days, and oranges are nobody's business.
	hall.look_into(van)
	check(game.heat.level == 1 and hall.freight().count(load_id) == 2, "the lamp oil went through, heat %d" % game.heat.level)
	check(game.town.book.count(&"crime_contraband") == 1, "it is not written down")
	game.heat.clear()
	hall.look_into(van)
	check(game.heat.level == 0 and hall.freight().count(load_id) == 2, "wanted for oranges")
	# The real gate, at an hour when they look and at one when they do not.
	hall.buy(Market.MAREN, &"lamp_oil", 2)
	game.player.enter_car(van)
	for round_: Array in [[Market.checks(4).y + 1.0, 4], [Market.checks(4).x + 1.0, 2]]:
		_at(round_[0], 4)
		for x: float in [-6.0, 6.0]:
			van.global_position = Vector3(BridgeGates.PLAZA + x, 60.0, Crossing.WEST.z)
			van.reset_physics_interpolation()
			hall._watch_the_gate()
		check(hall.freight().count(load_id) == round_[1], "at %.0f there are %d crates" % [round_[0], hall.freight().count(load_id)])
		hall._side_of_gate = 0.0
	game.heat.clear()
	# An arrest leaves the rest.
	game.player.leave_car()
	van.global_position = _kerb(&"ferry_terminal") + Vector3.UP * 0.5
	hall.freight().loads()[load_id][&"lamp_oil"] = [[1, 4]]
	check(hall.on_arrest() == 1 and hall.freight().goods(load_id) == ([&"oranges"] as Array[StringName]), "an arrest leaves %s" % [hall.freight().goods(load_id)])
	# Jobs that play in the hall have it to themselves.
	game.director.start(&"shift_change")
	check(_world.keepers._is_shut(&"ferry_terminal"), "he sits among the watchmen")
	game.director.abandon()
	await _close()


func test_old_saves_have_no_crates() -> void:
	var old := _profile()
	old.town.erase(&"trade")
	var rules := Freight.of(old)
	check(rules.loads().is_empty() and rules.cars().is_empty() and rules.sold_today(&"eels", Market.MAREN) == 0, "an old save is not empty")
	check(not CarShop.describe(Car.create(&"hatch")).has("load"), "every car carries something")
