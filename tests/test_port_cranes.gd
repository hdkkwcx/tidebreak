extends SkelmarCase
## The ship-to-shore cranes of Tarrowmouth: that the clock alone moves them, that nothing they do is in the way of the ship, the lorries or each other,
## and that Ines can work number 3.

const LORRY := Vector3(13.0, 4.3, 2.7)


func _cranes() -> TarrowCranes:
	var world := await _open()
	for i in 600:
		if world.port and world.port.cranes.is_ready():
			break
		await get_tree().process_frame
	return world.port.cranes


func test_booms_are_up_while_she_moves() -> void:
	var lowered := 0
	for day in 7:
		for step in 24 * 60:
			var hour := step / 60.0
			var doing: StringName = TarrowTimes.state(TarrowCranes.SHIP, day, hour)[0]
			var now := TarrowCranes.call_at(day, hour)
			check((now.x >= 0.0) == (doing == &"berthed"), "day %d, %.2f: the cranes think otherwise than the timetable" % [day, hour])
			for i in TarrowCranes.PLACES.size():
				var down := TarrowCranes.boom_at(i, now)
				lowered += int(down > 0.999)
				if doing != &"berthed" or now.x < 0.1 or now.y < 0.1:
					check(down == 0.0, "day %d, %.2f: boom %d is %.2f down while she is %s" % [day, hour, i + 1, down, doing])
	check(lowered > 7 * 24 * 60 * 2, "the booms are hardly ever down: %d" % lowered)


## Every second of a day: what hangs on the ropes clears the ties, the ship and the ground, and no two cranes touch.
func test_loads_keep_clear() -> void:
	var cranes := await _cranes()
	var moved := 0
	var travelled := {}
	for step in 24 * 120:
		var now := TarrowCranes.call_at(0, step / 120.0)
		var places: Array[float] = []
		for one in cranes.cranes:
			var was := one.carries
			cranes._work(one, now)
			moved += int(was < 0 and one.carries >= 0)
			places.append(one.at)
			travelled[snappedf(one.at, 1.0)] = true
			var low := one.height - CraneKit.BOX.y
			check(low >= TarrowCranes.GROUND - 0.001 and one.height < CraneKit.TROLLEY_LOW - 3.0, "a container at %.1f m" % low)
			if one.out > 1.0 and one.out < 7.0:
				check(low > 18.5, "crane %d knocks against its own tie at %.1f m" % [one.index + 1, low])
			if one.out < 1.0:
				check(one.out > -Tarrow.FACE or low >= TarrowCranes.HATCH + TarrowCranes.TIER - 0.05, "crane %d goes through the ship" % (one.index + 1))
				check(TarrowCranes.boom_at(one.index, now) > 0.999, "crane %d has its trolley out on a raised boom" % (one.index + 1))
			if now.x >= 0.0:  # three there are, and three there stay
				check(int(one.carries >= 0) + (one.slots + one.aboard).filter(func(colour: int) -> bool: return colour >= 0).size() == 3, "crane %d has lost or found a container" % (one.index + 1))
				check(one.cycle < 0 or is_equal_approx(one.at, TarrowCranes.bay_along(one.index)), "crane %d works beside its bay" % (one.index + 1))
			if one.carries >= 0:
				check(one.cycle >= 0, "crane %d holds a container with no ship there" % (one.index + 1))
		for i in places.size() - 1:
			check(places[i + 1] - places[i] > 26.5, "cranes %d and %d touch" % [i + 1, i + 2])
	check(moved > 80, "only %d containers in a day" % moved)
	check(travelled.size() > 8, "the cranes never travel: %s" % [travelled.keys()])


