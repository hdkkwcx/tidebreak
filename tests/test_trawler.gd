extends TestCase
## The Marthe Elin: her day by the clock, near and far, what she does about things in her way, her deck, and what happens when she is taken.

const TICKS := 120
const SAVE := "user://test_trawler.save"
const HULL: Array[Vector3] = [Vector3(-2.9, 0, 9.5), Vector3(2.9, 0, 9.5), Vector3(-2.9, 0, 0), Vector3(2.9, 0, 0), Vector3(-2.0, 0, -7), Vector3(2.0, 0, -7), Vector3(0, 0, -9.5)]

var _alone := false


func _city(hour: float) -> PortMaren:
	_alone = PortMaren.alone
	PortMaren.alone = true
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	await physics_frames(5)
	world.game.counters.set_hour.call(hour)
	await physics_frames(5)
	return world


func _close(world: PortMaren) -> void:
	PortMaren.alone = _alone
	world.queue_free()
	await physics_frames(3)


func _visit(world: PortMaren, at: Vector3) -> void:
	world.game.prepare_ground.call(at)
	world.game.player.place(Transform3D(Basis.IDENTITY, at))
	await physics_frames(12)


## Onto her deck, abaft the winch.
func _aboard(world: PortMaren) -> Trawler:
	await _visit(world, world.trawler.place() * Vector3(30, 3, 0))
	var ship := world.trawler.trawler
	if ship:
		world.game.player.place(ship.global_transform * Transform3D(Basis.IDENTITY, Vector3(-1.4, Trawler.DECK + 0.1, 4.8)))
		await physics_frames(30)
	return ship


func test_her_day_has_no_gaps_and_ends_where_it_began() -> void:
	Sea.map = WorldMap.create(7)
	check(TrawlerDay.due(3.0) == 0.0 and is_equal_approx(TrawlerDay.due(18.0), TrawlerDay.length()), "she is not at her berth at night")
	check(TrawlerDay.pose(0.0).is_equal_approx(TrawlerDay.berth()) and TrawlerDay.pose(TrawlerDay.length()).is_equal_approx(TrawlerDay.berth()), "the course does not end at the berth")
	var before := TrawlerDay.pose(TrawlerDay.due(4.9)).origin
	var fastest := 0.0
	var hour := 4.9
	while hour < 15.2:
		hour += 1.0 / 120.0
		var now := TrawlerDay.pose(TrawlerDay.due(hour)).origin
		fastest = maxf(fastest, now.distance_to(before))
		before = now
	check(fastest < 4.6, "she makes %.1f m in one second" % fastest)
	var kinds: Array = TrawlerDay.legs().map(func(leg: Dictionary) -> int: return leg.leg)
	check(kinds.count(TrawlerDay.Leg.TOW) >= 2 and kinds.count(TrawlerDay.Leg.HAUL) >= 2, "she does not fish: %s" % [kinds])
	for leg in TrawlerDay.legs():
		if leg.leg == TrawlerDay.Leg.TOW:
			var pace: float = (leg.to - leg.from) / (leg.until - leg.since) / 120.0
			check(pace > 1.2 and pace < 2.8, "she tows at %.1f m/s" % pace)
	check(TrawlerDay.leg_at(TrawlerDay.due(8.0), 8.0) == TrawlerDay.Leg.TOW and TrawlerDay.leg_at(TrawlerDay.due(10.0), 10.0) == TrawlerDay.Leg.HAUL, "wrong work for the hour")


