extends PlaceCase
## The rooms to spend an evening in: every door walked, every spot free and in use, and what the town remembers.

const ROOMS: Array[StringName] = [&"noodles", &"arcade", &"barber", &"bar"]


func test_each_room_is_in_a_house_of_its_own_and_can_be_walked() -> void:
	var world := await _open()
	var step := 1.0 / Engine.physics_ticks_per_second
	for place in ROOMS:
		var door := await _enter(place)
		check(world.game.places.has(place), "%s is not on the map" % place)
		var body := CharacterBody3D.new()
		body.floor_snap_length = 0.35
		body.floor_max_angle = deg_to_rad(48)
		body.collision_layer = 0
		body.collision_mask = 1
		var shape := CapsuleShape3D.new()
		shape.radius = 0.31
		shape.height = 1.78
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.89
		body.add_child(collider)
		add_child(body)
		body.global_position = door * Vector3(0, 0.5, -3.0)
		await physics_frames(1)
		for to: Vector3 in [door * Vector3(0, 0, 1.6), door * Vector3(0, 0, -3.0)]:
			for i in 420:
				var away := to - body.global_position
				away.y = 0.0
				if away.length() < 0.12:
					break
				var flat := away.normalized() * 3.0
				body.velocity = Vector3(flat.x, body.velocity.y - 18.0 * step, flat.z)
				body.move_and_slide()
				if body.is_on_floor():
					body.velocity.y = 0.0
			await physics_frames(1)
			check(Vector2(to.x - body.global_position.x, to.z - body.global_position.z).length() < 0.15, "%s: stuck in the doorway" % place)
		body.free()


func test_every_fixture_can_be_reached_and_is_offered() -> void:
	var world := await _open()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	for place in ROOMS:
		await _enter(place)
		check(world.keepers.is_open(place), "nobody serves in %s at 20:00" % place)
		var count := 0
		for fixture in world.game.town.fixtures.all:
			if fixture.place != place:
				continue
			count += 1
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = fixture.at + Vector3.UP * 0.95
			query.collision_mask = 1 | 2
			query.exclude = [world.game.player.get_rid()]
			var door: Transform3D = world.city.map.interiors[place].door
			var at := door.affine_inverse() * fixture.at
			for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 3):
				check(false, "%s: %s stands on the spot at %.1f, %.1f" % [place, hit.collider.name, at.x, at.z])
			if (fixture.words.call() as Array).is_empty():
				continue  # the machines that run today
			_stand(fixture)
			await physics_frames(2)
			var found := world.game.town.fixtures.found()
			check(found == fixture, "%s: at %.1f, %.1f she is offered %s" % [place, at.x, at.z, found.words.call() if found else "nothing"])
			check(world.game.counters.offered() == &"town", "%s: another counter gets the button at %.1f, %.1f" % [place, at.x, at.z])
		check(count >= 3, "%s has only %d things to do" % [place, count])


func test_she_sits_down_eats_and_feels_it() -> void:
	var world := await _open()
	var game := world.game
	var door := await _enter(&"noodles")
	game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(3.4, 0.1, 5.2)))
	game.player.health.current = 40.0
	game.profile.money = 100
	await physics_frames(3)
	game.town.fixtures.use()
	await physics_frames(130)
	check(game.player.is_seated(), "she does not sit")
	check(game.town.host.visible, "Suvi does not ask what she wants")
	game.town.host.leave()
	check("Order" in str(game.counters.prompt(game.counters.offered())), "she cannot order again from her seat")
	game.town._order(&"special")
	check(game.profile.money == 100 - NoodleBar.DISHES[&"special"].price, "the bowl cost %d" % (100 - game.profile.money))
	await physics_frames(int(6.5 * Engine.physics_ticks_per_second))
	check(game.player.health.current >= game.player.health.maximum - 0.5, "the special mended her to %.0f" % game.player.health.current)
	check(is_equal_approx(game.player.vigour, Town.VIGOUR) and is_equal_approx(game.player.health.recovers_to, 0.8), "a good meal changes nothing")
	game.player.leave_seat()
	await physics_frames(90)
	check(not game.player.is_seated(), "she does not get up")
	check(game.map.interior_at(game.player.global_position) == &"noodles", "she got up outside the room")
	game.profile.day += 1
	await physics_frames(90)
	check(is_equal_approx(game.player.vigour, 1.0), "the meal lasts for ever")


