extends RoadCase
## The vehicles of work and leisure: how they drive, how one gets in, and what each can do that others cannot. Built by their names, so
## that it does not matter whether they are in anybody's traffic yet.

const TYPES: Array[StringName] = [&"box_van", &"trail_car", &"refuse_lorry", &"delivery_cart"]


func _clear() -> void:
	for child in get_children():
		child.queue_free()
	await physics_frames(2)


func test_drivers_keep_them_in_lane() -> void:
	for id in TYPES:
		var graph := _loop()
		var car := Car.create(id)
		car.transform = graph.lane_transform(0, true, 0, 20.0).translated(Vector3.UP * 0.1)
		add_child(car)
		var driver := TrafficDriver.new()
		driver.graph = graph
		car.add_child(driver)
		driver.start(0, true, 0, 20.0)
		var worst := 0.0
		var steepest := 1.0
		for i in TICKS * 60:
			await physics_frames(1)
			worst = maxf(worst, driver.off_line)
			steepest = minf(steepest, car.global_basis.y.y)
		print("     %-12s %d roads in 60 s, %.2f m worst drift, leans %.1f degrees" % [id, driver.roads_driven, worst, rad_to_deg(acos(steepest))])
		check(driver.roads_driven >= 3, "%s drove only %d roads" % [id, driver.roads_driven])
		check(worst < 1.3, "%s drifted %.2f m from its lane" % [id, worst])
		check(steepest > 0.98, "%s leaned over" % id)
		check(car.body_size.x < RoadGraph.Road.new().lane_width - 0.9, "%s is too wide for a lane" % id)
		await _clear()


func test_they_are_boarded_at_the_front() -> void:
	_floor()
	var ines := Player.new()
	add_child(ines)
	for id in TYPES:
		var car := Car.create(id)
		add_child(car)
		await physics_frames(TICKS)
		ines.place(Transform3D(Basis.IDENTITY, car.to_global(Vector3(-car.body_size.x * 0.5 - 0.8, 0.1, car.spec.seat.z))))
		await physics_frames(5)
		check(ines.nearest_car() == car, "no way in at the door of the %s" % id)
		ines.enter_car(car)
		await physics_frames(5)
		check(car.driver == ines, "she did not get into the %s" % id)
		ines.leave_car()
		await physics_frames(TICKS / 2)
		var at := car.to_local(ines.global_position)
		check(absf(at.x) > car.body_size.x * 0.5 and at.y < 0.5, "left standing at %v beside the %s" % [at, id])
		car.free()


## Up a steep slab, from a standstill. What an ordinary car manages is 20 degrees at most.
func test_the_off_roader_climbs() -> void:
	for wet: float in [0.0, 1.0]:
		Weather.wetness = wet
		var slope := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3(120, 2, 200)
		collider.shape = slab
		slope.add_child(collider)
		slope.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(30.0)), Vector3(0, 80, 0))
		add_child(slope)
		var cars: Array[Car] = []
		for id: StringName in [&"trail_car", &"hatch", &"saloon", &"pickup", &"van"]:
			var car := Car.create(id)
			add_child(car)
			car.global_transform = slope.global_transform * Transform3D(Basis.IDENTITY, Vector3(cars.size() * 14 - 30, 1.1, 60))
			cars.append(car)
		await physics_frames(30)
		var from := cars.map(func(car: Car) -> float: return car.global_position.y)
		for car in cars:
			car.throttle = 1.0
		await physics_frames(TICKS * 10)
		for i in cars.size():
			var up: float = cars[i].global_position.y - from[i]
			check(up > 25.0 if i == 0 else up < 5.0, "%s got %.0f m up a slope of 30 degrees, wetness %.0f" % [cars[i].spec.id, up, wet])
		check(cars[0].global_basis.y.angle_to(slope.global_basis.y) < 0.2, "it stands on its tail")
		await _clear()
	Weather.wetness = 0.0


