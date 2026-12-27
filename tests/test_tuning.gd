extends TestCase
## Tuning at Coldwell and Dray: what each step gives and costs, that a car keeps it wherever it keeps its paint and tyres,
## and that no step costs the road. The handling with everything fitted is in test_tuning_handling.

const SAVE := "user://test_tuning.save"


func _shop(type: StringName, money := 90000) -> CarShop:
	var shop := CarShop.new()
	shop.profile = Profile.new()
	shop.profile.money = money
	shop.player = Player.new()
	add_child(shop.player)
	shop.car = Car.create(type)
	add_child(shop.car)
	shop.car.position = Vector3(3, 1, 0)
	return shop


func test_steps_are_bought_in_order_and_do_what_they_say() -> void:
	var shop := _shop(&"saloon")
	var car := shop.car
	check(shop.item(&"engine_2").state == &"none" and not shop.buy(&"engine_2"), "the second step before the first")
	var money := shop.profile.money
	check(shop.buy(&"engine_1") and shop.profile.money == money - 1470, "the first step cost %d" % (money - shop.profile.money))
	check(is_equal_approx(car.engine_power, car.spec.engine_power * 1.08) and shop.item(&"engine_1").state == &"using", "8%% more is %.3f" % (car.engine_power / car.spec.engine_power))
	check(shop.buy(&"engine_2") and is_equal_approx(car.engine_power, car.spec.engine_power * 1.15), "15%% more is %.3f" % (car.engine_power / car.spec.engine_power))
	check(shop.buy(&"brakes_1") and is_equal_approx(car.brake_force, car.spec.brake_force * 1.1), "brakes, first step")
	check(shop.buy(&"brakes_2") and is_equal_approx(car.brake_force, car.spec.brake_force * 1.2) and is_equal_approx(car.bite, 1.2), "brakes, second step")
	check(shop.buy(&"lamps_fog") and car.lamps.tint == Tuning.LAMPS[&"fog"][1] and shop.item(&"lamps_fog").state == &"using", "the lamps stay plain")
	check(not shop.buy(&"engine_2") and not shop.buy(&"lamps_fog"), "sold twice")
	check(Tuning.LAMPS.size() == 5, "%d colours of lamps" % Tuning.LAMPS.size())
	var poor := _shop(&"saloon", 100)
	check(not poor.buy(&"engine_1") and poor.profile.money == 100 and is_equal_approx(poor.car.engine_power, poor.car.spec.engine_power), "tuned on credit")


func test_prices_follow_the_car() -> void:
	var sums: Array[int] = []
	for type: StringName in [&"farm_truck", &"saloon", &"sports"]:
		var shop := _shop(type)
		var sum := 0
		for id: StringName in [&"engine_1", &"engine_2", &"brakes_1", &"brakes_2"]:
			sum += shop.item(id).price
		var share := sum / float(shop.car.spec.price)
		check(share > 0.2 and share < 0.35, "%s: everything costs %.2f of the car" % [type, share])
		sums.append(sum)
	check(sums[0] < sums[1] and sums[1] < sums[2], "%s" % [sums])


