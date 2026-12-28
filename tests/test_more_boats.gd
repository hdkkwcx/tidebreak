extends TestCase
## The Dunlin, a rigid inflatable for sale at the yard: how she runs, how she takes bad weather, and that she can be bought and kept.

const TICKS := 120
const SAVE := "user://test_more_boats.save"
const OPEN := Vector3(-200, 0, 1090)  # deep, off the south coast


func _boat(kind: StringName, at: Vector3) -> Boat:
	if Sea.map == null:
		Sea.map = WorldMap.create(7)
	var boat := Boat.create(kind) as Boat
	boat.position = at
	add_child(boat)
	return boat


func _sail(ticks: int) -> void:
	for i in ticks:
		Sea.clock += 1.0 / TICKS
		await get_tree().physics_frame


func test_she_outruns_the_others_and_stops_sooner() -> void:
	var tops: Dictionary[StringName, float] = {}
	var stops: Dictionary[StringName, float] = {}
	for kind: StringName in [&"dunlin", &"gannet", &"tern", &"warden"]:
		var boat := _boat(kind, Vector3(60, 0, 940))
		await _sail(TICKS)
		boat.throttle = 1.0
		var half := 0.0
		var up := 0
		for i in 120:
			boat.global_position.x = 60.0
			boat.global_position.z = 940.0 if boat.global_position.z < 620.0 else boat.global_position.z
			await _sail(12)
			if half == 0.0 and boat.speed > 15.0:
				half = i * 0.1
		tops[kind] = boat.speed
		var from := boat.global_position
		boat.throttle = 0.0
		boat.brake = 1.0
		while boat.speed > 1.0 and up < 2000:
			up += 1
			await _sail(1)
		stops[kind] = from.distance_to(boat.global_position)
		print("%s: top %.1f m/s = %.0f km/h, 15 m/s after %.1f s, stops in %.0f m and %.1f s" % [kind, tops[kind], tops[kind] * 3.6, half, stops[kind], up / 120.0])
		boat.queue_free()
		await _sail(2)
	check(tops.dunlin > 25.0 and tops.dunlin < 28.0, "top speed %.1f m/s" % tops.dunlin)
	check(tops.dunlin > tops.gannet + 1.5 and tops.dunlin > tops.warden + 1.5, "others are as fast: %s" % tops)
	check(stops.dunlin < 43.0, "she needs %.0f m to stop" % stops.dunlin)


func test_both_new_boats_float_level() -> void:
	for kind: StringName in [&"dunlin", &"trawler"]:
		var boat := _boat(kind, Vector3(300, 0, 1000))
		await _sail(TICKS * 3)
		var worst := 0.0
		var tilt := 0.0
		for i in 400:  # long enough for the waves to meet at their highest
			await _sail(12)
			worst = maxf(worst, absf(boat.position.y + boat.spec.draft - Sea.height(boat.position.x, boat.position.z)))
			tilt = maxf(tilt, boat.global_basis.y.angle_to(Vector3.UP))
		print("%s strays %.2f m from the water and rolls %.0f degrees" % [kind, worst, rad_to_deg(tilt)])
# So deep a hull lies steady and lets the swell run along her side. It must stay well below her deck.
		var most := 0.25 if kind == &"dunlin" else Trawler.DECK - boat.spec.draft - 0.3
		check(worst < most and tilt < deg_to_rad(9.0), "%s strays %.2f m, rolls %.0f degrees" % [kind, worst, rad_to_deg(tilt)])
		boat.queue_free()


func test_she_answers_the_helm() -> void:
	var boat := _boat(&"dunlin", Vector3(60, 0, 940))
	await _sail(TICKS)
	boat.throttle = 1.0
	await _sail(TICKS * 5)
	var before := boat.rotation.y
	boat.steer = 1.0
	await _sail(TICKS)
	var turned := absf(angle_difference(before, boat.rotation.y))
	print("dunlin turns %.2f rad in the first second at %.1f m/s, leans %.1f" % [turned, boat.speed, rad_to_deg(boat.rotation.z)])
	check(turned > 0.45, "full helm turned her %.2f rad in a second" % turned)
	check(boat.rotation.z < deg_to_rad(-4.0), "she does not lean into the turn")
	await _sail(TICKS * 4)
	check(boat.global_basis.y.y > 0.8, "a long hard turn puts her on her side")


