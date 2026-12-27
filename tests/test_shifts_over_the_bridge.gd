extends TestCase
## With the bridge open: the last grade's fare to Skelmar at Kestrel Cabs, and Dray's own parcel rounds.

const SAVE := "user://test_shifts_over_the_bridge.save"

var _world: PortMaren


func _start() -> Game:
	PortMaren.alone = false
	_world = load("res://scenes/port_maren.tscn").instantiate()
	_world.game.director.save_path = SAVE
	add_child(_world)
	_world.game.population.max_cars = 0
	_world.game.population.max_people = 0
	_world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
	PortMaren.alone = true
	_world.game.profile.finished.assign(Story.ORDER)
	await physics_frames(20)
	return _world.game


func _stand(at: Vector3) -> void:
	_world.load_around(at)
	_world.game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.3))
	await physics_frames(20)


func _move(car: Car, at: Vector3) -> void:
	_world.load_around(at)
	car.global_transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.5)
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO


func test_a_fare_goes_over_the_bridge_and_dray_has_parcels() -> void:
	var game := await _start()
	var book := game.town.book
	book.add(Careers.tally(&"cab"), Careers.FROM[3])
	await _stand((game.map.interiors[&"cab_office"].door as Transform3D) * Vector3(4.0, 0, 3.0))
	var office := game.town.part(CabOffice) as CabOffice
	var rows := office.rows(&"rafe")
	check(rows.size() == 3 and rows[2].live, "no fare over the bridge: %s" % [rows])
	var money := game.profile.money
	var drive := office.begin(CabShift.CARS[3], true)
	await physics_frames(60)
	check(drive.fares.size() == 3 and drive.car.spec.id == &"tourer", "%d fares in the %s" % [drive.fares.size(), drive.car.spec.id])
	check(drive.fares[0].to.origin.x > 1500.0 and drive.fares[1].to.origin.x > 1500.0 and drive.fares[2].to.origin.x < 1000.0, "not there and back")
	var par := 0.0
	for fare in drive.fares:
		par += fare.par
		fare.odd = &""
	print("BRIDGE par %.1f min" % (par / 60.0))
	check(par < 1500.0, "over the bridge and back takes %.0f minutes" % (par / 60.0))
	game.player.enter_car(drive.car)
	var results: Array[int] = []
	drive.ended.connect(func(one: DriveShift, finished: bool) -> void: results.assign([one.earned, 1 if finished else 0]))
	for i in 7:
		await physics_frames(3)
		var index := drive.mission.index
		_move(drive.car, drive.mission.current().at)
		for k in 600:
			await physics_frames(1)
			if not results.is_empty() or drive.mission.index != index:
				break
		if not results.is_empty():
			break
	check(results.size() == 2 and results[1] == 1, "the run is not finished")
	if results.size() == 2:
		print("BRIDGE %d marks, %.0f a minute of par" % [results[0], results[0] / par * 60.0])
		check(results[0] / par * 60.0 > 130.0 and results[0] / par * 60.0 < 190.0, "%.0f a minute at the last grade" % (results[0] / par * 60.0))
		check(game.profile.money == money + results[0], "paid %d" % (game.profile.money - money))
	# Dray's rack hands out rounds on his own island.
	await _stand((game.map.interiors[&"landfall_garage"].door as Transform3D) * Vector3(-4.0, 0, 3.0))
	await physics_frames(300)
	var racks := game.town.fixtures.all.filter(func(one: Variant) -> bool: return one.place == &"landfall_garage" and one.use.get_method() == &"set_out")
	check(racks.size() == 1, "%d racks at Dray's" % racks.size())
	(game.town.part(ParcelDesk) as ParcelDesk).set_out(&"landfall_garage")
	await physics_frames(60)
	var round_ := game.town.drive as ParcelRound
	check(round_ != null and round_.car.global_basis.y.y > 0.97, "no van at Dray's")
	if round_:
		check(round_.doors.size() == ParcelRound.DOORS, "%d doors" % round_.doors.size())
		for door in round_.doors:
			check(door.origin.x > 1500.0, "a door on the other island")
		print("DRAY par %.1f min, %.1f given" % [round_.par / 60.0, round_.left / 60.0])
		game.director.abandon()
		await physics_frames(5)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
