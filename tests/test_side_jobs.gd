extends TestCase
## Plays one job of every kind in the city, moving her from goal to goal.

const TICKS := 120
const SAVE := "user://test_jobs.save"


func test_every_kind_of_job_can_be_done_and_pays() -> void:
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	var game := world.game
	game.population.max_cars = 0
	game.population.max_people = 0
	await physics_frames(20)
	var mine := Car.create(&"saloon")
	add_child(mine)
	game.jobs.rng.seed = 4
	game.jobs.refresh()
	check(game.jobs.offers.size() == SideJobs.KINDS.size() - 1, "%d offers" % game.jobs.offers.size())
	for offer in game.jobs.offers.duplicate():
		check(offer.pay >= 60 and offer.pay <= 900, "%s pays %d" % [offer.id, offer.pay])
		var before := game.profile.money
		(offer.start as Callable).call()
		var turns := 0
		var why := [""]
		game.director.mission.failed.connect(func(reason: String) -> void: why[0] = reason)
		while game.director.mission and turns < 40 and why[0] == "":
			turns += 1
			var step := game.director.mission.current()
			if step.is_empty():
				break
			if step.has("at"):
				world.city.load_around(step.at)
			if step.has("target"):
				await physics_frames(5)
				game.player.place(Transform3D(Basis.IDENTITY, step.at + Vector3(2.5, 0.2, 0)))
				await physics_frames(5)
				game.player.enter_car(game.jobs._target)
			elif step.get("by_car", false):
				if game.player.car == null:
					game.player.enter_car(mine)
				game.player.car.linear_velocity = Vector3.ZERO
				game.player.car.global_position = step.at + Vector3.UP * 0.4
				game.player.car.reset_physics_interpolation()
			else:
				if game.player.car:
					game.player.leave_car()
				if step.has("at"):
					game.player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
			for guard in game.director.guards:
				if is_instance_valid(guard) and not guard.health.dead:
					guard.take_damage(DamageInfo.make(500.0, &"bullet", guard.global_position, Vector3.FORWARD, game.player))
			Input.action_press("interact")
			await physics_frames(TICKS)
			Input.action_release("interact")
			game.player.health.heal(100.0)
		var index := game.director.mission.index if game.director.mission else -1
		check(game.director.mission == null and game.profile.money > before, "%s stopped at step %d %s" % [offer.id, index, why[0]])
		game.director.abandon()
		await physics_frames(5)
	check(game.profile.finished.is_empty(), "a job counted as story progress")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _city() -> PortMaren:
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	await physics_frames(20)
	return world


func _take(game: Game, kind: StringName) -> void:
	game.jobs.rng.seed = 4
	game.jobs.refresh()
	(game.jobs.offers.filter(func(offer: Dictionary) -> bool: return offer.id == kind)[0].start as Callable).call()


## Quits with whatever is in hand and starts the game again from the save.
func _quit_and_return(world: PortMaren) -> PortMaren:
	check(world.game.interface.save_game(), "not saved on quitting")
	world.queue_free()
	await physics_frames(5)
	var again := await _city()
	again.enter(Profile.restore(SAVE))
	await physics_frames(10)
	return again


func _drive_to(game: Game, car: Car, at: Vector3) -> void:
	game.prepare_ground.call(at)
	car.linear_velocity = Vector3.ZERO
	car.global_position = at + Vector3.UP * 0.4
	car.reset_physics_interpolation()
	if game.player.car == null:
		game.player.enter_car(car)
	await physics_frames(TICKS)


func test_a_fare_survives_quitting() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	_take(game, &"fare")
	var car := Car.create(&"saloon")
	car.paint = Color(0.2, 0.5, 0.3)
	game.add_child(car)
	await _drive_to(game, car, game.director.mission.current().at)
	check(game.director.mission.index == 1, "the passenger did not get in")
	var goal: Vector3 = game.director.mission.current().at
	var pay := game.director.mission.reward
	var left := game.director.mission.time_left()
	var stood := car.global_position
	world = await _quit_and_return(world)
	game = world.game
	var mission := game.director.mission
	check(mission != null and mission.index == 1 and mission.reward == pay, "came back to %s" % (mission.current() if mission else {}))
	if mission == null:
		return
	check((mission.current().at as Vector3).is_equal_approx(goal), "they want to go somewhere else now")
	check(mission.time_left() <= left and mission.time_left() > left - 5.0, "%.1f s left, it was %.1f" % [mission.time_left(), left])
	check(game.player.car != null and game.player.car.paint.is_equal_approx(Color(0.2, 0.5, 0.3)), "she is not in her car")
	check(game.player.global_position.distance_to(stood) < 4.0, "%.1f m from where she was" % game.player.global_position.distance_to(stood))
	check(is_instance_valid(game.jobs._rider) and game.jobs._rider.get_parent() == game.player.car, "the passenger is not beside her")
	var before := game.profile.money
	await _drive_to(game, game.player.car, goal)
	check(game.director.mission == null and game.profile.money == before + pay, "the fare did not pay")
	check(Profile.restore(SAVE).job.is_empty(), "a job that is done is still kept")
	world.queue_free()
	await physics_frames(5)
	_clean()


func test_a_recovered_car_survives_quitting() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	_take(game, &"recovery")
	var type := game.jobs._target.spec.id
	world = await _quit_and_return(world)  # before she has found it
	game = world.game
	check(game.director.mission != null and game.director.mission.index == 0, "the job is gone")
	check(is_instance_valid(game.jobs._target) and game.jobs._target.spec.id == type, "another car, or none")
	game.jobs._target.health *= 0.8
	await _drive_to(game, game.jobs._target, game.jobs._target.global_position)
	check(game.director.mission.index == 1, "she has the car, but step %d" % game.director.mission.index)
	var pay := game.director.mission.reward
	world = await _quit_and_return(world)
	game = world.game
	check(game.director.mission != null and game.director.mission.index == 1, "the job is gone")
	check(game.player.car != null and game.player.car == game.jobs._target, "she is not in the car she fetched")
	await physics_frames(5)
	check(game.director.mission.reward == pay, "it would pay %d, it was %d" % [game.director.mission.reward, pay])
	check(get_tree().get_nodes_in_group("cars").filter(func(car: Car) -> bool: return car.spec.id == type and car.global_position.distance_to(game.player.global_position) < 8.0).size() == 1, "there are two of it")
	game.director.abandon()
	await physics_frames(5)
	check(game.profile.job.is_empty(), "a job she gave up is still kept")
	world.queue_free()
	await physics_frames(5)
	_clean()


func test_a_fight_goes_on_with_those_still_standing() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	_take(game, &"clearance")
	var spot: Vector3 = game.director.mission.current().at
	game.prepare_ground.call(spot)
	game.player.place(Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.2))
	await physics_frames(20)
	check(game.director.guards.size() == 4, "%d toughs" % game.director.guards.size())
	game.director.guards[0].take_damage(DamageInfo.make(500.0, &"bullet", spot, Vector3.FORWARD, game.player))
	await physics_frames(2)
	game.player.health.heal(100.0)
	world = await _quit_and_return(world)
	game = world.game
	check(game.director.mission != null and game.director.guards.size() == 3, "%d toughs left" % game.director.guards.size())
	# Failing and quitting before a second try leaves the second try waiting.
	game.director.mission.fail("Trial")
	world = await _quit_and_return(world)
	check(world.game.director.mission != null and world.game.director.mission.running, "a failed job is gone after quitting")
	world.queue_free()
	await physics_frames(5)
	_clean()


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
