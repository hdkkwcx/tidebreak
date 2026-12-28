extends PlaceCase
## Ashworks Fire House: its room, the drive before the gate, and shifts with the hose, worked by stand-ins who aim well or badly.

const PLACE := FireHouse.PLACE


func _house() -> FireHouse:
	return _world.game.town.part(FireHouse) as FireHouse


func _until(condition: Callable, seconds: float) -> float:
	for tick in int(seconds * 120.0):
		if condition.call():
			return tick / 120.0
		await physics_frames(1)
	return INF


# ---- the room --------------------------------------------------------------------------------------------------------

func test_the_room_and_what_is_in_it() -> void:
	await walk_the_doors([PLACE])
	await try_the_fixtures([PLACE], 7)
	var world := await _open()
	var book := world.game.town.book
	check(world.game.places.has(PLACE) and Places.TITLES.has(PLACE) and world.game.town.host_of(PLACE) == &"coyle", "it is not finished")
	var spot := _worded("Polish the brass")
	var money := world.game.profile.money
	await _use(spot)
	await _until(func() -> bool: return not world.game.town.is_busy(), 12.0)
	check(world.game.profile.money == money + FireHouse.BRASS and (spot.words.call() as Array).is_empty(), "polishing pays %d" % (world.game.profile.money - money))
	await _use(_worded("pole"))
	check(book.count(&"pole") == 1, "the pole has nothing to say")
	await _use(_worded("lockers"))
	# A dressing costs a stranger something and a close friend nothing.
	var health := world.game.player.health
	for close: bool in [false, true]:
		book.grow(&"coyle", 40 if close else -40)
		health.current = 40.0
		money = world.game.profile.money
		await _use(_worded("dressed"))
		await _until(func() -> bool: return health.current > 95.0, 12.0)
		check(health.current > 95.0 and world.game.profile.money == money - (0 if close else FireHouse.DRESSING), "a dressing costs %d" % (money - world.game.profile.money))
		await _until(func() -> bool: return not world.game.town.is_busy(), 4.0)
	book.grow(&"coyle", -40)
	health.current = health.maximum


func _worded(words: String) -> Fixtures.Fixture:
	for fixture in _world.game.town.fixtures.all:
		var said: Array = fixture.words.call()
		if fixture.place == PLACE and said.size() == 2 and said[1].contains(words):
			return fixture
	check(false, "nobody offers '%s'" % words)
	return Fixtures.make(PLACE, Vector3.ZERO, Vector3.FORWARD, func() -> Array: return [&"interact", ""], func() -> void: pass)


func test_the_engine_waits_and_is_not_hers_to_take() -> void:
	var world := await _open()
	var game := world.game
	await _enter(PLACE)
	await _until(func() -> bool: return _house().engine != null, 4.0)
	var engine := _house().engine
	check(engine != null, "the bay is empty")
	if engine == null:
		return
	await physics_frames(120)
	check(engine.global_position.distance_to(_house().bay().origin) < 0.6 and engine.linear_velocity.length() < 0.1, "it does not stand still")
	var crimes: Array[StringName] = []
	var count := func(kind: StringName, _at: Vector3, _bad: float) -> void: crimes.append(kind)
	Events.crime_committed.connect(count)
	game.player.enter_car(engine)
	await physics_frames(80)
	Events.crime_committed.disconnect(count)
	check(crimes.size() == 1 and crimes[0] == &"car_theft" and _house().engine == null, "taking it counts as %s" % [crimes])
	game.player.leave_car()
	game.heat.clear()
	game.dispatch.stand_down()
	engine.queue_free()
	await physics_frames(3)


# ---- the drive before the gate ---------------------------------------------------------------------------------------

