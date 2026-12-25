extends DeliveryCase
## Cars from the garage driven to Ines: what it costs, when it is refused, how it arrives, and that no car is ever lost or doubled.

func _start() -> Game:
	save = "user://test_delivery.save"
	_clean()
	_world = (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	var game: Game = _world.game
	game.director.save_path = save
	add_child(_world)
	game.population.max_cars = 0
	game.population.max_people = 0
	game.profile.money = 500
	await physics_frames(30)
	return game


func _of(type: StringName) -> int:
	return get_tree().get_nodes_in_group("cars").filter(func(car: Car) -> bool: return car.spec.id == type and not car.is_queued_for_deletion()).size()


func test_a_car_is_paid_for_driven_over_and_hers() -> void:
	var game := await _start()
	var kept := _keep(game, &"coupe", 0.6)
	check(game.delivery.order(kept) == "", "refused: " + game.delivery.refusal())
	check(game.profile.money == 470, "money %d" % game.profile.money)
	var car := game.delivery.coming
	check(car.global_position.distance_to(game.player.global_position) > 50.0, "appeared beside her")
	check(Occupant.of(car) != null and car.engine_on, "nobody is driving")
	check(game.delivery.order(kept) != "" and game.profile.money == 470, "sent twice")
	var hits := [0]
	car.impact.connect(func(_strength: float, _at: Vector3) -> void: hits[0] += 1)
	var seconds := await _arrive(game)
	var away := car.global_position.distance_to(game.player.global_position)
	print("     arrived after %.0f s, %.1f m from her" % [seconds, away])
	check(seconds < 60.0 and away < 30.0, "%.0f s, %.1f m away" % [seconds, away])
	check(hits[0] == 0, "hit something %d times" % hits[0])
	check(Occupant.of(car) == null and not car.engine_on and absf(car.speed) < 0.5, "not handed over")
	check(game.population.people.size() == 1 and game.population.people[0].mood != Pedestrian.Mood.FLEE, "the mechanic did not walk away")
	check(car.paint == kept.paint and is_equal_approx(car.health, car.spec.health * 0.6) and car.grip > car.spec.grip * 1.1, "not the car she left")
	var crimes := [0]
	var count := func(_kind: StringName, _at: Vector3, _severity: float) -> void: crimes[0] += 1
	Events.crime_committed.connect(count)
	game.player.enter_car(car)
	check(crimes[0] == 0 and game.delivery.coming == null, "counted as theft")
	Events.crime_committed.disconnect(count)
	await _end()


func test_getting_in_early_is_no_theft() -> void:
	var game := await _start()
	game.delivery.order(_keep(game, &"coupe"))
	var car := game.delivery.coming
	await physics_frames(TICKS * 3)
	var crimes := [0]
	var count := func(_kind: StringName, _at: Vector3, _severity: float) -> void: crimes[0] += 1
	Events.crime_committed.connect(count)
	game.player.enter_car(car)
	await physics_frames(10)
	Events.crime_committed.disconnect(count)
	check(crimes[0] == 0, "counted as theft")
	check(Occupant.of(car) == null and not game.delivery.is_busy() and car.driver == game.player, "the mechanic is still driving")
	check(game.population.people.size() == 1 and game.population.people[0].mood != Pedestrian.Mood.FLEE, "the mechanic ran")
	await _end()


func test_refusals_cost_nothing() -> void:
	var game := await _start()
	var kept := _keep(game, &"coupe")
	game.heat.raise_to(2, game.player.global_position)
	check(game.delivery.order(kept) != "", "came while she was wanted")
	game.heat.clear()
	game.profile.money = 29
	check(game.delivery.order(kept) != "" and game.profile.money == 29, "came on credit")
	game.profile.money = 100
	var ride := game.player.nearest_car()
	game.player.enter_car(ride)
	check(game.delivery.order(kept) != "", "came while she was driving")
	game.player.leave_car()
	var spot := game.player.global_transform
	game.player.place(Transform3D(Basis.IDENTITY, Vector3(300, 0.2, 300)))
	check(game.delivery.order(kept) != "", "came where there is no road")
	game.player.place(spot)
	check(game.profile.money == 100 and not kept.get("out", false) and _of(&"coupe") == 0, "charged for nothing")
	game.director.start(&"slack_water")
	check(game.delivery.order(kept) == "", "refused during a job")
	game.director.abandon()
	await _end()


func test_a_car_left_behind_goes_back_with_its_damage() -> void:
	var game := await _start()
	var kept := _keep(game, &"coupe")
	game.delivery.order(kept)
	var car := game.delivery.coming
	await physics_frames(10)
	game.player.enter_car(car)
	car.health = car.spec.health * 0.4
	game.player.leave_car()
	check(kept.out and game.profile.garage.size() == 1, "its bay was given away")
	car.linear_velocity = Vector3.ZERO
	game.player.place(Transform3D(Basis.IDENTITY, car.global_position + Vector3(260, 0.2, 0)))
	await physics_frames(TICKS)
	check(_of(&"coupe") == 0 and not kept.out and is_equal_approx(kept.health, 0.4), "%d on the streets, %s" % [_of(&"coupe"), kept])
	await _end()


func test_going_away_or_a_crash_gives_the_money_back() -> void:
	var game := await _start()
	var kept := _keep(game, &"coupe", 0.8)
	game.delivery.order(kept)
	await physics_frames(TICKS)
	var spot := game.player.global_transform
	game.player.place(Transform3D(Basis.IDENTITY, Vector3(-300, 0.2, -300)))
	await physics_frames(TICKS)
	check(game.profile.money == 500 and not kept.out and _of(&"coupe") == 0, "left: %d marks, %s" % [game.profile.money, kept])
	game.player.place(spot)
	await physics_frames(20)
	check(game.delivery.order(kept) == "", "refused the second time: " + game.delivery.refusal())
	await physics_frames(TICKS)
	game.delivery.coming.damage.explode()
	await physics_frames(TICKS)
	check(game.profile.money == 500 and not kept.out and game.profile.garage.size() == 1 and is_equal_approx(kept.health, 0.8), "crashed: %d marks, %s" % [game.profile.money, kept])
	check(not game.delivery.is_busy(), "still waiting for a wreck")
	# Once it is hers to drive, a wreck is a wreck.
	check(game.delivery.order(kept) == "", "refused the third time: " + game.delivery.refusal())
	var car := game.delivery.coming
	game.player.enter_car(car)
	game.player.leave_car()
	car.damage.explode()
	await physics_frames(TICKS)
	check(game.profile.garage.is_empty() and game.profile.money == 470, "a wreck kept its bay")
	await _end()


func test_a_held_up_car_still_comes() -> void:
	var game := await _start()
	game.delivery.order(_keep(game, &"coupe"))
	var car := game.delivery.coming
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(12, 4, 12)
	wall.add_child(shape)
	wall.collision_layer = 1 << 3
	wall.position = car.global_position - car.global_basis.z * 24.0
	_world.add_child(wall)
	var seconds := await _arrive(game, 150)
	var away := car.global_position.distance_to(game.player.global_position)
	print("     arrived after %.0f s, %.1f m from her" % [seconds, away])
	check(seconds < 70.0 and away < CarDelivery.CLOSE_ENOUGH and game.profile.money == 470, "%.0f s, %.1f m away, %d marks" % [seconds, away, game.profile.money])
	await _end()


func test_saves_and_the_garage_never_double_a_car() -> void:
	var game := await _start()
	var kept := _keep(game, &"coupe")
	for type: StringName in [&"hatch", &"van", &"pickup"]:
		_keep(game, type)
	game.delivery.order(kept)
	var car := game.delivery.coming
	game.player.enter_car(car)
	car.health = car.spec.health * 0.5
	game.interface.save_game()
	var loaded := Profile.restore(save)
	check(loaded.garage.size() == 4 and not loaded.garage[0].has("out") and is_equal_approx(loaded.garage[0].health, 0.5), "saved as %s" % loaded.garage[0])
	# Repaired, then left at the works: a full garage still has its own bay free.
	var shop := game.interface.make_shop(&"garage") as CarShop
	game.profile.money = 50000
	check(shop.item(&"take_0").state == &"none", "a car that is out can be taken out")
	check(shop.buy(&"repair") and shop.car != car and is_same(CarDelivery.bay_of(shop.car), kept), "repairing it lost its bay")
	check(shop.buy(&"store") and game.profile.garage.size() == 4 and not kept.out and is_equal_approx(kept.health, 1.0), "stored as %s" % [game.profile.garage])
	await physics_frames(4)
	check(_of(&"coupe") == 0, "%d left on the streets" % _of(&"coupe"))
	# A job's checkpoint remembers the car she drove; it must come out of its bay, not beside it.
	game.player.leave_car() if game.player.car else null
	check(game.delivery.order(kept) == "", "refused: " + game.delivery.refusal())
	game.player.enter_car(game.delivery.coming)
	game.director.start(&"slack_water")
	check(game.profile.job.get("car", {}).get("bay", 0) == kept.id, "the checkpoint does not know whose car it is")
	loaded = Profile.restore(save)
	await _end()
	game = await _start()
	game.profile = loaded
	check(game.director.resume(), "the job was not taken up")
	await physics_frames(4)
	check(_of(&"coupe") == 1 and game.player.car != null and is_same(CarDelivery.bay_of(game.player.car), game.profile.garage[0]) and game.profile.garage[0].out, "came back twice, or without its bay")
	game.director.abandon()
	await _end()


func test_the_phone_sends_a_car() -> void:
	var game := await _start()
	var phone := game.interface.phone
	phone.open()
	phone.show_cars()
	await get_tree().process_frame
	check(get_viewport().gui_get_focus_owner() is Button, "nothing to press with no cars")
	_keep(game, &"coupe")
	phone.show_cars()
	await get_tree().process_frame
	var row := get_viewport().gui_get_focus_owner() as ShopRow
	check(row != null and row.entry.price == 30 and row.entry.state == &"buy", "no car to send for")
	row.pressed.emit()
	await physics_frames(8)
	check(not phone.visible and game.delivery.is_busy() and game.profile.money == 470, "the phone sent nothing")
	await _end()
