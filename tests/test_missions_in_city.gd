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
			if step.has("berth"):
				step.at = Berths.landing(step.berth)
				step.radius = 4.0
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
			check(step.has("berth") or road < (step.radius + 6.0 if step.get("by_car", false) else 45.0), "%s: %.0f m from a road" % [name, road])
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
			if step.has("quarry"):
				if game.player.car == null:
					game.player.enter_car(game.director.quarry.loan)
				game.director.quarry.car.take_damage(DamageInfo.make(5000.0, &"blunt", step.at, Vector3.FORWARD, game.player))
				await physics_frames(TICKS / 2)
				continue
			if step.has("at"):
				game.prepare_ground.call(step.at)
			if step.kind == "board":
				game.player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
				await physics_frames(TICKS / 2)
				check(game.player.nearest_car() is Boat, "no boat within reach of the jetty")
				if game.player.nearest_car():
					game.player.enter_car(game.player.nearest_car())
				await physics_frames(TICKS / 2)
				continue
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
			if step.kind == "flag" or step.kind == "slip":
				if step.kind == "slip" and not game.director.seen:
					game.director._on_alarm()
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
	check(Story.next(game.profile.finished) == StoryTwo.ORDER[0] and game.director.offered() == &"", "chapter two is offered without its island")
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


func test_steps_know_what_is_underfoot() -> void:
	_clean()
	var world := await _city()
	var map := world.city.map
	var on := func(at: Vector3) -> StringName:
		world.city.load_around(at)
		await physics_frames(3)
		return world._surface(at)
	var home := map.places[&"boatyard"] * Story.STAND
	check(await on.call(home) == &"stone", "the pavement is %s" % await on.call(home))
	var road := map.graph.roads[Course.nearest_on_road(map.graph, home).road]
	var middle := road.points[road.points.size() / 2]
	check(await on.call(middle) == &"tarmac", "the road is %s" % await on.call(middle))
	for room: Array in [[&"gun_shop", &"wood"], [&"safehouse", &"wood"], [&"clothes_shop", &"stone"], [&"garage", &"stone"]]:
		var spot: Vector3 = map.interiors[room[0]].counter.origin
		check(await on.call(spot) == room[1], "the floor of %s is %s" % [room[0], await on.call(spot)])
	var foot := WorldMap.polar(WorldMap.BAY_RADIUS, -30.0)
	var out := (WorldMap.BAY - foot).normalized() * 30.0
	var jetty := Vector3(foot.x + out.x, 0.6, foot.y + out.y)
	check(await on.call(jetty) == &"wood", "the jetty is %s" % await on.call(jetty))
	# Open ground, found by looking: the paved quayside, black sand, grass and the shallows.
	var found := {}
	for i in 90 * 90:
		var x := (i % 90 - 45) * 20.0 + 3.0
		var z := (i / 90 - 45) * 20.0 + 3.0
		var h := map.height(x, z)
		var clear := map.road_clearance(x, z)
		if clear < 2.0 or map.is_built(x, z, 3.0) or map.normal(x, z).y < 0.9:
			continue
		var district := map.district_at(Vector3(x, h, z))
		if district == &"harbour" and h > 3.0 and clear < 20.0:
			found.get_or_add(&"stone", Vector3(x, h, z))
		elif district == &"northshore" and h > 0.6 and h < 2.4:
			found.get_or_add(&"sand", Vector3(x, h, z))
		elif district == &"northshore" and h > 8.0 and h < 40.0:
			found.get_or_add(&"grass", Vector3(x, h, z))
		elif h < -0.2 and h > -0.8:
			found.get_or_add(&"water", Vector3(x, h, z))
	check(found.size() == 4, "found only %s" % [found.keys()])
	for wanted: StringName in found:
		check(await on.call(found[wanted]) == wanted, "%s at %s sounds like %s" % [wanted, found[wanted], await on.call(found[wanted])])
	_clean()


