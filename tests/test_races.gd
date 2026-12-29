extends TestCase
## Races: the courses, rivals who can drive them, the start, gates, prizes and saved times.

const TICKS := 120
const SAVE := "user://test_races.save"


func _city() -> PortMaren:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	world.game.profile.finished.assign(Story.ORDER)
	await physics_frames(30)
	return world


func test_every_course_runs_on_through_its_gates() -> void:
	var map := WorldMap.create(7)
	Sea.map = map
	var starts: Array[Vector3] = []
	for id in Races.RACES:
		var race := Races.RACES[id]
		var line := RaceLine.by_sea(race.buoys, race.laps) if race.get("boat", false) else RaceLine.by_road(map, race.route, race.laps)
		for other in starts:
			check(other.distance_to(line.start.origin) > Races.REACH * 2.0, "%s starts on top of another" % id)
		starts.append(line.start.origin)
		check(line.length > 1000.0, "%s is only %.0f m long" % [id, line.length])
		check(line.gates.size() >= 6, "%s has %d gates" % [id, line.gates.size()])
		check(is_equal_approx(line.gates[-1].along, line.length), "%s does not end at its last gate" % id)
		check(race.prizes[0] > race.fee * 2 and race.prizes[2] >= race.fee, "%s does not pay" % id)
		var last := 0.0
		for gate in line.gates:
			check(gate.along > last + 15.0, "%s: gates %.0f m apart at %s" % [id, gate.along - last, gate.at.origin])
			last = gate.along
		for i in range(1, line.points.size()):
			check(line.points[i].distance_to(line.points[i - 1]) < 26.0, "%s jumps %.0f m at %s" % [id, line.points[i].distance_to(line.points[i - 1]), line.points[i]])
			if race.get("boat", false):
				var p := line.points[i]
				check(Sea.depth(p.x, p.z) > 2.5, "%s runs aground at %s, %.1f m" % [id, p, Sea.depth(p.x, p.z)])
				for rock in Berths.SKERRIES:
					check(Vector2(p.x - rock.x, p.z - rock.y).length() > rock.z + 9.0, "%s meets a rock at %s" % [id, p])
		# Driving along it, one is always found again.
		var at := 0.0
		for metres in range(0, int(line.length), 20):
			at = line.find(line.at(metres).origin, at)
			check(absf(at - metres) < 8.0, "%s: lost at %d m, thought to be at %.0f" % [id, metres, at])


func test_she_pays_starts_wins_and_the_time_is_kept() -> void:
	var world := await _city()
	var game := world.game
	var start := game.races.line_of(&"quay_dash").start
	game.prepare_ground.call(start.origin)
	game.profile.money = 1000
	var car := Car.create(&"coupe")
	car.transform = start.translated(Vector3.UP * 0.4)
	game.add_child(car)
	game.player.place(start * Transform3D(Basis.IDENTITY, Vector3(3.2, 0.4, 0)))
	await physics_frames(70)
	check(is_instance_valid(game.races._starter), "Quill is not at the start")
	check(game.races.offered() == &"quay_dash" and game.races.refusal(&"quay_dash") != "", "she may enter on foot")
	game.player.enter_car(car)
	check(game.races.refusal(&"quay_dash") == "", "refused: " + game.races.refusal(&"quay_dash"))
	game.races.enter(&"quay_dash")
	for i in 900:
		await physics_frames(1)
		if game.races.clock > 0.5:
			break
	check(game.races.clock > 0.5, "the race never starts")
	check(game.profile.money == 900, "the fee was %d" % (1000 - game.profile.money))
	check(game.races._rivals.size() == 3, "%d rivals" % game.races._rivals.size())
	# The marks have to be passed in order.
	var line := game.races.line
	car.global_position = line.gates[3].at.origin + Vector3.UP * 0.5
	await physics_frames(4)
	check(game.races._gate == 0, "a gate counted out of turn")
	for gate in line.gates:
		car.global_transform = (gate.at as Transform3D).translated(Vector3.UP * 0.5)
		car.linear_velocity = Vector3.ZERO
		await physics_frames(4)
	await physics_frames(5)
	check(game.director.mission == null, "the race goes on after the last gate")
	var note: Dictionary = game.profile.races.get(&"quay_dash", {})
	check(note.get("place", 0) == 1 and note.best > 0.0, "kept %s" % note)
	check(game.profile.money == 900 + 600, "paid %d" % (game.profile.money - 900))
	check(game.races.prize(&"quay_dash", 1) == 300, "a second win pays %d" % game.races.prize(&"quay_dash", 1))
	check(Profile.restore(SAVE).races.has(&"quay_dash"), "the time is not in the save")
	check(game.population.max_cars == 0 and not car.axis_lock_linear_x, "the street is not as it was")


