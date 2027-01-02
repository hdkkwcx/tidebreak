extends SkelmarCase
## Paid work at Tarrowmouth, from the offer to the pay.


func _offer(kind: StringName) -> Dictionary:
	var game := _world.game
	for i in 30:
		game.jobs.refresh()
		for offer in game.jobs.offers:
			if offer.id == kind:
				return offer
	return {}


func test_crates_from_the_dark_buoy() -> void:
	var world := await _open(22.0)
	var game := world.game
	check(game.jobs.port != null, "the port has no work to give")
	var head := PortJobs.skiff_berth().origin
	world.load_around(head)
	game.player.place(Transform3D(Basis.IDENTITY, Vector3(head.x, Tarrow.LEVEL + 0.3, head.z - 8.0)))
	await physics_frames(20)
	game.jobs.rng.seed = 3
	var offer := _offer(&"smuggle")
	check(not offer.is_empty(), "nobody offers it")
	var before := game.profile.money
	(offer.start as Callable).call()
	await physics_frames(30)
	var mission := game.director.mission
	check(mission != null and mission.index == 0, "it does not begin")
	var skiff := game.jobs.port._skiff
	check(is_instance_valid(skiff), "no boat was lent")
	check(CanalQuay.has_rungs(skiff.global_position), "no way down to the boat")
	check(Sea.depth(skiff.global_position.x, skiff.global_position.z) > 3.0, "the boat lies aground")
	game.player.enter_car(skiff)
	await physics_frames(20)
	check(mission.index == 1, "step %d at the helm" % mission.index)
	_sail(skiff, PortJobs._at(PortJobs.BUOY) + Vector3(6, 0, 0))
	await physics_frames(60)
	check(mission.index == 2, "step %d beside the buoy" % mission.index)
	await physics_frames(int(PortJobs.LOADING * 120.0) + 60)
	check(mission.index >= 3, "the crates never come up")
	game.heat.clear()
	await physics_frames(30)
	check(mission.index == 4, "step %d with the wardens gone" % mission.index)
	check(Sea.depth(PortJobs.LANDING.x, PortJobs.LANDING.z) > 2.0, "no water at the landing")
	_sail(skiff, PortJobs.LANDING)
	await physics_frames(90)
	check(game.director.mission == null and game.profile.money >= before + 700, "no pay: %d marks" % (game.profile.money - before))
	check(game.jobs.port._skiff == null, "the lent boat was never given back")


## Four containers, two of them set down badly: paid, but less than the best.
func test_a_shift_on_crane_three() -> void:
	var hours: Array = TarrowTimes.SHIPS[&"container_ship"].calls[0]
	var world := await _open(hours[0] + 2.0)
	var game := world.game
	var cab := game.jobs.port.port.cranes.cab
	world.load_around(cab.foot())
	game.player.place(Transform3D(Basis.IDENTITY, cab.foot() + Vector3.UP * 0.3))
	await physics_frames(60)
	check(cab.refusal() == "", "the crane is shut: %s" % cab.refusal())
	var offer := _offer(&"crane")
	check(not offer.is_empty(), "no shift on offer")
	var before := game.profile.money
	(offer.start as Callable).call()
	await physics_frames(10)
	cab.set_down.emit(1.0)
	cab.set_down.emit(0.2)
	await physics_frames(10)
	check(game.director.mission != null, "two containers are enough")
	cab.set_down.emit(1.0)
	cab.set_down.emit(0.2)
	await physics_frames(30)
	var got := game.profile.money - before
	check(game.director.mission == null and got > PortJobs.BOXES * PortJobs.BOX_PAY * 0.35 and got < PortJobs.BOXES * PortJobs.BOX_PAY * 0.9, "paid %d marks" % got)
	_at(hours[1] + TarrowTimes.WAY + 0.2)
	await physics_frames(20)
	check(_offer(&"crane").is_empty(), "a shift is offered without a ship")


