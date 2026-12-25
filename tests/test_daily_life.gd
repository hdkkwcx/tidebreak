extends TestCase
## Hours, weekdays and rain decide who is about on Skelmar, and what they do there.

const SAVE := "user://daily_life_test.save"

var _world: PortMaren


func _start(at: Vector3, hour: float) -> PortMaren:
	PortMaren.alone = false
	_world = PortMaren.new()
	_world.game.director.save_path = SAVE
	_world.game.profile.finished.append(Story.ORDER[-1])
	add_child(_world)
	PortMaren.alone = true
	_world.load_around(at)
	_world.day.hour = hour
	_world.day.hours_per_second = 0.0
	_world.game.player.place(Transform3D(Basis.IDENTITY, Vector3(at.x, _world.atlas.height(at.x, at.z) + 0.6, at.z)))
	await physics_frames(5)
	return _world


func _end() -> void:
	_world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func test_the_week_has_its_rhythm() -> void:
	var life := DailyLife.new()
	life.district = &"mercery"
	life.hour = 8.5
	check(life.people() == 1.0, "the business district is not full in the morning rush: %.2f" % life.people())
	life.day = 5
	check(life.people() < 0.4, "offices work on Saturdays: %.2f" % life.people())
	life.day = 1
	life.hour = 3.0
	check(life.people() < 0.05, "crowds at three in the morning: %.2f" % life.people())
	life.district = &"cut"
	life.hour = 22.0
	var dry := life.people()
	life.wet = true
	check(dry == 1.0 and life.people() < dry, "the canal bars: %.2f dry, %.2f wet" % [dry, life.people()])
	life.district = &"harbour"
	life.hour = 3.0
	check(life.people() == 1.0 and life.cars() == 1.0, "Port Maren changed")
	var stall := DailyLife.spot(Transform3D.IDENTITY, &"Stand", &"shopkeeper", Vector2(6.5, 14.5), 1.0, 3)
	check(stall.open(9.0, 2, false) and not stall.open(9.0, 3, false) and not stall.open(15.0, 2, false) and not stall.open(9.0, 2, true), "market hours")
	var bar := DailyLife.spot(Transform3D.IDENTITY, &"Stand", &"civilian", Vector2(18.0, 1.5), 1.0)
	check(bar.open(0.5, 0, false) and bar.open(23.0, 0, false) and not bar.open(2.0, 0, false), "hours over midnight")


func test_the_canal_fills_in_the_evening_and_empties_by_night() -> void:
	var edge := CanalQuay.edge(150.0, 1.0, 4.0).origin
	var world := await _start(edge, 20.0)
	world.day.weather.set_now(&"clear", false)
	await physics_frames(120 * 25)
	var people := world.game.population.people
	var evening := people.size()
	var seated := people.filter(func(person: Pedestrian) -> bool: return person.pose != &"").size()
	check(evening > 35, "%d people on a fine evening" % evening)
	check(seated > 4, "%d of them have a place of their own" % seated)
	for person in people:
		check(person.global_position.y > -1.0, "someone fell into the canal at %s" % person.global_position)
	world.day.hour = 3.5
	await physics_frames(120 * 20)
	check(people.size() < evening * 0.55, "%d of %d are still about at half past three" % [people.size(), evening])
	await _end()


func test_market_day_brings_the_stalls_to_life() -> void:
	var world := await _start(CanalQuay.edge(130.0, 1.0, 12.0).origin, 10.0)
	world.day.weather.set_now(&"clear", false)
	world.game.profile.day = 2
	await physics_frames(120 * 12)
	var sellers := func() -> int:
		return world.skelmar.spots_near(world.game.player.global_position, 70.0).filter(func(spot: DailyLife.Spot) -> bool:
			return spot.days == 3 and world.game.population._spots.has(spot.ticket)).size()
	check(sellers.call() > 5, "%d people at the market" % sellers.call())
	await _end()


func test_the_second_garage_and_home() -> void:
	var world := await _start(Vector3(2760, 0, -40), 14.0)
	var game := world.game
	for place: StringName in [&"landfall_garage", &"landfall_home"]:
		check(world.atlas.interiors.has(place), "no room at %s" % place)
	var counter: Transform3D = world.atlas.interiors[&"landfall_garage"].counter
	world.load_around(counter.origin)
	game.player.place(counter.translated(Vector3.UP * 0.1))
	await physics_frames(20)
	check(game.interface.shop_here() == &"landfall_garage", "the garage does not serve her")
	var bed: Transform3D = world.atlas.interiors[&"landfall_home"].counter
	world.load_around(bed.origin)
	game.player.place(bed.translated(Vector3.UP * 0.1))
	await physics_frames(20)
	check(game.counters.offered() == &"landfall_home", "no bed on offer")
	world.day.hour = 21.0
	await physics_frames(5)
	var day := game.profile.day
	game.counters.use(&"landfall_home")
	for i in 600:
		await get_tree().physics_frame
		if not game.counters._waiting:
			break
	check(absf(world.day.hour - Counters.MORNING) < 0.1 and game.profile.day == day + 1, "she woke at %.1f, day %d" % [world.day.hour, game.profile.day])
	await _end()


## At the foot of every canal bridge the quay and the pavement end close together, with water in the corner between them.
func test_nobody_cuts_the_corner_over_the_canal() -> void:
	var map := SkelmarMap.plan(7)
	var town := Population.new()
	town.footpaths = map.footpaths
	town.is_wet = func(at: Vector3) -> bool: return map.height(at.x, at.z) < -0.3
	var kept := 0
	var refused := 0
	for walk in CanalQuay.walks():
		for here: Vector3 in [walk[0], walk[-1]]:
			for path in map.footpaths:
				for there: Vector3 in [path[0], path[-1]]:
					if here == there or there.distance_to(here) > Population.CORNER:
						continue
					var wet := false
					for i in 40:
						var p := here.lerp(there, i / 39.0)
						wet = wet or map.height(p.x, p.z) < -1.0
					if town._is_dry_between(here, there):
						kept += 1
						check(not wet, "from %s to %s leads through the water" % [here, there])
					else:
						refused += 1
	check(kept > 30, "only %d ways on from the quays" % kept)
	check(refused == 0 or kept > refused, "%d ways on refused" % refused)
	town.free()


## Fear used to drive people straight off the quay.
func test_nobody_flees_into_the_canal() -> void:
	var edge := CanalQuay.edge(150.0, 1.0, 3.4)
	var world := await _start(edge.origin, 11.0)
	world.day.weather.set_now(&"clear", false)
	var town := world.game.population
	var runners: Array[Pedestrian] = []
	for i in 6:
		var person := Pedestrian.new()
		person.town = town
		person.transform = CanalQuay.edge(130.0 + i * 5.0, 1.0, 2.0 + i * 0.4).translated(Vector3.UP * 0.1)
		town.add_child(person)
		runners.append(person)
	await physics_frames(20)
	for person in runners:
		person.flee(person.global_position + edge.basis.z * 6.0 + edge.basis.x)
	for i in 6:
		await physics_frames(60)
		for person in runners:
			check(person.global_position.y > -0.5, "runner %d fled into the canal at %s, ground %.2f" % [runners.find(person), SkelmarMap.local(person.global_position.x, person.global_position.z), world.atlas.height(person.global_position.x, person.global_position.z)])
	for person in runners:
		person.queue_free()
	await _end()
