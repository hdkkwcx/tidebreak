extends TestCase
## What the garrison drives and flies: the machines in the motor pool, the cars and the helicopter of an alarm, and the cargo plane.

const SAVE := "user://test_field_forces.save"

var world: PortMaren


func _open() -> Garrison:
	PortMaren.alone = false
	PortMaren.without_base = false
	world = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	PortMaren.alone = true
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	world.game.profile.finish(Story.ORDER[-1])
	world.day.hours_per_second = 0.0
	world.day.hour = 13.0
	world.load_around(SollenWay.gate())
	PortMaren.without_base = true
	return world.base.garrison


func _put(p: Vector2) -> void:
	var at := SollenMap.at(p)
	var spot := Vector3(at.x, SollenMap.LEVEL + 0.4, at.y)
	world.load_around(spot)
	world.game.player.place(Transform3D(Basis.IDENTITY, spot))


func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 12.0):
		if done.call():
			return true
		await physics_frames(10)
	return done.call()


func test_an_alarm_brings_cars_and_a_helicopter() -> void:
	var garrison := _open()
	var forces := garrison.forces
	var player := world.game.player
	garrison.posts.clear()  # only what drives and flies counts here
	_put(Vector2(-190, -10))
	check(await _until(func() -> bool: return is_instance_valid(forces.patrol), 6.0), "no car on its round")
	if is_instance_valid(forces.patrol):
		var from := forces.patrol.global_position
		await physics_frames(120 * 6)
		if is_instance_valid(forces.patrol):
			check(forces.patrol.global_position.distance_to(from) > 15.0, "the patrol has gone %.0f m in six seconds" % forces.patrol.global_position.distance_to(from))
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	garrison.sound_alarm()
	check(await _until(func() -> bool: return not forces.cars.is_empty(), 12.0), "no car comes")
	check(await _until(func() -> bool: return is_instance_valid(forces.chaser), 25.0), "no helicopter comes")
	garrison.last_seen = player.global_position
	check(await _until(func() -> bool: return garrison.soldiers.size() >= 2, 30.0), "nobody gets out")
	var near := func() -> bool: return is_instance_valid(forces.chaser) and forces.chaser.global_position.distance_to(player.global_position) < 90.0
	check(await _until(near, 30.0), "the helicopter stays away")
	var before := player.health.current
	check(await _until(func() -> bool: return player.health.current < before, 25.0), "nobody fires at her")
	check(not forces.chaser.wrecked and forces.chaser.global_position.y > SollenMap.LEVEL + 10.0, "the helicopter hangs at %.0f m" % forces.chaser.global_position.y)
	check(world.game.heat.level == 0, "the constabulary knows")
	# Quiet again, it flies home and sets down. In uniform she is not noticed anew.
	world.game.profile.outfit = {"id": FieldDesks.UNIFORM}
	garrison.call_off("")
	check(await _until(func() -> bool: return not is_instance_valid(forces.chaser) or not forces.chaser.engine_on, 60.0), "the helicopter never lands")
	if is_instance_valid(forces.chaser):
		check(not forces.chaser.wrecked, "it crashed on the way home")
	world.free()


func test_it_follows_her_out_to_sea_but_not_for_ever() -> void:
	var garrison := _open()
	var forces := garrison.forces
	garrison.posts.clear()
	_put(Vector2(-25, 370))
	var craft := Car.create(&"dipper") as Aircraft
	craft.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(SollenMap.MIDDLE.x + 420.0, 50.0, SollenMap.MIDDLE.y))
	world.game.add_child(craft)
	craft.spool = 1.0
	craft.engine_on = true
	world.game.player.enter_car(craft)
	garrison.sound_alarm()
	check(await _until(func() -> bool: return is_instance_valid(forces.chaser), 8.0), "nobody takes off after her")
	Input.action_press("move_forward")
	check(await _until(func() -> bool: return garrison.state == Garrison.State.CALM, 90.0), "they never give up, %.0f m off the shore" % SollenMap.off_shore(world.game.player.global_position))
	Input.action_release("move_forward")
	check(is_instance_valid(craft) and not craft.wrecked, "they always shoot her down")
	world.free()


