extends TestCase
## Chapter two on Skelmar: the data, the ground under every objective, and all eight jobs played through in the city.

const TICKS := 120
const SAVE := "user://test_chapter_two.save"

var _world: PortMaren


func _start() -> Game:
	_clean()
	PortMaren.alone = false
	_world = load("res://scenes/port_maren.tscn").instantiate()
	_world.game.director.save_path = SAVE
	add_child(_world)
	_world.game.population.max_cars = 0
	_world.game.population.max_people = 0
	_world.game.profile.finished.assign(Story.ORDER)
	_world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
	PortMaren.alone = true
	await physics_frames(20)
	return _world.game


func _clean() -> void:
	Input.action_release("interact")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func test_the_jobs_are_complete() -> void:
	var needs := {"reach": ["place", "radius"], "use": ["place", "radius", "seconds"], "wait": ["seconds"], "flag": ["flag"], "escape": ["heat"], "slip": ["place", "radius", "seen_goal"], "board": ["place", "lies", "boat"]}
	var pay := 0
	check(StoryTwo.ORDER.size() == 8 and StoryTwo.MISSIONS.size() == 8, "expected 8 jobs")
	for id in StoryTwo.ORDER:
		check(StoryTwo.MISSIONS.has(id) and not Story.MISSIONS.has(id), "%s is missing or there twice" % id)
		check(StoryTwo.MISSIONS[id].reward >= pay, "%s pays less than the one before" % id)
		pay = StoryTwo.MISSIONS[id].reward
		for step: Dictionary in StoryTwo.MISSIONS[id].steps:
			check(needs.has(step.kind) and not step.goal.is_empty(), "%s: bad step %s" % [id, step])
			for key: String in needs.get(step.kind, []):
				check(step.has(key), "%s: '%s' lacks %s" % [id, step.goal, key])
			check(not step.has("stands") or step.has("meets") and step.has("place"), "%s: nobody to stand there" % step.goal)
			for who: String in ["meets", "with"]:
				check(not step.has(who) or Cast.PEOPLE.has(step[who]), "%s: who is that" % step.goal)
	check(Story.next(Story.ORDER.duplicate()) == &"first_crossing", "chapter two does not follow")
	check(Story.next(Story.whole.duplicate()) == &"", "the story never ends")


func test_waiting_for_the_right_hour() -> void:
	var dry := Saltmarsh.LOW_ROAD - Causeways.SHUT_AT
	for i in 96:
		var hour := i * 0.25
		for what: StringName in Stage.HOURS:
			var to := Stage.hour_for(what, hour)
			check(to < 0.0 or Stage.hour_for(what, to) < 0.0, "%s from %.2f ends at %.2f, still too soon" % [what, hour, to])
		var ebb := Stage.hour_for(&"ebb", hour)
		var then := hour if ebb < 0.0 else ebb
		check(Causeways.level(then) < dry, "wading at %.2f after waiting from %.2f" % [then, hour])
		var flood := Stage.hour_for(&"flood", hour, 130.0)
		check(Causeways.level(flood) < dry + 0.01 and Causeways.level(flood + 135.0 / Stage.HOUR) > dry, "from %.2f the road shuts at another time than the clock says" % hour)
		var high := Stage.hour_for(&"high", hour)
		check(Causeways.level(hour if high < 0.0 else high) > 0.0, "no water for a barge from %.2f" % hour)


func test_suspicion_depends_on_the_distance() -> void:
	check(Shadow.rate(8.0) > Shadow.rate(20.0) and Shadow.rate(20.0) > 0.0, "being close does not matter")
	check(Shadow.rate(40.0) < 0.0, "he never calms down")


func test_every_objective_has_room_and_ground() -> void:
	var game := await _start()
	var space := _world.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.31
	body.height = 1.7
	for id in StoryTwo.ORDER:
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
				_world.load_around(at)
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
				var blocked := space.intersect_shape(query, 1)
				check(blocked.is_empty(), "%s: something stands on it at %s" % [one[1], at])
		mission.free()
	_clean()


