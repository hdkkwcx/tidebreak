extends TestCase
## Plays every story mission in Port Maren itself, and checks that each objective can be stood on and reached.

const TICKS := 120
const SAVE := "user://test_city.save"


func _city() -> PortMaren:
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	await physics_frames(20)
	return world


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func test_every_objective_has_room_and_ground() -> void:
	_clean()
	var world := await _city()
	var space := world.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.31
	body.height = 1.7
	for id in Story.ORDER:
		var mission := Story.build(id, world.game.places)
		for step in mission.steps:
			if not step.has("at"):
				continue
			var at: Vector3 = step.at
			world.city.load_around(at)
			world.game.player.place(Transform3D(Basis.IDENTITY, at + Vector3(0, 30, 0)))  # the city streams around her
			await physics_frames(4)
			var name := "%s '%s'" % [id, step.goal]
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 4.0, 1)
			var ground := space.intersect_ray(ray)
			check(not ground.is_empty(), name + ": no ground")
			if ground.is_empty():
				continue
			check(ground.position.y > 0.3, name + ": in the water")
			check(absf(ground.position.y - at.y) < step.radius * 0.6, "%s: ground is %.1f m off" % [name, ground.position.y - at.y])
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = body
			query.transform.origin = ground.position + Vector3.UP * 0.95
			query.collision_mask = 1
			query.exclude = [world.game.player.get_rid()]
			var blocked := space.intersect_shape(query, 1)
			check(blocked.is_empty(), name + ": something stands on it")
			var graph := world.city.map.graph
			var road := INF
			for r in graph.roads:
				for i in range(1, r.points.size()):
					road = minf(road, Geometry3D.get_closest_point_to_segment(at, r.points[i - 1], r.points[i]).distance_to(at))
			check(road < (step.radius + 6.0 if step.get("by_car", false) else 45.0), "%s: %.0f m from a road" % [name, road])
		mission.free()
	_clean()


func test_all_eight_missions_play_through_in_the_city() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	var car := Car.create(&"saloon")
	add_child(car)
	for id in Story.ORDER:
		check(game.director.offered() == id, "%s was not offered" % id)
		game.director.start(id)
		var why := [""]
		game.director.mission.failed.connect(func(reason: String) -> void: why[0] = reason)
		var turns := 0
		while game.director.mission and turns < 90:
			turns += 1
			var step := game.director.mission.current()
			if step.is_empty():
				break
			if step.has("at"):
				game.prepare_ground.call(step.at)
			if step.get("by_car", false):
				if game.player.car == null:
					car.linear_velocity = Vector3.ZERO
					game.player.enter_car(car)
				car.global_transform = Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.5)
				car.linear_velocity = Vector3.ZERO
			else:
				if game.player.car:
					game.player.leave_car()
				if step.has("at"):
					game.player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
			game.player.health.heal(100.0)
			if step.kind == "flag":
				for guard in game.director.guards:
					if is_instance_valid(guard) and not guard.health.dead:
						guard.take_damage(DamageInfo.make(500.0, &"bullet", guard.global_position, Vector3.FORWARD, game.player))
						break
			elif step.kind == "escape":
				game.heat.clear()
			Input.action_press("interact")
			await physics_frames(TICKS / 2)
		Input.action_release("interact")
		var at := game.director.mission.index if game.director.mission else -1
		check(game.profile.finished.has(id), "%s stopped at step %d (%s), health %.0f, heat %d" % [id, at, why[0], game.player.health.current, game.heat.level])
		if not game.profile.finished.has(id):
			game.director.abandon()
			game.profile.finish(id)
	check(Story.next(game.profile.finished) == &"", "the story is not over")
	_clean()


func test_a_job_in_hand_survives_quitting() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	game.profile.finish(&"slack_water")
	var garage: Transform3D = game.places[&"garage"]
	game.prepare_ground.call(garage.origin)
	game.player.place(Transform3D(garage.basis, garage * Story.STAND + Vector3.UP * 0.2))
	var car := Car.create(&"coupe")
	car.paint = Color(0.2, 0.5, 0.3)
	game.add_child(car)
	car.global_transform = Transform3D(garage.basis, garage * (Story.STAND + Vector3(0, 0.4, -5)))
	game.player.enter_car(car)
	game.player.leave_car()
	game.director.start(&"dead_reckoning")
	check(Profile.restore(SAVE) != null and Profile.restore(SAVE).job.get("step") == 0, "the start of the job was not saved")
	await physics_frames(TICKS / 2)
	game.player.place(Transform3D(garage.basis, garage * Story.STAND + Vector3.UP * 0.2))
	Input.action_press("interact")
	await physics_frames(TICKS * 5 / 2)
	Input.action_release("interact")
	check(game.director.mission.index == 1, "step %d" % game.director.mission.index)
	var stood := game.player.global_position
	check(game.interface.save_game(), "not saved on quitting")
	world.queue_free()
	await physics_frames(5)

	var again := await _city()
	game = again.game
	check(game.profile.job.get("step", -1) == 1, "the checkpoint was not saved: %s" % game.profile.job)
	again.enter(Profile.restore(SAVE))
	await physics_frames(10)
	var mission := game.director.mission
	check(mission != null and mission.id == &"dead_reckoning" and mission.index == 1, "came back to %s" % (mission.current() if mission else {}))
	check(game.player.global_position.distance_to(stood) < 2.0, "%.1f m from the checkpoint" % game.player.global_position.distance_to(stood))
	check(game.heat.level == 2, "quitting shook off the constables: heat %d" % game.heat.level)
	var ride := game.director._ride
	check(is_instance_valid(ride) and ride.spec.id == &"coupe" and ride.paint.is_equal_approx(Color(0.2, 0.5, 0.3)), "her car did not come back")
	game.director.abandon()
	check(game.profile.job.is_empty(), "a job she gave up is still kept")
	_clean()


func test_ringing_from_the_safehouse_ends_dead_reckoning() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	game.profile.finish(&"slack_water")
	game.director.start(&"dead_reckoning")
	game.director.mission.begin(3)
	var step := game.director.mission.current()
	game.prepare_ground.call(step.at)
	game.player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
	await get_tree().process_frame
	await get_tree().process_frame
	check(game.hud.hold.get("text", "") == step.goal, "no hold prompt: %s" % game.hud.hold)
	game.interface.phone.open()
	game.interface.phone._ring(&"oduya")
	await physics_frames(TICKS / 4)
	check(game.director.mission == null and game.profile.finished.has(&"dead_reckoning"), "the call did not finish the job")
	check(Profile.restore(SAVE).job.is_empty(), "a finished job is still kept")
	_clean()
