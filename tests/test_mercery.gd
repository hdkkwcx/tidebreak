extends TestCase
## The business district: its towers, the way up Meridian House, the car park below the ground, and its hours.

const SAVE := "user://mercery_test.save"
const UP := Vector3.UP

var _world: PortMaren


func _site(id: StringName) -> WorldMap.Site:
	for site in _world.skelmar.map.sites:
		if site.id == id:
			return site
	return null


func _start(at: Vector3, hour: float, people := 0) -> void:
	PortMaren.alone = false
	_world = PortMaren.new()
	_world.game.director.save_path = SAVE
	_world.game.profile.finished.append(Story.ORDER[-1])
	add_child(_world)
	PortMaren.alone = true
	_world.load_around(at)
	_world.day.hour = hour
	_world.day.hours_per_second = 0.0
	_world.day.weather.set_now(&"clear", false)
	_world.game.population.max_people = people
	if people == 0:
		_world.game.population.max_cars = 0
	_world.game.player.place(Transform3D(Basis.IDENTITY, at + UP * 0.3))
	await physics_frames(20)


func _end() -> void:
	Input.action_release("move_forward")
	_world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


## Walks her in a straight line across a site until she is there or time is up.
func _walk(site: WorldMap.Site, to: Vector3, frames := 1500) -> bool:
	var player := _world.game.player
	var goal := site.front * to
	Input.action_press("move_forward")
	for i in frames:
		var way := goal - player.global_position
		way.y = 0.0
		if way.length() < 0.35:
			break
		player.rig.yaw = atan2(-way.x, -way.z)
		await get_tree().physics_frame
	Input.action_release("move_forward")
	await physics_frames(30)
	var left := player.global_position - goal
	return Vector2(left.x, left.z).length() < 1.0


func test_the_district_is_laid_out() -> void:
	var map := SkelmarMap.plan(7)
	var towers := 0
	var tallest := 0.0
	var meridian := 0.0
	var designs := {}
	for lot in map.lots:
		if lot.style == &"office":
			towers += 1
			designs[Tower.TABLE[lot.design][8]] = true
			tallest = maxf(tallest, Tower.roof_of(Building.new(lot, 7)))
		elif lot.style == &"meridian":
			meridian = Tower.roof_of(Building.new(lot, 7))
	check(towers == Tower.TABLE.size(), "%d of %d towers found room" % [towers, Tower.TABLE.size()])
	check(designs.size() >= 8, "only %d kinds of tower" % designs.size())
	check(meridian >= 140.0 and meridian <= 155.0, "Meridian House is %.0f m high" % meridian)
	check(meridian > tallest + 10.0, "a tower of %.0f m beside it" % tallest)
	for id: StringName in [&"meridian_house", &"mercery_plaza", &"bank", &"grand_hotel", &"car_park"]:
		check(map.places.has(id), "%s has no place" % id)
	for id: StringName in [&"meridian_house", &"mercery_arcade", &"mercery_garage", &"mercery_passage", &"bank", &"grand_hotel"]:
		check(map.interiors.has(id), "%s has no room" % id)
	var taxis := map.parking_mix.values().count(&"taxi")
	check(taxis >= 2, "%d taxis at the hotel" % taxis)


