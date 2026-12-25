extends TestCase
## The public buildings of Skelmar's capital: every plot built, rooms that can be walked into, people by the hour, and Ines
## brought back on the island where it happened.

const SAVE := "user://test_court.save"
const PLOTS: Array[StringName] = [&"law_courts", &"town_hall", &"library", &"market_hall", &"court_gardens", &"skelmar_hospital", &"fire_station",
	&"skelmar_police", &"ferrymans_green", &"sports_ground", &"cemetery"]
const LIMIT := 60000

var _world: PortMaren


func _start(place: StringName, hour: float) -> PortMaren:
	PortMaren.alone = false
	_world = PortMaren.new()
	_world.game.director.save_path = SAVE
	_world.game.population.max_cars = 0
	_world.game.profile.finished.append(Story.ORDER[-1])
	add_child(_world)
	PortMaren.alone = true
	_world.load_around(Vector3(4350, 0, -300))
	_world.day.hour = hour
	_world.day.hours_per_second = 0.0
	_world.day.weather.set_now(&"clear", false)
	_go(_site(place).front * Vector3(0, 0.8, -1.5))
	await physics_frames(10)
	return _world


func _end() -> void:
	_world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _go(at: Vector3, turn := Basis.IDENTITY) -> void:
	_world.load_around(at)
	_world.game.prepare_ground.call(at)
	_world.game.player.place(Transform3D(turn, at))


func _site(place: StringName) -> WorldMap.Site:
	for site in _world.skelmar.map.sites:
		if site.id == place:
			return site
	return null


func _drawn(site: WorldMap.Site) -> CityParts:
	var parts := CityParts.new()
	parts.origin = site.front.origin
	parts.land = _world.skelmar.map
	SkelmarSites.draw(SiteKit.new(parts, site))
	return parts


## Straight on to a place in the site, with only the forward key. True once she stands there.
func _walk_to(site: WorldMap.Site, to: Vector3, close := 0.7) -> bool:
	var player := _world.game.player
	var there := false
	Input.action_press(&"move_forward")
	for i in 150:
		var way := site.front * to - player.global_position
		if Vector2(way.x, way.z).length() < close:
			there = absf(way.y) < 0.8
			break
		player.rig.yaw = atan2(-way.x, -way.z)
		await physics_frames(8)
	Input.action_release(&"move_forward")
	await physics_frames(10)
	return there


func test_every_plot_is_built_within_its_means() -> void:
	var world := await _start(&"law_courts", 12.0)
	for place in PLOTS:
		var site := _site(place)
		check(site != null, "no plot for %s" % place)
		if site == null:
			continue
		check(Places.TITLES.has(place) and world.game.places.has(place), "%s is not on the map" % place)
		var parts := _drawn(site)
		var corners := 0
		for batch: MeshBatch in [parts.solid, parts.glass, parts.clear, parts.glow, parts.signs]:
			corners += batch.points.size()
		for room in parts.rooms:
			corners += (room.mesh as MeshBatch).points.size()
			check(world.atlas.interiors.has(room.place), "it rains into %s" % room.place)
		var props := 0
		for prop: StringName in parts.props:
			props += parts.props[prop].size()
		print("  %s: %d triangles, %d props, %d lamps, %d spots, %d bodies" % [place, corners / 2, props, parts.lamps.size(), parts.spots.size(), parts.boxes.size() + parts.hulls.size()])
		check(corners / 2 > 3000 and corners / 2 < LIMIT, "%s has %d triangles" % [place, corners / 2])
		check(parts.lamps.size() <= 6, "%s has %d lamps" % [place, parts.lamps.size()])
		check(parts.words.size() > 0, "%s has no sign" % place)
		# Nobody stands in the air, in the ground or beyond the fence.
		for spot in parts.spots:
			var at := site.front.affine_inverse() * spot.at.origin
			check(absf(at.x) < site.width * 0.5 + 1.0 and at.z > -1.0 and at.z < site.depth + 1.0, "%s: someone at %s is off the plot" % [place, at])
	await _end()


func test_hours_fill_and_empty_the_plots() -> void:
	await _start(&"law_courts", 12.0)
	for place in PLOTS:
		var spots := _drawn(_site(place)).spots
		var busy := func(hour: float, day: int) -> int: return spots.filter(func(spot: DailyLife.Spot) -> bool: return spot.open(hour, day, false)).size()
		var noon := maxi(busy.call(12.0, 2), busy.call(15.0, 5))
		var night: int = busy.call(3.0, 2)
		check(noon >= 7, "%s: only %d places are taken at noon" % [place, noon])
		check(night <= (6 if place in [&"skelmar_hospital", &"skelmar_police"] else 0), "%s: %d people at three in the morning" % [place, night])
	var courts := _drawn(_site(&"law_courts")).spots
	check(courts.filter(func(spot: DailyLife.Spot) -> bool: return spot.role == &"lawyer" and spot.open(11.0, 5, false)).is_empty(), "the courts sit on Saturday")
	await _end()