func test_nothing_lies_in_her_course() -> void:
	Sea.map = WorldMap.create(7)
	var least := INF
	var post := INF
	var jetty := INF
	var race := INF
	for i in int(TrawlerDay.length()):
		var at := TrawlerDay.pose(i)
		for corner in HULL:
			var p := at * corner
			least = minf(least, Sea.depth(p.x, p.z))
		for letter in LettersText.ALL:
			if letter.get("afloat", false):
				post = minf(post, at.origin.distance_to(Vector3(letter.at.x, 0, letter.at.y)))
		for id: StringName in Berths.JETTIES:
			jetty = minf(jetty, at.origin.distance_to(Berths.landing(id)))
		for buoy: Vector2 in Races.course(&"skerries").buoys:
			race = minf(race, at.origin.distance_to(Vector3(buoy.x, 0, buoy.y)))
		check(at.origin.length() < Boat.CURRENT_RANGE, "the current gets hold of her at %d m" % i)
	print("least depth %.1f, letter %.0f m, jetty %.0f m, race %.0f m" % [least, post, jetty, race])
	check(least > CarSpec.named(&"trawler").draft + 0.5, "only %.1f m of water" % least)
	check(post > 60.0 and jetty > 40.0 and race > 60.0, "too near a letter (%.0f), a jetty (%.0f) or the race (%.0f)" % [post, jetty, race])


## Three days with the clock running fast and nobody near.
func test_far_away_she_goes_by_the_clock() -> void:
	var world := await _city(4.0)
	var service := world.trawler
	await _visit(world, world.city.map.places[&"boatyard"].origin + Vector3(0, 0.3, 0))
	await _visit(world, Vector3(250, 60, -900))
	check(service.trawler == null, "real although she is %.0f m off" % service.place().origin.distance_to(world.game.player.global_position))
	world.day.hours_per_second = 0.5
	var ground := INF
	var strays := 0.0
	for i in 60 * 48 * 3:
		world.game.player.velocity = Vector3.ZERO
		await get_tree().physics_frame
		var at := service.place()
		for corner in HULL:
			var p := at * corner
			ground = minf(ground, Sea.depth(p.x, p.z))
		if service._away(at.origin) > TrawlerService.SHOWN and world.day.hour > 5.2 and world.day.hour < 14.8:
			strays = maxf(strays, absf(service.along - service.due()))
	check(ground > 2.6, "aground: %.1f m" % ground)
	check(strays < 30.0, "%.0f m from where the clock wants her" % strays)
	await _close(world)


func test_from_number_to_body_and_back_without_a_jump() -> void:
	var world := await _city(8.0)
	var service := world.trawler
	var there := service.place().origin
	var out := there.normalized() * -1.0
	await _visit(world, Vector3(250, 60, -900))
	await _visit(world, there + out * (TrawlerService.BECOMES_REAL + 60.0) + Vector3(0, 40, 0))
	check(service.trawler == null and service._picture.visible, "she is not a picture there")
	var before := service.place()
	world.game.player.place(Transform3D(Basis.IDENTITY, there + out * (TrawlerService.BECOMES_REAL - 40.0)))
	await physics_frames(2)
	check(service.trawler != null and not service._picture.visible, "she is not real, or there twice")
	var worst := 0.0
	var low := INF
	var high := -INF
	for i in TICKS * 6:
		await get_tree().physics_frame
		var now := service.place()
		worst = maxf(worst, now.origin.distance_to(before.origin))
		before = now
		low = minf(low, now.origin.y)
		high = maxf(high, now.origin.y)
		if i % 60 == 0:  # she hangs in the air there otherwise
			world.game.player.place(Transform3D(Basis.IDENTITY, there + out * (TrawlerService.BECOMES_REAL - 40.0)))
	check(worst < 0.12, "a jump of %.2f m" % worst)
	check(high - low < 1.3 and absf((high + low) * 0.5 + 2.1) < 0.5, "she bobs between %.2f and %.2f" % [low, high])
	check(service.trawler.crewed and service.crew.size() == 2 and service.trawler._warps[0].visible, "no crew, or no net out")
	world.game.player.place(Transform3D(Basis.IDENTITY, there + out * (TrawlerService.FADES_AT + 60.0)))
	await physics_frames(3)
	check(service.trawler == null and service._picture.visible and service.place().origin.distance_to(before.origin) < 1.5, "she jumped %.1f m on the way back" % service.place().origin.distance_to(before.origin))
	await _close(world)