func test_she_rides_up_to_the_terrace_and_down_again() -> void:
	await _start(Vector3(3765, 5.2, -49.0), 23.5)  # long after the lobby is left alone
	var house := _site(&"meridian_house")
	var game := _world.game
	var player := game.player
	var ground := house.front.origin.y
	check(await _walk(house, Vector3(0, 0, 12)), "she cannot walk into the lobby: %s" % (house.front.affine_inverse() * player.global_position))
	check(_world.atlas.interior_at(player.global_position) == &"meridian_house", "the lobby is no room")
	game.heat.level = 2  # a chase must not strand her
	check(await _walk(house, Vector3(0, 0, 25.4)), "she cannot get into the lift: %s" % (house.front.affine_inverse() * player.global_position))
	for way in 2:
		check(game.counters.offered() == &"lift", "nothing to press in the lift, going %s" % ["up", "down"][way])
		check(game.counters.prompt(&"lift")[1] == ["Up to the roof terrace", "Down to the lobby"][way], "the lift says %s" % game.counters.prompt(&"lift")[1])
		game.counters.use(&"lift")
		var lift: Lift = game.counters.others[&"lift"]
		var lowest := INF
		for i in 1200:
			await get_tree().physics_frame
			lowest = minf(lowest, player.global_position.y)
			if not lift.riding:
				break
		check(not lift.riding, "the lift never arrives")
		check(lowest > ground - 0.2, "she fell out of the lift")
		var high := player.global_position.y - ground
		if way == 0:
			check(absf(high - MeridianHouse.DECK) < 0.3, "she stands %.1f m up" % high)
			check(await _walk(house, Vector3(-2.5, 0, 12)), "she cannot walk on to the terrace")
			check(player.is_on_floor() and player.global_position.y - ground > 140.0, "she does not stand on the terrace: %.1f m" % (player.global_position.y - ground))
			await _walk(house, Vector3(-2.5, 0, 2.0), 500)  # the railing holds
			check(player.global_position.y - ground > 140.0, "she walked through the railing")
			check(player.health.current > 99.0, "the ride hurt her")
			check(await _walk(house, Vector3(0, 0, 18)) and await _walk(house, Vector3(0, 0, 25.4)), "she cannot get back into the lift")
		else:
			check(absf(high) < 0.3, "back down she stands at %.1f m" % high)
	var out := await _walk(house, Vector3(0, 0, 14))
	var lift: Lift = game.counters.others[&"lift"]
	check(out, "she cannot leave the lift: at %s, doors open %s, blocked %s, health %.0f, heat %d with %d constables" % [house.front.affine_inverse() * player.global_position,
		lift._open, not lift._doors[0][2].disabled, player.health.current, game.heat.level, game.dispatch.on_duty()])  # failed once in 40 times, never explained
	await _end()


func test_on_foot_from_the_square_to_the_car_park() -> void:
	await _start(Vector3(3765, 5.2, -29.0), 11.0)
	var square := _site(&"mercery_plaza")
	var player := _world.game.player
	player.place(square.front * Transform3D(Basis.IDENTITY, Vector3(9.1, 0.3, 39.0)))
	await physics_frames(10)
	check(await _walk(square, Vector3(9.1, 0, 60)), "the stair does not let her down: %s" % (square.front.affine_inverse() * player.global_position))
	check(await _walk(square, Vector3(9.1, 0, 148), 4000), "the passage does not reach the car park: %s" % (square.front.affine_inverse() * player.global_position))
	check(_world.atlas.interior_at(player.global_position) == &"mercery_garage", "she is not in the car park")
	check(absf(player.global_position.y - square.front.origin.y - MerceryGarage.FLOOR) < 0.3, "she stands at %.2f" % player.global_position.y)
	player.place(square.front * Transform3D(Basis.IDENTITY, Vector3(1.0, 0.3, 58.0)))
	await physics_frames(10)
	check(await _walk(square, Vector3(1.0, 0, 122), 4000), "Lantern Row is blocked: %s" % (square.front.affine_inverse() * player.global_position))
	await _end()


