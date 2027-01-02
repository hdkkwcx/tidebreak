extends TestCase
## Every vehicle type on the same proving ground, in real units.

const TICKS := 120
const HASTE := 20  ## Runs the same 1/120 s steps this many times faster than real time.

## Expected top speed in km/h, low and high, and the slowest acceptable 0 to 100 km/h.
const EXPECT := {
	&"hatch": [155.0, 185.0, 13.0],
	&"saloon": [200.0, 230.0, 9.5],
	&"coupe": [170.0, 198.0, 10.8],
	&"sports": [285.0, 325.0, 4.6],
	&"pickup": [165.0, 195.0, 11.5],
	&"van": [135.0, 160.0, 15.5],
	&"taxi": [160.0, 188.0, 12.5],
	&"patrol": [235.0, 270.0, 7.2],
	&"lorry": [108.0, 130.0, 38.0],
	&"farm_truck": [115.0, 135.0, 26.0],
	&"tourer": [312.0, 335.0, 6.2],
	&"ambulance": [140.0, 165.0, 17.0],
	&"fire_engine": [110.0, 140.0, 32.0],
	&"school_bus": [100.0, 135.0, 45.0],
	&"estate": [175.0, 215.0, 12.5],
	&"supercar": [345.0, 375.0, 2.2],
	&"rocket_truck": [120.0, 160.0, 14.0],  # on the diesel alone
	&"field_car": [135.0, 165.0, 14.0],
	&"troop_lorry": [108.0, 137.0, 38.0],
	&"armoured_car": [115.0, 145.0, 34.0],
	&"box_van": [105.0, 135.0, 24.0], &"trail_car": [140.0, 175.0, 12.0],
	&"refuse_lorry": [100.0, 130.0, 40.0], &"delivery_cart": [46.0, 54.0, INF], &"city_bus": [100.0, 135.0, 45.0], &"tractor": [105.0, 135.0, 22.0],  # the cart never sees 100 km/h
	&"straddle_carrier": [28.0, 32.0, INF], &"forklift": [23.0, 27.0, INF],
}

var _world: Node3D


func _enter_tree() -> void:
	Engine.physics_ticks_per_second = TICKS * HASTE
	Engine.time_scale = HASTE
	Engine.max_physics_steps_per_frame = HASTE * 4


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = TICKS
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8


func _box(at: Vector3, size: Vector3, tilt := 0.0) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	body.rotation.x = tilt
	_world.add_child(body)


func _car(type: StringName, at := Vector3.ZERO) -> Car:
	if _world:
		_world.queue_free()
		await get_tree().process_frame
	_world = Node3D.new()
	add_child(_world)
	_box(Vector3(0, -1, 0), Vector3(400, 2, 14000))
	var car := Car.create(type)
	car.position = at + Vector3.UP * 0.1
	_world.add_child(car)
	await physics_frames(TICKS * 2)
	return car


func _until(condition: Callable, seconds: float) -> float:
	var ticks := 0
	while not condition.call() and ticks < seconds * TICKS:
		await physics_frames(1)
		ticks += 1
	return float(ticks) / TICKS


func test_specs_are_complete() -> void:
	var names := {}
	for type in CarSpec.IDS:
		var spec := CarSpec.named(type)
		check(spec.id == type and spec.model != null, "%s spec is wired wrongly" % type)
		check(not spec.paints.is_empty() and spec.wheel_positions.size() == 4, "%s has no paint or wheels" % type)
		names[spec.display_name] = true
		var car := Car.create(type)
		add_child(car)
		for part in [&"Hood", &"Trunk", &"DoorL", &"DoorR", &"BumperF", &"BumperR"]:
			check(car.model.panels.has(part), "%s has no %s" % [type, part])
		for part in ["Body", "Glass", "Interior", "LightsFront", "LightsRear", "Far"]:
			check(car.model.has_node(part), "%s has no %s" % [type, part])
		var hulls: int = {&"lorry": 3, &"farm_truck": 4, &"ambulance": 3, &"fire_engine": 3, &"school_bus": 3, &"rocket_truck": 4, &"troop_lorry": 3, &"armoured_car": 3, &"box_van": 4, &"trail_car": 5, &"refuse_lorry": 5, &"delivery_cart": 4, &"tractor": 4, &"straddle_carrier": 9, &"forklift": 3}.get(type, 2)  # load beds and an old bumper stand apart from the cab
		check(car.model.hulls.size() == hulls, "%s has %d hulls" % [type, car.model.hulls.size()])
		var reach := AABB(car.model.hulls[0][0], Vector3.ZERO)
		for hull in car.model.hulls:
			for point in hull:
				reach = reach.expand(point)
		check((reach.size - Vector3(0, reach.size.y, 0)).distance_to(Vector3(spec.body_size.x, 0, spec.body_size.z)) < 0.3, "%s hulls measure %v, the spec says %v" % [type, reach.size, spec.body_size])
		check(absf(reach.end.y - spec.body_size.y) < 0.25, "%s is %.2f m high, the spec says %.2f" % [type, reach.end.y, spec.body_size.y])
		var tyre: AABB = (car.model.spinners[0].get_child(0) as MeshInstance3D).get_aabb()
		check(absf(tyre.size.y * 0.5 - spec.wheel_radius) < 0.01, "%s wheel model is %.3f m, spec %.3f" % [type, tyre.size.y * 0.5, spec.wheel_radius])
		car.queue_free()
	check(names.size() == CarSpec.IDS.size(), "two types share a name")