## Follows a line of points as a driver with patience would. Answers with the seconds it took, or INF.
func _drive(car: Car, line: PackedVector3Array, pace: float) -> float:
	var next := [0]
	car.handbrake = false
	car.engine_on = true
	var took := await _until(func() -> bool:
		while next[0] < line.size() - 1 and Vector2(line[next[0]].x - car.global_position.x, line[next[0]].z - car.global_position.z).length() < 4.6:
			next[0] += 1
		var local := car.global_transform.affine_inverse() * line[next[0]]
		var reach := maxf(Vector2(local.x, local.z).length(), 2.0)
		var angle := atan2(local.x, -local.z)
		car.steer = clampf(atan(2.0 * car.body_size.z * 0.61 * sin(angle) / reach) / car.max_steer, -1.0, 1.0)
		var last: bool = next[0] == line.size() - 1
		var limit := minf(pace, 0.6 + reach) if last else pace
		car.throttle = clampf((limit - car.speed) * 0.5, 0.0, 1.0)
		car.brake = clampf((car.speed - limit) * 0.5, 0.0, 1.0)
		return last and (reach < 0.9 or local.z > 0.0 and reach < 3.0), 40.0)
	car.throttle = 0.0
	car.steer = 0.0
	car.brake = 0.0
	car.handbrake = true
	return took


func test_the_engine_drives_out_and_back_in() -> void:
	var world := await _open()
	var door := await _enter(PLACE)
	world.game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(11, 0.1, 3)))
	await _until(func() -> bool: return _house().engine != null, 4.0)
	var engine := _house().engine
	check(engine != null, "no engine")
	if engine == null:
		return
	engine.set_meta(&"on_duty", true)
	for run: BusService.Run in world.buses.runs.duplicate():  # this driver is blind, and the line goes past the gate
		world.buses._drop(run)
	world.buses.process_mode = Node.PROCESS_MODE_DISABLED
	var knocks: Array[float] = []
	engine.impact.connect(func(strength: float, _at: Vector3) -> void: knocks.append(snappedf(strength, 0.1)))
	var lean := [0.0]
	var watch := func() -> void: lean[0] = maxf(lean[0], rad_to_deg(engine.global_basis.y.angle_to(Vector3.UP)))
	get_tree().physics_frame.connect(watch)
	var graph := world.game.graph
	var here := graph.nearest_road(door.origin)
	for right: bool in [true, false]:  # downhill with the lane at the gate, and across into the other
		engine.transform = _house().bay().translated(Vector3.UP * 0.2)
		engine.linear_velocity = Vector3.ZERO
		engine.angular_velocity = Vector3.ZERO
		await physics_frames(60)
		var side := 1.0 if right else -1.0
		var kerb := -12.4 if right else -15.5
		var out := PackedVector3Array([door * Vector3(0, 0, -3), door * Vector3(side * 0.8, 0, -8.0), door * Vector3(side * 4.5, 0, kerb + 1.2), door * Vector3(side * 12.0, 0, kerb), door * Vector3(side * 24.0, 0, kerb)])
		var took := await _drive(engine, out, 5.0)
		check(took < 25.0, "it does not get out onto the road, to the %s: at %s" % ["right" if right else "left", door.affine_inverse() * engine.global_position])
	check(here.road >= 0, "no road")
	# And home again, nose first, along the lane at the gate.
	var back := door * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-26.0, 1.9, -12.4))
	engine.transform = back
	engine.linear_velocity = Vector3.ZERO
	await physics_frames(90)
	var into := PackedVector3Array([door * Vector3(-14, 0, -13.6), door * Vector3(-7.0, 0, -13.6), door * Vector3(-2.2, 0, -10.8), door * Vector3(-0.2, 0, -6.0), door * Vector3(0, 0, -1.0), door * Vector3(0, 0, 3.0), door * Vector3(0, 0, FireHouse.BAY_Z)])
	var home := await _drive(engine, into, 4.0)
	check(home < 35.0 and engine.global_position.distance_to(_house().bay().origin) < 3.4, "it does not get home: at %s" % (door.affine_inverse() * engine.global_position))
	get_tree().physics_frame.disconnect(watch)
	print("     leaned %.0f degrees at most, knocks %s" % [lean[0], knocks])
	world.buses.process_mode = Node.PROCESS_MODE_INHERIT
	check(knocks.all(func(strength: float) -> bool: return strength < 3.0) and lean[0] < 14.0, "it scrapes: %s, %.0f degrees" % [knocks, lean[0]])
	engine.queue_free()
	await physics_frames(3)


