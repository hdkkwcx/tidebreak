extends SkelmarCase
## The straddle carrier and the forklifts of Tarrowmouth: how they steer, what they pick up and set down, and that they stand ready on the piers.

const TYPES: Array[StringName] = [&"straddle_carrier", &"forklift"]

var _plate: Node3D


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	_plate.add_child(body)


## One of them on an empty plate, high over the sea.
func _lifter(type: StringName) -> Lifter:
	if _plate:
		_plate.queue_free()
		await get_tree().process_frame
	_plate = Node3D.new()
	_plate.position = Vector3(0, 30, 9000)  # nowhere near either island
	add_child(_plate)
	_solid(Vector3(0, -1, 0), Vector3(600, 2, 600))
	var lifter := Car.create(type) as Lifter
	lifter.position.y = 0.05
	_plate.add_child(lifter)
	await physics_frames(120)
	lifter.handbrake = true
	return lifter


func _load(what: StringName, which: Variant, at: Vector3, turned := 0.0) -> PortLoad:
	var one := PortLoad.create(what, which, StandardMaterial3D.new())
	one.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turned)), at)
	_plate.add_child(one)
	return one


func _work(lifter: Lifter) -> void:
	for i in 120 * 12:
		await physics_frames(1)
		if lifter.step == &"":
			return


func _local(what: Node3D) -> Vector3:
	return _plate.to_local(what.global_position)


func test_nobody_else_drives_them() -> void:
	for type in TYPES:
		check(CarSpec.IDS.has(type), "%s is not registered" % type)
		for mix: StringName in [&"town"] + CarSpec.MIXES.keys():
			check(CarSpec.weight(type, mix) == 0.0, "%s turns up in %s traffic" % [type, mix])


## With the rear wheels the tail swings out; with all of them it turns in half the room.
func test_they_steer_from_behind() -> void:
	var room := {}
	for type in TYPES:
		for axles: Vector2 in [CarSpec.named(type).axles, Vector2(1, 0)]:
			var lifter := await _lifter(type)
			lifter.spec = lifter.spec.duplicate()
			lifter.spec.axles = axles
			lifter.handbrake = false
			lifter.throttle = 0.3
			lifter.steer = 1.0
			await physics_frames(360)
			var turn := -lifter.angular_velocity.y
			check(turn > 0.05, "%s with axles %v turns %.2f rad/s to the right" % [type, axles, turn])
			room[[type, axles]] = lifter.linear_velocity.length() / maxf(turn, 0.01)
			var nose := (lifter.linear_velocity + lifter.angular_velocity.cross(lifter.global_basis * Vector3(0, 0, lifter.spec.wheel_positions[0].z))).dot(lifter.global_basis.x)
			var tail := (lifter.linear_velocity + lifter.angular_velocity.cross(lifter.global_basis * Vector3(0, 0, lifter.spec.wheel_positions[2].z))).dot(lifter.global_basis.x)
			if axles.y < 0.0:
				check(tail < -0.25, "the tail of the %s swings out at %.2f m/s" % [type, -tail])
				check(lifter.model.wheels[2].rotation.y * lifter.steer_angle > 0.05, "the rear wheels of the %s are not seen to turn" % type)
			if axles.x == 0.0:
				check(absf(nose) < 0.25, "the fork goes sideways at %.2f m/s" % nose)
	var whole: float = room[[&"straddle_carrier", Vector2(1, -1)]]
	check(whole < room[[&"straddle_carrier", Vector2(1, 0)]] * 0.65, "the carrier needs %.1f m to turn, and %.1f m with its front wheels alone" % [whole, room[[&"straddle_carrier", Vector2(1, 0)]]])
	check(whole < 12.0, "the carrier turns in %.1f m" % whole)


