extends PlaceCase
## Where the camera stands when something big is close to her, and what can be seen of boats and cabs from further off.


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func test_the_view_stays_out_of_the_engine_in_its_bay() -> void:
	var world := await _open()
	var door := await _enter(FireHouse.PLACE)
	var house := world.game.town.part(FireHouse) as FireHouse
	var player := world.game.player
	player.place(door * Transform3D(Basis.IDENTITY, Vector3(-2.3, 0.1, 3.5)))
	for i in 480:
		if house.engine:
			break
		await physics_frames(1)
	var engine := house.engine
	check(engine != null, "the bay is empty")
	if engine == null:
		return
	var rig := player.rig
	rig.yaw = engine.global_rotation.y
	rig.pitch = -0.18
	await physics_frames(60)
	player.enter_car(engine)
	await _frames(2)
	var tail := engine.body_size.z * 0.5
	var back := (engine.global_transform.affine_inverse() * rig.camera.global_position).z
	check(back > tail + 2.0, "getting in, she sees it from %.1f m behind its tail" % (back - tail))
	rig.pitch = -0.55  # looking down steeply, under a ceiling
	rig._since_look = 0.0
	await physics_frames(200)
	await _frames(2)
	back = (engine.global_transform.affine_inverse() * rig.camera.global_position).z
	check(back > tail + 2.0, "looking down, she sees it from %.1f m behind its tail" % (back - tail))
	check(rig.pitch == -0.55, "her own look is changed to %.2f" % rig.pitch)
	player.leave_car()
	world.game.heat.clear()
	world.game.dispatch.stand_down()
	await physics_frames(3)


func test_the_view_on_deck_stays_out_of_drum_and_wheelhouse() -> void:
	var world := await _open()
	var game := world.game
	game.counters.set_hour.call(10.5)
	await physics_frames(5)
	var beside := world.trawler.place() * Vector3(30, 3, 0)
	game.prepare_ground.call(beside)
	game.player.place(Transform3D(Basis.IDENTITY, beside))
	await physics_frames(20)
	var ship := world.trawler.trawler
	check(ship != null, "she is not there")
	if ship == null:
		return
	var drum := AABB(Vector3(-1.4, Trawler.DECK, 5.95), Vector3(2.8, 1.6, 1.2))
	var wall := AABB(Vector3(0.5, Trawler.FLOOR, -1.4), Vector3(1.05, 2.3, 0.1))  # beside the door
	for stand: Array in [["abaft the drum", Vector3(0, Trawler.DECK + 0.1, 7.9), PI, drum], ["before the drum", Vector3(0, Trawler.DECK + 0.1, 5.0), 0.0, drum], ["before the house", Vector3(1.2, Trawler.DECK + 0.1, 0.2), PI, wall]]:
		game.player.place(ship.global_transform * Transform3D(Basis.IDENTITY, stand[1]))
		for i in 90:
			game.player.rig.yaw = ship.global_rotation.y + float(stand[2])
			game.player.rig.pitch = -0.12
			await physics_frames(1)
		var at := ship.global_transform.affine_inverse() * game.player.rig.camera.global_position
		check(game.player.on_deck == ship, "she is not on deck %s" % stand[0])
		check(not (stand[3] as AABB).has_point(at) and not (stand[3] as AABB).intersects_segment(at, ship.global_transform.affine_inverse() * (game.player.global_position + Vector3.UP * 1.5)),
			"%s the view is from %.1v" % [stand[0], at])
	game.player.place(Transform3D(Basis.IDENTITY, beside + Vector3.UP * 3.0))
	await physics_frames(3)


func test_a_wake_follows_a_boat_that_is_only_a_picture() -> void:
	var picture := Node3D.new()
	add_child(picture)
	var wake := BoatWake.new()
	wake.ship = picture
	wake.hull = Vector3(5.8, 5, 19)
	wake.full = Trawler.FOAMS_AT
	wake.lasts = Trawler.FOAM_LASTS
	wake.pace = TrawlerDay.STEAMING
	add_child(wake)
	for i in 30:
		picture.global_position.z -= 1.5
		picture.reset_physics_interpolation()
		await _frames(1)
	check(wake._ribs.size() > 10 and wake._ribs.back().strong > 0.9, "it leaves %d ribs" % wake._ribs.size())
	picture.global_position.z -= 500.0  # the clock has been put on
	picture.reset_physics_interpolation()
	await _frames(2)
	check(wake._ribs.size() <= 1, "the foam reaches over %d ribs to where she was" % wake._ribs.size())
	wake.queue_free()
	picture.queue_free()
	await _frames(1)


func test_a_lamp_shows_who_drives_the_long_lorry() -> void:
	var before := Car.hour
	for id: StringName in [&"tractor", &"hatch"]:
		var car := Car.create(id)
		car.freeze = true
		car.position.y = 500.0
		add_child(car)
		car.engine_on = true
		for hour: float in [22.0, 12.0]:
			Events.time_changed.emit(hour)
			Car.hour = hour
			await _frames(3)
			var lamp := (car.find_children("*", "VehicleLamps", true, false)[0] as VehicleLamps)._cab
			var lit := lamp != null and lamp.visible
			check(lit == (id == &"tractor" and hour == 22.0), "%s at %d: the lamp in the cab is %s" % [id, hour, "on" if lit else "off"])
		car.queue_free()
	Car.hour = before
	await _frames(1)