func test_oduya_hands_over_a_wrench_before_the_guards() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	var ines := game.player
	game.director.start(&"shift_change")
	check(not ines.weapons.any(func(owned: Weapon) -> bool: return owned.id == &"wrench"), "she had a wrench already")
	var step := game.director.mission.current()
	game.prepare_ground.call(step.at)
	ines.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
	Input.action_press("interact")
	await physics_frames(TICKS * 2)
	Input.action_release("interact")
	check(game.director.mission.index == 1, "step %d" % game.director.mission.index)
	check(ines.weapons.filter(func(owned: Weapon) -> bool: return owned.id == &"wrench").size() == 1, "no wrench with the work clothes")
	check(Profile.restore(SAVE).weapons.has(&"wrench"), "the wrench was not saved with the checkpoint")
	check(ines.weapon().id == &"fists", "it jumped into her hand early")
	game.director.mission.begin(2)
	check(not game.director.seen, "seen before the start")
	game.director._on_alarm()
	check(ines.weapon().id == &"wrench", "she faces the guards with %s" % ines.weapon().id)
	check(game.director.guards.all(func(guard: Guard) -> bool: return guard.weapon.is_melee()), "the dock guards have guns")
	# With a gun in her pocket the choice stays hers.
	ines.held = 0
	ines.give(&"pistol", 24)
	ines.held = 0
	game.director.mission.begin(2)
	check(not game.director.seen, "seen before the start")
	game.director._on_alarm()
	check(ines.weapon().id == &"fists", "her weapon was changed for her")
	game.director._hand_over(&"wrench")
	check(ines.weapons.size() == 3, "a second wrench")
	game.director.abandon()
	_clean()


func test_a_finished_job_can_be_played_again() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	for id in Story.ORDER.slice(0, 3):
		game.profile.finish(id)
	var finished := game.profile.finished.duplicate()
	game.profile.money = 1000
	var phone := game.interface.phone
	phone.open()
	phone.show_jobs()
	phone.show_finished()
	await get_tree().process_frame
	phone.leave()
	await physics_frames(TICKS)
	game.director.replay(&"dead_reckoning")
	check(game.director.mission != null and game.director.mission.id == &"dead_reckoning", "it did not start")
	check(Profile.restore(SAVE).job.get("replay", false), "not saved as a second go")
	var pay := game.director.mission.reward
	check(pay == int(Story.MISSIONS[&"dead_reckoning"].reward * 0.25), "pays %d" % pay)
	# Quit and come back in the middle of it.
	game.director.abandon()
	game.profile.job = {"id": &"dead_reckoning", "step": 0, "at": game.player.global_transform, "car": {}, "replay": true}
	check(game.director.resume() and game.director.mission.reward == pay, "a second go did not survive quitting")
	game.director.mission.begin(3)
	var step := game.director.mission.current()
	game.prepare_ground.call(step.at)
	game.player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
	await physics_frames(5)
	game.director.mission.ring(&"oduya")
	await physics_frames(TICKS / 4)
	check(game.director.mission == null, "it did not end")
	check(game.profile.money == 1000 + pay, "money is %d" % game.profile.money)
	check(game.profile.finished == finished, "the story moved: %s" % [game.profile.finished])
	check(game.director.offered() == Story.ORDER[3], "next is %s" % game.director.offered())
	_clean()


func test_people_walk_up_kerbs() -> void:
	_clean()
	var world := await _city()
	var game := world.game
	var ines := game.player
	var roads := world.city._roads
	var home: Vector3 = game.places[&"ferry_terminal"].origin
	var near := roads.strips.filter(func(strip: RoadBuilder.Strip) -> bool: return strip.rise > 0.0 and strip.pavement > 2.0)
	near.sort_custom(func(a: RoadBuilder.Strip, b: RoadBuilder.Strip) -> bool:
		return a.centre[a.centre.size() / 2].distance_to(home) < b.centre[b.centre.size() / 2].distance_to(home))
	for strip: RoadBuilder.Strip in near.slice(0, 3):
		var i := strip.centre.size() / 2
		var out := strip.right[i]
		var kerb := strip.centre[i] + out * strip.out
		game.prepare_ground.call(kerb)
		ines.place(Transform3D(Basis.IDENTITY, kerb - out + Vector3.UP * 0.1))
		ines.rig.yaw = atan2(-out.x, -out.z)
		await physics_frames(TICKS / 3)
		Input.action_press("move_forward")
		await physics_frames(TICKS * 2 / 3)
		Input.action_release("move_forward")
		var past := (ines.global_position - kerb).dot(out)
		check(past > 0.5, "Ines stopped %.2f m past the kerb at %s" % [past, kerb.snappedf(0.1)])
		var officer := Constable.new()
		officer.heat = game.heat
		officer.position = kerb - out + Vector3.UP * 0.1
		game.add_child(officer)
		officer.set_physics_process(false)
		for tick in TICKS * 2 / 3:
			officer._move(kerb + out * 1.5, Constable.RUN, 1.0 / TICKS)
			await get_tree().physics_frame
		past = (officer.global_position - kerb).dot(out)
		check(past > 0.5, "a constable stopped %.2f m past the kerb" % past)
		officer.queue_free()
	_clean()
