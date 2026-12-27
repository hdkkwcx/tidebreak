extends TestCase
## The two special cars are armoured, and the garrison has one that is: they shrug off what finishes another car, but not for ever.

const TICKS := 120
const HASTE := 20  ## Runs the same 1/120 s steps this many times faster than real time.
const RIFLE := 34.0  ## Harm done by one round of the strongest rifle.

var _world: Node3D


func _enter_tree() -> void:
	Engine.physics_ticks_per_second = TICKS * HASTE
	Engine.time_scale = HASTE
	Engine.max_physics_steps_per_frame = HASTE * 4


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = TICKS
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	_world.add_child(body)


func _car(type: StringName) -> Car:
	if _world:
		_world.queue_free()
		await get_tree().process_frame
	_world = Node3D.new()
	add_child(_world)
	_solid(Vector3(0, -1, 0), Vector3(600, 2, 600))
	return await _add(type, Vector3(0, 0.1, 0))


func _add(type: StringName, at: Vector3) -> Car:
	var car := Car.create(type)
	car.position = at
	_world.add_child(car)
	await physics_frames(TICKS)
	return car


## Drives head-on into a wall at the given speed.
func _crash(type: StringName, kmh: float) -> Car:
	var car := await _car(type)
	_solid(Vector3(0, 3, -40), Vector3(30, 6, 4))
	await physics_frames(2)
	car.linear_velocity = Vector3(0, 0, -kmh / 3.6)
	await physics_frames(TICKS * 3)
	return car


func _left(car: Car) -> float:
	return car.health / car.spec.health


func _shots(car: Car) -> int:
	var count := 0
	while not car.damage.burning and count < 5000:
		car.take_damage(DamageInfo.make(RIFLE, &"bullet", car.global_position + Vector3(0, 0.5, 0), Vector3.FORWARD))
		count += 1
	return count


func test_a_crash_that_ends_another_car() -> void:
	var plain := await _crash(&"saloon", 180.0)
	check(plain.health <= 0.0, "a saloon got away with %.0f%%" % (_left(plain) * 100.0))
	for run: Array in [[&"supercar", 180.0, 0.7], [&"supercar", 360.0, 0.5], [&"rocket_truck", 150.0, 0.9], [&"rocket_truck", 250.0, 0.9]]:
		var car := await _crash(run[0], run[1])
		var deepest := 0.0
		for found in car.damage._dents:
			deepest = maxf(deepest, found.push.length())
		print("     %s into a wall at %.0f km/h: %.0f%% left, glass %.2f, deepest dent %.2f m" % [run[0], run[1], _left(car) * 100.0, car.damage._glass, deepest])
		check(_left(car) > run[2] and _left(car) < 1.0, "%s at %.0f km/h has %.0f%% left" % [run[0], run[1], _left(car) * 100.0])
		check(not car.damage.burning and not car.wrecked, "%s is on fire" % run[0])
		check(deepest > 0.0 and deepest < 0.1, "%s has a dent of %.2f m" % [run[0], deepest])
		for id: StringName in [&"DoorL", &"DoorR"]:
			check(car.damage.panel_state(id) == 0, "%s lost hold of %s" % [run[0], id])


func test_bullets_wear_them_down_in_the_end() -> void:
	var plain := _shots(await _car(&"saloon"))
	var quick := _shots(await _car(&"supercar"))
	var heavy := _shots(await _car(&"rocket_truck"))
	print("     rifle shots to set it on fire: saloon %d, supercar %d, rocket truck %d" % [plain, quick, heavy])
	check(quick > plain * 4 and quick < 300, "supercar took %d shots" % quick)
	check(heavy > 1000 and heavy < 2000, "rocket truck took %d shots" % heavy)


func test_a_blast_beside_them() -> void:
	for type: StringName in [&"supercar", &"rocket_truck"]:
		var car := await _car(type)
		var bomb := await _add(&"saloon", Vector3(3.5, 0.1, 0))
		bomb.damage.explode()
		await physics_frames(TICKS)
		check(_left(car) < 1.0 and _left(car) > 0.9, "%s has %.0f%% left" % [type, _left(car) * 100.0])


## The garrison's armoured car holds out longer than a lorry, by its plates and nothing else, and far less than the two above.
func test_the_armoured_car() -> void:
	var car := await _car(&"armoured_car")
	var before := car.health
	car.take_damage(DamageInfo.make(RIFLE, &"bullet", car.to_global(Vector3(-1, 0.6, 0)), Vector3.RIGHT))
	check(is_equal_approx(before - car.health, RIFLE * 0.6), "it lost %.1f to a bullet" % (before - car.health))
	var shots := _shots(car)
	check(shots > 100 and shots < 400, "it took %d shots" % shots)


## Nobody else gets armour: a knock and a bullet cost every other vehicle what they always did.
func test_all_others_are_as_they_were() -> void:
	await _car(&"saloon")
	var seen := 0
	for file in ResourceLoader.list_directory("res://assets/vehicles"):
		if not file.ends_with(".tres"):
			continue
		var type := StringName(file.get_basename())
		if type in [&"supercar", &"rocket_truck", &"armoured_car"]:
			continue
		var plans := CarSpec.named(type) as AircraftSpec
		if plans and plans.lift == &"wing":  # the cargo plane: drawn and planned, but nobody can take its controls yet
			continue
		var car := Car.create(type)
		car.position = Vector3(0, 40, 0)
		_world.add_child(car)
		var side := car.to_global(Vector3(-1, 0.6, 0))
		car.damage.hit(10.0, side, Vector3.RIGHT, null)
		check(is_equal_approx(car.spec.health - car.health, 8.8 * (14.0 if car is Boat else 27.0)), "%s lost %.1f to a knock" % [type, car.spec.health - car.health])
		check(is_equal_approx(car.damage._dents[0].push.length(), 0.2), "%s has a dent of %.3f m" % [type, car.damage._dents[0].push.length()])
		var before := car.health
		car.take_damage(DamageInfo.make(RIFLE, &"bullet", side, Vector3.RIGHT))
		check(is_equal_approx(before - car.health, RIFLE), "%s lost %.1f to a bullet" % [type, before - car.health])
		car.free()
		seen += 1
	check(seen >= 18, "only %d looked at" % seen)