func test_the_carrier_stacks_containers() -> void:
	var lifter := await _lifter(&"straddle_carrier")
	check(lifter.refusal() == "none", "nothing is there, and it says %s" % lifter.refusal())
	var one := _load(&"box", 0, Vector3(0.9, 0, 0))
	check(lifter.refusal() == "far" and not lifter.act(), "takes one it does not stand over")
	one.position = Vector3(0.25, 0, -0.4)
	one.rotation.y = deg_to_rad(14.0)
	check(lifter.refusal() == "askew", "takes one that lies askew")
	one.rotation.y = PI + deg_to_rad(4.0)
	await physics_frames(2)
	check(lifter.refusal() == "", "cannot take it: %s" % lifter.refusal())
	check(lifter.act(), "does nothing")
	await physics_frames(60)
	check(lifter.step == &"down" and lifter.burden == null and lifter.height < 2.9, "the frame does not come down: %.2f" % lifter.height)
	await _work(lifter)
	check(lifter.burden == one and one.carrier == lifter and one.collision_layer == 0, "it did not take it")
	check(lifter.height > 0.4, "it hangs at %.2f m" % lifter.height)
	# Up, and over the next one.
	var two := _load(&"box", 1, Vector3(0.2, 0, -30))
	lifter.engine_on = true
	lifter.hoist = 1.0
	await physics_frames(360)
	check(lifter.height > 4.0 and lifter.height <= 5.65, "raised to %.2f m" % lifter.height)
	lifter.hoist = 0.0
	lifter.handbrake = false
	lifter.throttle = 0.35
	for i in 120 * 20:
		await physics_frames(1)
		if _local(lifter).z + 30.0 < lifter.speed * lifter.speed / 4.6:
			break
	check(lifter.linear_velocity.length() > 1.0, "it never got there: %v" % _local(lifter))
	check(lifter.refusal() == "moving", "sets down on the run")
	lifter.throttle = 0.0
	lifter.brake = 0.6
	for i in 400:
		await physics_frames(1)
		if lifter.speed < 0.4:
			break
	lifter.brake = 0.0
	lifter.handbrake = true
	await physics_frames(60)
	check(absf(_local(lifter).z + 30.0) < 1.2 and lifter.global_basis.y.y > 0.999, "the two touched: %v" % _local(lifter))
	check(two.position.is_equal_approx(Vector3(0.2, 0, -30)), "it pushed the other away")
	check(lifter.refusal() == "", "cannot set it down: %s" % lifter.refusal())
	lifter.act()
	await _work(lifter)
	check(lifter.burden == null and one.carrier == null and one.collision_layer == 1, "it still holds it")
	check(_local(one).distance_to(Vector3(0.2, two.size.y, -30)) < 0.02, "it stands at %v" % _local(one))
	check(two.under() == one and absf(angle_difference(one.global_rotation.y, two.global_rotation.y)) < 0.01, "the two do not stand square")
	check(lifter.next() == one, "of a stack it would not take the upper one")


func test_where_it_sets_nothing_down() -> void:
	var lifter := await _lifter(&"straddle_carrier")
	var one := _load(&"box", 2, Vector3.ZERO)
	await physics_frames(2)
	lifter.act()
	await _work(lifter)
	check(lifter.refusal() == "", "the ground is free, and it says %s" % lifter.refusal())
	lifter.engine_on = true
	lifter.hoist = 1.0
	await physics_frames(120)
	lifter.hoist = 0.0
	_solid(Vector3(1.0, 0.25, 5.9), Vector3(0.6, 0.5, 0.6))
	await physics_frames(2)
	check(lifter.refusal() == "uneven", "sets it on a kerb: %s" % lifter.refusal())
	_plate.get_child(-1).free()
	var car := Car.create(&"hatch")
	car.position = Vector3(0, 0.1, 3)
	_plate.add_child(car)
	await physics_frames(20)
	check(lifter.refusal() == "blocked", "sets it on a car: %s" % lifter.refusal())
	car.free()
	await physics_frames(2)
	check(lifter.refusal() == "", "the car is gone, and it says %s" % lifter.refusal())
	check(one.carrier == lifter, "it lost it")


func test_the_forklift() -> void:
	var lifter := await _lifter(&"forklift")
	var low := _load(&"pallet", &"drums", Vector3(0, 0, -2.0))
	var high := _load(&"pallet", &"sacks", Vector3(0, low.size.y, -2.0))
	await physics_frames(2)
	check(lifter.refusal() == "laden", "takes the lower of two: %s" % lifter.refusal())
	lifter.engine_on = true
	lifter.hoist = 1.0
	for i in 400:
		await physics_frames(1)
		if lifter.height >= low.size.y:
			break
	lifter.hoist = 0.0
	check(lifter.model.extras[&"Mast"].position.y > 0.3 and lifter.model.extras[&"Tines"].position.y > 0.8, "the mast stays down")
	check(lifter.refusal() == "" and lifter.next() == high, "cannot take the upper one: %s" % lifter.refusal())
	lifter.act()
	await _work(lifter)
	check(lifter.burden == high, "has nothing on the fork")
	# Back, aside and down with it.
	lifter.handbrake = false
	lifter.brake = 0.5
	await physics_frames(300)
	lifter.brake = 0.0
	lifter.handbrake = true
	await physics_frames(60)
	check(_local(lifter).z > 1.5, "it does not go backwards")
	lifter.hoist = -1.0
	await physics_frames(360)
	lifter.hoist = 0.0
	check(lifter.height < 0.1, "the fork stays up at %.2f m" % lifter.height)
	check(lifter.refusal() == "", "cannot set it down: %s" % lifter.refusal())
	lifter.act()
	await _work(lifter)
	check(high.carrier == null and absf(_local(high).y) < 0.02, "it stands at %v" % _local(high))
	check(high.global_basis.y.y > 0.9999, "it leans")