# ---- the fires -------------------------------------------------------------------------------------------------------

func test_there_is_always_something_that_may_burn() -> void:
	var world := await _open()
	var game := world.game
	var rng := RandomNumberGenerator.new()
	var base := _house_door().origin
	for kind in FireShift.KINDS:
		var lengths: Array[float] = []
		for i in 25:
			rng.seed = i
			var before: Array[Vector3] = []
			var spot := FireSpots.find(game, base, kind, rng, before)
			check(not spot.is_empty(), "%s: nothing for seed %d" % [kind, i])
			if spot.is_empty():
				continue
			lengths.append(spot.length)
			var at: Vector3 = spot.at.origin
			check(not SchoolRule.is_off_limits(at) and game.map.interior_at(at) == &"", "%s burns at %s" % [kind, at])
			check(not game.map.graph.roads[spot.road].raised and spot.seats.size() >= (3 if kind != &"car" else 1), "%s: %d seats" % [kind, spot.seats.size()])
			if kind != &"shed":  # beside the lane, not in it
				var here := game.graph.nearest_road(at)
				var road := game.graph.roads[here.road]
				check(here.distance > road.lanes * road.lane_width - 0.2 + (0.4 if kind == &"heap" else 0.0), "%s burns %.1f m from the middle of the road" % [kind, here.distance])
		lengths.sort()
		print("     %s: %.0f to %.0f m to drive, %.0f in the middle" % [kind, lengths[0], lengths[-1], lengths[lengths.size() / 2]])


func _house_door() -> Transform3D:
	return _world.city.map.interiors[PLACE].door


