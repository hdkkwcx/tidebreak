extends SkelmarCase
## A fire shift from the station of Skelmar: the sheet on the wall, the engine on the forecourt, two calls and the way home.

const PLACE := Brigade.PLACE


func _until(condition: Callable, seconds: float) -> bool:
	for tick in int(seconds * 120.0):
		if condition.call():
			return true
		await physics_frames(1)
	return false


func test_something_may_burn_over_there() -> void:
	var world := await _open(11.0, true)
	var game := world.game
	var base: Vector3 = (world.atlas.interiors[PLACE].door as Transform3D).origin
	var rng := RandomNumberGenerator.new()
	var kinds := {}
	for kind in FireShift.KINDS:
		for i in 12:
			rng.seed = i
			var before: Array[Vector3] = []
			var spot := FireSpots.find(game, base, kind, rng, before)
			if spot.is_empty():
				continue
			kinds[kind] = kinds.get(kind, 0) + 1
			check((spot.at.origin as Vector3).x > PortMaren.FAR_SIDE and not game.graph.roads[spot.road].raised, "%s burns at %s" % [kind, spot.at.origin])
	print("     found on Skelmar, of twelve each: ", kinds)
	check(kinds.get(&"car", 0) == 12 and kinds.get(&"heap", 0) == 12, "too few places: %s" % kinds)


func test_a_shift_from_the_station() -> void:
	var world := await _open(11.0, true)
	var game := world.game
	var door := await _enter(PLACE)
	await _until(func() -> bool: return game.dispatch.is_ready.call(door.origin), 6.0)
	await physics_frames(60)
	var part := game.town.part(Brigade) as Brigade
	var spot: Fixtures.Fixture = null
	for one: Fixtures.Fixture in game.town.fixtures.all:
		if one.use.get_object() == part:
			spot = one
	check(spot != null, "there is no sheet to sign")
	if spot == null:
		return
	# She can stand before it, and it is what she is offered there.
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = spot.at + Vector3.UP * 0.97
	query.collision_mask = 0b1011
	query.exclude = [game.player.get_rid()]
	for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 3):
		check(false, "%s stands before the sheet" % hit.collider.name)
	game.player.place(Transform3D(Basis.looking_at(((spot.toward - spot.at) * Vector3(1, 0, 1)).normalized(), Vector3.UP), spot.at + Vector3.UP * 0.05))
	await physics_frames(3)
	check(game.town.fixtures.found() == spot and game.counters.offered() == &"town", "she is offered something else")
	# Nothing may stand where the engine comes to stand.
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.2, 8.6)
	query.shape = box
	query.transform = part.bay().translated(Vector3.UP * 1.6)
	query.collision_mask = 0b1111
	for hit in world.get_world_3d().direct_space_state.intersect_shape(query, 3):
		check(false, "%s stands on the engine's place" % hit.collider.name)
	var crimes: Array[StringName] = []
	var count := func(kind: StringName, _at: Vector3, _bad: float) -> void: crimes.append(kind)
	Events.crime_committed.connect(count)
	var money := game.profile.money
	spot.use.call()
	check(await _until(func() -> bool: return game.town.drive != null and game.director.mission != null, 3.0), "no shift begins")
	var shift := game.town.drive as FireShift
	if shift == null:
		return
	var over := {"finished": null}
	shift.ended.connect(func(_shift: DriveShift, finished: bool) -> void: over.finished = finished)
	check((spot.words.call() as Array).is_empty(), "she can sign twice")
	await physics_frames(200)
	var engine := shift.car
	check(engine.global_position.distance_to(part.bay().origin) < 0.6 and engine.global_basis.y.y > 0.99, "the engine stands %.1f m from its place" % engine.global_position.distance_to(part.bay().origin))
	for turn in FireShift.CALLS:
		if game.player.car == null:
			game.player.enter_car(engine)
		check(await _until(func() -> bool: return shift.tag() == &"drive", 2.0), "call %d: told to %s in the engine" % [turn, shift.tag()])
		await _bring(shift)
		check(await _until(func() -> bool: return shift.tag() == &"take", 5.0), "call %d: told to %s beside the fire" % [turn, shift.tag()])
		game.player.leave_car()
		await _hold(shift)
		check(await _until(func() -> bool: return shift.tag() == &"fight" and shift.hose != null, 3.0), "call %d: no hose" % turn)
		if shift.hose == null:
			break
		for seat in shift.blaze.seats:  # how the water does it is for test_fire_house
			seat.heat = 0.0
		check(await _until(func() -> bool: return shift.tag() == &"stow", 4.0), "call %d: the fire is out, and she is told to %s" % [turn, shift.tag()])
		await _hold(shift)
	check(await _until(func() -> bool: return shift.tag() == &"home", 3.0), "told to %s at the end" % shift.tag())
	world.load_around(shift.bay.origin)
	engine.transform = shift.bay.translated(Vector3.UP * 0.3)
	engine.linear_velocity = Vector3.ZERO
	if game.player.car == null:
		game.player.enter_car(engine)
	await _until(func() -> bool: return over.finished != null, 6.0)
	Events.crime_committed.disconnect(count)
	check(over.finished == true and game.town.drive == null and game.director.mission == null, "the shift never ends")
	check(Careers.done(game.town.book, &"fire") == 1 and game.profile.money > money + 100, "it counts for nothing, or pays %d" % (game.profile.money - money))
	check(crimes.is_empty(), "it was a crime: %s" % [crimes])


func _bring(shift: FireShift) -> void:
	var game := _world.game
	var blaze := shift.blaze
	var road: int = game.graph.nearest_road(blaze.middle()).road
	var best := Transform3D.IDENTITY
	var off := INF
	for from_a: bool in [true, false]:
		for along in range(5, int(game.graph.roads[road].length) - 4, 3):
			var at := game.graph.lane_transform(road, from_a, game.graph.roads[road].lanes - 1, along)
			if absf(at.origin.distance_to(blaze.middle()) - 12.0) < off:
				off = absf(at.origin.distance_to(blaze.middle()) - 12.0)
				best = at
	game.player.global_position = best.origin
	_world.load_around(best.origin)
	await _until(func() -> bool: return game.dispatch.is_ready.call(best.origin) and game.dispatch.is_ready.call(blaze.global_position), 5.0)
	shift.car.handbrake = true
	for i in 30:
		shift.car.transform = best.translated(Vector3.UP * 0.4)
		shift.car.linear_velocity = Vector3.ZERO
		shift.car.angular_velocity = Vector3.ZERO
		await physics_frames(1)


## Holds the button at the back of the engine.
func _hold(shift: FireShift) -> void:
	var tag := shift.tag()
	await physics_frames(2)
	_world.game.player.place(Transform3D(shift.car.global_basis.orthonormalized(), (shift.mission.current().at as Vector3) + Vector3.UP * 0.15))
	await physics_frames(10)
	Input.action_press(&"interact")
	await _until(func() -> bool: return shift.tag() != tag, 3.0)
	Input.action_release(&"interact")
	await physics_frames(3)
