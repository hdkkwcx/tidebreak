extends SkelmarCase
## The tug at the fish quay of Tarrowmouth: where it lies, how it goes, what it can pull, and that it comes back.

const OPEN := Vector3(3260, 0, 2250)  # deep water south of the port, nothing in it
const TICKS := 120


func _there() -> PortMaren:
	var world := await _open(10.0)
	_at(10.0, 7)
	var at := TarrowCraft.tug_berth()
	var quay := Tarrow.quay(&"fish", TarrowCraft.TUG_ALONG, 3.0)
	world.load_around(quay.origin)
	world.game.prepare_ground.call(quay.origin)
	world.game.player.place(Transform3D(Basis.IDENTITY, quay.origin + Vector3.UP * 0.3))
	for i in 30:
		await physics_frames(10)
		if is_instance_valid(world.port.ships.craft.tug):
			break
	check(at.origin.distance_to(quay.origin) < 20.0, "her berth is not at the quay")
	return world


## Deep water, with the tug in it and nobody near but Ines at its wheel.
func _at_sea() -> HarbourTug:
	var world := await _open(10.0)
	_at(10.0, 8)
	var tug := Car.create(&"harbour_tug") as HarbourTug
	tug.transform = Transform3D(Basis.IDENTITY, OPEN + Vector3.DOWN * tug.spec.draft)
	world.game.add_child(tug)
	world.game.player.place(Transform3D(Basis.IDENTITY, OPEN + Vector3.UP * 4.0))
	world.game.player.enter_car(tug)
	return tug


func _drive(tug: HarbourTug, seconds: float, throttle := 1.0, steer := 0.0) -> void:
	_world.game.player.set_physics_process(false)  # the test has the wheel
	for i in int(seconds * TICKS):
		tug.throttle = throttle
		tug.brake = 0.0
		tug.steer = steer
		await get_tree().physics_frame


func _leave(tug: HarbourTug) -> void:
	_world.game.player.set_physics_process(true)
	if _world.game.player.car:
		_world.game.player.leave_car()
	tug.queue_free()
	await physics_frames(3)


func test_one_lies_ready_and_can_be_boarded_from_the_quay() -> void:
	var world := await _there()
	var craft := world.port.ships.craft
	var ines := world.game.player
	check(is_instance_valid(craft.tug), "no tug at the fish quay")
	if not is_instance_valid(craft.tug):
		return
	await physics_frames(200)
	var tug := craft.tug
	var off := tug.global_position - TarrowCraft.tug_berth().origin
	check(Vector2(off.x, off.z).length() < 1.0 and absf(off.y) < 0.8, "it does not stay at its berth but is %s off" % off)
	check(tug.global_basis.y.y > 0.995, "it lists")
	# From the edge of the quay, without a jump.
	var edge := Tarrow.quay(&"fish", TarrowCraft.TUG_ALONG, -1.4)
	ines.place(Transform3D(Basis.IDENTITY, edge.origin + Vector3.UP * 0.35))
	await physics_frames(30)
	check(ines.nearest_car() == tug, "it cannot be boarded from the quay: she is %.1f away" % tug.reach_from(ines.global_position))
	ines.place(Transform3D(Basis.IDENTITY, Tarrow.quay(&"fish", TarrowCraft.TUG_ALONG, 6.0).origin + Vector3.UP * 0.35))
	await physics_frames(5)
	check(ines.nearest_car() != tug, "it can be boarded from the middle of the quay")
	# In, and out again onto the quay.
	ines.enter_car(tug)
	check(not tug.moored, "the ropes still hold it")
	await physics_frames(30)
	ines.leave_car()
	await physics_frames(60)
	check(ines.is_on_floor() and ines.global_position.y > Tarrow.LEVEL - 0.3 and ines.global_position.y < Tarrow.LEVEL + 0.8, "she gets out to %s" % ines.global_position)
	check(tug.moored, "nobody made it fast again")
	# Taken and left far away, it is fetched, and another lies ready.
	tug.cast_off()
	tug.global_position = OPEN + Vector3.DOWN * tug.spec.draft
	await physics_frames(20)
	ines.place(Transform3D(Basis.IDENTITY, Vector3(SkelmarMap.MIDDLE.x, 30.0, SkelmarMap.MIDDLE.y)))
	craft._wait = 0.0
	await physics_frames(200)
	check(not is_instance_valid(tug), "a tug left far away stays there for ever")
	ines.place(Transform3D(Basis.IDENTITY, Tarrow.quay(&"fish", 60.0, 12.0).origin + Vector3.UP * 0.35))
	await physics_frames(200)
	check(is_instance_valid(craft.tug) and craft.tug.global_position.distance_to(TarrowCraft.tug_berth().origin) < 3.0, "no other tug lies ready")


func test_it_is_slow_heavy_and_steers() -> void:
	var tug := await _at_sea()
	await _drive(tug, 40.0)
	var kmh := tug.speed * 3.6
	print("tug: %.1f km/h" % kmh)
	check(kmh > 21.0 and kmh < 26.0, "it makes %.1f km/h" % kmh)
	check(tug.global_basis.y.y > 0.98, "it lies over at speed")
	var was := -tug.global_basis.z
	await _drive(tug, 6.0, 1.0, 1.0)
	var turned := rad_to_deg(was.angle_to(-tug.global_basis.z))
	check(turned > 25.0 and turned < 150.0, "it turns by %.0f degrees in six seconds" % turned)
	await _leave(tug)


