extends DeliveryCase
## The two that only the phone brings: 600 marks a call, on the road for as long as she needs them, and hers to keep never.

func _start() -> Game:
	save = "user://test_hire.save"
	_clean()
	_world = (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	var game: Game = _world.game
	game.director.save_path = save
	add_child(_world)
	game.population.max_cars = 0
	game.population.max_people = 0
	game.profile.money = 2000
	await physics_frames(30)
	return game


func _of(type: StringName) -> int:
	return get_tree().get_nodes_in_group("cars").filter(func(car: Car) -> bool: return car.spec.id == type and not car.is_queued_for_deletion()).size()


func test_both_are_driven_to_her_for_600() -> void:
	for type in CarSpec.ON_CALL:
		var game := await _start()
		var why := game.delivery.call_out(type)
		check(why == "" and game.profile.money == 1400, "%s: %s, %d marks" % [type, why, game.profile.money])
		check(game.delivery.call_out(type) != "" and game.profile.money == 1400, "%s: sent twice" % type)
		var car := game.delivery.coming
		var seconds := await _arrive(game)
		var away := car.global_position.distance_to(game.player.global_position)
		print("     %s after %.0f s, %.1f m from her" % [type, seconds, away])
		check(seconds < 75.0 and away < 35.0, "%s: %.0f s, %.1f m away" % [type, seconds, away])
		check(car.health > car.spec.health * 0.98, "%s was knocked about on the way" % type)
		var crimes := [0]
		var count := func(_kind: StringName, _at: Vector3, _severity: float) -> void: crimes[0] += 1
		Events.crime_committed.connect(count)
		game.player.enter_car(car)
		Events.crime_committed.disconnect(count)
		check(crimes[0] == 0, "%s counted as theft" % type)
		check(game.profile.garage.is_empty(), "%s got a bay in the garage" % type)
		game.player.leave_car()
		check(game.delivery.call_out(type) != "" and game.profile.money == 1400, "%s: a second one beside the first" % type)
		await _end()


func test_refusals_cost_nothing() -> void:
	var game := await _start()
	game.heat.raise_to(2, game.player.global_position)
	check(game.delivery.call_out(&"supercar") != "", "came while she was wanted")
	game.heat.clear()
	game.profile.money = 599
	check(game.delivery.call_out(&"supercar") != "", "came for 599")
	game.profile.money = 600
	check(game.delivery.call_out(&"sports") != "", "sent a car they do not have")
	check(game.profile.money == 600 and _of(&"supercar") == 0, "charged for nothing")
	check(game.delivery.call_out(&"supercar") == "" and game.profile.money == 0, "refused for 600: " + game.delivery.refusal(600))
	await _end()


## Going away and a crash on the road pay it back. Afterwards nothing does, and the next call costs the same again.
func test_money_back_and_paid_anew() -> void:
	var game := await _start()
	game.delivery.call_out(&"rocket_truck")
	await physics_frames(TICKS)
	var spot := game.player.global_transform
	game.player.place(Transform3D(Basis.IDENTITY, Vector3(-300, 0.2, -300)))
	await physics_frames(TICKS)
	check(game.profile.money == 2000 and _of(&"rocket_truck") == 0, "left: %d marks" % game.profile.money)
	game.player.place(spot)
	await physics_frames(20)
	check(game.delivery.call_out(&"rocket_truck") == "", "refused after that: " + game.delivery.refusal(600))
	await physics_frames(TICKS)
	game.delivery.coming.damage.explode()
	await physics_frames(TICKS)
	check(game.profile.money == 2000 and not game.delivery.is_busy(), "crashed on the way: %d marks" % game.profile.money)
	check(game.delivery.call_out(&"supercar") == "", "refused the other one: " + game.delivery.refusal(600))
	var car := game.delivery.coming
	await physics_frames(10)
	game.player.enter_car(car)
	game.player.leave_car()
	car.linear_velocity = Vector3.ZERO
	game.player.place(Transform3D(Basis.IDENTITY, car.global_position + Vector3(260, 0.2, 0)))
	await physics_frames(TICKS)
	check(_of(&"supercar") == 0 and game.profile.garage.is_empty() and game.profile.money == 1400, "left behind: %d about, %d marks" % [_of(&"supercar"), game.profile.money])
	game.player.place(spot)
	await physics_frames(20)
	check(game.delivery.call_out(&"supercar") == "" and game.profile.money == 800, "the second call: %d marks" % game.profile.money)
	car = game.delivery.coming
	game.player.enter_car(car)
	game.player.leave_car()
	car.damage.explode()
	await physics_frames(TICKS)
	check(game.profile.money == 800 and game.delivery.hired(&"supercar") == null, "a wreck was paid back")
	await _end()


func test_the_garage_mends_but_never_keeps_one() -> void:
	var game := await _start()
	game.delivery.call_out(&"rocket_truck")
	game.player.enter_car(game.delivery.coming)
	var truck := game.player.car
	truck.health = truck.spec.health * 0.5
	var shop := game.interface.make_shop(&"garage") as CarShop
	game.profile.money = 50000
	check(shop.car == truck and shop.item(&"store").state == &"none", "can be left at the garage")
	check(not shop.buy(&"store") and game.profile.garage.is_empty(), "was left at the garage")
	check(shop.buy(&"repair") and shop.car.health == shop.car.spec.health, "is not mended")
	check(game.delivery.hired(&"rocket_truck") == shop.car, "mending it made it hers")
	check(shop.buy(&"pitch"), "is not painted")
	await _end()


## A job saved with her in a hired car brings that car back, still hired; an ordinary save does not.
func test_saves_keep_it_hired() -> void:
	var game := await _start()
	game.delivery.call_out(&"supercar")
	game.player.enter_car(game.delivery.coming)
	game.director.start(&"slack_water")
	var loaded := Profile.restore(save)
	check(loaded.garage.is_empty() and loaded.job.car.get("hired", false), "saved as %s" % loaded.job.car)
	await _end()
	game = await _start()
	game.profile = loaded
	check(game.director.resume(), "the job was not taken up")
	await physics_frames(4)
	check(_of(&"supercar") == 1 and game.player.car != null and game.delivery.hired(&"supercar") == game.player.car, "came back twice, or as her own")
	check((game.interface.make_shop(&"garage") as CarShop).item(&"store").state == &"none", "can be kept after loading")
	game.director.abandon()
	await _end()


func test_the_phone_calls_one() -> void:
	var game := await _start()
	var phone := game.interface.phone
	phone.open()
	phone.show_specials()
	await get_tree().process_frame
	var row := get_viewport().gui_get_focus_owner() as ShopRow
	check(row != null and row.entry.price == 600 and row.entry.state == &"buy", "nothing to call")
	row.pressed.emit()
	await physics_frames(8)
	check(not phone.visible and game.delivery.is_busy() and game.profile.money == 1400, "the phone called nobody")
	await _end()


## Never in the traffic, at the kerb, in a side job or among the rivals.
func test_nobody_else_drives_one() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 600
	for mix: StringName in [&"town", &"docks", &"farm", &"city"]:
		for type in CarSpec.ON_CALL:
			check(CarSpec.weight(type, mix) == 0.0, "%s has a chance in the %s" % [type, mix])
		for i in 5000:
			var drawn := CarSpec.random(dice, mix).id
			if CarSpec.ON_CALL.has(drawn):
				check(false, "%s drawn in the %s" % [drawn, mix])
				break
	for races: Dictionary in [Races.RACES, SkelmarRaces.RACES, SollenRaces.RACES]:
		for id: StringName in races:
			for rival: StringName in races[id].rivals:
				check(not CarSpec.ON_CALL.has(rival), "%s drives in %s" % [rival, id])
	for file: String in ["res://src/missions/side_jobs.gd", "res://src/missions/story.gd", "res://src/missions/story_two.gd", "res://src/missions/story_three.gd", "res://src/world/landfall_sites.gd", "res://src/world/port_maren.gd"]:
		var text := FileAccess.get_file_as_string(file)
		for type in CarSpec.ON_CALL:
			check(not text.contains(type), "%s puts a %s on the road" % [file, type])