func test_a_car_drives_down_and_up_the_ramp() -> void:
	await _start(Vector3(3738.5, 5.2, 104.0), 11.0)
	var park := _site(&"car_park")
	var car := Car.create(&"saloon")
	var x := MerceryGarage.RAMP.get_center().x - 1.6
	car.transform = park.front * Transform3D(Basis(UP, PI), Vector3(x, 0.4, -5.0))
	add_child(car)
	await physics_frames(60)
	_world.game.player.enter_car(car)
	var health := car.health
	var drive := func(goal: float, toward: float) -> void:
		for i in 1800:
			var at: Vector3 = park.front.affine_inverse() * car.global_position
			if (goal - at.z) * toward < 0.0:
				break
			Input.action_press("accelerate" if toward > 0.0 else "brake", (0.45 if toward > 0.0 else 1.0) if absf(car.speed) < 4.0 else 0.0)
			await get_tree().physics_frame
		Input.action_release("accelerate")
		Input.action_release("brake")
	await drive.call(27.0, 1.0)
	car.linear_velocity = Vector3.ZERO
	await physics_frames(60)
	var at := park.front.affine_inverse() * car.global_position
	check(at.z > 25.0 and at.y < -2.0, "the car is at %s" % at)
	check(_world.atlas.interior_at(car.global_position) == &"mercery_garage", "it is not in the car park")
	await drive.call(-3.0, -1.0)  # backwards up again
	at = park.front.affine_inverse() * car.global_position
	check(at.z < 0.0 and at.y > -0.6, "it does not come up again: %s" % at)
	check(car.health > health * 0.9, "the ramp damages cars: %.0f of %.0f" % [car.health, health])
	_world.game.player.leave_car()
	car.queue_free()
	await _end()


func test_lunch_is_busy_and_the_night_is_not() -> void:
	await _start(Vector3(3765, 5.2, -10.0), 12.5, 60)
	var game := _world.game
	game.profile.day = 1
	await physics_frames(120 * 25)
	var taken := func() -> int:
		return _world.skelmar.spots_near(game.player.global_position, 90.0).filter(func(spot: DailyLife.Spot) -> bool: return game.population._spots.has(spot.ticket)).size()
	var open := func(hour: float) -> int:
		return _world.skelmar.spots_near(game.player.global_position, 90.0).filter(func(spot: DailyLife.Spot) -> bool: return spot.open(hour, 1, false)).size()
	var noon: int = taken.call()
	check(noon > 25, "%d people with something to do at half past twelve (%d places open)" % [noon, open.call(12.5)])
	var ground := _site(&"mercery_plaza").front.origin.y
	for person in game.population.people:
		var high := person.global_position.y - ground
		if _world.atlas.interior_at(person.global_position) in [&"mercery_passage", &"mercery_garage"]:
			high -= MerceryGarage.FLOOR
		check(high > -0.4 and high < 1.2, "somebody stands %.1f m over the square at %s" % [high, person.global_position])
	check(open.call(3.0) < open.call(12.5) * 0.12, "%d places open at three, %d at lunch" % [open.call(3.0), open.call(12.5)])
	_world.day.hour = 3.0
	await physics_frames(120 * 20)
	check(taken.call() < 5, "%d people still there at three" % taken.call())
	check(game.population.people.size() < 14, "%d people about at three" % game.population.people.size())
	await _end()


func test_a_room_at_the_hotel_and_work_on_this_side() -> void:
	await _start(Vector3(3615, 5.2, -27.0), 21.0)
	var game := _world.game
	var desk: Transform3D = _world.atlas.interiors[&"grand_hotel"].counter
	game.player.place(desk.translated(UP * 0.1))
	await physics_frames(20)
	check(game.counters.offered() == &"grand_hotel", "nobody offers her a room")
	game.profile.money = 500
	var day := game.profile.day
	game.counters.use(&"grand_hotel")
	for i in 900:
		await get_tree().physics_frame
		if not game.counters._waiting:
			break
	check(game.profile.money == 500 - Counters.ROOM and game.profile.day == day + 1, "%d marks left, day %d" % [game.profile.money, game.profile.day])
	game.jobs.rng.seed = 5
	for kind: StringName in [&"fare", &"parcels", &"recovery"]:
		var job := game.jobs.build(kind)
		for step in job.steps:
			check(step.at.x > PortMaren.FAR_SIDE, "%s sends her over the bridge: %s" % [kind, step.goal])
		if kind == &"parcels":
			check(job.steps.all(func(step: Dictionary) -> bool: return "," in step.goal), "parcels without an address: %s" % job.steps[0].goal)
		job.free()
	await _end()