func test_settles_level_at_drawn_height() -> void:
	for type in CarSpec.IDS:
		var car: Car = await _car(type)
		check(car.grounded_wheels == 4, "%s has %d wheels down" % [type, car.grounded_wheels])
		check(car.linear_velocity.length() < 0.05, "%s still moving" % type)
		check(car.global_basis.y.y > 0.9995, "%s not level" % type)
		check(absf(car.global_position.y) < 0.03, "%s rides %.3f m off its drawn height" % [type, car.global_position.y])


func test_top_speed_and_braking() -> void:
	for type in CarSpec.IDS:
		var car: Car = await _car(type, Vector3(0, 0, 6900))
		car.throttle = 1.0
		var to_100: float = await _until(func() -> bool: return car.speed >= 27.78, 45.0)
		var last := [0.0]
		await _until(func() -> bool:
			if Engine.get_physics_frames() % TICKS != 0:
				return false
			var gain: float = car.speed - last[0]
			last[0] = car.speed
			return gain < 0.12, 70.0)
		var top := car.speed * 3.6
		check(top > EXPECT[type][0] and top < EXPECT[type][1], "%s tops out at %.0f km/h" % [type, top])
		var quick: bool = EXPECT[type][1] > 100.0
		check(to_100 < EXPECT[type][2], "%s takes %.1f s to 100 km/h" % [type, to_100])
		car.throttle = 0.0
		car.brake = 0.2  # a slippery car would coast for two minutes
		await _until(func() -> bool: return car.speed <= 27.78, 60.0)
		var start := car.global_position
		car.brake = 1.0
		await _until(func() -> bool: return car.speed < 1.0, 10.0)
		var stop := start.distance_to(car.global_position)
		var drift := absf(car.global_position.x - start.x)
		check(car.global_position.z > -6950.0, "%s ran out of road" % type)
		check(stop > (25.0 if quick else 8.0) and stop < (62.0 if quick else 25.0), "%s needs %.0f m to stop from 100 km/h" % [type, stop])
		check(drift < 0.5 and absf(car.global_rotation.y) < 0.03, "%s pulls %.2f m under braking" % [type, drift])
		print("     %-10s 0-100 %4.1f s, top %3.0f km/h, 100-0 %4.1f m" % [type, to_100, top, stop])


func test_corners_without_rolling() -> void:
	for type in CarSpec.IDS:
		var car: Car = await _car(type)
		car.throttle = 1.0
		await _until(func() -> bool: return car.speed > 16.7, 15.0)
		car.steer = 1.0
		car.throttle = 0.35
		var lean := 1.0
		var pull := 0.0
		var before := car.global_rotation.y
		for i in TICKS * 4:
			await physics_frames(1)
			lean = minf(lean, car.global_basis.y.y)
			if i > TICKS:
				pull = maxf(pull, absf(car.angular_velocity.y * car.speed) / 9.8)
		check(lean > 0.985, "%s leaned to %.1f degrees" % [type, rad_to_deg(acos(lean))])
		check(pull > 0.55, "%s only holds %.2f g" % [type, pull])
		check(absf(angle_difference(before, car.global_rotation.y)) > 0.5, "%s did not turn" % type)
		print("     %-10s lean %.1f deg, peak %.2f g" % [type, rad_to_deg(acos(lean)), pull])


func test_survives_kerb_and_jump() -> void:
	for type in CarSpec.IDS:
		var car: Car = await _car(type)
		_box(Vector3(0, 0.07, -80), Vector3(20, 0.14, 30))
		_box(Vector3(0, 0.75, -150), Vector3(20, 0.4, 16), 0.16)
		await physics_frames(2)
		car.throttle = 1.0
		await _until(func() -> bool: return car.speed > 13.0, 15.0)
		car.throttle = 0.25
		var air := [0]
		var worst := [1.0]
		await _until(func() -> bool:
			air[0] += 1 if car.grounded_wheels == 0 else 0
			worst[0] = minf(worst[0], car.global_basis.y.y)
			return car.global_position.z < -200.0, 25.0)
		await physics_frames(TICKS)
		check(car.global_position.z < -190.0, "%s stopped at z %.0f" % [type, car.global_position.z])
		check(air[0] > 12, "%s never left the ground" % type)
		check(worst[0] > 0.80 and car.global_basis.y.y > 0.99, "%s landed badly, tilt %.2f" % [type, worst[0]])
		check(car.grounded_wheels == 4 and not car.wrecked, "%s not on its wheels" % type)
		check(car.health > car.spec.health * 0.7, "%s lost %.0f health" % [type, car.spec.health - car.health])


