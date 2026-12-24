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
	check(game.jobs.offers.size() == SideJobs.KINDS.size(), "%d offers" % game.jobs.offers.size())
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
