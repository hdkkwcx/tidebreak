extends PlaceCase
## The light plane: taxiing, taking off, straight and level with hands off, bends, gliding, stalling and getting out of it, landing,
## crashing; and where it stands, whose it is, and how it comes into the hangar.

const TICKS := 120
const TOP := 10.0  # of the field, clear of the sea

var _field: StaticBody3D


func _plane(at := Vector3.ZERO, pace := 0.0) -> Aeroplane:
	if _field == null or not is_instance_valid(_field):
		_field = StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(9000, 2, 9000)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = TOP - 1.0
		_field.add_child(collider)
		add_child(_field)
	var plane := Car.create(&"whinchat") as Aeroplane
	plane.position = at + Vector3.UP * (TOP + 0.05)
	add_child(plane)
	plane.engine_on = true
	if pace > 0.0:
		plane.spool = 1.0
		plane.linear_velocity = Vector3.FORWARD * pace
	return plane


func _until(done: Callable, seconds: float) -> bool:
	for i in int(seconds * TICKS / 4.0):
		if done.call():
			return true
		await physics_frames(4)
	return done.call()


func _clear(plane: Aeroplane) -> void:
	plane.queue_free()
	_field.queue_free()
	_field = null


func test_it_stands_taxies_and_stops() -> void:
	var plane := _plane()
	check(plane is Aeroplane and not CarSpec.IDS.has(&"whinchat"), "the wrong class, or in traffic")
	await physics_frames(TICKS * 4)
	check(plane.grounded_wheels == 4 and plane.global_basis.y.y > 0.998 and plane.global_position.length() < TOP + 0.3, "it does not stand still: %s" % plane.global_position)
	plane.lean = 1.0
	await physics_frames(30)
	plane.lean = 0.0
	check(await _until(func() -> bool: return plane.speed > 4.0, 14.0), "it does not roll at %.2f of its power" % plane.power)
	plane.steer = 1.0
	var from := plane.global_rotation.y
	await physics_frames(TICKS * 3)
	check(angle_difference(from, plane.global_rotation.y) < -0.5, "the nose wheel turned it by %.2f" % angle_difference(from, plane.global_rotation.y))
	check(plane.global_basis.y.y > 0.99, "it leans over in the bend")
	plane.steer = 0.0
	plane.lean = -1.0
	check(await _until(func() -> bool: return absf(plane.speed) < 0.05, 6.0), "the brakes do not hold it")
	_clear(plane)


func test_it_takes_off_and_flies_by_itself() -> void:
	var plane := _plane()
	await physics_frames(int(plane.flight().spool_time * TICKS) + 10)
	var from := plane.global_position
	plane.lean = 1.0
	check(await _until(func() -> bool: return plane.speed > plane.flight().stall * 1.15, 20.0), "it does not get fast enough")
	check(plane.grounded_wheels > 0, "it left the ground without being asked")
	plane.rise = 1.0
	check(await _until(func() -> bool: return plane.clearance > 1.0, 5.0), "it does not lift")
	var run := plane.global_position.distance_to(from)
	check(run > 100.0 and run < 200.0, "off after %.0f m" % run)
	check(await _until(func() -> bool: return plane.clearance > 9.0, 8.0) and plane.global_position.distance_to(from) < 290.0, "9 m high only after %.0f m" % plane.global_position.distance_to(from))
	check(await _until(func() -> bool: return plane.clearance > 60.0, 20.0), "it does not climb")
	check(not plane.stalled, "full power and a climb stall it")
	plane.rise = 0.0
	await physics_frames(TICKS * 5)
	var high := plane.global_position.y
	var way := plane.global_rotation.y
	await physics_frames(TICKS * 15)
	check(absf(plane.global_position.y - high) < 6.0, "with hands off it drifts %.1f m" % (plane.global_position.y - high))
	check(absf(angle_difference(way, plane.global_rotation.y)) < 0.1, "with hands off it turns by %.2f" % angle_difference(way, plane.global_rotation.y))
	check(plane.speed > 44.0 and plane.speed < 64.0, "it flies at %.0f km/h" % (plane.speed * 3.6))
	print("     off after %.0f m, %.0f km/h after 20 s" % [run, plane.speed * 3.6])
	_clear(plane)