## Works a shift. `aims`: metres above the seat of the fire. Drives are only reckoned, at 9 m/s; all the rest is done. Answers with
## {seconds, marks, results, finished}.
func _work(aims := 0.0, begin := 0, faster := 1.0) -> Dictionary:
	var world := await _open()
	var game := world.game
	await _enter(PLACE)
	game.town.book._page(&"counts")[&"shifts_fire"] = begin
	await _until(func() -> bool: return _house().engine != null, 4.0)
	_house().begin()
	await _until(func() -> bool: return game.town.drive != null, 2.0)
	var shift := game.town.drive as FireShift
	check(shift != null and game.director.mission != null, "no shift begins")
	if shift == null:
		return {}
	var kept: Array = [shift]
	var over := {"finished": null, "called": false, "siren": false, "crime": false}
	shift.ended.connect(func(_shift: DriveShift, finished: bool) -> void: over.finished = finished)
	var crime := func(_kind: StringName, _at: Vector3, _bad: float) -> void: over.crime = true
	Events.crime_committed.connect(crime)
	var before := game.profile.money
	var seconds := 0.0
	var results := shift.results
	var engine := shift.car
	for turn in FireShift.CALLS:
		check(shift.tag() == &"aboard" and shift.turn == turn, "call %d begins with %s" % [turn, shift.tag()])
		if game.player.car == null:
			game.player.enter_car(engine)
		await physics_frames(4)
		over.siren = over.siren or RouteDriver.sirens.has(engine) and engine.beacons
		check(shift.tag() == &"drive", "in the engine she is told to %s" % shift.tag())
		await _bring_engine(shift)
		seconds += shift._spots[turn].length / 9.0
		shift.blaze.burnt += shift._spots[turn].length / 9.0 / shift.blaze.lasts
		for seat in shift.blaze.seats:
			seat.heat = minf(seat.heat + Blaze.GROWS * shift._spots[turn].length / 9.0, 1.0)
		check(shift.tag() == &"take", "%s: beside the fire she is told to %s" % [shift.blaze.kind, shift.tag()])
		game.player.leave_car()
		seconds += await _hold_at_the_back(shift) + 5.0  # out and round to the back
		check(shift.tag() == &"fight" and game.player.nozzle and shift.hose != null, "%s: no hose in her hands" % shift.blaze.kind)
		if shift.hose == null:
			break
		seconds += await _fight(shift, aims, faster) + 14.0  # there and back on foot with it
		over.called = over.called or game.rescue.calls.has(&"fire_engine")
		check(shift.tag() == &"stow", "afterwards she is told to %s" % shift.tag())
		seconds += await _hold_at_the_back(shift) + 5.0  # round to the door and in
		check(not game.player.nozzle and not RouteDriver.sirens.has(engine), "she still holds the hose, or the siren is on")
	# Home.
	check(shift.tag() == &"home", "at the end she is told to %s" % shift.tag())
	seconds += shift._spots[-1].length / 9.0 + 8.0
	world.city.load_around(shift.bay.origin)
	engine.transform = shift.bay.translated(Vector3.UP * 0.3)
	engine.linear_velocity = Vector3.ZERO
	game.player.enter_car(engine)
	await _until(func() -> bool: return over.finished != null, 6.0)
	Events.crime_committed.disconnect(crime)
	await physics_frames(10)
	check(over.finished == true and game.town.drive == null and game.director.mission == null, "the shift never ends")
	check(over.siren and not over.called and not over.crime, "siren %s, another engine sent %s, a crime %s" % [over.siren, over.called, over.crime])
	check(_house().engine == engine and game.player.car == null and not engine.beacons, "the engine does not belong to the house again")
	var marks := game.profile.money - before
	print("     shift %d: %s, %d marks in %.0f s, %.0f a minute" % [begin, results.map(func(one: Dictionary) -> String: return "%s %.2f" % [one.kind, one.share]), marks, seconds, marks * 60.0 / seconds])
	return {"seconds": seconds, "marks": marks, "results": results, "finished": over.finished}


## Sets the engine down in the lane near the fire, as if she had driven there.
func _bring_engine(shift: FireShift) -> void:
	var game := _world.game
	var blaze := shift.blaze
	game.player.global_position = blaze.global_position
	_world.city.load_around(blaze.global_position)
	await _until(func() -> bool: return game.dispatch.is_ready.call(blaze.global_position), 4.0)
	await physics_frames(5)
	var spot := _where_to_stop(blaze)
	game.player.global_position = spot.origin
	shift.car.handbrake = true
	for i in 400:  # held there until there is ground for certain
		shift.car.transform = spot.translated(Vector3.UP * 0.4)
		shift.car.linear_velocity = Vector3.ZERO
		shift.car.angular_velocity = Vector3.ZERO
		await physics_frames(1)
		if i > 20 and game.dispatch.is_ready.call(spot.origin) and game.dispatch.is_ready.call(blaze.global_position):
			break
	await _until(func() -> bool: return shift.tag() != &"drive", 5.0)
	if shift.tag() == &"drive":
		check(false, "%s at %s: the engine stands %.0f m away and nobody notices" % [blaze.kind, blaze.global_position, shift.car.global_position.distance_to(blaze.middle())])


## A place in the lane that is free, some 14 m from the fire, as a driver would choose it.
func _where_to_stop(blaze: Blaze) -> Transform3D:
	var graph := _world.game.graph
	var here := graph.nearest_road(blaze.middle())
	var road := graph.roads[here.road]
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.2, 8.4)
	query.shape = box
	query.collision_mask = 0b1101
	var best := Transform3D.IDENTITY
	var off := INF
	for from_a: bool in [true, false]:
		for along in range(5, int(road.length) - 4, 3):
			var spot := graph.lane_transform(here.road, from_a, road.lanes - 1, along)
			var wrong := absf(spot.origin.distance_to(blaze.middle()) - 14.0)
			query.transform = spot.translated_local(Vector3.UP * 1.7)
			if wrong < off and blaze.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
				best = spot
				off = wrong
	check(off < 6.0, "%s at %s: nowhere to stop" % [blaze.kind, blaze.global_position])
	return best