func test_she_looks_where_she_goes() -> void:
	var world := await _city(5.9)
	var service := world.trawler
	var ines := world.game.player
	await _visit(world, service.place() * Vector3(40, 3, -10))
	var ship := service.trawler
	check(ship != null, "she is not real")
	# Someone swimming close before her bow makes her stop, someone further off is passed at a distance.
	for ahead: float in [34.0, 60.0]:
		ines.place(Transform3D(Basis.IDENTITY, TrawlerDay.pose(service.along + ahead, service.aside).origin + Vector3.DOWN * 1.1))
		var closest := INF
		var slowest := INF
		for i in TICKS * 24:
			await get_tree().physics_frame
			var p := ship.global_transform.affine_inverse() * ines.global_position
			slowest = minf(slowest, ship.speed)
			closest = minf(closest, Vector2(maxf(absf(p.x) - 2.9, 0.0), maxf(absf(p.z) - 9.5, 0.0)).length())
		check(closest > 2.0 and ines.health.current == ines.health.maximum, "%.1f m from a swimmer %.0f m before her" % [closest, ahead])
		check(ahead > 40.0 or slowest < 1.0, "she never slowed down for her: %.1f m/s" % slowest)
		ines.place(Transform3D(Basis.IDENTITY, TrawlerDay.pose(service.along + ahead, 60.0).origin + Vector3.DOWN * 1.1))
		await physics_frames(TICKS * 30)
	var course := TrawlerDay.pose(service.along + 45.0)
	# A boat left lying there: round it.
	ines.place(Transform3D(Basis.IDENTITY, course * Vector3(60, -1.1, 0)))
	var tern := Boat.create(&"tern") as Boat
	tern.position = TrawlerDay.pose(service.along + 90.0).origin
	world.game.add_child(tern)
	var from := service.along
	var beside := 0.0
	var ground := INF
	for i in TICKS * 75:
		await get_tree().physics_frame
		beside = maxf(beside, absf(service.aside))
		for corner in HULL:
			var p := ship.global_transform * corner
			ground = minf(ground, Sea.depth(p.x, p.z))
	check(tern.health > tern.spec.health * 0.99, "she ran the boat down: %.0f" % tern.health)
	check(beside > 6.0 and service.along > from + 150.0, "she went %.0f m to the side and %.0f m on" % [beside, service.along - from])
	check(absf(service.aside) < 1.0, "she stays %.0f m beside her course" % service.aside)
	check(ground > 2.6, "aground on the way round: %.1f m" % ground)
	check(service.due() - service.along < 60.0, "%.0f m late" % (service.due() - service.along))
	await _close(world)


func test_ines_stands_and_walks_on_the_moving_deck() -> void:
	var world := await _city(5.6)
	var service := world.trawler
	var ines := world.game.player
	var ship := await _aboard(world)
	check(ines.on_deck == ship, "she does not count as aboard: %s" % (ship.global_transform.affine_inverse() * ines.global_position))
	var start := ship.global_transform.affine_inverse() * ines.global_position
	var from := ship.global_position
	for i in TICKS * 30:
		await get_tree().physics_frame
	var here := ship.global_transform.affine_inverse() * ines.global_position
	check(ship.global_position.distance_to(from) > 80.0, "she only went %.0f m" % ship.global_position.distance_to(from))
	check(start.distance_to(here) < 0.35 and ines.is_on_floor(), "she slid %.2f m" % start.distance_to(here))
	check(world._surface(ines.global_position) == &"metal", "the deck sounds like %s" % world._surface(ines.global_position))
	# Forward to the stairs, up them and to the wheel.
	for mark: Vector3 in [Vector3(-1.5, 0, 0.5), Vector3(0, 0, 0.45), Vector3(0, 0, -1.9)]:
		for i in TICKS * 6:
			var p := ship.global_transform.affine_inverse() * ines.global_position
			var way := Vector3(mark.x - p.x, 0, mark.z - p.z)
			if way.length() < 0.15:
				break
			way = ship.global_basis * way
			ines.rig.yaw = atan2(-way.x, -way.z)
			Input.action_press("move_forward", 0.5)
			await get_tree().physics_frame
		Input.action_release("move_forward")
		await physics_frames(20)
	here = ship.global_transform.affine_inverse() * ines.global_position
	check(absf(here.y - Trawler.FLOOR) < 0.1 and here.z < -1.5, "she did not get to the wheelhouse: %s" % here)
	check(ines.nearest_car() == ship, "the wheel is out of reach")
	# A jump comes down on the same boards.
	Input.action_press("jump")
	await physics_frames(3)
	Input.action_release("jump")
	await physics_frames(TICKS)
	var after := ship.global_transform.affine_inverse() * ines.global_position
	check(ines.on_deck == ship and after.distance_to(here) < 0.5, "a jump took her %.1f m" % after.distance_to(here))
	# Over the side she is left behind.
	ines.place(ship.global_transform * Transform3D(Basis.IDENTITY, Vector3(5.5, 3.0, 2)))
	await physics_frames(TICKS)
	check(ines.on_deck == null and ines.swimming and ines.platform_floor_layers != 0, "she is still carried along")
	await _close(world)


