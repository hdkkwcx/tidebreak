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


func _sail(boat: Car, to: Vector3) -> void:
	_world.load_around(to)
	boat.global_position = Vector3(to.x, boat.global_position.y, to.z)
	boat.linear_velocity = Vector3.ZERO
	boat.reset_physics_interpolation()