func test_the_cargo_plane_lands_stands_and_leaves() -> void:
	var garrison := _open()
	garrison.posts.clear()
	_put(Vector2(-190, -10))
	var table := world.base.timetable
	check(FieldTimetable.passed(10.99, 11.01, 11.0) and not FieldTimetable.passed(11.0, 11.02, 11.0) and FieldTimetable.passed(22.99, 23.01, 23.0) and not FieldTimetable.passed(23.99, 0.01, 23.0), "the timetable misses a landing")
	var plane := table.put(CargoPlane.Leg.APPROACH)
	check(plane.global_position.y > 150.0 and plane.global_position.y < 260.0, "it comes in at %.0f m" % plane.global_position.y)
	plane._along = 3100.0
	check(await _until(func() -> bool: return plane.is_on_ground(), 15.0), "it never comes down")
	check(await _until(func() -> bool: return plane.speed < 12.0, 40.0), "it does not brake")
	check(plane.leg == CargoPlane.Leg.APPROACH, "it runs off the end")
	plane.begin(CargoPlane.Leg.TAXI_IN)
	plane._along = plane._path.get_baked_length() - 20.0
	check(await _until(func() -> bool: return plane.leg == CargoPlane.Leg.STAND, 20.0), "it never reaches its stand")
	check(SollenMap.APRON.has_point(SollenMap.local(plane.global_position.x, plane.global_position.z)), "it stands off the apron")
	plane.begin(CargoPlane.Leg.ROLL)
	check(await _until(func() -> bool: return plane.global_position.y > SollenMap.LEVEL + 40.0, 60.0), "it never takes off")
	var z := SollenMap.local(plane.global_position.x, plane.global_position.z).y
	check(z < 860.0, "it took off backwards")
	world.free()


func test_a_car_on_the_runway_stops_it() -> void:
	var garrison := _open()
	garrison.posts.clear()
	_put(Vector2(150, 640))
	var plane := world.base.timetable.put(CargoPlane.Leg.ROLL)
	var at := SollenMap.at(Vector2(190, 620))
	var car := Car.create(&"field_car")
	car.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(at.x, SollenMap.LEVEL + 0.4, at.y))
	world.game.add_child(car)
	var stopped := [false]
	plane.halted.connect(func() -> void: stopped[0] = true)
	check(await _until(func() -> bool: return stopped[0], 60.0), "it does not stop: %.0f m/s, %.0f m from the car" % [plane.speed, plane.global_position.distance_to(car.global_position)])
	check(not car.wrecked and plane.global_position.distance_to(car.global_position) > 9.0, "it ran into the car")
	# Shot at enough, it stays too.
	var other := world.base.timetable.put(CargoPlane.Leg.TAXI_OUT)
	for i in 30:
		other.take_damage(DamageInfo.make(20.0, &"bullet", other.global_position, Vector3.FORWARD, world.game.player))
	check(other.is_halted, "bullets do nothing to it")
	world.free()


func test_the_motor_pool_is_full() -> void:
	_open()
	var at := world.base.spot(&"motor_pool", Vector3(0, 0, 20))
	_put(SollenMap.local(at.x, at.z))
	await physics_frames(240)
	var line := world.base.line
	var kinds := {}
	for i in line.stands.size():
		var car := line._craft[i]
		if is_instance_valid(car) and not car is Aircraft:
			kinds[car.spec.id] = true
			check(car.global_position.distance_to(line.stands[i].origin) < 0.8 and car.global_basis.y.y > 0.98, "%s has moved %.1f m from its bay" % [car.spec.id, car.global_position.distance_to(line.stands[i].origin)])
	check(kinds.size() == 3, "only %s stand there" % [kinds.keys()])
	world.free()