func test_legs_are_solid_and_lorries_pass() -> void:
	var cranes := await _cranes()
	_at(5.0)  # nothing waits on the ground before she is alongside
	var on := Tarrow.quay(TarrowCranes.QUAY, 200.0, 26.0)
	_world.load_around(on.origin)
	_world.game.player.place(on.translated(Vector3.UP * 0.3))
	await physics_frames(90)
	var space := _world.get_world_3d().direct_space_state
	var lorry := BoxShape3D.new()
	lorry.size = LORRY
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = lorry
	query.collision_mask = 1 | 8
	for i in 60:
		query.transform = Tarrow.quay(TarrowCranes.QUAY, 140.0 + i * 3.4, 26.0).translated(Vector3.UP * (LORRY.y * 0.5 + 0.2))
		for hit in space.intersect_shape(query, 2):
			check(false, "a lorry under the cranes hits %s at %.0f m" % [hit.collider, 140.0 + i * 3.4])
	for one in cranes.cranes:
		check(one.legs != null, "crane %d is not solid" % (one.index + 1))
		for side: float in [-1.0, 1.0]:
			for rail: float in [CraneKit.WATER_RAIL, CraneKit.LAND_RAIL]:
				var leg := one.root.global_transform * Vector3(side * CraneKit.LEG_OUT, 1.2, rail)
				var inland := one.root.global_basis.z * 4.0
				check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(leg + inland, leg - inland, 1)).is_empty(), "one walks through a leg of crane %d" % (one.index + 1))
	# At work, a container set down can be stood upon.
	_at(9.0)
	await physics_frames(150)
	var found := 0
	for one in cranes.cranes:
		for s in TarrowCranes.SLOTS.size():
			if one.slots[s] >= 0:
				found += 1
				var top := one.boxes[s].global_position + Vector3.UP * 4.0
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 6.0, 1))
				check(not hit.is_empty() and absf(hit.position.y - one.boxes[s].global_position.y - CraneKit.BOX.y) < 0.05, "the container beside crane %d is air" % (one.index + 1))
	check(found > 0, "no container waits under any crane at nine")
	_world.game.player.place(Transform3D(Basis.IDENTITY, on.origin + Vector3(0, 0.3, -900)))
	await physics_frames(60)
	check(cranes.cranes.all(func(one: TarrowCranes.Crane) -> bool: return one.legs == null), "bodies are left behind")


## Stays are as long folded as they are taut, and hang in the gap behind the boom.
func test_stays_fold() -> void:
	var cranes := await _cranes()
	var one := cranes.cranes[0]
	var lengths: Array[float] = []
	for down: float in [1.0, 0.7, 0.4, 0.1, 0.0]:
		cranes._set_boom(one, down)
		for k in one.links.size():
			var long := one.links[k].basis.z.length()
			if down == 1.0:
				lengths.append(long)
			check(absf(long - lengths[k]) < 0.05, "link %d is %.2f m long with the boom %.1f down, not %.2f" % [k, long, down, lengths[k]])
	check((one.boom.basis * Vector3.FORWARD).y > 0.97, "the boom does not stand up")
	one.down = -1.0