## What is on the fork runs into walls, and not the mast behind it.
## A door that another car has lost, lying at a place.
func _door(at: Vector3) -> RigidBody3D:
	var wreck := Car.create(&"hatch")
	wreck.position = Vector3(40, 0.1, 40)
	_plate.add_child(wreck)
	await physics_frames(2)
	wreck.damage.throw_panel(&"DoorL", Vector3.ZERO)
	var door := _plate.get_child(-1) as RigidBody3D
	wreck.free()
	door.global_transform = Transform3D(Basis.IDENTITY, _plate.to_global(at))
	door.linear_velocity = Vector3.ZERO
	door.angular_velocity = Vector3.ZERO
	return door


## What lies about in the yard is pushed away or driven over, and nobody refuses to set a container down for it.
func test_a_lost_door_is_no_trouble() -> void:
	for type in TYPES:
		for laden: bool in [false, true]:
			var lifter := await _lifter(type)
			if laden:
				_load(&"box" if type == &"straddle_carrier" else &"pallet", 0 if type == &"straddle_carrier" else &"cartons", lifter.gear_.hold)
				await physics_frames(2)
				check(lifter.act(), "%s: takes nothing: %s" % [type, lifter.refusal()])
				await _work(lifter)
			var side := lifter.body_size.x * 0.5 - 0.3  # before a wheel
			var door: RigidBody3D = await _door(Vector3(side, 0.4, -lifter.body_size.z * 0.5 - 5.0))
			await physics_frames(120)
			lifter.engine_on = true
			lifter.handbrake = false
			lifter.linear_velocity = Vector3(0, 0, -4.0)
			var least := 4.0
			var up := 1.0
			for i in 360:
				lifter.throttle = 0.5 if lifter.speed < 4.0 else 0.0
				await physics_frames(1)
				least = minf(least, lifter.speed)
				up = minf(up, lifter.global_basis.y.y)
			print("     %s%s over a door: %.1f m/s at least, leaned %.1f degrees" % [type, " with its load" if laden else "", least, rad_to_deg(acos(minf(up, 1.0)))])
			check(least > 3.0 and up > 0.995, "%s, laden %s: a lost door takes it down to %.1f m/s" % [type, laden, least])
			check(door.collision_layer == 1 << 3, "the door is on another layer now")
	var lifter := await _lifter(&"straddle_carrier")
	var one := _load(&"box", 0, Vector3.ZERO)
	await physics_frames(2)
	lifter.act()
	await _work(lifter)
	await _door(Vector3(0, 0.3, 1.0))
	await physics_frames(120)
	check(lifter.refusal() == "", "a door below the container, and it says %s" % lifter.refusal())
	lifter.act()
	await _work(lifter)
	await physics_frames(60)
	check(lifter.burden == null and _local(one).distance_to(Vector3.ZERO) < 0.05 and lifter.global_basis.y.y > 0.999, "the container stands at %v" % _local(one))


func test_a_load_is_solid() -> void:
	var lifter := await _lifter(&"forklift")
	var freely := _plate.global_position.z
	_load(&"pallet", &"cartons", Vector3(0, 0, -1.95))
	await physics_frames(2)
	lifter.act()
	await _work(lifter)
	lifter.engine_on = true
	lifter.hoist = 1.0
	await physics_frames(60)
	lifter.hoist = 0.0
	_solid(Vector3(0, 2, -8), Vector3(10, 4, 1))
	lifter.handbrake = false
	lifter.throttle = 0.4
	await physics_frames(600)
	var room := lifter.global_position.z - freely + 7.5
	check(room > 2.2 and room < 2.8, "it stopped %.2f m from the wall" % room)
	check(lifter.global_basis.y.y > 0.99, "it tipped over")


func test_a_wreck_drops_it() -> void:
	var lifter := await _lifter(&"straddle_carrier")
	var one := _load(&"box", 3, Vector3.ZERO)
	await physics_frames(2)
	lifter.act()
	await _work(lifter)
	lifter.damage.explode()
	await physics_frames(5)
	check(one.carrier == null and one.collision_layer == 1 and absf(_local(one).y) < 0.05, "it hangs in a wreck at %v" % _local(one))
	_plate.queue_free()
	_plate = null
	await physics_frames(2)


# --- On the piers --------------------------------------------------------------------------------------------------

func _go(at: Vector3) -> void:
	_world.load_around(at)
	_world.game.player.place(Transform3D(Basis.IDENTITY, at))
	await physics_frames(90)


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await physics_frames(4)