func test_she_walks_into_every_room() -> void:
	var world := await _start(&"law_courts", 11.0)
	world.game.population.max_people = 0
	# From in front of the door to the counter, each leg a straight line: [plot, start, then the way].
	for tour: Array in [
			[&"law_courts", Vector3(0, 0.6, 8.0), Vector3(0, 1.5, 15.5), Vector3(0, 1.5, 19.6), Vector3(4.6, 1.5, 20.6), Vector3(0, 1.5, 22.6), Vector3(0, 1.5, 30.4)],
			[&"library", Vector3(0, 0.9, 6.5), Vector3(0, 0.6, 12.0), Vector3(-4.6, 0.6, 13.2)],
			[&"market_hall", Vector3(0, 0.6, 3.0), Vector3(0, 0.05, 8.0), Vector3(0, 0.05, 14.9)],
			[&"skelmar_hospital", Vector3(-4, 0.6, 7.0), Vector3(-4, 0.05, 12.0), Vector3(-4, 0.05, 15.1)],
			[&"fire_station", Vector3(0, 0.8, 8.4), Vector3(0, 0.05, 13.0), Vector3(-1.4, 0.05, 20.3)]]:
		var site := _site(tour[0])
		_go(site.front * (tour[1] as Vector3), site.front.basis.rotated(Vector3.UP, PI))
		await physics_frames(60)
		for leg: Vector3 in tour.slice(2):
			if not await _walk_to(site, leg):
				check(false, "%s: she cannot get to %s, stuck at %s" % [tour[0], leg, site.front.affine_inverse() * world.game.player.global_position])
				break
	await _end()


func test_she_wakes_on_the_island_where_it_happened() -> void:
	var world := await _start(&"town_hall", 11.0)
	var game := world.game
	game.population.max_people = 0
	var near := func(place: StringName) -> bool: return game.player.global_position.distance_to(game.places[place].origin) < 3.0
	game.player.take_damage(DamageInfo.make(1000.0, &"fall", Vector3.ZERO, Vector3.DOWN))
	await physics_frames(120 * 4)
	check(not game.player.health.dead and near.call(&"skelmar_hospital"), "knocked out on Skelmar, she woke at %s" % game.player.global_position)
	_go(_site(&"library").front * Vector3(0, 0.8, -1.5))
	await physics_frames(10)
	game.profile.money = 1000
	game._on_arrested()
	await physics_frames(60)
	check(near.call(&"skelmar_police") and game.profile.money == 900, "arrested on Skelmar, she was let go at %s with %d" % [game.player.global_position, game.profile.money])
	# Port Maren keeps its own.
	_go(game.places[&"garage"] * Vector3(0, 0.8, -2.0))
	await physics_frames(10)
	game._on_arrested()
	await physics_frames(60)
	check(near.call(&"police_station"), "arrested in Port Maren, she was let go at %s" % game.player.global_position)
	game.player.take_damage(DamageInfo.make(1000.0, &"fall", Vector3.ZERO, Vector3.DOWN))
	await physics_frames(120 * 4)
	check(near.call(&"hospital"), "knocked out in Port Maren, she woke at %s" % game.player.global_position)
	await _end()


func test_the_infirmary_dresses_her_wounds() -> void:
	var world := await _start(&"skelmar_hospital", 11.0)
	var game := world.game
	var room: Dictionary = world.atlas.interiors[&"skelmar_hospital"]
	await physics_frames(120)
	_go((room.counter as Transform3D).origin + Vector3.UP * 0.3)
	await physics_frames(60)
	check(game.counters.offered() == &"skelmar_hospital", "nobody serves her at the desk")
	game.profile.money = 100
	game.player.health.current = 30.0
	game.counters.use(&"skelmar_hospital")
	check(game.player.health.current == game.player.health.maximum and game.profile.money == 100 - Counters.DRESSING, "health %.0f, money %d" % [game.player.health.current, game.profile.money])
	await _end()


func test_the_market_is_busy_by_day_and_empty_by_night() -> void:
	var world := await _start(&"market_hall", 10.0)
	_go(_site(&"market_hall").front * Vector3(0, 0.3, 10.0))
	await physics_frames(120 * 20)
	var bounds: Transform3D = world.atlas.interiors[&"market_hall"].bounds
	var size: Vector3 = world.atlas.interiors[&"market_hall"].size
	var inside := func() -> int:
		return world.game.population.people.filter(func(person: Pedestrian) -> bool:
			var at := bounds.affine_inverse() * person.global_position
			return absf(at.x) < size.x * 0.5 and absf(at.z) < size.z * 0.5).size()
	var day: int = inside.call()
	check(day >= 8, "%d people in the market at ten" % day)
	world.day.hour = 3.0
	await physics_frames(120 * 20)
	var night: int = inside.call()
	check(night <= day / 4, "%d of %d are still there at three" % [night, day])
	await _end()
