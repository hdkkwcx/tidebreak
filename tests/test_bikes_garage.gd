extends DeliveryCase
## Ines owns a motorcycle: the garage, what is done to it there, the phone, the driver who brings it, and a save.

const TYPES: Array[StringName] = [&"scooter", &"road_bike"]
const SAVE := "user://test_bikes_garage_shop.save"


func _start() -> Game:
	save = "user://test_bikes_garage.save"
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


func _shop(type: StringName) -> CarShop:
	var floor_ := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = WorldBoundaryShape3D.new()
	floor_.add_child(collider)
	add_child(floor_)
	var shop := CarShop.new()
	shop.profile = Profile.new()
	shop.profile.money = 90000
	shop.player = Player.new()
	add_child(shop.player)
	shop.car = Car.create(type)
	add_child(shop.car)
	shop.car.position = Vector3(3, 0.05, 0)
	await physics_frames(60)
	return shop


func test_the_garage_does_for_a_bike_what_it_can() -> void:
	for type in TYPES:
		var shop := await _shop(type)
		var offered := shop.items().map(func(item: Dictionary) -> StringName: return item.id)
		for id: StringName in [&"repair", &"store", &"engine_1", &"slick"]:
			check(offered.has(id), "%s: no %s among %s" % [type, id, offered])
		check(not offered.has(&"brakes_1"), "%s: stronger brakes are sold, which two tyres cannot use" % type)
		check(not "anels" in shop.item(&"repair").detail, "%s: %s" % [type, shop.item(&"repair").detail])
		for id: StringName in [&"engine_1", &"engine_2", &"cobble"]:
			check(shop.buy(id), "%s: %s was not sold" % [type, id])
		check(is_equal_approx(shop.car.engine_power, shop.car.spec.engine_power * 1.15), "%s: the engine gained nothing" % type)
		check(shop.car.grip > shop.car.spec.grip * 1.01, "%s: the tyres hold no better" % type)
		check(shop.buy(&"store") and shop.profile.garage.size() == 1, "%s: not stored" % type)
		check(shop.kept_title() == "Your cars and bikes", "the list is called %s" % shop.kept_title())
		check(shop.profile.save(SAVE) == OK, "not saved")
		shop.profile = Profile.restore(SAVE)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
		check(shop.buy(&"take_0") and shop.car is Bike and shop.car.spec.id == type, "%s: not there after loading" % type)
		check(is_equal_approx(shop.car.engine_power, shop.car.spec.engine_power * 1.15), "%s: the engine is plain again" % type)
		await physics_frames(60)
		check(not (shop.car as Bike).fallen, "%s: fell over in front of the garage" % type)
		shop.car.queue_free()
		shop.player.queue_free()
		await physics_frames(2)


func test_one_that_lies_there_is_mended_standing() -> void:
	var shop := await _shop(&"scooter")
	var bike := shop.car as Bike
	bike._fall()
	await physics_frames(240)
	check(bike.fallen and bike.global_basis.y.y < 0.5, "it does not lie")
	bike.take_damage(DamageInfo.make(100.0, &"blunt", bike.global_position, Vector3.FORWARD))
	check(shop.buy(&"repair"), "not repaired")
	await physics_frames(240)
	var next := shop.car as Bike
	check(next != bike and not next.fallen and next.global_basis.y.y > 0.9, "the new one lies there too")
	check(next.health == next.spec.health, "not mended")
	next.queue_free()
	shop.player.queue_free()


func test_a_bike_is_ridden_to_her() -> void:
	var game := await _start()
	for type in TYPES:
		game.profile.money = 500
		var kept := _keep(game, type, 0.8)
		check(game.delivery.order(kept) == "", "refused: " + game.delivery.refusal())
		var bike := game.delivery.coming as Bike
		check(bike != null and Occupant.of(bike) != null, "%s: nobody rides it" % type)
		check(Occupant.of(bike)._helmet != null, "%s: no helmet" % type)
		var hits := [0]
		bike.impact.connect(func(_strength: float, _at: Vector3) -> void: hits[0] += 1)
		var most := [0.0, 0.0]
		var seconds := INF
		for i in 90 * 24:
			await physics_frames(5)
			var driver := game.delivery._valet
			if not game.delivery.is_busy():
				seconds = i / 24.0
				break
			most[0] = maxf(most[0], driver.off_line)
			most[1] = maxf(most[1], absf(bike.lean))
		var away := bike.global_position.distance_to(game.player.global_position)
		print("     %-10s %3.0f s, %.1f m away, at most %.1f m off its line and %.0f degrees over" % [type, seconds, away, most[0], rad_to_deg(most[1])])
		check(seconds < 75.0 and away < 30.0, "%s: %.0f s, %.1f m away" % [type, seconds, away])
		check(hits[0] == 0 and not bike.fallen, "%s: hit %d things on the way" % [type, hits[0]])
		check(most[0] < 1.6, "%s: %.1f m off its line" % [type, most[0]])
		await physics_frames(120)
		check(not bike.fallen and Occupant.of(bike) == null and not bike.engine_on, "%s: not handed over standing" % type)
		var crimes := [0]
		var count := func(_kind: StringName, _at: Vector3, _severity: float) -> void: crimes[0] += 1
		Events.crime_committed.connect(count)
		game.player.enter_car(bike)
		check(crimes[0] == 0 and game.delivery.coming == null, "%s: counted as theft" % type)
		Events.crime_committed.disconnect(count)
		check("bike" in game.delivery.refusal(), "she is told: %s" % game.delivery.refusal())
		game.player.leave_car()
		await physics_frames(60)
		game.delivery._put_back(bike)
		check(not kept.out and kept.type == type, "%s: its bay is not in order" % type)
	await _end()


func test_a_driver_who_is_knocked_off() -> void:
	var game := await _start()
	var kept := _keep(game, &"scooter")
	check(game.delivery.order(kept) == "", "refused")
	var bike := game.delivery.coming as Bike
	await physics_frames(TICKS)
	bike._jolt = 20.0
	await physics_frames(TICKS)
	check(bike.fallen and not bike.engine_on and Occupant.of(bike) == null, "he sits there still")
	check(not game.delivery.is_busy() and game.profile.money == 500, "the money is gone")
	check(kept.out and game.profile.garage.size() == 1 and is_same(CarDelivery.bay_of(bike), kept), "the bike is lost")
	await physics_frames(TICKS * 8)
	check(game.population.people.size() == 1 and (game.population.people[0] as ThrownRider).is_up(), "he does not get up")
	game.player.enter_car(bike)
	await physics_frames(TICKS * 2)
	check(not bike.fallen and game.heat.level == 0, "she cannot pick up what is hers")
	await _end()


func test_a_passenger_sits_behind_her() -> void:
	var game := await _start()
	var bike := Car.create(&"road_bike") as Bike
	_world.add_child(bike)
	bike.global_transform = game.player.global_transform.translated(Vector3(2, 0.1, 0))
	await physics_frames(30)
	game.player.enter_car(bike)
	var guest := CharacterModel.create(CharacterModel.random_look(RandomNumberGenerator.new(), &"civilian"))
	game.add_child(guest)
	SideJobs.seat_beside(guest, bike)
	await physics_frames(30)
	var apart := bike.to_local(guest.global_position).z - bike.to_local(bike.seat_transform().origin).z
	check(guest.get_parent() == bike and apart > 0.25 and guest._helmet != null, "%.2f m behind her" % apart)
	SideJobs.seat_beside(guest, bike)
	check(guest.find_children("*", "DriverPose", true, false).size() == 1, "two hold on at once")
	await _end()
