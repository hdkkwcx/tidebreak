extends TestCase
## Boats: floating on the waves, handling, damage, getting on and off, and the police launches that chase them.

const TICKS := 120
const SAVE := "user://test_boats.save"


func _sea() -> void:
	if Sea.map == null:
		Sea.map = WorldMap.create(7)


func _boat(kind: StringName, at: Vector3) -> Boat:
	_sea()
	var boat := Boat.create(kind) as Boat
	boat.position = at
	add_child(boat)
	return boat


## Runs the sea along with the boat: here no city does it.
func _sail(ticks: int) -> void:
	for i in ticks:
		Sea.clock += 1.0 / TICKS
		await get_tree().physics_frame


func test_the_shader_and_the_boats_agree_about_the_waves() -> void:
	var text := FileAccess.get_file_as_string("res://shaders/sea_waves.gdshaderinc")
	var numbers := RegEx.create_from_string("vec4\\((-?[\\d.]+), (-?[\\d.]+), ([\\d.]+), ([\\d.]+)\\)").search_all(text)
	check(numbers.size() == Sea.WAVES.size(), "%d waves drawn, %d felt" % [numbers.size(), Sea.WAVES.size()])
	for i in mini(numbers.size(), Sea.WAVES.size()):
		var drawn := Vector4(float(numbers[i].get_string(1)), float(numbers[i].get_string(2)), float(numbers[i].get_string(3)), float(numbers[i].get_string(4)))
		check(drawn.is_equal_approx(Sea.WAVES[i]), "wave %d is %s on screen and %s under the boats" % [i, drawn, Sea.WAVES[i]])


func test_every_boat_floats_level_and_rides_the_swell() -> void:
	for kind in CarSpec.BOATS:
		var boat := _boat(kind, Vector3(300, 0, 1000))
		await _sail(TICKS * 3)
		var worst := 0.0
		var tilt := 0.0
		for i in 40:
			await _sail(12)
			worst = maxf(worst, absf(boat.position.y + boat.spec.draft - Sea.height(boat.position.x, boat.position.z)))
			tilt = maxf(tilt, boat.global_basis.y.angle_to(Vector3.UP))
		check(worst < 0.25, "%s strays %.2f m from the water" % [kind, worst])
		check(tilt < deg_to_rad(9.0), "%s rolls %.0f degrees at rest" % [kind, rad_to_deg(tilt)])
		boat.queue_free()


func test_it_planes_turns_and_stops() -> void:
	var boat := _boat(&"tern", Vector3(60, 0, 640))
	await _sail(TICKS)
	boat.throttle = 1.0
	await _sail(TICKS * 8)
	check(boat.speed > 17.0 and boat.speed < 21.0, "top speed %.1f m/s" % boat.speed)
	check(boat.rotation.x > deg_to_rad(1.0), "the bow does not lift")
	var before := boat.rotation.y
	boat.steer = 1.0
	await _sail(TICKS)
	check(boat.rotation.y < before - 0.35, "full helm turned her %.2f rad in a second" % (boat.rotation.y - before))
	check(boat.rotation.z < deg_to_rad(-4.0), "she does not lean into the turn: %.1f" % rad_to_deg(boat.rotation.z))
	boat.steer = 0.0
	boat.throttle = 0.0
	boat.brake = 1.0
	await _sail(TICKS * 5)
	check(boat.speed < 0.0 and boat.speed > -6.0, "astern at %.1f m/s" % boat.speed)


func test_a_wreck_goes_down_and_an_upset_boat_comes_back() -> void:
	var boat := _boat(&"tern", Vector3(60, 0, 640))
	boat.rotation.z = 2.6
	await _sail(TICKS * 6)
	check(boat.global_basis.y.y > 0.9, "still upside down")
	boat.damage.explode()
	await _sail(TICKS * 9)
	check(boat.position.y < -2.0, "the wreck floats at %.1f" % boat.position.y)


func _city() -> PortMaren:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	await physics_frames(30)
	return world


func test_getting_aboard_at_a_jetty_and_off_again() -> void:
	var world := await _city()
	var ines := world.game.player
	world.game.moorings.set_physics_process(false)
	for id: StringName in Berths.JETTIES:
		var landing := Berths.landing(id)
		world.game.prepare_ground.call(landing)
		ines.place(Transform3D(Basis.IDENTITY, landing + Vector3.UP * 0.2))
		for other in get_tree().get_nodes_in_group("boats"):  # whatever lies there already
			other.free()
		var boat := Boat.create(&"tern") as Boat
		boat.transform = Berths.mooring(id).translated(Vector3.DOWN * boat.spec.draft)
		world.game.add_child(boat)
		await physics_frames(TICKS * 2)
		check(ines.is_on_floor() and absf(ines.global_position.y - Berths.DECK) < 0.1, "%s: she stands at %.2f" % [id, ines.global_position.y])
		check(boat.global_position.distance_to(Berths.mooring(id).origin) < 1.5, "%s: the boat drifted off" % id)
		check(ines.nearest_car() == boat, "%s: the boat is out of reach" % id)
		ines.enter_car(boat)
		await physics_frames(10)
		ines.leave_car()
		await physics_frames(TICKS)
		check(absf(ines.global_position.y - Berths.DECK) < 0.15, "%s: she got off at height %.2f" % [id, ines.global_position.y])
		# Out on open water the only way off is over the side, and back up from there.
		ines.enter_car(boat)
		boat.global_position = Vector3(60, -0.4, 640)
		boat.linear_velocity = Vector3.ZERO
		await physics_frames(TICKS)
		ines.leave_car()
		await physics_frames(TICKS)
		check(ines.swimming, "%s: not swimming at %s" % [id, ines.global_position])
		check(ines.nearest_car() == boat, "%s: she cannot climb back aboard" % id)
		boat.queue_free()


