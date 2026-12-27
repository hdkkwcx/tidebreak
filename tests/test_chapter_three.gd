extends TestCase
## Chapter three on Sollen Field: the data, the ground under every goal, all three jobs played through, a plane that got away, and coming
## back from a save in the middle of it.

const SAVE := "user://test_chapter_three.save"
const TICKS := 120

var world: PortMaren


func _start(from_save := false) -> Game:
	if not from_save:
		_clean()
	PortMaren.alone = false
	PortMaren.without_base = false
	world = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	PortMaren.alone = true
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	world.day.hours_per_second = 0.0
	if from_save:
		world.enter(Profile.restore(SAVE))
		await physics_frames(200)
	else:
		world.day.hour = 13.0
		world.game.profile.finished.assign(Story.ORDER + StoryTwo.ORDER)
		world.load_around(SollenWay.gate())
		await physics_frames(20)
	PortMaren.without_base = true
	return world.game


func _stop() -> void:
	Input.action_release("interact")
	world.queue_free()
	await physics_frames(10)


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _put(at: Vector3) -> void:
	var player := world.game.player
	if player.car:
		player.leave_car()
	world.load_around(at)
	player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.2))
	await physics_frames(30)


func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * 20.0):
		if done.call():
			return true
		await physics_frames(6)
	return done.call()


## Holds interact at a step's place until the job has gone on or is done.
func _use() -> void:
	var director := world.game.director
	var id := director.mission.id
	var from := director.mission.index
	await _put(director.mission.current().at)
	Input.action_press("interact")
	var goes_on := func() -> bool: return director.mission == null or director.mission.index != from
	check(await _until(goes_on, 7.0), "%s stays at step %d" % [id, from])
	Input.action_release("interact")
	await physics_frames(6)


func _expect(step: int, words: String) -> bool:
	var mission := world.game.director.mission
	var right := mission != null and mission.running and mission.index == step
	check(right, "%s: at %s" % [words, mission.current().get("goal", "the end") if mission else "no job"])
	return right


func test_the_jobs_are_complete() -> void:
	var needs := {"reach": ["place", "radius"], "use": ["place", "radius", "seconds"], "flag": ["flag"]}
	check(StoryThree.ORDER.size() == 3 and StoryThree.MISSIONS.size() == 3, "expected 3 jobs")
	for id in StoryThree.ORDER:
		check(StoryThree.MISSIONS.has(id) and not Story.MISSIONS.has(id) and not StoryTwo.MISSIONS.has(id), "%s is missing or there twice" % id)
		for step: Dictionary in StoryThree.MISSIONS[id].steps:
			check(needs.has(step.kind) and not step.goal.is_empty(), "%s: bad step %s" % [id, step])
			for key: String in needs.get(step.kind, []):
				check(step.has(key), "%s: '%s' lacks %s" % [id, step.goal, key])
			check(not step.has("meets") or Cast.PEOPLE.has(step.meets), "%s: who is that" % step.goal)
	check(Story.next(Story.ORDER + StoryTwo.ORDER) == &"empty_water", "chapter three does not follow")
	check(Story.next(Story.whole.duplicate()) == &"", "the story never ends")


func test_every_goal_has_room_and_ground() -> void:
	var game := await _start()
	var space := world.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.31
	body.height = 1.7
	for id in StoryThree.ORDER:
		check(Story.is_reachable(id, game.director.places()), "%s cannot be reached" % id)
		var mission := Story.build(id, game.director.places())
		for step in mission.steps:
			var tries: Array[Array] = []
			if step.has("at"):
				tries.append([step.at, "%s '%s'" % [id, step.goal]])
			if step.has("stands"):
				tries.append([(game.director.places()[step.place] as Transform3D) * (step.stands[0] as Vector3), "%s, %s waiting" % [id, step.meets]])
			for one in tries:
				var at: Vector3 = one[0]
				world.load_around(at)
				game.player.place(Transform3D(Basis.IDENTITY, at + Vector3(0, 30, 0)))
				await physics_frames(4)
				var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, at + Vector3.DOWN * 3.0, 1))
				check(not ground.is_empty(), "%s: no ground at %s" % [one[1], at])
				if ground.is_empty():
					continue
				check(absf(ground.position.y - at.y) < 0.8, "%s: ground is %.1f m off" % [one[1], ground.position.y - at.y])
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = body
				query.transform.origin = ground.position + Vector3.UP * 0.95
				query.collision_mask = 1
				check(space.intersect_shape(query, 1).is_empty(), "%s: something stands on it at %s" % [one[1], at])
		mission.free()
	await _stop()