func _hold_at_the_back(shift: FireShift) -> float:
	var game := _world.game
	var tag := shift.tag()
	await physics_frames(2)
	var spot: Vector3 = shift.mission.current().at
	game.player.place(Transform3D(shift.car.global_basis.orthonormalized(), spot + Vector3.UP * 0.15))
	await physics_frames(5)
	Input.action_press("interact")
	var took := await _until(func() -> bool: return shift.tag() != tag, 4.0)
	Input.action_release("interact")
	if took == INF:
		var player := game.player
		check(false, "nothing happens at the back of the engine: she is at %s, the spot at %s, in a car %s, %s, health %.0f" % [shift.car.to_local(player.global_position).snappedf(0.1), shift.car.to_local(shift.mission.current().at).snappedf(0.1), player.car != null, game.director._state_of_play() if game.director.has_method("_state_of_play") else {}, player.health.current])
	await physics_frames(2)
	return took


## Stands before the hottest seat and brings the water there, correcting what she sees to be wrong.
func _fight(shift: FireShift, aims: float, faster: float) -> float:
	var game := _world.game
	var blaze := shift.blaze
	var hose := shift.hose
	var stands := _where_to_stand(shift)
	check(not stands.is_empty(), "%s: nowhere to stand before it" % blaze.kind)
	if stands.is_empty():
		return 0.0
	_step_to(stands[0])
	await physics_frames(6)
	Input.action_press("aim")
	Input.action_press("fire")
	var dry := [0.0, 0]  # seconds in which no seat was met although she aims at one, and how often she has moved on for it
	var took := await _until(func() -> bool:
		if shift.tag() != &"fight" or not is_instance_valid(hose):
			return true
		_steer_water(hose, blaze.worst().at + Vector3.UP * aims, faster)
		dry[0] = dry[0] + 1.0 / 120.0 if hose.met == &"" or hose.met == &"flames" and is_zero_approx(aims) else 0.0
		if dry[0] > 2.5 and dry[1] < stands.size() - 1:  # a tree, a car or the first of the crates in the way: anybody would step aside
			dry[0] = 0.0
			dry[1] += 1
			_step_to(stands[dry[1]])
		return false, 90.0)
	Input.action_release("fire")
	Input.action_release("aim")
	await physics_frames(3)
	return took + dry[1] * 1.5


## Places before the fire from which its seats can be seen, the best first.
func _where_to_stand(shift: FireShift) -> PackedVector3Array:
	var blaze := shift.blaze
	var space := blaze.get_world_3d().direct_space_state
	var found: Array[Array] = []
	var out := PackedVector3Array()
	for away: float in [7.5, 6.5, 8.5, 5.5]:
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.2, -1.2, 1.45, -1.45]:  # and along the pavement, past what is parked there
			var at := blaze.middle() + (-blaze.global_basis.z).rotated(Vector3.UP, turn) * away
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, blaze.global_position.y + 3.0, at.z), Vector3(at.x, blaze.global_position.y - 5.0, at.z), 1))
			if hit.is_empty() or hit.position.distance_to(shift.car.global_position) < 4.6 or hit.position.distance_to(shift.car.to_global(HoseLine.OUTLET)) > 28.0:
				continue
			if blaze.seats.any(func(seat: Blaze.Seat) -> bool: return seat.at.distance_to(hit.position + Vector3.UP * 0.9) < Blaze.TOO_CLOSE + 1.0):
				continue  # before the next window of a long shed: nobody stays where they are being burnt
			var seen := blaze.seats.filter(func(seat: Blaze.Seat) -> bool: return space.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position + Vector3.UP * 1.4, seat.at - blaze.global_basis.z * (0.5 if blaze.kind != &"car" else 1.3), 0b1101)).is_empty()).size()
			if seen > 0:
				found.append([seen, hit.position])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for one: Array in found:
		out.append(one[1])
	return out


