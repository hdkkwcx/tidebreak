extends RoadCase


func _flight(graph: RoadGraph, chaser: Node3D) -> GetawayDriver:
	var car := Car.create(&"coupe")
	car.transform = graph.lane_transform(0, true, 0, 30.0).translated(Vector3.UP * 0.3)
	add_child(car)
	var driver := GetawayDriver.new()
	driver.graph = graph
	driver.chaser = chaser
	driver.rng.seed = 4
	car.add_child(driver)
	return driver


func _someone(at: Vector3) -> Node3D:
	var someone := Node3D.new()
	someone.position = at
	add_child(someone)
	return someone


func test_waits_then_drives_and_keeps_going() -> void:
	var graph := _loop()
	var driver := _flight(graph, _someone(Vector3(0, 0, 40)))
	var car := driver.get_parent() as Car
	var from := car.global_position
	await physics_frames(TICKS)
	check(car.global_position.distance_to(from) < 1.0, "left before being told to")
	driver.set_off()
	var run := 0.0
	for i in 20:
		var last := car.global_position
		await physics_frames(TICKS)
		run += last.distance_to(car.global_position)
	check(run > 140.0, "drove only %.0f m in 20 s" % run)
	check(not driver.has_stopped(), "gave up with nobody near")


func test_gives_up_when_his_car_is_battered() -> void:
	var driver := _flight(_loop(), _someone(Vector3(0, 0, 40)))
	var car := driver.get_parent() as Car
	var stops := [0]
	driver.stopped.connect(func() -> void: stops[0] += 1)
	driver.set_off()
	await physics_frames(TICKS)
	check(driver.nerve() > 0.9, "nerve %.2f at the start" % driver.nerve())
	car.take_damage(DamageInfo.make(car.health - car.spec.health * 0.3, &"blunt", car.global_position, Vector3.FORWARD, null))
	await physics_frames(TICKS * 5)
	check(stops[0] == 1 and driver.has_stopped(), "stopped %d times" % stops[0])
	check(not car.wrecked and absf(car.speed) < 1.0, "still rolling at %.1f m/s" % car.speed)


func test_pace_eases_off_as_she_falls_behind() -> void:
	check(GetawayDriver.pace(10.0) > 1.0 and GetawayDriver.pace(150.0) < 0.7, "%.2f near, %.2f far" % [GetawayDriver.pace(10.0), GetawayDriver.pace(150.0)])