func test_all_three_jobs_play_through() -> void:
	var game := await _start()
	var director := game.director
	var garrison := game.field.garrison
	garrison.posts.clear()  # what they do is tested in test_garrison
	game.player.health.maximum = 100000.0
	game.player.health.current = 100000.0
	check(director.offered() == &"empty_water", "'%s' is offered" % director.offered())

	director.start(&"empty_water")
	await _use()
	if _expect(1, "Osmund has spoken"):
		await _until(func() -> bool: return game.profile.hour > 21.0, 5.0)
		check(game.profile.hour > 21.0, "it is %.1f o'clock on the lookout" % game.profile.hour)
		await _put(director.mission.current().at)
	if _expect(2, "she has seen the lights"):
		await _put(director.mission.current().at)
	if _expect(3, "she is on the island"):
		await _use()
	if _expect(4, "she has the roll"):
		await _put(director.mission.current().at)
	if _expect(5, "she is off the island"):
		await _use()
	check(game.profile.finished.has(&"empty_water") and director.offered() == &"borrowed_wings", "'%s' comes next" % director.offered())

	director.start(&"borrowed_wings")
	await _use()
	if _expect(1, "Tove has spoken"):
		await _put(director.mission.current().at)
	if _expect(2, "she is on the island again"):
		var craft := Car.create(&"dipper") as Aircraft
		craft.set_meta(&"field", true)
		craft.transform = Transform3D(Basis.IDENTITY, game.player.global_position + Vector3(0, 0.4, -9.0))
		game.add_child(craft)
		game.player.enter_car(craft)
		await physics_frames(6)
		_expect(3, "she sits in a helicopter")
		check(director._note_car().is_empty(), "a borrowed helicopter is saved with the job")
		garrison.sound_alarm()
		var out := SollenMap.at(Vector2(-900, 200))
		craft.global_position = Vector3(out.x, 40.0, out.y)
		await physics_frames(12)
		_expect(3, "they are still after her")
		garrison.call_off("")
		await physics_frames(6)
	if _expect(4, "they have given up"):
		var pad: Transform3D = game.places[&"yard_pad"]
		world.load_around(pad.origin)
		var craft := game.player.car
		craft.global_transform = pad.translated(Vector3.UP * 0.5)
		craft.linear_velocity = Vector3.ZERO
		craft.angular_velocity = Vector3.ZERO
		await _until(func() -> bool: return game.profile.finished.has(&"borrowed_wings"), 8.0)
	check(game.profile.finished.has(&"borrowed_wings"), "she never lands")
	check(game.profile.hangar.size() == 1 and game.profile.hangar[0].pad == &"yard_pad", "the helicopter is not hers: %s" % [game.profile.hangar])

	director.start(&"last_load")
	await physics_frames(6)
	check(is_instance_valid(game.field.timetable.plane) and game.field.timetable.held, "no plane is being loaded")
	await _put(director.mission.current().at)
	if _expect(1, "she is there in time"):
		var plane := game.field.timetable.plane
		check(await _until(func() -> bool: return plane.speed > 4.0, 14.0), "the plane does not set off")
		plane.take_damage(DamageInfo.make(CargoPlane.TOUGH + 1.0, &"bullet", plane.global_position, Vector3.FORWARD, game.player))
		await _until(func() -> bool: return director.mission.index == 2, 10.0)
	if _expect(2, "the plane has stopped"):
		await physics_frames(30)
		var hold: Vector3 = director.mission.current().at
		check(hold.distance_to(game.field.timetable.plane.global_position) < 14.0, "the hold is marked %.0f m from the plane" % hold.distance_to(game.field.timetable.plane.global_position))
		await _use()
	if _expect(3, "she has the deeds"):
		garrison.call_off("")
		await _put(director.mission.current().at)
	if _expect(4, "she is away with them"):
		await _use()
	check(game.profile.finished.has(&"last_load"), "the last job does not end")
	check(Story.next(game.profile.finished) == &"" and not game.field.timetable.held, "the story is not over, or it keeps the plane")
	await _stop()
	_clean()


func test_a_plane_that_got_away_comes_back() -> void:
	var game := await _start()
	var director := game.director
	game.field.garrison.posts.clear()
	game.profile.finished.assign(Story.whole.slice(0, -1))
	await _put(SollenWay.gate() + Vector3(24, 0, 0))
	director.start(&"last_load")
	await physics_frames(12)
	if _expect(1, "she is on the island"):
		game.field.timetable.plane.begin(CargoPlane.Leg.CLIMB)
		await physics_frames(12)
		check(director._failed_for >= 0.0 and not director.mission.running, "nobody minds that it is gone")
		director._retry()
		await physics_frames(12)
		_expect(1, "a second try")
		check(is_instance_valid(game.field.timetable.plane) and game.field.timetable.plane.leg == CargoPlane.Leg.TAXI_OUT, "there is no second plane")
	await _stop()
	_clean()


func test_the_hold_is_there_after_a_pause() -> void:
	var game := await _start()
	game.field.garrison.posts.clear()
	game.profile.finished.assign(Story.whole.slice(0, -1))
	await _put(SollenWay.gate() + Vector3(24, 0, 0))
	game.director.start(&"last_load")
	game.director.mission.begin(2)
	await physics_frames(12)
	game.director._keep_job()
	check(game.interface.save_game(), "not saved")
	await _stop()
	game = await _start(true)
	if _expect(2, "she comes back"):
		var plane := game.field.timetable.plane
		check(is_instance_valid(plane) and plane.is_halted, "there is no plane to unload")
		game.field.garrison.posts.clear()
		await _use()
		_expect(3, "the deeds are hers")
	await _stop()
	_clean()


func test_an_open_day() -> void:
	var game := await _start()
	var garrison := game.field.garrison
	var races := game.races
	await _put(SollenWay.gate() + Vector3(24, 0, 0))
	var way := Course.route_points(game.graph, game.places[&"library"].origin, game.field.spot(&"field_office", Vector3.ZERO))
	check(way.size() > 20, "no course leads to the base")
	check(garrison.interest(20.0) == 1.0 and not races.known().has(&"open_day"), "the base is open before the story says so")
	game.profile.finished.assign(Story.whole)
	await physics_frames(90)
	check(garrison.interest(20.0) == 0.0, "visitors are not welcome")
	check(races.known().has(&"open_day") and races.closed_now(&"open_day") == "", "no race on open day: %s" % races.closed_now(&"open_day"))
	world.day.hour = 20.0
	await physics_frames(6)
	check(garrison.interest(20.0) == 1.0, "the gates are open at night")
	check(races.closed_now(&"open_day").contains("ten to five"), "the race is on at night: '%s'" % races.closed_now(&"open_day"))
	await _stop()
	_clean()