func test_they_stand_on_the_piers() -> void:
	var world := await _open()
	var fleet := world.port.fleet
	var count := {}
	for quay: StringName in [&"containers", &"repairs"]:
		await _go(Tarrow.quay(quay, 360.0 if quay == &"containers" else 200.0, 20.0).origin + Vector3.UP * 0.3)
		for stand in fleet.stands:
			if stand.at.origin.distance_to(world.game.player.global_position) > 150.0:
				continue
			if not check_is(stand.here != null, "no %s stands on %s" % [stand.what, quay]):
				continue
			count[[quay, stand.what]] = count.get([quay, stand.what], 0) + 1
			check(stand.here.global_position.distance_to(stand.at.origin) < 0.12, "the %s has moved from its place by %v" % [stand.what, stand.here.global_position - stand.at.origin])
			var size: Vector3 = stand.here.body_size if stand.here is Car else stand.here.size
			var room := PhysicsShapeQueryParameters3D.new()
			var shape := BoxShape3D.new()
			shape.size = size - Vector3(0.3, 0.6, 0.3)
			room.shape = shape
			room.transform = stand.at.translated_local(Vector3.UP * (size.y * 0.5 + 0.15))
			room.collision_mask = 0b101
			room.exclude = [stand.here.get_rid()]
			var hits := world.get_world_3d().direct_space_state.intersect_shape(room, 4)
			check(hits.is_empty(), "the %s on %s stands in %s" % [stand.what, quay, hits.map(func(hit: Dictionary) -> String: return str(hit.collider))])
	check(count.get([&"containers", &"straddle_carrier"], 0) == 1 and count.get([&"containers", &"forklift"], 0) == 1, "on the container pier: %s" % count)
	check(count.get([&"repairs", &"forklift"], 0) == 1 and count.get([&"repairs", &"pallet"], 0) >= 4, "on pier two: %s" % count)


func check_is(condition: bool, message: String) -> bool:
	check(condition, message)
	return condition


func test_she_works_one_and_it_comes_back() -> void:
	var world := await _open()
	var game := world.game
	var fleet := world.port.fleet
	await _go(Tarrow.quay(&"containers", 360.0, 28.0).origin + Vector3.UP * 0.3)
	var stand: TarrowFleet.Stand = fleet.stands.filter(func(one: TarrowFleet.Stand) -> bool: return one.what == &"straddle_carrier")[0]
	var lifter := stand.here as Lifter
	game.player.place(Transform3D(Basis.IDENTITY, lifter.to_global(Vector3(-3.4, 0.3, 1.7))))
	await physics_frames(10)
	check(game.player.nearest_car() == lifter, "she cannot get in at the ladder")
	game.player.enter_car(lifter)
	await physics_frames(20)
	check(fleet.words().has([&"rocket", "Raise the hoist"]), "nobody tells her of the keys: %s" % [fleet.words()])
	# Over the first container: placed there, as driving is another test.
	var box: PortLoad = fleet.stands.filter(func(one: TarrowFleet.Stand) -> bool: return one.what == &"box")[0].here
	lifter.global_transform = box.global_transform.translated(Vector3.UP * 0.05)
	lifter.linear_velocity = Vector3.ZERO
	lifter.reset_physics_interpolation()
	await physics_frames(60)
	check(fleet.words().has([&"reload", "Pick the container up"]), "it offers %s" % [fleet.words()])
	await _press(&"reload")
	await _work(lifter)
	check(lifter.burden == box, "the key does nothing")
	check(fleet.words().has([&"reload", "Set the container down"]), "with it, it offers %s" % [fleet.words()])
	Input.action_press(&"rocket")
	await physics_frames(120)
	Input.action_release(&"rocket")
	check(lifter.height > 1.5, "the other key does nothing: %.2f m" % lifter.height)
	game.player.leave_car()
	await physics_frames(90)
	check(fleet.stands.filter(func(one: TarrowFleet.Stand) -> bool: return one.what == &"straddle_carrier" and one.here != null).is_empty(), "another stands there already")
	check(is_instance_valid(lifter), "hers is gone under her eyes")
	# Far away, and back.
	await _go(Vector3(SkelmarMap.MIDDLE.x, 60, SkelmarMap.MIDDLE.y))
	await physics_frames(120)
	check(not is_instance_valid(lifter) and not is_instance_valid(box), "it stands about for ever")
	await _go(Tarrow.quay(&"containers", 360.0, 28.0).origin + Vector3.UP * 0.3)
	check(CarShop.is_lent(stand.here), "the garage would keep it")
	check(stand.here is Lifter and stand.here.global_position.distance_to(stand.at.origin) < 0.12, "none is back in its place")
	check(fleet.stands.filter(func(one: TarrowFleet.Stand) -> bool: return one.what == &"box" and one.here == null).is_empty(), "the containers are not back")
	_close()