func test_it_flies_bends_both_ways() -> void:
	for side: float in [-1.0, 1.0]:
		var plane := _plane(Vector3(0, 120, 0), 45.0)
		plane.power = 0.8
		plane.steer = side
		await physics_frames(TICKS * 8)
		var turned := angle_difference(0.0, plane.global_rotation.y)
		check(turned * -side > 1.0, "steered %.0f it turned by %.2f" % [side, turned])
		check(absf(plane.global_position.y - 130.0) < 10.0, "it lost %.1f m in the bend" % (130.0 - plane.global_position.y))
		plane.steer = 0.0
		await physics_frames(TICKS * 4)
		check(absf(plane.global_basis.x.y) < 0.05, "it does not come level again")
		_clear(plane)
		await physics_frames(4)


func test_without_engine_it_glides_down_and_lands() -> void:
	var plane := _plane(Vector3(0, 90, 0), 40.0)
	plane.engine_on = false
	plane.power = 0.7
	var away := 0.0
	check(await _until(func() -> bool: return plane.linear_velocity.y < -2.5, 40.0), "it does not come down")
	var at := plane.global_position
	await physics_frames(TICKS * 8)
	away = Vector2(plane.global_position.x - at.x, plane.global_position.z - at.z).length() / maxf(at.y - plane.global_position.y, 0.1)
	check(away > 6.0 and away < 14.0, "it glides 1 to %.1f" % away)
	check(not plane.stalled, "it stalls by itself")
	check(await _until(func() -> bool: return plane.grounded_wheels > 2, 60.0), "it never comes down")
	check(plane.health > plane.spec.health * 0.99, "landing by itself cost it %.0f" % (plane.spec.health - plane.health))
	at = plane.global_position
	check(await _until(func() -> bool: return absf(plane.speed) < 0.1, 20.0), "it rolls on")
	check(plane.global_position.distance_to(at) < 160.0 and plane.global_basis.y.y > 0.99, "it needs %.0f m to stop" % plane.global_position.distance_to(at))
	print("     glides 1 to %.1f, stops after %.0f m" % [away, plane.global_position.distance_to(at)])
	_clear(plane)


func test_its_tyres_cry_out_once() -> void:
	var squealing := func() -> bool: return AudioDirector._playing.any(func(voice: AudioDirector.Voice) -> bool: return voice.id == &"tyre_squeal" and voice.player.playing)
	var plane := _plane(Vector3(0, 6, 0), 38.0)
	plane.power = 0.3
	plane.add_child(RotorSound.new())
	await physics_frames(20)
	check(not squealing.call(), "they squeal in the air")
	check(await _until(func() -> bool: return plane.grounded_wheels > 0, 30.0), "it never comes down")
	check(await _until(squealing, 0.5), "its tyres make no sound on landing")
	await physics_frames(TICKS * 2)
	check(not squealing.call(), "they go on squealing after the landing")
	_clear(plane)


func test_it_warns_then_stalls_and_can_be_caught() -> void:
	var plane := _plane(Vector3(0, 250, 0), 34.0)
	plane.rise = 1.0
	check(await _until(func() -> bool: return plane.near_stall > 0.5, 20.0), "no warning")
	check(not plane.stalled, "the warning comes with the stall")
	var warned := 0
	while not plane.stalled and warned < TICKS * 10:
		await physics_frames(1)
		warned += 1
	check(plane.stalled and warned > TICKS / 2, "warned %.1f s ahead" % (warned / float(TICKS)))
	var high := plane.global_position.y
	await physics_frames(TICKS * 2)
	check(plane.stalled and plane.linear_velocity.y < -5.0 and -plane.global_basis.z.y < 0.0, "it hangs in the air: %s" % plane.linear_velocity)
	plane.rise = 0.0
	check(await _until(func() -> bool: return not plane.stalled and plane.linear_velocity.y > -1.5, 12.0), "it cannot be caught")
	var lost := high - plane.global_position.y
	check(lost > 10.0 and lost < 110.0, "it cost %.0f m" % lost)
	print("     warned %.1f s ahead, caught after %.0f m" % [warned / float(TICKS), lost])
	_clear(plane)


func test_it_can_be_broken() -> void:
	var plane := _plane(Vector3(0, 6, 0), 50.0)
	var wall := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(60, 60, 4)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0, TOP + 20, -60)
	add_child(wall)
	await physics_frames(TICKS * 3)
	check(plane.wrecked, "it flew into a wall and has %.0f left" % plane.health)
	wall.queue_free()
	_clear(plane)