func test_the_gangway_leads_aboard_and_comes_in_before_she_leaves() -> void:
	var world := await _city(4.5)
	var service := world.trawler
	var ines := world.game.player
	world.day.hours_per_second = 0.0
	var berth := TrawlerDay.berth()
	await _visit(world, service._plank_place() * Vector3(-1.6, 0.2, 0))
	await physics_frames(60)
	check(service._plank_out == 1.0 and absf(ines.global_position.y - WorldMap.QUAY_HEIGHT) < 0.2, "no gangway, or she stands at %.2f" % ines.global_position.y)
	ines.rig.yaw = atan2(-berth.basis.x.x, -berth.basis.x.z)
	Input.action_press("move_forward", 0.5)
	await physics_frames(TICKS * 5)
	Input.action_release("move_forward")
	await physics_frames(30)
	check(ines.on_deck == service.trawler and ines.on_deck != null, "the gangway does not lead aboard: %s" % (service.place().affine_inverse() * ines.global_position))
	world.day.hours_per_second = 1.0 / 120.0
	world.day.hour = 4.999
	await physics_frames(TICKS * 20)
	check(service._plank_out == 0.0 and service.along > 5.0, "gangway %.1f, under way %.0f m" % [service._plank_out, service.along])
	check(ines.on_deck == service.trawler, "she was left on the quay")
	await _close(world)


func test_taking_her_is_theft_and_the_next_day_brings_another() -> void:
	var world := await _city(7.5)
	var service := world.trawler
	var ines := world.game.player
	var ship := await _aboard(world)
	var crimes: Array[StringName] = []
	var note := func(kind: StringName, _at: Vector3, _severity: float) -> void: crimes.append(kind)
	Events.crime_committed.connect(note)
	check(ines.nearest_car() == null, "she can be taken from the after deck")
	ines.place(ship.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, Trawler.FLOOR + 0.05, -2.2)))
	await physics_frames(20)
	check(ines.nearest_car() == ship, "the wheel is out of reach")
	var people := world.game.population.people.size()
	ines.enter_car(ship)
	await physics_frames(10)
	check(crimes == [&"car_theft"], "crimes: %s" % [crimes])
	check(service.hers and service.crew.is_empty() and world.game.population.people.size() == people + 2, "the crew did not jump")
	await physics_frames(TICKS * 4)
	for person in world.game.population.people:
		var p := ship.global_transform.affine_inverse() * person.global_position
		check(not (absf(p.x) < 2.6 and absf(p.z) < 9.0) and person.health.current > 0.0 and person.global_position.y > -3.0, "one of them is at %s" % p)
	# Slow and heavy.
	ship.throttle = 1.0
	ines.set_physics_process(false)
	await physics_frames(TICKS * 25)
	var top := ship.speed
	var facing := ship.global_rotation.y
	ship.steer = 1.0
	await physics_frames(TICKS * 5)
	var turned := absf(angle_difference(facing, ship.global_rotation.y))
	print("trawler: top %.1f m/s = %.0f km/h, turns %.2f rad in 5 s" % [top, top * 3.6, turned])
	check(top > 4.5 and top < 7.0 and turned > 0.3 and turned < 1.6, "top %.1f m/s, turned %.2f rad" % [top, turned])
	ship.steer = 0.0
	ship.throttle = 0.0
	ines.set_physics_process(true)
	ines.leave_car()
	await physics_frames(TICKS)
	check(ines.on_deck == ship and absf((ship.global_transform.affine_inverse() * ines.global_position).y - Trawler.FLOOR) < 0.15, "leaving the wheel put her at %s" % (ship.global_transform.affine_inverse() * ines.global_position))
	check(world.game.profile.trawler_lost == world.game.profile.day, "the loss is not written down")
	# Left behind, she stays lost for the day and is made up for the next morning.
	await _visit(world, Vector3(250, 60, -900))
	await physics_frames(30)
	check(is_instance_valid(service.trawler) and service.is_lost(), "she was replaced on the same day")
	world.game.counters.set_hour.call(6.0)
	await _visit(world, Vector3(250, 60, -900))
	check(not service.is_lost() and service.trawler == null and absf(service.along - service.due()) < 30.0, "no new boat the next day")
	check(world.game.profile.save(SAVE) == OK and Profile.restore(SAVE).trawler_lost == -1, "the save has her lost")
	world.game.profile.trawler_lost = 4
	world.game.profile.save(SAVE)
	check(Profile.restore(SAVE).trawler_lost == 4, "the save does not know that she is lost")
	Events.crime_committed.disconnect(note)
	await _close(world)


