extends DealerCase
## Copperline Motors: trying a car out, and what becomes of one with papers that is wrecked or put away.


func test_tried_and_brought_back() -> void:
	var game := await _noon(1000)
	var offer := _dealer.stock()[0]
	_dealer.try_out(offer)
	await _settle()
	var trial := _dealer.trial
	check(trial != null and game.player.car == trial.car, "she is not at the wheel")
	if trial == null:
		return
	check(game.profile.money == 1000 and trial.left > 170.0 and trial.left < 181.0, "a deposit, or %d s" % trial.left)
	check(CarShop.is_lent(trial.car) and not game.hud.shift.is_empty() and game.heat.level == 0, "nobody says that it is lent")
	check(_dealer.refusal(_dealer.stock()[1]) != "" and not _dealer._on_floor(0), "business as ever while it is out")
	# With no knock it costs nothing.
	var car := trial.car
	game.player.leave_car()
	await _settle()
	check(_dealer.trial == null and not is_instance_valid(car) and game.profile.money == 1000 and _dealer.owes() == 0, "bringing it back cost %d" % (1000 - game.profile.money))
	check(game.hud.shift.is_empty() and _dealer._on_floor(0) and not _dealer.is_sold(offer), "it is not back on the floor")
	# With one it costs what Coldwell would take, and what she has not got is written down.
	_dealer.try_out(offer)
	await _settle()
	trial = _dealer.trial
	trial.car.health = trial.car.spec.health * 0.5
	var due := trial.charge()
	check(absi(due - int(offer.price * 0.06)) <= 10, "half its health costs %d" % due)
	await physics_frames(3)
	game.interface.save_game()
	var back := Profile.restore(game.director.save_path)
	check(back.garage.is_empty() and back.town[&"dealer"].trial == due, "the save knows nothing of the car that is out")
	game.player.leave_car()
	await _settle()
	check(game.profile.money == maxi(1000 - due, 0) and _dealer.owes() == maxi(due - 1000, 0), "%d marks left, %d owed of %d" % [game.profile.money, _dealer.owes(), due])
	if _dealer.owes() > 0:
		check("owe" in _dealer.refusal(offer), "she sells to a debtor")
		game.profile.money = _dealer.owes()
		_dealer.settle()
	check(_dealer.owes() == 0 and game.profile.money == 0 or due <= 1000, "the debt cannot be settled")
	# Quitting with the car out does not get out of paying.
	var mine := game.profile
	game.profile = back
	check(_dealer.owes() == due and _dealer.owes() == due, "after loading she owes %d of %d" % [_dealer.owes(), due])
	game.profile = mine


func test_not_brought_back() -> void:
	var game := await _noon(1000)
	var offer := _dealer.stock()[1]
	game.town.book.grow(&"lotte", 12)
	var warmth := game.town.book.warmth(&"lotte")
	_dealer.try_out(offer)
	await _settle()
	var trial := _dealer.trial
	var car := trial.car
	trial.kerb += Vector3(0, 0, 400)  # as if she had driven that far
	trial.left = 0.05
	await _settle()
	check(_dealer.trial == null and game.heat.level > 0, "nobody rang the constables")
	check(is_instance_valid(car) and not CarShop.is_lent(car) and game.population.cars.has(car) and game.player.car == car, "the car is gone from under her")
	check(_dealer.owes() == int(offer.price * TryOut.WRECKED) and _dealer.is_sold(offer), "she owes %d" % _dealer.owes())
	check(game.town.book.warmth(&"lotte") < warmth, "Lotte does not mind")
	check(game.profile.garage.is_empty() and CarStock.worth(CarShop.describe(car)) == 0, "a stolen car has papers")
	game.heat.clear()
	# No garage takes it in, and the constables hear of it again while she drives it.
	var shop := CarShop.new()
	shop.profile = game.profile
	shop.player = game.player
	shop.car = car
	check(not shop.buy(&"store") and game.profile.garage.is_empty() and "Lotte" in shop.item(&"store").detail, "the garage keeps it for her")
	check(shop.item(&"repair").is_empty(), "the garage works on it")
	_dealer.reclaim._driven = Reclaim.KNOWN
	await physics_frames(3)
	check(game.heat.level > 0, "nobody looks for it any more")
	game.heat.clear()
	# Left somewhere, it is fetched, but not before her eyes.
	game.player.leave_car()
	_dealer.reclaim.kerb += Vector3(0, 0, 400)
	game.player.rig.yaw = atan2(-(car.global_position - game.player.global_position).x, -(car.global_position - game.player.global_position).z)
	await physics_frames(int(Reclaim.AFTER * 120.0) + 60)
	check(is_instance_valid(car), "it vanishes before her eyes")
	game.player.place(_door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -80)))
	await physics_frames(60)
	check(not is_instance_valid(car) and not is_instance_valid(_dealer.reclaim), "she keeps it")
	check(_dealer.owes() == int(offer.price * TryOut.WRECKED) and game.profile.garage.is_empty(), "fetched, she owes %d" % _dealer.owes())


