extends TestCase
## The cargo plane at her own hands: taken from its stand, the alarm, off Sollen's runway, heavy in the air, down again; and the timetable
## that goes on without it. Also who comes by air on an open day.

const SAVE := "user://test_cargo_flight.save"
const TICKS := 120

var world: PortMaren


func _open() -> Game:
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
	world.day.hour = 12.0
	world.load_around(SollenWay.gate())
	PortMaren.without_base = true
	world.game.player.health.maximum = 1e6
	world.game.player.health.current = 1e6
	return world.game


func _put(p: Vector2) -> void:
	var at := SollenMap.at(p)
	var spot := Vector3(at.x, SollenMap.LEVEL + 0.3, at.y)
	world.load_around(spot)
	world.game.player.place(Transform3D(Basis.IDENTITY, spot))


func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * TICKS / 5.0):
		if done.call():
			return true
		await physics_frames(5)
	return done.call()


## On the runway, or over it, pointing north.
func _line_up(craft: Aeroplane, z: float, high := 0.1, pace := 0.0) -> void:
	var at := SollenMap.at(Vector2(190, z))
	craft.global_transform = Transform3D(Basis.IDENTITY, Vector3(at.x, SollenMap.LEVEL + Airfield.TOP + high, at.y))
	craft.linear_velocity = Vector3(0, -2.0 if high > 1.0 else 0.0, -pace)
	craft.angular_velocity = Vector3.ZERO
	craft.reset_physics_interpolation()
	world.load_around(craft.global_position)


func test_it_is_taken_and_flown() -> void:
	var game := _open()
	var table := world.base.timetable
	await physics_frames(10)
	var parked := table.put(CargoPlane.Leg.STAND)
	var stand := CargoPlane.STAND
	var nose := parked.global_transform * Vector3(-3.4, 0.0, -8.0)
	_put(SollenMap.local(nose.x, nose.z))
	await physics_frames(30)
	table.held = true
	check(game.counters.offered() != &"field", "it is offered while a job has it")
	table.held = false
	check(game.counters.offered() == &"field" and game.counters.prompt(&"field")[0] == &"interact", "it cannot be boarded")
	game.counters.use(&"field")
	var craft := game.player.car as Aeroplane
	check(craft != null and craft.spec.id == &"goosander", "she sits in %s" % game.player.car)
	if craft == null:
		return
	check(world.base.garrison.state == Garrison.State.ALARM, "nobody minds")
	check(not is_instance_valid(table.plane), "there are two of it")
	await physics_frames(TICKS * 2)
	check(craft.grounded_wheels == 4 and craft.health > craft.spec.health * 0.95 and craft.global_basis.y.y > 0.998, "it stands on %d wheels with %.0f left" % [craft.grounded_wheels, craft.health])
	check(not is_instance_valid(table.plane), "another turns up at once")
	# Off the runway
	_line_up(craft, 860.0)
	await physics_frames(TICKS * 7)
	var from := craft.global_position
	Input.action_press("move_forward")
	check(await _until(func() -> bool: return craft.speed > craft.flight().stall * 1.12, 45.0), "it gets no faster than %.0f m/s" % craft.speed)
	check(craft.grounded_wheels > 0, "it lifts by itself")
	Input.action_press("fly_rise")
	check(await _until(func() -> bool: return craft.clearance > 3.0, 10.0), "it does not lift")
	var run := from.z - craft.global_position.z
	check(run > 450.0 and run < 1300.0, "in the air after %.0f m" % run)
	check(await _until(func() -> bool: return craft.clearance > 70.0, 30.0) and not craft.stalled, "it does not climb")
	Input.action_release("fly_rise")
	Input.action_release("move_forward")
	_line_up(craft, 950.0, 90.0, 75.0)  # with the whole island ahead: beyond it the wind turns her round
	await physics_frames(TICKS * 3)
	var high := craft.global_position.y
	# Heavy: it takes far longer to come round than the light one, which needs under four seconds for a radian.
	Input.action_press("move_right")
	var way := craft.global_rotation.y
	await physics_frames(TICKS * 5)
	var turned := absf(angle_difference(way, craft.global_rotation.y))
	Input.action_release("move_right")
	check(turned > 0.12 and turned < 0.7, "in five seconds it turned by %.2f" % turned)
	await physics_frames(TICKS * 4)
	check(absf(craft.global_position.y - high) < 15.0 and absf(craft.global_basis.x.y) < 0.06, "it does not come back to level: %.0f m, %.2f" % [craft.global_position.y - high, craft.global_basis.x.y])
	print("     in the air after %.0f m, %.0f degrees in five seconds" % [run, rad_to_deg(turned)])
	# And down again
	_line_up(craft, 900.0, 25.0, 68.0)
	Input.action_press("move_back")
	check(await _until(func() -> bool: return craft.grounded_wheels > 2, 25.0), "it does not come down")
	var down := craft.global_position.z
	check(await _until(func() -> bool: return absf(craft.speed) < 0.2, 40.0), "it does not stop")
	Input.action_release("move_back")
	var left := SollenMap.local(craft.global_position.x, craft.global_position.z)
	check(SollenMap.RUNWAY.has_point(left) and craft.health > craft.spec.health * 0.9 and not craft.wrecked, "it came to rest at %s with %.0f left" % [left, craft.health])
	print("     rolls out in %.0f m" % (down - craft.global_position.z))
	# Not hers, wherever she takes it
	check(game.helipads.refusal(craft, Helipads.HANGAR).contains("too large") or game.heat.level > 0, "it fits into her hangar")
	# The next one comes when it is due
	game.player.leave_car()
	world.day.hour = 16.99
	await physics_frames(10)
	check(not is_instance_valid(table.plane), "one comes before it is due")
	world.day.hour = 17.01
	await physics_frames(10)
	check(is_instance_valid(table.plane) and table.plane.leg == CargoPlane.Leg.APPROACH, "no other comes")


func test_a_visitor_comes_by_air_on_open_days() -> void:
	var game := _open()
	var visitor := world.base.visitor
	_put(Vector2(26, 180))
	await physics_frames(120)
	check(not is_instance_valid(visitor.craft), "somebody visits a closed field")
	game.profile.finish(StoryThree.ORDER[-1])
	_put(Vector2(26, 0))
	check(await _until(func() -> bool: return is_instance_valid(visitor.craft), 5.0), "nobody comes")
	if not is_instance_valid(visitor.craft):
		return
	_put(Vector2(26, 190))
	await physics_frames(TICKS * 2)
	var craft := visitor.craft
	check(craft.grounded_wheels == 4 and craft.global_position.distance_to(visitor.where.origin) < 0.5, "it stands on %d wheels" % craft.grounded_wheels)
	game.player.enter_car(craft)
	await physics_frames(30)
	check(world.base.garrison.state != Garrison.State.ALARM, "an alarm for climbing in")