func test_shots_send_the_crew_over_the_side_and_a_wreck_is_lost() -> void:
	var world := await _city(7.5)
	var service := world.trawler
	var ship := await _aboard(world)
	Events.noise_made.emit(ship.global_position, 40.0, null)
	await physics_frames(5)
	check(service.hers and service.crew.is_empty() and not ship.crewed, "they stay at the wheel under fire")
	ship.damage.explode()
	await _visit(world, ship.global_transform * Vector3(60, 5, 0))
	await physics_frames(TICKS * 12)
	check(ship.global_position.y < -3.5, "the wreck floats at %.1f" % ship.global_position.y)
	check(service.is_lost(), "nobody misses her")
	await _close(world)


func test_she_keeps_out_of_the_harbour_while_a_story_needs_it() -> void:
	var world := await _city(4.5)
	var service := world.trawler
	var director := world.game.director
	director.mission = Mission.new()
	director.mission.steps = [{"goal": "", "kind": "board", "boat": &"tern"}] as Array[Dictionary]
	world.game.set_process(false)
	director.set_physics_process(false)
	world.day.hour = 5.5
	await physics_frames(10)
	check(service._limit() == 0.0 or service.along > 0.5, "she leaves in the middle of it")
	service.along = TrawlerDay.mouth().y - 2.0
	check(service._limit() == TrawlerDay.mouth().y, "she does not wait outside")
	director.mission.free()
	director.mission = null
	check(service._limit() == TrawlerDay.length(), "she waits for nothing")
	await _close(world)


## From a small boat beside her one steps straight onto the deck.
func test_climbing_aboard_from_a_boat() -> void:
	var world := await _city(8.0)
	var ines := world.game.player
	await _visit(world, world.trawler.place() * Vector3(30, 3, 0))
	var ship := world.trawler.trawler
	var dunlin := Boat.create(&"dunlin") as Boat
	dunlin.transform = Transform3D(ship.global_basis.orthonormalized(), ship.global_transform * Vector3(5.2, 1.7, 4.0))
	world.game.add_child(dunlin)
	await physics_frames(3)
	ines.enter_car(dunlin)
	await physics_frames(3)
	ines.leave_car()
	await physics_frames(60)
	check(ines.on_deck == ship, "she stands at %s" % (ship.global_transform.affine_inverse() * ines.global_position))
	await _close(world)


func test_one_hand_missing_sends_the_other_over_the_side() -> void:
	var world := await _city(7.5)
	var service := world.trawler
	var ship := await _aboard(world)
	check(ship != null and service.crew.size() == 2, "nobody works on her")
	service.crew[1].free()
	await physics_frames(3)
	check(service.hers and service.crew.is_empty(), "she sails on with a hand missing")
	await _close(world)