func test_brought_back_late() -> void:
	var game := await _noon(1000)
	var offer := _dealer.stock()[1]
	_dealer.try_out(offer)
	await _settle()
	var car := _dealer.trial.car
	_dealer.trial.kerb += Vector3(0, 0, 400)
	_dealer.trial.left = 0.05
	await _settle()
	check(_dealer.owes() > 0 and _dealer.reclaim != null, "it is not late")
	game.interface.save_game()
	check(Profile.restore(game.director.save_path).garage.is_empty() and game.director._note_car().is_empty(), "a save keeps the car for her")
	_dealer.reclaim.kerb = car.global_position
	game.player.leave_car()
	await _settle()
	check(not is_instance_valid(car) and _dealer.owes() == 0 and game.profile.money == 1000, "late but whole it costs %d, and she owes %d" % [1000 - game.profile.money, _dealer.owes()])
	game.heat.clear()


func test_wrecked_on_trial() -> void:
	var game := await _noon(100000)
	var offer := _dealer.stock()[1]
	_dealer.try_out(offer)
	await _settle()
	var trial := _dealer.trial
	var car := trial.car
	trial.kerb += Vector3(0, 0, 400)
	game.player.leave_car()
	game.player.place(_door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 4)))
	await physics_frames(5)
	car.take_damage(DamageInfo.make(99999.0, &"blast", car.global_position, Vector3.UP))
	for i in 60:
		await physics_frames(30)
		if _dealer.trial == null:
			break
	await _settle()
	check(_dealer.trial == null and game.profile.money == 100000 - int(offer.price * TryOut.WRECKED), "a wreck cost %d of %d" % [100000 - game.profile.money, offer.price])
	check(_dealer.is_sold(offer), "she sells a car that has burnt")


func test_a_write_off_comes_back_for_a_tenth() -> void:
	var game := await _noon()
	_dealer.buy(_dealer.stock()[1])
	await _settle()
	var kept := game.profile.garage[0]
	var car := _dealer._out(kept)
	car.take_damage(DamageInfo.make(99999.0, &"blast", car.global_position, Vector3.UP))
	for i in 80:
		await physics_frames(30)
		if kept.get("wreck", false):
			break
	check(game.profile.garage.size() == 1 and kept.get("wreck", false) and not kept.out, "the garage has %s" % [game.profile.garage])
	check(game.delivery.order(kept) != "", "they drive a wreck to her")
	check(CarStock.worth(kept) == 0, "a wreck is worth %d" % CarStock.worth(kept))
	# On the telephone.
	var phone := game.interface.phone
	phone.open()
	phone.show_cars()
	var rows := phone.find_children("*", "ShopRow", true, false).filter(func(row: ShopRow) -> bool: return "write-off" in str(row.entry.detail) and not row.is_queued_for_deletion())
	check(rows.size() == 1, "%d write-offs in the phone" % rows.size())
	var money := game.profile.money
	if rows.size() == 1:
		phone._order(kept, rows[0])
	check(money - game.profile.money == int(snappedf(kept.paid * 0.1, 10.0)) and not kept.get("wreck", false) and kept.health == 1.0 and kept.papers, "rebuilding cost %d: %s" % [money - game.profile.money, kept])
	phone.close()
	# And at the garage, where a car taken out keeps its bay, so that putting it back does not make two of it.
	var shop := CarShop.new()
	shop.profile = game.profile
	shop.player = game.player
	shop.garage_at = _door
	shop.graph = game.graph
	kept.merge({"wreck": true, "health": 0.0}, true)
	money = game.profile.money
	check(shop.buy(&"take_0") and money - game.profile.money == CarDelivery.rebuild_price(kept) and not kept.get("wreck", false), "Coldwell does not build it up")
	check(shop.buy(&"take_0") and game.profile.garage.size() == 1 and kept.out and is_same(CarDelivery.bay_of(shop.car), kept), "taken out, it lost its bay")
	check(not shop.buy(&"take_0"), "taken out twice")
	check(shop.buy(&"store") and game.profile.garage.size() == 1 and not game.profile.garage[0].get("out", false) and game.profile.garage[0].papers and game.profile.garage[0].paid == kept.paid, "put away: %s" % [game.profile.garage])