func _step_to(at: Vector3) -> void:
	var player := _world.game.player
	var way := _shift_blaze().middle() - at
	player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.1))
	player.rig.yaw = atan2(-way.x, -way.z)
	player.rig.pitch = 0.0


func _shift_blaze() -> Blaze:
	return (_world.game.town.drive as FireShift).blaze


func _steer_water(hose: FireHose, to: Vector3, faster: float) -> void:
	var rig := _world.game.player.rig
	var way := to - hose.mouth()
	var flat := Vector2(way.x, way.z).length()
	var v := FireHose.SPEED * FireHose.SPEED
	var under := v * v - FireHose.FALL * (FireHose.FALL * flat * flat + 2.0 * way.y * v)
	var up := atan((v - sqrt(maxf(under, 0.0))) / (FireHose.FALL * flat))
	var now := hose.direction()
	rig.yaw += clampf(angle_difference(atan2(-now.x, -now.z), atan2(-way.x, -way.z)) * 0.1, -0.02, 0.02) * faster
	rig.pitch += clampf((up - asin(clampf(now.y, -1.0, 1.0))) * 0.1, -0.02, 0.02) * faster


func test_who_aims_well_puts_out_every_kind() -> void:
	var kinds := {}
	for begin in 3:
		var done := await _work(0.0, begin)
		if done.is_empty():
			continue
		for one: Dictionary in done.results:
			kinds[one.kind] = true
			check(one.share > 0.7, "%s: only %.2f of its pay" % [one.kind, one.share])
		check(Careers.done(_world.game.town.book, &"fire") == begin + 1, "the shift is not counted")
		var a_minute: float = done.marks * 60.0 / done.seconds
		check(a_minute > 75.0 and a_minute < 135.0, "%.0f marks a minute at the first grade" % a_minute)
	check(kinds.size() == 3, "only %s burnt" % [kinds.keys()])
	check(_world.game.town.book.warmth(&"coyle") > 0, "Coyle does not care")


func test_who_aims_at_the_flames_puts_out_nothing() -> void:
	for begin in 2:
		var done := await _work(1.9, begin)
		if done.is_empty():
			continue
		for one: Dictionary in done.results:
			check(is_equal_approx(one.share, FireShift.LOST_SHARE), "%s was put out through the flames, for %.2f" % [one.kind, one.share])


func test_the_last_grade_brings_water_a_helper_and_better_pay() -> void:
	var world := await _open()
	var done := await _work(0.0, 15)
	if done.is_empty():
		return
	var a_minute: float = done.marks * 60.0 / done.seconds
	check(a_minute > 125.0 and a_minute < 210.0, "%.0f marks a minute at the last grade" % a_minute)
	# The hand at the pump.
	await _enter(PLACE)
	await _until(func() -> bool: return _house().engine != null, 4.0)
	_house().begin()
	await _until(func() -> bool: return world.game.town.drive != null, 2.0)
	var shift := world.game.town.drive as FireShift
	var engine := shift.car
	check(engine.has_node(CallOut.MATE) and shift.tank_size() == FireShift.TANKS[3], "no helper, or no bigger tank")
	world.game.town.book.grow(&"coyle", 12)
	check(shift.tank_size() == FireShift.TANKS[3] + FireShift.FRIENDS_WATER, "a friend gets no more water")
	world.game.player.enter_car(engine)
	await physics_frames(4)
	await _bring_engine(shift)
	world.game.player.leave_car()
	await _hold_at_the_back(shift)
	var pump := engine.to_global(HoseLine.OUTLET * Vector3(0, 0, 1) + Vector3(0, 0, 0.9))
	var there := await _until(func() -> bool: return is_instance_valid(shift._mate) and shift._mate.global_position.distance_to(pump) < 1.6 and shift._mate.doing == &"Interact", 15.0)
	check(there < 15.0, "the helper never gets to the pump: %s" % str([shift.tag(), shift._tried, shift._mate.global_position.distance_to(pump), shift._mate.way.size(), shift._mate.doing, engine.global_position, engine.to_local(shift._mate.global_position)] if is_instance_valid(shift._mate) else "gone"))
	check(shift.hose.thrift < 1.0 and shift.hose.sway < FireShift.SWAY[3], "the hose is no steadier")
	world.game.director.abandon()  # given up on the phone in the middle of it
	await physics_frames(10)
	check(world.game.town.drive == null and not world.game.player.nozzle and world.game.hud.shift.is_empty(), "giving up leaves something behind")
	check(not RouteDriver.sirens.has(engine) and not TrafficDriver.kept_clear.has(engine) and not engine.has_meta(&"on_duty"), "the engine is still on duty")
	engine.queue_free()
	await physics_frames(3)


