extends TestCase
## The school bus: there at eight and at a quarter past three of a school day and at no other time, off the campus, and nobody is hurt by it.

const SAVE := "user://school_bus_test.save"
const TICKS := 120

var _world: PortMaren


func _at(hour: float, day := 1, place := Vector3(0, 0, 12)) -> SchoolBus:
	if _world == null:
		PortMaren.alone = false
		_world = PortMaren.new()
		_world.game.director.save_path = SAVE
		_world.game.profile.finished.append(Story.ORDER[-1])
		_world.game.population.max_cars = 0
		add_child(_world)
		PortMaren.alone = true
		_world.day.hours_per_second = 0.0
		_world.load_around(Vector3(4868.0, 0.0, -66.0))
	_world.day.weather.set_now(&"clear", false)
	_world.game.profile.day = day
	_world.game.profile.hour = hour
	_world.day.hour = hour
	var at := SchoolRule.site.front * place
	_world.load_around(at)
	_world.game.player.place(Transform3D(SchoolRule.site.front.basis, at + Vector3.UP * 0.3))
	await physics_frames(5)
	return _world.school_bus


func _exit_tree() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _end() -> void:
	_world.queue_free()
	await physics_frames(3)


func _until(condition: Callable, seconds: float) -> float:
	for tick in int(seconds * TICKS / 6.0):
		if condition.call():
			return tick * 6.0 / TICKS
		await physics_frames(6)
	return INF


func _buses() -> int:
	return get_tree().get_nodes_in_group("cars").filter(func(car: Car) -> bool: return car.spec.id == &"school_bus" and not car.is_queued_for_deletion()).size()


func test_the_timetable() -> void:
	check(SchoolBus.turn_at(8.0, 0) == 0 and SchoolBus.turn_at(15.25, 4) == 1, "not there at eight or at a quarter past three")
	for hour: float in [6.0, 7.5, 9.0, 12.0, 14.9, 16.0, 23.0]:
		check(SchoolBus.turn_at(hour, 2) == -1, "there at %.1f" % hour)
	check(SchoolBus.turn_at(8.0, 5) == -1 and SchoolBus.turn_at(15.25, 6) == -1, "there at the weekend")


func test_it_comes_along_the_road_and_pupils_get_off() -> void:
	var bus := await _at(7.8)
	var came := await _until(func() -> bool: return bus.stage != SchoolBus.Stage.AWAY, 70.0)
	check(came < 60.0 and bus.stage == SchoolBus.Stage.COMING, "it did not set out")
	if bus.stage != SchoolBus.Stage.COMING:
		await _end()
		return
	check(not _world.game.population._in_view(bus.car.global_position), "it appeared in her sight")
	var stood := await _until(func() -> bool: return bus.stage != SchoolBus.Stage.COMING, 100.0)
	check(stood < 90.0 and bus.stage == SchoolBus.Stage.STANDING, "it never got there")
	if bus.stage != SchoolBus.Stage.STANDING:
		await _end()
		return
	var car := bus.car
	var local := SchoolRule.site.front.affine_inverse() * car.global_position
	print("     came after %.0f s, on the road for %.0f s, stands at %v" % [came, stood, local.snappedf(0.1)])
	check(local.z < -1.2 and local.z > -6.0 and local.x > -34.0 and local.x < -20.0, "it stands at %v" % local)
	check(not SchoolRule.covers(car.global_position), "it stands inside the gates")
	check(_buses() == 1, "%d buses" % _buses())
	_world.day.hour = 8.0
	var riders := func() -> Array: return get_tree().get_nodes_in_group(SchoolBus.BY_BUS)
	var out := await _until(func() -> bool: return riders.call().size() >= 3, 30.0)
	check(out < 25.0 and car.model.extras[&"BusDoor"].position.z > SchoolBus.DOOR, "nobody got off, or its door is shut")
	var pupils: Array = riders.call()
	for who: Pedestrian in pupils:
		check(who.is_in_group(SchoolRule.PUPILS) and SchoolRule.spares(who), "a pupil at the bus is not protected")
		who.take_damage(DamageInfo.make(500.0, &"bullet", who.global_position + Vector3.UP, Vector3.FORWARD))
		check(who.mood != Pedestrian.Mood.DOWN, "a pupil was hurt at the bus stop")
	_world.day.hour = 8.3
	var left := await _until(func() -> bool: return bus.stage == SchoolBus.Stage.AWAY, 20.0)
	check(left < 10.0, "it does not leave after the bell")
	await physics_frames(TICKS * 12)
	check(not is_instance_valid(car) or (car.global_position - SchoolRule.site.front * local).length() > 20.0, "it does not drive off")
	check(bus.stage == SchoolBus.Stage.AWAY, "a second one came")
	await _end()


func test_it_is_there_at_a_quarter_past_three_and_can_be_taken() -> void:
	var bus := await _at(15.25, 1, Vector3(-60.0, 0.0, 24.0))
	var there := await _until(func() -> bool: return bus.stage == SchoolBus.Stage.STANDING, 130.0)
	check(there < 125.0, "it is not there")
	if bus.stage != SchoolBus.Stage.STANDING:
		await _end()
		return
	var car := bus.car
	var on := await _until(func() -> bool: return bus._riders > 0, 25.0)
	check(on < 20.0, "nobody comes out to it")
	_world.game.player.enter_car(car)
	await physics_frames(70)
	check(is_instance_valid(car) and car.driver == _world.game.player and bus.stage == SchoolBus.Stage.AWAY and _buses() == 1, "taking it went wrong: %d buses" % _buses())
	check(is_zero_approx(car.model.extras[&"BusDoor"].position.z - SchoolBus.DOOR) or car.model.extras[&"BusDoor"].position.z < -1.9, "it drives with its door open")
	_world.game.player.leave_car()
	bus = await _at(8.0, 5)
	await physics_frames(TICKS * 3)
	check(bus.stage == SchoolBus.Stage.AWAY, "it is there on a Saturday")
	await _end()