## Past two guards to the strong-box, out again, and off with the container.
func test_papers_and_a_container() -> void:
	var world := await _open(12.0)
	var game := world.game
	var jobs := game.jobs.port
	check(_offer(&"seal").is_empty(), "offered while the customs house is open")
	_at(22.5)
	var houses := jobs.customs()
	var front := houses._front(TarrowCustoms.PLACE)
	var outside := front * Vector3(0, 0.3, -4.0)
	world.load_around(outside)
	game.player.place(Transform3D(front.basis, outside))
	await physics_frames(60)
	await physics_frames(120)  # it swings shut in its own time
	check(game.town.doors.is_locked(TarrowCustoms.PLACE), "the front door stands open at night")
	var offer := _offer(&"seal")
	check(not offer.is_empty(), "nobody offers it at night")
	var before := game.profile.money
	(offer.start as Callable).call()
	await physics_frames(180)
	var mission := game.director.mission
	check(not game.town.doors.is_locked(TarrowCustoms.PLACE), "the front door was not left open")
	check(not houses.is_open(), "the store is open already")
	check(game.director.guards.size() == 2, "%d guards" % game.director.guards.size())
	# Both walk their rounds without sticking anywhere.
	var legs := {}
	for i in 90:
		await physics_frames(60)
		for man: Sentry in game.director.guards:
			legs.get_or_add(man, {})[man._stop] = true
	for man: Sentry in legs:
		check(legs[man].size() == man.rounds.size(), "a guard reached %d of %d corners" % [legs[man].size(), man.rounds.size()])
		check(man.watch == Sentry.Watch.ROUNDS, "he has noticed her through the wall")
		check(absf((front.affine_inverse() * man.global_position).y - TarrowCustoms.F) < 0.1, "a guard walks %.2f m above the street" % (front.affine_inverse() * man.global_position).y)
	for man: Sentry in game.director.guards:  # how to get past them is for her to find out
		man.watched = func(_where: Vector3) -> bool: return false
	for turn in 2:
		game.player.place(Transform3D(front.basis, mission.current().at + Vector3.UP * 0.1))
		Input.action_press("interact")
		await physics_frames(int(mission.current().seconds * 120.0) + 40)
		Input.action_release("interact")
		check(absf((front.affine_inverse() * game.player.global_position).y - TarrowCustoms.F) < 0.1, "she stands %.2f m above the street" % (front.affine_inverse() * game.player.global_position).y)
		check(mission.index == turn + 1, "step %d after the %s" % [mission.index, ["lock", "strong-box"][turn]])
	check(houses.is_open(), "the store is still shut")
	var box := Tarrow.quay(PortJobs.SEALED[0], PortJobs.SEALED[1], PortJobs.SEALED[2]).origin
	world.load_around(box)
	game.player.place(Transform3D(Basis.IDENTITY, box + Vector3(0, 0.4, 14.0)))
	await physics_frames(90)
	check(mission.index == 3, "step %d well away" % mission.index)
	var sealed := jobs._container
	check(is_instance_valid(sealed) and sealed.global_position.distance_to(box) < 2.0, "no container with a seal")
	check(port_load_is_free(sealed), "it stands in something")
	var carrier: Lifter
	for stand in jobs.port.fleet.stands:
		if stand.what == &"straddle_carrier":
			carrier = stand.here
	check(carrier != null, "no carrier on the pier")
	sealed.carrier = carrier
	await physics_frames(10)
	check(mission.index == 4, "step %d with it on the hoist" % mission.index)
	sealed.carrier = null
	sealed.global_transform = PortJobs._stand(PortJobs.FETCHED)
	await physics_frames(10)
	check(port_load_is_free(sealed), "no room for it where the barge comes")
	check(game.director.mission == null and game.profile.money - before >= 1080, "paid %d marks" % (game.profile.money - before))
	await physics_frames(20)
	check(not houses.is_open() and not game.town.doors.forced.has(TarrowCustoms.PLACE), "the customs house was left open")


## The lighter off the entrance, taken in tow with the key and brought to the dock.
func test_a_lighter_for_the_dock() -> void:
	var world := await _open(4.0)
	var game := world.game
	var craft := world.port.ships.craft
	var quay := Tarrow.quay(&"fish", TarrowCraft.TUG_ALONG, 3.0).origin
	world.load_around(quay)
	game.player.place(Transform3D(Basis.IDENTITY, quay + Vector3.UP * 0.3))
	for i in 30:
		await physics_frames(10)
		if is_instance_valid(craft.tug):
			break
	var offer := _offer(&"tow")
	check(not offer.is_empty(), "nobody offers it")
	var before := game.profile.money
	(offer.start as Callable).call()
	await physics_frames(10)
	var mission := game.director.mission
	game.player.enter_car(craft.tug)
	await physics_frames(20)
	check(mission.index == 1, "step %d aboard the tug" % mission.index)
	var barge := game.jobs.port._barge
	check(is_instance_valid(barge), "no lighter")
	check(Sea.depth(barge.global_position.x, barge.global_position.z) > 4.0, "the lighter lies aground")
	var brought := PortJobs._at(PortJobs.BROUGHT)
	check(Sea.depth(brought.x, brought.z) > 6.0, "too shallow at the dock")
	var tug := craft.tug
	check(game.fleet.words().is_empty(), "a line is offered across the harbour")
	var ahead := -barge.global_basis.z * Vector3(1, 0, 1)
	_sail(tug, barge.global_position + ahead.normalized() * 48.0)
	tug.global_basis = Basis.looking_at(ahead)
	await physics_frames(10)
	check(game.fleet.words().has([&"reload", "Make the line fast"]), "the prompt says %s" % [game.fleet.words()])
	game.fleet._tow()
	await physics_frames(10)
	check(tug.is_towing() and mission.index == 2, "step %d with the line fast" % mission.index)
	for one: RigidBody3D in [barge, tug]:
		one.global_position = Vector3(brought.x + (0.0 if one == barge else 40.0), one.global_position.y, brought.z)
		one.linear_velocity = Vector3(0, 0, 4)
	await physics_frames(20)
	check(game.director.mission != null, "it counts while the lighter still runs")
	barge.linear_velocity = Vector3.ZERO
	await physics_frames(30)
	check(game.director.mission == null and game.profile.money - before >= 620, "paid %d marks" % (game.profile.money - before))
	check(not tug.is_towing() and barge.moored, "nobody took the lighter over")


func port_load_is_free(load_: PortLoad) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = load_.size - Vector3.ONE * 0.2
	query.shape = shape
	query.transform = load_.global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * (load_.size.y * 0.5 + 0.05))
	query.collision_mask = 0b1111
	query.exclude = [load_.get_rid()]
	return load_.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _sail(boat: Car, to: Vector3) -> void:
	_world.load_around(to)
	boat.global_position = Vector3(to.x, boat.global_position.y, to.z)
	boat.linear_velocity = Vector3.ZERO
	boat.reset_physics_interpolation()