func test_doors_lock_after_hours() -> void:
	var world := await _open()
	var door := await _enter(&"barber")
	await physics_frames(60)
	check(not world.game.town.doors.is_locked(&"barber"), "shut at eight in the evening")
	world.day.hour = 23.0
	await physics_frames(260)
	check(world.game.town.doors.is_locked(&"barber"), "open at eleven at night")
	var ray := PhysicsRayQueryParameters3D.create(door * Vector3(0.2, 1.0, -1.5), door * Vector3(0.2, 1.0, 1.5), 1)
	check(not world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "one can walk through the locked door")
	world.game.player.place(door * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.1, -0.7)))
	await physics_frames(3)
	check("opens at" in str(world.game.town.fixtures.prompt()), "the locked door says %s" % [world.game.town.fixtures.prompt()])
	world.game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 3.0)))
	await physics_frames(200)
	check(not world.game.town.doors.is_locked(&"barber"), "she is locked in")
	world.day.hour = 20.0
	await physics_frames(120)


func test_a_new_look_helps_her_once() -> void:
	var world := await _open()
	var game := world.game
	await _enter(&"barber")
	game.profile.money = 1000
	var shop := BarberShop.new()
	shop.profile = game.profile
	shop.player = game.player
	shop.changed.connect(game.town._on_cut)
	shop.buy(&"cut_bob")
	check(game.town.book.hair().get("style", "") == "bob", "no bob: %s" % [game.town.book.hair()])
	check(game.town.book.feels(&"new_face"), "a cut hides nobody")
	await physics_frames(70)
	check(is_equal_approx(game.heat.ease, Town.EASE), "searches end no sooner")
	game.heat.level_changed.emit(1)
	game.heat.level_changed.emit(0)
	check(not game.town.book.feels(&"new_face"), "one cut serves for ever")
	Wardrobe.hair = {}


func test_the_town_is_saved_and_an_old_save_still_loads() -> void:
	var profile := Profile.new()
	var book := TownBook.of(profile)
	book.grow(&"suvi", 9)
	book.put(&"bun", 2)
	book.add(&"tickets", 30)
	book.record(&"skerry", 1200)
	book.cut("bob", Color("7c2f16"))
	book.feel(&"warm", 8.0)
	var path := "user://test_town.save"
	check(profile.save(path) == OK, "the profile cannot be written")
	var again := TownBook.of(Profile.restore(path))
	check(again.rank(&"suvi") == TownBook.FRIEND and again.has(&"bun") == 2 and again.count(&"tickets") == 30, "friends, bag or tickets are lost")
	check(again.best(&"skerry") == 1200 and again.hair().get("style") == "bob" and again.feels(&"warm"), "scores, hair or meals are lost")
	var text := FileAccess.get_file_as_string(path)
	check("town" in text, "the save does not name the town")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text.replace("town", "nowt"))  # as a save from before, which lacks it
	file.close()
	var old := Profile.restore(path)
	check(old != null and old.town.is_empty() and TownBook.of(old).rank(&"suvi") == TownBook.STRANGER, "a save from before does not load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_names_over_the_doors_are_not_repeated() -> void:
	for i in CityMaterials.SHOP_NAMES.size():
		check(CityMaterials.SHOP_NAMES[Building.free_name(i)] not in CityMaterials.NAMED.values(), "another house may be called %s" % CityMaterials.SHOP_NAMES[Building.free_name(i)])
	for place: StringName in CityMaterials.NAMED:
		check(CityMaterials.NAMED[place] in CityMaterials.SHOP_NAMES, "%s has no painted sign" % place)


func test_the_coin_table_keeps_a_little() -> void:
	var out := 0
	for i in 10000:
		out += Town.penny_falls((i + 0.5) / 10000.0)
	var share := out / (10000.0 * Town.PENNY)
	check(share > 0.8 and share < 0.95, "the coin table gives back %.2f" % share)