func test_launches_come_by_sea_and_lose_a_boat_that_gets_away() -> void:
	var world := await _city()
	var game := world.game
	var boat := Boat.create(&"tern") as Boat
	boat.position = Vector3(60, -0.4, 700)
	game.add_child(boat)
	game.player.enter_car(boat)
	await physics_frames(20)
	game.heat.raise_to(3, boat.global_position)
	# Watched all along: she lies still, so a launch that appears close by can have arrested her before the time is up, and then all go home.
	var seen := {"most": 0, "nearest": INF, "arrested": false}
	game.dispatch.arrested.connect(func() -> void: seen.arrested = true)
	for i in 16 * 10:
		await physics_frames(TICKS / 10)
		if seen.arrested:
			break
		seen.most = maxi(seen.most, game.dispatch.launches.size())
		for launch in game.dispatch.launches:
			seen.nearest = minf(seen.nearest, launch.global_position.distance_to(boat.global_position))
	check(seen.most == Dispatch.LAUNCHES[3], "%d launches" % seen.most)
	check(game.dispatch.cars.is_empty() and game.dispatch.constables.is_empty(), "sent people by road")
	check(seen.nearest < 60.0, "nobody came nearer than %.0f m" % seen.nearest)
	for launch in game.dispatch.launches:
		check(Sea.depth(launch.global_position.x, launch.global_position.z) > 1.5, "a launch is ashore at %s" % launch.global_position)
	game.heat.clear()
	await physics_frames(TICKS)
	check(game.dispatch.launches.all(func(launch: Car) -> bool: return not launch.beacons), "blue lights after the search was over")


func test_a_second_try_at_sea_gives_her_the_boat_back() -> void:
	var world := await _city()
	var game := world.game
	var landing := Berths.landing(&"lighthouse")
	game.prepare_ground.call(landing)
	game.player.place(Transform3D(Basis.IDENTITY, landing + Vector3.UP * 0.2))
	await physics_frames(30)
	game.director.run(Story.build(&"lee_shore", game.places), 3)
	await physics_frames(TICKS)
	game.player.enter_car(game.player.nearest_car())
	await physics_frames(20)
	check(game.director.mission.index == 4, "step %d" % game.director.mission.index)
	check(Profile.restore(SAVE).job.car.get("type") == &"tern", "the boat was not saved with the job")
	game.player.car.damage.explode()
	game.player.leave_car()
	game.director.mission.fail("test")
	await physics_frames(30)
	game.director._retry()
	await physics_frames(30)
	check(game.player.car is Boat and not game.player.car.wrecked, "back at sea without a boat")
	check(game.director.mission.index == 4 and game.director.mission.running, "not where she was")
	check(game.heat.level == 3, "nobody is after her")
	game.director.abandon()


func test_boats_lie_at_the_jetties_and_one_taken_stays_gone() -> void:
	var world := await _city()
	var game := world.game
	var ines := game.player
	var landing := Berths.landing(&"north_quay")
	game.prepare_ground.call(landing)
	ines.place(Transform3D(Basis.IDENTITY, landing + Vector3.UP * 0.2))
	await physics_frames(TICKS * 3)
	var boat := ines.nearest_car() as Boat
	check(boat != null, "no boat within reach at the yacht jetty")
	if boat == null:
		return
	check(boat.moored, "it is not tied up")
	var at := boat.global_position
	boat.apply_central_impulse(Vector3(1, 0, 0.4) * boat.mass * 1.5)  # knocked, it comes back to its berth
	await physics_frames(TICKS * 8)
	check(boat.global_position.distance_to(at) < 0.8, "the ropes let it drift %.1f m" % boat.global_position.distance_to(at))
	ines.enter_car(boat)
	check(not boat.moored, "she sails with the ropes on")
	boat.global_position += Vector3(0, 0, 60)
	await physics_frames(TICKS * 2)
	var others := 0
	for node in get_tree().get_nodes_in_group("boats"):
		others += int(node != boat and (node as Node3D).global_position.distance_to(at) < 3.0)
	check(others == 0, "another boat took its place at once")
	check(game.heat.level == 0, "the police came over a rowing distance")
	game.interface.save_game()
	check(Berths.nearest(game.profile.position).away < 0.1, "saved in the water at %s" % game.profile.position)