func test_it_stays_through_repair_bay_and_save() -> void:
	var shop := _shop(&"coupe")
	for id: StringName in [&"engine_1", &"engine_2", &"brakes_1", &"lamps_sea", &"cobble"]:
		check(shop.buy(id), "%s was not sold" % id)
	shop.car.take_damage(DamageInfo.make(300.0, &"blunt", shop.car.global_position + Vector3.BACK * 2.0, Vector3.FORWARD))
	check(shop.buy(&"repair"), "not repaired")
	_expect(shop.car, "after a repair")
	check(shop.buy(&"store") and shop.profile.garage.size() == 1, "not stored")
	check(shop.profile.save(SAVE) == OK, "not saved")
	shop.profile = Profile.restore(SAVE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	check("engine +15%" in CarShop.condition(shop.profile.garage[0]), "the phone says %s" % CarShop.condition(shop.profile.garage[0]))
	check(shop.buy(&"take_0"), "not taken out")
	_expect(shop.car, "after a save")
	shop.car.queue_free()


func _expect(car: Car, when: String) -> void:
	var now := Tuning.of(car)
	check(now.engine == 2 and now.brakes == 1 and now.lamps == &"sea", "%s it is %s" % [when, now])
	check(is_equal_approx(car.engine_power, car.spec.engine_power * 1.15) and is_equal_approx(car.brake_force, car.spec.brake_force * 1.1), "%s the engine and brakes are the works' own" % when)
	check(car.lamps.tint == Tuning.LAMPS[&"sea"][1] and is_equal_approx(car.grip, car.spec.grip * 1.06), "%s lamps or tyres are others" % when)


func test_an_entry_from_before_means_an_untouched_car() -> void:
	var car := CarShop.bring_out({"type": &"van", "paint": Color.RED, "health": 0.5, "tyres": &"cobble"}, Transform3D(Basis.IDENTITY, Vector3(9, 1, 0)), self)
	check(car.engine_power == car.spec.engine_power and car.brake_force == car.spec.brake_force and car.bite == 1.0 and car.lamps.tint == VehicleLamps.PLAIN, "an old entry changed the car")
	check(CarShop.condition({"type": &"van", "paint": Color.RED, "health": 0.5, "tyres": &"cobble"}) == "50% sound, cobble grip", "an old entry reads otherwise")
	check(Tuning.read({"lamps": &"plaid", "engine": 9}).lamps == &"clear" and Tuning.read({"engine": 9}).engine == 2, "nonsense in a save gets through")
	car.queue_free()


## Wear is real, shows in the list, and is put right piece by piece.
func test_worn_parts_are_felt_and_mended() -> void:
	var shop := _shop(&"hatch")
	shop.car.queue_free()
	var kept := {"type": &"hatch", "paint": Color.RED, "health": 1.0, "tyres": &"harbour", "worn": [&"engine", &"brakes", &"tyres"]}
	shop.car = CarShop.bring_out(kept, Transform3D(Basis.IDENTITY, Vector3(6, 1, 0)), self)
	var car := shop.car
	check(car.engine_power < car.spec.engine_power * 0.85 and car.brake_force < car.spec.brake_force * 0.75 and car.grip < car.spec.grip * 0.9, "wear is not felt")
	check(shop.item(&"engine_1").state == &"none" and shop.item(&"harbour").state == &"buy", "a worn part can be tuned, or worn tyres stay")
	check(shop.buy(&"mend_engine") and car.engine_power == car.spec.engine_power and shop.item(&"mend_engine").is_empty(), "the engine is as it was")
	check(shop.buy(&"mend_brakes") and car.brake_force == car.spec.brake_force, "the brakes are as they were")
	check(shop.buy(&"harbour") and is_equal_approx(car.grip, car.spec.grip) and Tuning.of(car).worn.is_empty(), "new tyres are worn: %s" % [Tuning.of(car)])


func test_what_is_lent_or_hired_is_left_alone() -> void:
	var shop := _shop(&"supercar")
	check(shop.items().all(func(row: Dictionary) -> bool: return not Tuning.has(row.id)), "they tune a hired car")
	shop = _shop(&"saloon")
	shop.car.set_meta(&"on_duty", true)
	check(shop.items().all(func(row: Dictionary) -> bool: return row.state == &"none") and not shop.buy(&"store") and shop.profile.garage.is_empty(), "a car on loan can be kept or changed")


func test_the_list_has_a_page_for_it() -> void:
	var shop := _shop(&"saloon")
	var screen := ShopScreen.new()
	add_child(screen)
	screen.show_shop(shop)
	var plain := screen._rows().size()
	check(plain <= 3, "the first page has %d rows" % plain)
	screen._to_group(&"tuning")
	check(screen._rows().size() == 9 and get_viewport().gui_get_focus_owner() is ShopRow, "%d rows of tuning" % screen._rows().size())
	screen._buy(&"engine_1")
	check(Tuning.of(shop.car).engine == 1 and screen._group == &"tuning", "buying there does not work")
	screen.close()
	get_tree().paused = false