func test_giving_up_and_trying_again() -> void:
	var world := await _city()
	var game := world.game
	var start := game.races.line_of(&"high_road").start
	game.prepare_ground.call(start.origin)
	game.profile.money = 600
	var car := Car.create(&"saloon")
	car.transform = start.translated(Vector3.UP * 0.4)
	game.add_child(car)
	game.player.enter_car(car)
	await physics_frames(5)
	game.races.enter(&"high_road")
	for i in 900:
		await physics_frames(1)
		if game.races.clock > 0.2:
			break
	game.player.leave_car()
	for i in 24:
		await physics_frames(90)
		if not game.director.mission.running:
			break
	check(not game.director.mission.running, "she is still in the race on foot")
	check(game.races._rivals.is_empty() and game.hud.race.is_empty(), "the race goes on without her")
	game.director._retry()
	for i in 900:
		await physics_frames(1)
		if game.races.clock > 0.2 and game.races._rivals.size() == 3:
			break
	check(game.player.car != null and game.player.car.spec.id == &"saloon", "she has no car for the second try")
	check(game.profile.money == 100, "money %d after two fees" % game.profile.money)
	check(game.races._rivals.size() == 3, "no rivals the second time")
	game.director.abandon()
	await physics_frames(5)
	check(game.races.running == &"" and game.races._rivals.is_empty(), "giving up leaves the race running")


func test_every_course_knows_its_junctions() -> void:
	var map := WorldMap.create(7)
	for id in Races.RACES:
		var race := Races.RACES[id]
		var line := Races.lay(map, race)
		var passes := line.passes(map.graph)
		if race.get("boat", false):
			check(passes.is_empty(), "%s goes by water and closes streets" % id)
			continue
		var route: Array = race.route
		for i in route.size():
			var through: bool = i > 0 and i < route.size() - 1 or route[0] == route[-1]
			check(passes.has(map.names[route[i]]) == through, "%s: %s, on the way %s" % [id, route[i], through])
		for junction in passes:
			check(passes[junction] > line.length * (race.laps - 1.0) / race.laps - 1.0, "%s: junction %d opens a lap too soon" % [id, junction])


## Side roads wait at a junction until the last who is still in the race has come through it, and no longer.
func test_side_roads_open_behind_the_last_racer() -> void:
	var world := await _city()
	var game := world.game
	var races := game.races
	var start := races.line_of(&"high_road").start
	game.prepare_ground.call(start.origin)
	game.profile.money = 1000
	var car := Car.create(&"coupe")
	car.transform = start.translated(Vector3.UP * 0.4)
	game.add_child(car)
	game.player.enter_car(car)
	await physics_frames(70)
	races.enter(&"high_road")
	for i in 900:
		await physics_frames(1)
		if races.clock > 0.1:
			break
	var passes := races.line.passes(game.graph)
	var order: Array[int] = passes.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return passes[a] < passes[b])
	check(game.graph.raced.size() == 5 and order.size() == 5, "%d of %d junctions are taken, not all 5" % [game.graph.raced.size(), order.size()])
	var first := order[0]
	check(races.line.roads.keys().all(func(road: int) -> bool: return game.graph.raced[first].has(road)), "the course itself has to wait")
	for driver in races._drivers:  # only the figures count here
		driver.set_physics_process(false)
		driver.progress = passes[first] + 30.0
	races._drivers[1].progress = passes[first] - 20.0
	races._progress = passes[first] + 30.0
	races._open_side_roads()
	check(game.graph.raced.has(first), "it opened before the last had passed")
	races._rivals[1].wrecked = true
	races._open_side_roads()
	check(not game.graph.raced.has(first), "it waits for a wreck")
	check(game.graph.raced.has(order[-1]), "all of them opened at once")
	game.director.abandon()
	await physics_frames(5)
	check(game.graph.raced.is_empty(), "%d junctions stay closed after the race" % game.graph.raced.size())
	world.queue_free()
	await physics_frames(3)


## A wreck may be taken away while the race goes on. Whoever is left still has to be let go when it ends.
func test_a_rival_who_is_gone_holds_nobody_up() -> void:
	var world := await _city()
	var game := world.game
	var start := game.races.line_of(&"quay_dash").start
	game.prepare_ground.call(start.origin)
	game.profile.money = 1000
	var car := Car.create(&"coupe")
	car.transform = start.translated(Vector3.UP * 0.4)
	game.add_child(car)
	game.player.enter_car(car)
	await physics_frames(70)
	game.races.enter(&"quay_dash")
	for i in 900:
		await physics_frames(1)
		if not game.races._rivals.is_empty():
			break
	check(car.axis_lock_linear_x, "nobody is held before the horn")
	game.races._rivals[0].queue_free()
	await physics_frames(3)
	game.director.abandon()
	await physics_frames(3)
	check(game.races._rivals.is_empty(), "the rivals are not cleared away")
	check(not car.axis_lock_linear_x and not car.axis_lock_linear_z and not car.axis_lock_angular_y, "her car is still held after the race")
	world.queue_free()
	await physics_frames(3)
