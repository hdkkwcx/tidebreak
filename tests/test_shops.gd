extends TestCase
## What shops sell and what buying does, then the same through the counter in the game world.

const SAVE := "user://test_shops.save"


func _shop(shop: Shop, money: int) -> Shop:
	shop.profile = Profile.new()
	shop.profile.money = money
	shop.player = Player.new()
	add_child(shop.player)
	return shop


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func test_weapons_and_rounds_are_paid_for() -> void:
	var shop := _shop(ArmsShop.new(), 520)
	check(shop.item(&"ammo_pistol").is_empty(), "sells rounds for a gun she does not have")
	check(not shop.buy(&"rifle") and shop.profile.money == 520, "sold a rifle on credit")
	check(shop.buy(&"pistol") and shop.profile.money == 70, "money %d" % shop.profile.money)
	var pistol := shop.player.weapons[-1]
	var before := pistol.reserve
	check(shop.buy(&"ammo_pistol") and pistol.reserve == before + 24, "%d rounds" % pistol.reserve)
	check(not shop.buy(&"pistol"), "sold a second pistol")
	shop.profile.money = 99999
	for i in 12:
		shop.buy(&"ammo_pistol")
	check(pistol.reserve == 120 and shop.item(&"ammo_pistol").state == &"none", "no limit on rounds: %d" % pistol.reserve)
	check(shop.buy(&"vest") and shop.player.health.armour == 100.0 and not shop.buy(&"vest"), "vest")


func test_every_outfit_can_be_worn() -> void:
	for id: StringName in Wardrobe.OUTFITS:
		check(CharacterModel.look_error(Wardrobe.look(id)) == "", "%s: %s" % [id, CharacterModel.look_error(Wardrobe.look(id))])
	var shop := _shop(Wardrobe.new(), 200)
	check(not shop.buy(&"terrace"), "bought beyond her means")
	check(shop.buy(&"deck") and shop.profile.money == 20, "money %d" % shop.profile.money)
	check(shop.player._model.look.outfit.has("sweater"), "she is not wearing it")
	check(shop.buy(&"yard") and shop.buy(&"deck") and shop.profile.money == 20, "charged twice for clothes she owns")
	check(Wardrobe.worn(shop.profile) == &"deck", "wearing %s" % Wardrobe.worn(shop.profile))


func test_garage_repairs_paints_and_keeps_cars() -> void:
	var shop := _shop(CarShop.new(), 50000) as CarShop
	var car := Car.create(&"coupe")
	add_child(car)
	car.position = Vector3(3, 1, 0)
	shop.car = car
	check(shop.item(&"repair").state == &"none", "offers to repair a sound car")
	car.take_damage(DamageInfo.make(450.0, &"blunt", car.global_position + Vector3.BACK * 2.0, Vector3.FORWARD))
	shop.player.enter_car(car)
	var price := shop.repair_price()
	check(price > 1500 and price < 4000, "half a coupe costs %d" % price)
	check(shop.buy(&"repair") and shop.profile.money == 50000 - price, "money")
	check(is_equal_approx(shop.car.health, shop.car.spec.health) and shop.player.car == shop.car, "not repaired, or she was left standing")
	check(shop.buy(&"kelp") and shop.car.paint == CarShop.PAINTS[&"kelp"][1], "not painted")
	check(shop.buy(&"slick") and shop.car.grip > shop.car.spec.grip * 1.1, "tyres make no difference")
	check(shop.buy(&"store") and shop.car == null and shop.player.car == null and shop.profile.garage.size() == 1, "not stored")
	var kept := shop.profile.garage[0]
	check(kept.type == &"coupe" and kept.tyres == &"slick", "%s" % kept)
	check(shop.buy(&"take_0") and shop.profile.garage.is_empty(), "not taken out")
	check(shop.car.spec.id == &"coupe" and shop.car.paint == CarShop.PAINTS[&"kelp"][1] and shop.car.grip > shop.car.spec.grip * 1.1, "came back different")
	shop.car.queue_free()


func test_belongings_survive_and_old_saves_load() -> void:
	_clean()
	var profile := Profile.new()
	profile.garage.append({"type": &"van", "paint": Color.RED, "health": 0.5, "tyres": &"cobble"})
	profile.wardrobe.append(&"night")
	profile.outfit = {"id": &"night"}
	profile.read.append(&"teodor_letter")
	check(profile.save(SAVE) == OK, "did not save")
	var loaded := Profile.restore(SAVE)
	check(loaded.garage == profile.garage and loaded.wardrobe == [&"night"] and Wardrobe.worn(loaded) == &"night" and loaded.read == [&"teodor_letter"], "belongings lost")
	# As written before shops existed.
	var old := {"version": 1, "money": 900, "weapons": {}, "cars": [&"hatch"], "finished": [&"slack_water"], "outfit": {}, "position": Vector3(1, 2, 3), "hour": 9.0, "seconds_played": 60.0}
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(var_to_str(old))
	file.close()
	loaded = Profile.restore(SAVE)
	check(loaded != null and loaded.money == 900 and loaded.finished == [&"slack_water"], "an old save no longer loads")
	check(loaded.garage.size() == 1 and loaded.garage[0].type == &"hatch" and Wardrobe.worn(loaded) == &"yard", "%s" % [loaded.garage])
	_clean()


func test_counter_opens_the_shop_and_saves() -> void:
	_clean()
	var world := (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	var game: Game = world.game
	game.director.save_path = SAVE
	add_child(world)
	game.population.max_cars = 0
	game.population.max_people = 0
	await physics_frames(30)
	var ui := game.interface
	check(ui.shop_here() == &"", "served in the street")
	game.player.place(Transform3D(Basis.IDENTITY, ui.counter_at.call(&"gun_shop")))
	await physics_frames(10)
	check(ui.shop_here() == &"gun_shop", "not served at the counter")
	game.heat.raise_to(2, game.player.global_position)
	check(ui.shop_here() == &"", "served while hunted")
	game.heat.clear()
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().process_frame
	await get_tree().process_frame
	check(ui.shop_screen.visible and get_tree().paused, "Interact did not open the shop")
	game.profile.money = 5000
	ui.shop_screen._buy(&"shotgun")
	check(game.player.weapons.any(func(w: Weapon) -> bool: return w.id == &"shotgun"), "bought nothing")
	check(get_viewport().gui_get_focus_owner() is ShopRow, "lost the focus after buying")
	ui.shop_screen.leave()
	await physics_frames(8)
	check(not ui.shop_screen.visible and not get_tree().paused, "the shop would not close")
	var saved := Profile.restore(SAVE)
	check(saved != null and saved.weapons.has(&"shotgun") and saved.money == 3600, "not saved")
	for place: StringName in [&"clothes_shop", &"garage"]:
		ui.open_shop(place)
		await get_tree().process_frame
		check(ui.shop_screen.visible and get_viewport().gui_get_focus_owner() != null, "%s has no focus" % place)
		ui.shop_screen.close()
	world.queue_free()
	_clean()