## The swell does not grow with the weather, only with the open water. So this is the worst sea there is, crossed at full speed on every heading.
func test_she_stays_upright_in_the_open_swell() -> void:
	if Sea.map == null:
		Sea.map = WorldMap.create(7)
	check(Sea.strength(OPEN.x, OPEN.z) > 0.99, "the swell is not at its highest there: %.2f" % Sea.strength(OPEN.x, OPEN.z))
	var tilt := 0.0
	var flown := 0
	for heading in 4:
		var boat := _boat(&"dunlin", OPEN)
		boat.rotation.y = heading * PI * 0.5
		boat.throttle = 1.0
		for i in 600:
			boat.steer = sin(i * 0.02)
			await _sail(1)
			tilt = maxf(tilt, boat.global_basis.y.angle_to(Vector3.UP))
			flown += 1 if boat.wet < 0.05 else 0
		check(boat.global_basis.y.y > 0.8 and boat.speed > 8.0 and not boat.wrecked, "heading %d: up %.2f at %.1f m/s, health %.0f" % [heading, boat.global_basis.y.y, boat.speed, boat.health])
		boat.queue_free()
		await _sail(2)
	print("dunlin in the open swell: tilts %.0f degrees at most, in the air %.0f%% of the time" % [rad_to_deg(tilt), flown / 24.0])
	check(tilt < deg_to_rad(65.0), "she tilts %.0f degrees" % rad_to_deg(tilt))


func test_she_is_bought_kept_and_comes_back_with_the_save() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	await physics_frames(30)
	var game := world.game
	var ines := game.player
	ines.place(Transform3D(Basis.IDENTITY, Berths.landing(Berths.YARD) + Vector3.UP * 0.2))
	await physics_frames(TICKS)
	game.profile.money = 60000
	var shop := BoatShop.new()
	shop.moorings = game.moorings
	shop.player = ines
	shop.profile = game.profile
	shop.pick_first()
	var rows := shop.items().filter(func(row: Dictionary) -> bool: return row.id == &"new_dunlin")
	check(rows.size() == 1 and rows[0].price == CarSpec.named(&"dunlin").price, "she is not on the list")
	check(shop.buy(&"new_dunlin"), "she cannot be bought")
	check(game.profile.money == 60000 - CarSpec.named(&"dunlin").price and game.profile.boats.size() == 1, "money %d, boats %s" % [game.profile.money, game.profile.boats])
	await physics_frames(TICKS)
	var boat := game.moorings.boat_of(game.profile.boats[0])
	check(boat != null and boat.spec.id == &"dunlin" and boat.moored, "she does not lie at the yard")
	if boat == null:
		return
	# Out for a turn with a scratch, and off again onto the planks.
	ines.place(boat.global_transform.translated(Vector3(0, 1.2, 0)))
	await physics_frames(5)
	ines.enter_car(boat)
	check(not boat.moored and game.heat.level == 0, "tied up still, or taken for stolen")
	await physics_frames(20)
	ines.leave_car()
	await physics_frames(TICKS)
	check(ines.global_position.y > Berths.DECK - 0.2, "she got off into the water: %s" % ines.global_position)
	boat.health = boat.spec.health * 0.5
	boat.paint = boat.spec.paints[2]
	game.moorings.note_all()
	check(game.profile.save(SAVE) == OK, "it cannot be saved")
	var back := Profile.restore(SAVE)
	check(back.boats.size() == 1 and back.boats[0].type == &"dunlin" and absf(back.boats[0].health - 0.5) < 0.01 and back.boats[0].paint.is_equal_approx(boat.spec.paints[2]), "the save holds %s" % [back.boats])
	check(back.trawler_lost == -1, "a fresh save has lost the trawler")
	shop.kept = game.profile.boats[0]
	check(shop.repair_price() > 0 and shop.buy(&"repair"), "she cannot be mended")
	await physics_frames(10)
	check(game.moorings.boat_of(game.profile.boats[0]).health > CarSpec.named(&"dunlin").health * 0.99, "she is not mended")
	var purse := game.profile.money
	check(shop.worth() > 20000 and shop.buy(&"sell") and game.profile.money > purse + 20000 and game.profile.boats.is_empty(), "she cannot be sold")


## As version 1 wrote it before there was a Dunlin or a trawler.
func test_an_older_save_still_loads() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string("""{
"version": 1, "money": 900, "weapons": {&"wrench": {}}, "cars": [], "finished": [&"slack_water"], "outfit": {}, "position": Vector3(0, 0, 0), "hour": 9.5, "day": 3,
"weather": &"clear", "seconds_played": 60.0, "garage": [], "boats": [{"type": &"tern", "paint": Color(0.2, 0.3, 0.4, 1), "health": 0.8}]
}""")
	file.close()
	var old := Profile.restore(SAVE)
	check(old != null and old.boats.size() == 1 and old.boats[0].type == &"tern" and old.trawler_lost == -1, "it does not load as it was")
	DirAccess.remove_absolute(SAVE)