func test_it_pulls_a_lighter_and_lets_it_go() -> void:
	var tug := await _at_sea()
	var craft := _world.port.ships.craft
	var barge := craft.put_lighter(Transform3D(Basis.IDENTITY, OPEN + Vector3(0, 0, 46)))
	await physics_frames(240)
	check(absf(barge.global_position.y + TowBarge.DRAFT) < 0.8 and barge.global_basis.y.y > 0.99, "it does not float as it ought: %s" % barge.global_position)
	var pad := barge.global_transform * barge.tow_point(barge.global_transform.affine_inverse() * tug.global_position)
	check(pad.z < barge.global_position.z, "the hawser goes to the wrong end")
	check(barge.moored, "nothing holds it before it is pulled")
	check(not tug.hook(tug) and not tug.is_towing(), "a tug pulls itself")
	check(tug.hook(barge) and tug.is_towing() and not barge.moored, "the line cannot be made fast at %.0f m" % (tug.global_transform * HarbourTug.HOOK).distance_to(pad))
	var from := barge.global_position
	var hardest := 0.0
	var longest := 0.0
	_world.game.player.set_physics_process(false)
	for i in 50 * TICKS:
		tug.throttle = 1.0
		tug.steer = 0.5 if i > 25 * TICKS and i < 32 * TICKS else 0.0
		await get_tree().physics_frame
		hardest = maxf(hardest, tug.strain)
		longest = maxf(longest, (tug.global_transform * HarbourTug.HOOK).distance_to(barge.global_transform * TowBarge.PADS[0]))
		if not tug.is_towing():
			break
	var gone := barge.global_position.distance_to(from)
	print("tug: with the lighter %.1f km/h after %.0f m, at most %.0f kN, line %.1f m" % [tug.speed * 3.6, gone, hardest / 1000.0, longest])
	check(tug.is_towing(), "the line parts in calm water")
	check(gone > 90.0, "it has pulled the lighter only %.0f m in fifty seconds" % gone)
	check(tug.speed * 3.6 < 22.0 and tug.speed * 3.6 > 9.0, "with the lighter it makes %.1f km/h" % (tug.speed * 3.6))
	check(longest < HarbourTug.LINE + 4.0, "the line stretches to %.1f m" % longest)
	check(tug.global_basis.y.y > 0.97 and barge.global_basis.y.y > 0.98, "the pull lays them over")
	var toward := (tug.global_position - barge.global_position) * Vector3(1, 0, 1)
	check(rad_to_deg(toward.angle_to(-barge.global_basis.z * Vector3(1, 0, 1))) < 30.0, "the lighter does not follow with its bow")
	tug.unhook()
	check(not tug.is_towing(), "the line cannot be cast off")
	# Without the tug it stops by itself, in its own time.
	tug.global_position += Vector3(200, 0, 0)
	var pace := barge.linear_velocity.length()
	await physics_frames(5 * TICKS)
	check(barge.linear_velocity.length() > pace * 0.3, "it stops as if it had run aground")
	await physics_frames(75 * TICKS)
	check(barge.linear_velocity.length() < 0.9, "it still runs at %.1f m/s" % barge.linear_velocity.length())
	check(not tug.hook(barge), "the line reaches %.0f m" % tug.global_position.distance_to(barge.global_position))
	craft.take_lighter(barge)
	await physics_frames(3)
	check(not is_instance_valid(barge), "the lighter cannot be taken away")
	await _leave(tug)


func test_a_lighter_that_is_taken_away_leaves_no_line_behind() -> void:
	var tug := await _at_sea()
	var craft := _world.port.ships.craft
	var barge := craft.put_lighter(Transform3D(Basis.IDENTITY, OPEN + Vector3(0, 0, 46)))
	await physics_frames(10)
	tug.hook(barge)
	barge.queue_free()
	await physics_frames(5)
	check(not tug.is_towing() and tug.strain == 0.0 and not tug._line.visible, "it still pulls something that is gone")
	await _leave(tug)


func test_small_boats_lie_clear_of_each_other_and_of_the_lent_boat() -> void:
	var world := await _there()
	var places: Array[Array] = []  # [transform, half length, half width]
	for one in world.port.ships.craft._craft:
		places.append([one.at, one.size.x * 0.5, one.size.y])
	places.append([TarrowCraft.tug_berth(), 12.0, 4.4])
	places.append([PortJobs.skiff_berth(), 3.5, 1.5])
	for i in 4:
		var home := TarrowCourses.tug_home(i)
		places.append([TarrowCourses.world(home[0], home[1]), 12.0, 4.4])
	check(places.size() == TarrowCraft.MOORED.size() + 6, "some of them are missing")
	for i in places.size():
		for k in range(i + 1, places.size()):
			var a: Transform3D = places[i][0]
			var b: Transform3D = places[k][0]
			var apart := a.affine_inverse() * b.origin
			check(absf(apart.x) > places[i][2] + places[k][2] or absf(apart.z) > places[i][1] + places[k][1], "%d and %d lie in each other at %s" % [i, k, b.origin])
	for one in world.port.ships.craft._craft:
		var at: Vector3 = one.at.origin
		check(Sea.depth(at.x, at.z) > 2.0, "a boat lies aground at %s" % at)
	_close()