func test_a_save_from_before() -> void:
	var game := await _noon()
	game.profile.town.erase(&"dealer")
	game.profile.garage.append({"type": &"coupe", "paint": Color.RED, "health": 0.4, "tyres": &"slick"})
	game.interface.save_game()
	var back := Profile.restore(game.director.save_path)
	game.profile = back
	check(_dealer.owes() == 0 and _dealer.tradable().is_empty() and not _dealer.is_sold(_dealer.stock()[0]), "an old save starts with debts or sales")
	check(CarShop.condition(back.garage[0]) == "40% sound, slicks" or "40% sound" in CarShop.condition(back.garage[0]), "%s" % CarShop.condition(back.garage[0]))
	check(back.garage.size() == 1 and game.delivery.refusal() == "", "an old car cannot be sent for: %s" % game.delivery.refusal())


## What was done to a car at the garage while it is out is kept by a save, a checkpoint and a race, and a car of Lotte's by none.
func test_tuning_goes_wherever_the_car_goes() -> void:
	var game := await _noon()
	_dealer.buy(_dealer.stock()[1])
	await _settle()
	var kept := game.profile.garage[0]
	var car := _dealer._out(kept)
	game.player.enter_car(car)
	var shop := CarShop.new()
	shop.profile = game.profile
	shop.player = game.player
	shop.car = car
	for id: StringName in [&"engine_1", &"engine_2", &"brakes_1", &"lamps_dusk", &"slick"]:
		check(shop.buy(id), "%s was not sold" % id)
	# A save puts it back in its bay as it is now.
	game.interface.save_game()
	var back := Profile.restore(game.director.save_path)
	check(back.garage.size() == 1, "%d cars in the save" % back.garage.size())
	_same_tuning(back.garage[0], "in a save")
	# A checkpoint, and the car wrecked after it.
	var note := game.director._note_car()
	check(note.has("bay"), "the checkpoint forgets whose car it is")
	game.player.leave_car()
	car.free()
	kept.merge({"wreck": true, "health": 0.0, "out": false}, true)
	var again := game.director._make_car(note)
	_same_tuning(CarShop.describe(again), "after a checkpoint")
	check(is_same(CarDelivery.bay_of(again), kept) and not kept.get("wreck", false) and again.health > again.spec.health * 0.9, "after a checkpoint it is a wreck, or a second one")
	# A race brings it to the line again.
	await physics_frames(5)
	game.races.line = game.races.line_of(&"quay_dash")
	game.races._ride = game.races._describe(again)
	again.free()
	_same_tuning(CarShop.describe(game.races._her_car()), "at the start of a race")
	# And one that is lent is noted nowhere.
	var lent := game.player.car
	lent.set_meta(&"on_duty", true)
	check(game.director._note_car().is_empty(), "a checkpoint keeps a car on loan")
	check(game.races.refusal(&"quay_dash") != "", "a car on loan may race")


func _same_tuning(kept: Dictionary, when: String) -> void:
	var now := Tuning.read(kept)
	check(now.engine == 2 and now.brakes == 1 and now.lamps == &"dusk" and kept.tyres == &"slick", "%s it is %s on %s" % [when, now, kept.tyres])