## She climbs in by the button, and takes a container from the ship to the mark ashore with the same controls the keys write.
func test_ines_works_number_three() -> void:
	var cranes := await _cranes()
	var game := _world.game
	var cab := cranes.cab
	_at(5.0)
	_world.load_around(cab.foot())
	await physics_frames(10)
	game.player.place(Transform3D(Basis.IDENTITY, cab.foot() + Vector3(0, 0.3, 0.6)))
	await physics_frames(120)
	check(game.counters.offered() == &"crane" and game.counters.prompt(&"crane")[0] == &"", "she is let on a crane with no ship there")
	check(not cab.begin(game) and not cab.is_working(), "it begins without a ship")
	_at(TarrowTimes.SHIPS[TarrowCranes.SHIP].calls[0][0] + 1.0)
	await physics_frames(60)
	game.player.place(Transform3D(Basis.IDENTITY, cab.foot() + Vector3(0, 0.3, 0.6)))  # it has gone to its bay
	await physics_frames(60)
	check(game.counters.offered() == &"crane" and game.counters.prompt(&"crane")[0] == &"interact", "no way in: %s" % [cab.prompt()])
	game.counters.use(&"crane")
	await physics_frames(240)
	check(cab.is_working() and game.player.occupied, "she is not in the seat")
	check(game.player.global_position.y > Tarrow.LEVEL + 40.0, "the seat is at %.1f m" % game.player.global_position.y)
	check(game.get_viewport().get_camera_3d() == cab._camera, "the view is not hers")
	# The keys reach it.
	var was := cab.crane.out
	Input.action_press("move_forward")
	await physics_frames(200)
	Input.action_release("move_forward")
	check(cab.crane.out < was - 1.0, "the trolley stays at %.1f" % cab.crane.out)
	var heard: Array[float] = []
	cab.set_down.connect(func(quality: float) -> void: heard.append(quality))
	cab.set_process(false)
	for job in 2:
		var target := cab.next_target()
		check(target.what == &"take" and target.aboard, "first she is to take %s" % [target])
		await _bring(cab, target)
		check(cab.crane.carries < 0 and cab.act() and cab.crane.carries >= 0, "the locks do not hold: %s" % [cab._next_move()])
		target = cab.next_target()
		check(target.what == &"set" and not target.aboard, "then she is to go to %s" % [target])
		await _bring(cab, target)
		check(cab.act(), "it cannot be let go: %s" % [cab._next_move()])
	check(heard.size() == 2 and heard.min() > 0.6, "she heard %s" % [heard])
	check(cab.crane.slots[0] >= 0 and cab.crane.slots[1] >= 0 and cab.crane.slots[2] < 0, "ashore stand %s" % [cab.crane.slots])
	cab.set_process(true)
	await physics_frames(10)
	cab.leave()
	await physics_frames(20)
	check(not game.player.occupied and game.player.visible and game.player.global_position.distance_to(cab.foot()) < 2.0, "she is left at %s" % game.player.global_position)
	check(game.get_viewport().get_camera_3d() == game.player.rig.camera, "the view stays up there")
	check(cranes.cranes[TarrowCranes.HERS].slots[0] >= 0, "what she set down is gone")


## Drives by looking at how far off it is, as a player would.
func _bring(cab: CraneCab, target: Dictionary) -> void:
	var local := cab.cranes._quay.affine_inverse() * (target.at as Vector3)
	var top := local.y + CraneKit.BOX.y
	var step := 1.0 / 60.0
	for i in 60 * 120:
		var off := local.z - cab.crane.out
		var far := absf(local.z - cab.crane.out) > 0.9
		var brakes := cab._speed.z * absf(cab._speed.z) / 2.0
		var wish := Vector3(0, 0, clampf((off - brakes) * 1.5, -1.0, 1.0) if absf(off) > 0.1 else 0.0)
		var travel := 27.0
		if far or absf(cab.crane.sway.y) > 0.25:
			wish.y = clampf(travel - cab.crane.height, -1.0, 1.0)
			if cab.crane.height < 21.5:
				wish.z = 0.0
		else:
			wish.y = -clampf((cab.crane.height - top) * 0.5, 0.15, 1.0)
		cab.drive(wish, step)
		if cab._resting and not far and absf(cab.crane.height - top) < 0.05:
			return
		if i % 600 == 0:
			await get_tree().process_frame
	check(false, "never got to %s: out %.1f, height %.1f, sway %s, %d knocks" % [target, cab.crane.out, cab.crane.height, cab.crane.sway, cab.knocks])


func test_what_it_costs() -> void:
	var cranes := await _cranes()
	_at(9.0)
	var on := Tarrow.quay(TarrowCranes.QUAY, 240.0, 26.0)
	_world.game.player.place(on.translated(Vector3.UP * 0.3))
	await physics_frames(40)
	var before := Time.get_ticks_usec()
	for i in 600:
		cranes._process(1.0 / 60.0)
	var each := (Time.get_ticks_usec() - before) / 600.0
	print("     the cranes take %.0f us a frame from under them" % each)
	check(each < 600.0, "the cranes take %.0f us a frame" % each)  # the aim is 150; a loaded machine gets some room
	await _close()