func test_all_eight_jobs_play_through() -> void:
	var game := await _start()
	var director := game.director
	for id in StoryTwo.ORDER:
		check(director.offered() == id, "%s was not offered but '%s'" % [id, director.offered()])
		var first: Vector3 = director.places()[Story.jobs[id].start].origin
		game.prepare_ground.call(first)
		game.player.place(Transform3D(Basis.IDENTITY, director.places()[Story.jobs[id].start] * Story.STAND + Vector3.UP * 0.2))
		var car := Car.create(&"saloon")
		car.handbrake = true
		car.position = game.player.global_position + Vector3(0, 0.6, 4.0)
		game.add_child(car)
		director.start(id)
		var why := [""]
		director.mission.failed.connect(func(reason: String) -> void: why[0] = reason)
		var turns := 0
		while director.mission and director.mission.id == id and director.mission.running and turns < 110:
			turns += 1
			await _do_step(game, car)
		Input.action_release("interact")
		await physics_frames(2)
		var at := director.mission.index if director.mission else -1
		check(game.profile.finished.has(id), "%s stopped at step %d (%s), health %.0f, heat %d" % [id, at, why[0], game.player.health.current, game.heat.level])
		if not game.profile.finished.has(id):
			director.abandon()
			game.profile.finish(id)
		await physics_frames(5)
		if player_has(game, car):
			game.player.leave_car()
		car.queue_free()
		check(director.stage.companion == null and director.stage.barge == null, "%s left something behind" % id)
	check(Story.next(game.profile.finished) == StoryThree.ORDER[0], "chapter three does not follow")
	_clean()


func player_has(game: Game, car: Car) -> bool:
	return game.player.car == car


## One go at whatever the job asks for now, by the shortest way: put there instead of driving.
func _do_step(game: Game, car: Car) -> void:
	var director := game.director
	var step := director.mission.current()
	var player := game.player
	if step.kind != "use":
		Input.action_release("interact")
	if step.has("at"):
		game.prepare_ground.call(step.at)
	if step.has("shadow"):
		var shadow := director.quarry as Shadow
		check(shadow != null and is_instance_valid(shadow.car), "nobody to follow")
		if player.car == null:
			player.enter_car(shadow.loan)
		await physics_frames(TICKS / 4)
		game.prepare_ground.call(shadow.errand.to)
		shadow.car.global_position = shadow.errand.to + Vector3(3, 0.6, 0)
		player.car.global_position = shadow.errand.to + Vector3(45, 0.6, 0)
		await physics_frames(TICKS / 2)
		return
	if step.has("wheels"):
		check(is_instance_valid(director.stage.wheels), "no lorry")
		if player.car:
			player.leave_car()
		player.enter_car(director.stage.wheels)
		await physics_frames(TICKS / 4)
		return
	if step.kind == "board":
		check(is_instance_valid(director.stage._boat), "no boat")
		player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
		await physics_frames(TICKS / 2)
		check(player.nearest_car() is Boat, "the boat is out of reach from the quay")
		player.enter_car(director.stage._boat)
		await physics_frames(TICKS / 4)
		return
	if step.get("afloat", false):
		check(is_instance_valid(director.stage.barge), "no barge")
		var lies := StoryTwo._afloat(StoryTwo.QUAY_END - 24.0, 1.0)
		player.car.global_transform = lies.translated(Vector3.UP * 0.1)
		player.car.linear_velocity = Vector3.ZERO
	elif step.get("by_car", false):
		if player.car is Boat:
			player.leave_car()
		if player.car == null:
			car.global_transform = Transform3D(Basis.IDENTITY, step.at + Vector3(step.radius + 8.0, 1.0, 0))  # not there yet
			car.linear_velocity = Vector3.ZERO
			player.enter_car(car)
		await physics_frames(3)
		if step.has("with"):
			check(is_instance_valid(director.stage.companion) and director.stage.companion.get_parent() == player.car, "'%s': nobody beside her: %s in %s" % [step.goal, director.stage.companion, player.car])
		player.car.global_transform = Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.5)
		player.car.linear_velocity = Vector3.ZERO
	elif step.kind != "escape":
		if player.car:
			player.leave_car()
		if step.has("at"):
			player.place(Transform3D(Basis.IDENTITY, step.at + Vector3.UP * 0.2))
	player.health.heal(100.0)
	if step.kind == "flag" or step.kind == "slip":
		if step.kind == "slip" and not director.seen:
			director._on_alarm()
		for guard in director.guards:
			if is_instance_valid(guard) and not guard.health.dead:
				guard.take_damage(DamageInfo.make(500.0, &"bullet", guard.global_position, Vector3.FORWARD, player))
				break
	elif step.kind == "escape":
		game.heat.clear()
	if step.kind == "use":
		Input.action_press("interact")
	await physics_frames(TICKS / 2)