func test_an_empty_tank_and_a_fire_nobody_comes_to() -> void:
	var world := await _open()
	var game := world.game
	await _enter(PLACE)
	game.town.book._page(&"counts")[&"shifts_fire"] = 0
	await _until(func() -> bool: return _house().engine != null, 4.0)
	_house().begin()
	await _until(func() -> bool: return game.town.drive != null, 2.0)
	var shift := game.town.drive as FireShift
	var engine := shift.car
	game.player.enter_car(engine)
	await physics_frames(4)
	await _bring_engine(shift)
	game.player.leave_car()
	await _hold_at_the_back(shift)
	shift.hose.tank = 0.4
	game.player.rig.yaw = engine.global_rotation.y  # along the street: the call is anywhere, and beside her may be a wall
	game.player.rig.pitch = 0.6
	Input.action_press("fire")  # opening it is enough to raise it
	await physics_frames(20)
	check(shift.hose.spraying and shift.hose.path.size() > 5, "no water comes")
	await _until(func() -> bool: return shift.tag() == &"stow", 12.0)
	Input.action_release("fire")
	check(shift.tag() == &"stow" and shift.results[0].share == FireShift.LOST_SHARE, "with an empty tank it goes on for ever")
	await _hold_at_the_back(shift)
	check(shift.turn == 1 and shift.tag() == &"aboard", "there is no second call")
	shift.blaze.burnt = 0.9999
	await _until(func() -> bool: return shift.tag() == &"home", 6.0)
	check(shift.tag() == &"home" and shift.results.size() == 2, "a fire nobody comes to holds up the shift")
	# Wrecking the engine ends it, and what was earned stays earned.
	var earned := shift.earned
	var money := game.profile.money
	check(earned > 0, "nothing at all for turning up")
	engine.damage.lose(99999.0)
	engine.damage.explode()
	await _until(func() -> bool: return game.town.drive == null, 5.0)
	check(game.town.drive == null and game.director.mission == null and game.profile.money == money, "the shift outlives the engine")
	engine.queue_free()
	await physics_frames(3)


func test_what_is_remembered_and_old_saves() -> void:
	var profile := Profile.new()
	var book := TownBook.of(profile)
	for i in 8:
		Careers.finish(book, &"fire")
	book.grow(&"coyle", 10)
	book.add(&"pole")
	var path := "user://test_fire_house_page.save"
	check(profile.save(path) == OK, "it cannot be saved")
	var again := Profile.restore(path)
	var read := TownBook.of(again)
	check(Careers.grade(read, &"fire") == 2 and read.rank(&"coyle") == TownBook.FRIEND and read.count(&"pole") == 1, "forgotten: grade %d, warmth %d" % [Careers.grade(read, &"fire"), read.warmth(&"coyle")])
	again.town = {}
	check(Careers.grade(TownBook.of(again), &"fire") == 0 and TownBook.of(again).rank(&"coyle") == 0, "an old save knows too much")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