func test_at_the_edge_of_the_world_it_is_turned_round() -> void:
	var plane := _plane(Vector3(0, 150, -Aircraft.EDGE + 200.0), 55.0)
	plane.power = 0.9
	await physics_frames(TICKS * 25)
	check(plane.linear_velocity.z > 10.0 and not plane.stalled, "it flies on at %s, %s" % [plane.global_position, plane.linear_velocity])
	_clear(plane)


func _game() -> Game:
	PortMaren.alone = false
	var game := (await _open()).game
	PortMaren.alone = true
	_world._have_skelmar()
	game.profile.finish(Story.ORDER[-1])
	game.heat.clear()
	if game.player.car:
		game.player.leave_car()
	for node in get_tree().get_nodes_in_group("aircraft"):
		node.free()
	game.profile.hangar.clear()
	game.profile.pads.clear()
	game.population.max_cars = 0
	game.population.max_people = 0
	return game


func test_the_clubs_plane_and_the_hangar() -> void:
	var game := await _game()
	var pads := game.helipads
	var strip := pads.hangar.transform
	var club := pads.hangar.club
	var beside := strip * Vector3(14, 0.3, 36)
	_world.load_around(beside)
	game.player.place(Transform3D(Basis(Vector3.UP, PI), beside))
	game.player.rig.yaw = strip.basis.get_euler().y + PI  # looking away from the stand
	club._emptied = false
	check(await _until(func() -> bool: return is_instance_valid(club.craft), 6.0), "nothing stands at the club")
	if not is_instance_valid(club.craft):
		return
	var plane := club.craft as Aeroplane
	await physics_frames(TICKS * 2)
	check(plane.grounded_wheels == 4 and plane.global_position.distance_to(club.where.origin) < 0.4 and plane.health == plane.spec.health, "it stands on %d wheels at %s" % [plane.grounded_wheels, plane.global_position - club.where.origin])
	game.profile.pads.append(Helipads.HANGAR)
	await physics_frames(TICKS * 2)
	check(game.profile.hangar.is_empty(), "it is hers because it stands there")
	# Off the real runway, over the houses behind it, and hers once it is back.
	plane.global_transform = strip * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-140, 0.1, 43))
	plane.reset_physics_interpolation()
	game.player.enter_car(plane)
	await physics_frames(int(plane.flight().spool_time * TICKS) + 20)
	Input.action_press("move_forward")
	check(await _until(func() -> bool: return plane.speed > plane.flight().stall * 1.12, 20.0), "it gets no faster than %.0f m/s on the old concrete" % plane.speed)
	Input.action_press("fly_rise")
	await physics_frames(TICKS * 7)
	Input.action_release("fly_rise")
	Input.action_release("move_forward")
	check(plane.clearance > 8.0 and plane.health == plane.spec.health, "it is %.0f m high with %.0f left" % [plane.clearance, plane.health])
	check(game.profile.hangar.is_empty(), "it is hers while it flies")
	plane.global_transform = strip * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-150, 5.0, 43))
	plane.linear_velocity = plane.global_basis * Vector3(0, -2, -30)
	plane.angular_velocity = Vector3.ZERO
	plane.reset_physics_interpolation()
	Input.action_press("move_back")
	check(await _until(func() -> bool: return game.profile.hangar.size() == 1, 25.0), "it is not kept: %s at %s, %.1f m/s" % [game.profile.hangar, strip.affine_inverse() * plane.global_position, plane.speed])
	Input.action_release("move_back")
	check(plane.health > plane.spec.health * 0.95, "landing cost it %.0f" % (plane.spec.health - plane.health))
	if game.profile.hangar.is_empty():
		return
	check(game.profile.hangar[0].type == &"whinchat" and game.profile.hangar[0].pad == Helipads.HANGAR, "the book says %s" % [game.profile.hangar])
	check(not club.wanted.call(), "the club has another")
	game.player.leave_car()
	# It takes paint as the others do, and a helipad is no place for it.
	var shop := pads.shop_for(game.profile.hangar[0], Helipads.HANGAR)
	game.profile.money = 9000
	check(shop.buy(&"wasp") and Livery.of(plane.fittings) == &"wasp", "it cannot be painted")
	pads.put_away(game.profile.hangar[0])
	game.profile.hangar.clear()
	var other := Car.create(&"whinchat") as Aircraft
	check(pads.refusal(other, Helipads.YARD).contains("runway"), "a helipad takes a plane")
	other.free()