func test_a_box_van_opens_at_the_back() -> void:
	var van := Car.create(&"box_van")
	add_child(van)
	for part: StringName in [&"GateL", &"GateR"]:
		check(van.model.extras.has(part), "no %s" % part)
	var gate: MeshInstance3D = van.model.extras[&"GateR"]
	check((gate.transform * gate.get_aabb()).end.z < van.body_size.z * 0.5 + 0.1, "a shut door sticks out")
	van.model.open_gates(1.0)
	var open := gate.transform * gate.get_aabb()
	check(open.position.x > 0.8 and open.end.x < van.body_size.x * 0.5 + 0.4, "open, the door reaches from %.2f to %.2f" % [open.position.x, open.end.x])
	van.model.open_gates(0.0)
	check(is_zero_approx(gate.rotation.y), "it did not shut")


func test_the_refuse_lorry_works_its_tail() -> void:
	var lorry := Car.create(&"refuse_lorry")
	add_child(lorry)
	var comb: MeshInstance3D = lorry.model.extras[&"Lift"]
	var plate: MeshInstance3D = lorry.model.extras[&"Hopper"]
	var low := (comb.transform * comb.get_aabb()).get_center().y
	lorry.model.work_hopper(1.0, 1.0)
	check((comb.transform * comb.get_aabb()).get_center().y > low + 0.1, "the comb does not lift")
	check((plate.transform * plate.get_aabb()).end.z < lorry.body_size.z * 0.5, "the plate comes out of the tail")
	lorry.model.work_hopper(0.0, 0.0)
	check(is_zero_approx(comb.rotation.x) and is_zero_approx(plate.rotation.x), "they do not come to rest")


## One wheel in front, drawn once and in the middle, and it turns with the bars.
func test_the_cart_has_three_wheels() -> void:
	var cart := Car.create(&"delivery_cart")
	add_child(cart)
	var shown: Array[Vector3] = []
	for spinner in cart.model.spinners:
		var tyre: MeshInstance3D = spinner.get_child(0)
		if tyre.visible:
			shown.append(cart.to_local(tyre.global_position))
	check(shown.size() == 3, "it shows %d wheels" % shown.size())
	check(shown.filter(func(at: Vector3) -> bool: return at.z < 0.0 and absf(at.x) < 0.001).size() == 1, "its front wheel is not in the middle: %s" % [shown])
	for other: StringName in [&"hatch", &"lorry"]:
		var car := Car.create(other)
		add_child(car)
		check(car.model.spinners.all(func(spinner: Node3D) -> bool: return spinner.get_child(0).visible and spinner.get_child(0).position == Vector3.ZERO), "a %s lost a wheel" % other)


## Flat out it does about 50 km/h. Then the wheel is thrown over and back at every speed it can do: it leans, and stays on its wheels.
func test_the_cart_stays_upright() -> void:
	_floor()
	for wet: float in [0.0, 1.0]:
		Weather.wetness = wet
		var cart := Car.create(&"delivery_cart")
		cart.position.y = 0.2
		add_child(cart)
		await physics_frames(60)
		cart.throttle = 1.0
		await physics_frames(TICKS * 14)
		var fastest := cart.speed * 3.6
		var most := 0.0
		for way: float in [1.0, -1.0, 1.0, 0.0, -1.0]:
			cart.steer = way
			for i in TICKS * 2:
				await physics_frames(1)
				most = maxf(most, rad_to_deg(cart.global_basis.y.angle_to(Vector3.UP)))
		cart.brake = 1.0
		cart.throttle = 0.0
		cart.steer = 1.0
		var hold := 0
		while cart.speed > 0.5 and hold < TICKS * 8:
			hold += 1
			await physics_frames(1)
			most = maxf(most, rad_to_deg(cart.global_basis.y.angle_to(Vector3.UP)))
		print("     cart, wetness %.0f: %.1f km/h, leans %.1f degrees, stops in %.1f s" % [wet, fastest, most, hold / float(TICKS)])
		check(fastest > 46.0 and fastest < 54.0, "it does %.1f km/h" % fastest)
		check(most > 2.0 and most < 14.0, "it leans %.1f degrees" % most)
		check(hold < TICKS * 5, "it does not stop")
		await _clear()
		_floor()
	Weather.wetness = 0.0