func test_crash_dents_and_costs_health() -> void:
	var car: Car = await _car(&"saloon")
	_box(Vector3(0, 2, -45), Vector3(20, 4, 2))
	await physics_frames(2)
	car.throttle = 1.0
	var hit := [0.0]
	car.impact.connect(func(strength: float, _at: Vector3) -> void: hit[0] = maxf(hit[0], strength))
	await _until(func() -> bool: return hit[0] > 0.0, 15.0)
	car.throttle = 0.0
	await physics_frames(TICKS)
	check(hit[0] > 2.0, "strongest contact was %.1f" % hit[0])
	check(car.health < car.spec.health and car.health > 0.0, "health is %.0f" % car.health)
	check(car.lamps.broken_front, "headlamps survived")
	check(car.damage.panel_state(&"BumperF") > 0 or car.damage.panel_state(&"Hood") > 0, "nothing came loose")
	print("     wall at %.1f m/s contact left %.0f health" % [hit[0], car.health])


func test_fire_then_blast_hurts_neighbours() -> void:
	var car: Car = await _car(&"hatch")
	var near := Car.create(&"saloon")
	near.position = Vector3(3.2, 0.1, 0)
	_world.add_child(near)
	var far := Car.create(&"saloon")
	far.position = Vector3(30, 0.1, 0)
	_world.add_child(far)
	await physics_frames(10)
	var seen := {}
	car.caught_fire.connect(func() -> void: seen.fire = true)
	car.exploded.connect(func() -> void: seen.blast = true)
	car.take_damage(DamageInfo.make(5000.0, &"bullet", car.global_position, Vector3.FORWARD))
	check(seen.has("fire") and not seen.has("blast"), "should burn before it blows")
	await _until(func() -> bool: return seen.has("blast"), 9.0)
	check(seen.has("blast") and car.wrecked, "never blew up")
	check(near.health < near.spec.health, "the car beside it was unhurt")
	check(far.health == far.spec.health, "the blast reached 30 m")
	var highest := 0.0
	for i in TICKS * 4:
		await physics_frames(1)
		highest = maxf(highest, car.global_position.y)
	check(highest < 4.0 and car.global_position.length() < 15.0, "thrown %.1f m up, ended at %v" % [highest, car.global_position])
	car.throttle = 1.0
	await physics_frames(TICKS)
	check(absf(car.speed) < 1.0, "a wreck drove off")


func test_handbrake_leaves_marks() -> void:
	var car: Car = await _car(&"coupe")
	car.throttle = 1.0
	await _until(func() -> bool: return car.speed > 18.0, 12.0)
	car.throttle = 0.0
	car.steer = 1.0
	car.handbrake = true
	await physics_frames(TICKS)
	check(SkidMarks.of(car).multimesh.visible_instance_count > 10, "no rubber on the road")


func test_driver_fits_and_holds_the_wheel() -> void:
	for type in CarSpec.IDS:
		var car: Car = await _car(type)
		var ines := Player.new()
		_world.add_child(ines)
		ines.enter_car(car)
		await physics_frames(TICKS)
		await get_tree().process_frame
		var skeleton: Skeleton3D = ines.find_children("*", "Skeleton3D", true, false)[0]
		var pose := skeleton.get_children().filter(func(n: Node) -> bool: return n is DriverPose)
		check(pose.size() == 1, "%s has %d driver poses" % [type, pose.size()])
		var spots := {}
		(pose[0] as DriverPose).modification_processed.connect(func() -> void:
			for bone in ["hand_l", "hand_r", "Head"]:
				spots[bone] = car.to_local(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin))
		for i in 5:
			await get_tree().process_frame
		if not check_spots(type, car, spots):
			continue
		ines.leave_car()
		await get_tree().process_frame
		check(not is_instance_valid(pose[0]), "%s kept the driving pose after leaving" % type)


func check_spots(type: StringName, car: Car, spots: Dictionary) -> bool:
	check(spots.size() == 3, "%s driver was never posed" % type)
	if spots.size() < 3:
		return false
	for hand in ["hand_l", "hand_r"]:
		var gap := (spots[hand] as Vector3).distance_to(car.spec.steering)
		check(gap < 0.26, "%s %s is %.2f m from the wheel" % [type, hand, gap])
	check(spots["Head"].y + 0.2 < car.body_size.y, "%s head at %.2f m" % [type, spots["Head"].y])
	return true