func test_the_yard_sells_keeps_mends_and_buys_back() -> void:
	var world := await _city()
	var game := world.game
	var ines := game.player
	game.profile.money = 100000
	game.profile.finished.assign(Story.ORDER)
	var landing := Berths.landing(Berths.YARD)
	game.prepare_ground.call(landing)
	ines.place(Transform3D(Basis.IDENTITY, landing + Vector3.UP * 0.2))
	await physics_frames(TICKS)
	check(game.interface.shop_here() == &"boatyard", "no service on the yard's jetty")
	var yard := game.interface.make_shop(&"boatyard") as BoatShop
	check(yard.buy(&"new_auk") and yard.buy(&"new_tern"), "could not buy two boats")
	check(game.profile.money == 100000 - 27000 - 18000, "left with %d" % game.profile.money)
	await physics_frames(TICKS * 2)
	var auk := game.moorings.boat_of(game.profile.boats[0])
	check(auk != null and auk.spec.id == &"auk", "the new boat is not at the jetty")
	check(game.moorings.boat_of(game.profile.boats[1]) != null, "the second boat is not at the jetty")
	if auk == null:
		return
	# Hurt, mended, painted.
	auk.health *= 0.5
	yard.buy(&"pick_0")
	var price := yard.repair_price()
	check(price > 0 and yard.buy(&"repair"), "no repair for %d" % price)
	await physics_frames(5)
	auk = game.moorings.boat_of(game.profile.boats[0])
	check(auk != null and is_equal_approx(auk.health, auk.spec.health), "it is still hurt")
	check(yard.buy(&"signal") and auk.paint.is_equal_approx(CarShop.PAINTS[&"signal"][1]), "the paint did not take")
	# Saved and loaded, then abandoned far away: it comes home.
	game.moorings.note_all()
	check(game.profile.save(SAVE) == OK, "could not save")
	var again := Profile.restore(SAVE)
	check(again.boats.size() == 2 and again.boats[0].paint.is_equal_approx(CarShop.PAINTS[&"signal"][1]), "boats lost in the save: %s" % [again.boats])
	auk.cast_off()
	auk.global_position = Vector3(500, 0, 1050)
	ines.place(Transform3D(Basis.IDENTITY, Berths.landing(&"north_quay") + Vector3.UP * 0.2))
	await physics_frames(TICKS * 3)
	var home := game.moorings.boat_of(game.profile.boats[0])
	check(home != null and home.global_position.distance_to(landing) < 25.0, "an abandoned boat did not come home")
	# Someone else's boat, with papers.
	ines.place(Transform3D(Basis.IDENTITY, landing + Vector3.UP * 0.2))
	var stray := Boat.create(&"gannet") as Boat
	stray.transform = Berths.mooring(Berths.YARD, 1.0, 2.08, 17.0).translated(Vector3.DOWN * 0.38)
	game.add_child(stray)
	ines.enter_car(stray)
	await physics_frames(5)
	yard = game.interface.make_shop(&"boatyard") as BoatShop
	var paid := yard.item(&"keep").price as int
	check(paid == int(snappedf(46000 * BoatShop.PAPERS, 50.0)) and yard.buy(&"keep"), "no papers for %d" % paid)
	check(game.profile.boats.size() == 3 and yard.item(&"new_tern").state == &"none", "there is room for a fourth")
	check(game.moorings.claim(stray), "it is still stolen")
	var money := game.profile.money
	check(yard.buy(&"sell") and game.profile.money > money + 20000 and game.profile.boats.size() == 2, "it did not sell")
	check(ines.car == null, "she sits in a boat she has sold")
	# A wreck is lost.
	home.damage.explode()
	await physics_frames(TICKS)
	check(game.profile.boats.size() == 1, "a wreck is still hers")


func test_every_jetty_can_be_walked_to_from_land() -> void:
	var world := await _city()
	var ines := world.game.player
	for id: StringName in Berths.JETTIES:
		var jetty := Berths.frame(id)
		world.game.prepare_ground.call(jetty.origin)
		ines.place(Transform3D(Basis.IDENTITY, jetty * Vector3(0, Berths.DECK + 0.2, 14)))
		await physics_frames(30)
		ines.rig.yaw = jetty.basis.get_euler().y  # looking back at the shore
		Input.action_press("move_forward")
		var swam := false
		for i in 14:
			await physics_frames(60)
			swam = swam or ines.swimming
		Input.action_release("move_forward")
		check(not swam and ines.global_position.y > 1.2, "%s: she got no further than %s (%.1f m above the sea)" % [id, jetty.affine_inverse() * ines.global_position, ines.global_position.y])
