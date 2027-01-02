extends RaceCase
## The races of Skelmar: where they run, when they may be driven, and what makes way for them. They are driven to the end in
## test_races_skelmar_drives and the two files after it.

const SAVE := "user://test_races_skelmar.save"

var _since := {}  # cars on the course -> tick in which they came; untyped, as they may be freed
var _ticks := -1  # since it was cleared
var _watched: PortMaren


func test_every_course_runs_on_through_its_gates() -> void:
	var home := WorldMap.create(7)
	Crossing.join_west(home)
	var map := Atlas.over(home)
	map.add(SkelmarMap.plan(7), true)
	Sea.map = map
	SchoolRule.open(map.regions[1].map)
	var starts: Array[Vector3] = []
	for id in Races.RACES:
		starts.append(Races.lay(map, Races.RACES[id]).start.origin)
	var last_prize := 0
	for id in SkelmarRaces.RACES:
		var race := SkelmarRaces.RACES[id]
		var line := Races.lay(map, race)
		for other in starts:
			check(other.distance_to(line.start.origin) > Races.QUAY * 2.0, "%s starts on top of another" % id)
		starts.append(line.start.origin)
		check(Places.TITLES.has(Races.place_of(id)) and Places.title(Races.place_of(id)) == race.title, "%s has no name on the map" % id)
		check(race.prizes[0] > race.fee * 2 and race.prizes[2] >= race.fee, "%s does not pay" % id)
		check(race.prizes[0] > last_prize, "%s pays less than an easier one" % id)
		last_prize = race.prizes[0]
		check(line.gates.size() >= 10 and is_equal_approx(line.gates[-1].along, line.length), "%s: %d gates, the last at %.0f of %.0f m" % [id, line.gates.size(), line.gates[-1].along, line.length])
		if not race.get("boat", false):
			var passes := line.passes(map.graph)
			var route: Array = race.route
			for i in range(1, route.size() - 1):  # it leaves the road before a junction that comes last before open land
				check(route[i] is Vector3 or route[i + 1] is Vector3 or passes.has(map.names[route[i]]), "%s: side roads stay open at %s" % [id, route[i]])
		var last := 0.0
		for gate in line.gates:
			check(gate.along > last + 40.0, "%s: gates %.0f m apart at %s" % [id, gate.along - last, gate.at.origin])
			last = gate.along
			check(line.at(gate.along).origin.distance_to(gate.at.origin) < gate.half, "%s: the line misses the gate at %s" % [id, gate.at.origin])
		for i in range(1, line.points.size()):
			var p := line.points[i]
			check(p.distance_to(line.points[i - 1]) < 8.0, "%s jumps %.0f m at %s" % [id, p.distance_to(line.points[i - 1]), p])
			check(not SchoolRule.is_off_limits(p), "%s passes the school at %s" % [id, p])
			if race.get("boat", false):
				check(Sea.depth(p.x, p.z) > 2.5, "%s runs aground at %s, %.1f m" % [id, p, Sea.depth(p.x, p.z)])
		var at := 0.0
		for metres in range(0, int(line.length), 20):
			at = line.find(line.at(metres).origin, at)
			check(absf(at - metres) < 8.0, "%s: lost at %d m, thought to be at %.0f" % [id, metres, at])
	# Boats line up and pass between the barges, 5.5 m from the middle, by a good margin.
	var cut := Races.lay(map, SkelmarRaces.RACES[&"seven_bridges"])
	for metres in range(0, 1500, 15):
		var p := cut.at(metres).origin
		check(SkelmarMap.canal_distance(SkelmarMap.local(p.x, p.z)) < 1.5, "the boats leave the middle of The Cut at %s" % p)
	SchoolRule.close()
	Sea.map = null


func test_the_tide_says_when() -> void:
	for tenth in 240:
		var hour := tenth * 0.1
		var from := Causeways.dry_from(hour, 2.6)
		for ahead in 26:
			check(Causeways.level(from + 0.02 + ahead * 0.1) < Saltmarsh.LOW_ROAD, "at %.1f it says %.1f, and the road is wet %.1f h later" % [hour, from, ahead * 0.1])


## Notes from the clearing of the course on when each car of the traffic came on to it.
func _watch_the_course() -> void:
	var races := _world.game.races
	_since.clear()
	_ticks = -1
	races.roads_taken.connect(func() -> void: _ticks = 0, CONNECT_ONE_SHOT)
	if _watched == _world:
		return
	_watched = _world
	var look := func() -> void:
		if _ticks < 0 or not is_instance_valid(races) or races.line == null:
			return
		_ticks += 1
		for car: Variant in races.game.population.cars:
			if is_instance_valid(car) and not (car as Car).is_queued_for_deletion() and races.is_on((car as Car).global_position, 4.0):
				_since.get_or_add(car, _ticks)
			else:
				_since.erase(car)
	get_tree().physics_frame.connect(look)
	_world.tree_exiting.connect(func() -> void: get_tree().physics_frame.disconnect(look))


## What a car is, who drives it, and for how long it has been on the course.
func _nobody_is_left() -> void:
	var game := _world.game
	for car in game.population.cars:
		if car.driver != null or not game.races.is_on(car.global_position, 4.0):
			continue
		var who := "nobody at the wheel"
		for child in car.get_children():
			if child is TrafficDriver:
				who = "%s on road %d, which has driven %d roads" % [(child.get_script() as Script).get_global_name(), child.road_id, child.roads_driven]
		check(false, "a car is left on the course at %s: %s, %.1f m/s, %s, there since %.1f s of the %.1f s after the clearing" % [car.global_position, car.spec.id, car.speed, who,
				(_ticks - int(_since.get(car, _ticks))) / 120.0, _ticks / 120.0])


## Two cars that have begun to turn when the course is cleared, further from it than what stands there is taken away: seen once on GitHub.
func test_nobody_turns_into_a_course_that_is_cleared() -> void:
	var world := await _open(SAVE, NIGHT, Vector3(2865, 14, -39))
	var game := world.game
	var graph := game.graph
	game.population.max_cars = 0
	var line := game.races.line_of(&"night_timetable")
	var into: int = graph.nearest_road(Vector3(2760, 16, -100)).road
	check(line.roads.has(into), "road %d is not part of the course" % into)
	for from: Vector3 in [Vector3(2700, 16, -38), Vector3(2761, 16, 20)]:
		await _bring(&"night_timetable", &"tourer")
		var side: int = graph.nearest_road(from).road
		var junction := graph.roads[into].a if graph.links[graph.roads[into].a].has(side) else graph.roads[into].b
		var forward := graph.roads[side].b == junction
		check(not line.roads.has(side) and graph.links[junction].has(side), "road %d does not lead to the course" % side)
		var car := Car.create(&"hatch")
		car.transform = graph.lane_transform(side, forward, 0, graph.roads[side].length - 10.1).translated(Vector3.UP * 0.3)
		game.population.add_child(car)
		game.population.cars.append(car)
		car.set_meta(Population.AWAITED, true)  # or it goes at once, as there is to be no traffic
		car.linear_velocity = -car.global_basis.z * 8.0
		var driver := TrafficDriver.new()
		driver.graph = graph
		driver.signals = game.population.signals
		car.add_child(driver)
		driver.start(side, forward, 0, graph.roads[side].length - 10.1)
		driver.next_road = into
		driver.next_from_a = graph.roads[into].a == junction
		driver.next_lane = 0
		driver._lay_turn()
		var at := [0.0, false]
		game.races.roads_taken.connect(func() -> void: at.assign([driver._exit_distance() - driver.distance, game.races.is_on(car.global_position, 9.0)]), CONNECT_ONE_SHOT)
		_watch_the_course()
		await _begin(&"night_timetable")
		check(at[0] < 0.0 and not at[1], "%.1f m before its turn when the course is cleared, or on it: this shows nothing" % at[0])
		_nobody_is_left()
		game.director.abandon()
		await physics_frames(10)
		if is_instance_valid(car):
			game.population.cars.erase(car)
			car.free()
	await _close()


func test_what_makes_way_for_a_race() -> void:
	var world := await _open(SAVE, NOON, Vector3(2865, 14, -39))
	var game := world.game
	var races := game.races
	check(races.known().size() == 13, "%d races" % races.known().size())
	check(game.places.has(&"race_night_timetable"), "it is not on the map")
	await _bring(&"night_timetable", &"tourer")
	check(is_instance_valid(races._starter) and races._starter_at == &"night_timetable", "nobody waits at the start")
	check(races.offered() == &"night_timetable" and races.refusal(&"night_timetable").begins_with("The trams are running"), "by day: " + races.refusal(&"night_timetable"))
	check(races.refusal(&"cold_side").begins_with("Win 3"), "the hardest is open to anyone")
	world.day.hour = NIGHT
	await physics_frames(200)
	check(races.refusal(&"night_timetable") == "", "by night: " + races.refusal(&"night_timetable"))
	var signs := game.graph.shut.duplicate()
	var road: int = game.graph.nearest_road(races.line_of(&"night_timetable").start.origin).road
	var in_the_way := Car.create(&"hatch")  # beyond what is swept at the start line
	in_the_way.transform = races.line_of(&"night_timetable").at(170.0).translated(Vector3.UP * 0.4)
	game.population.add_child(in_the_way)
	game.population.cars.append(in_the_way)
	_watch_the_course()
	if not await _begin(&"night_timetable"):
		return
	check(world.trams.held and world.trams.real.is_empty(), "%d trams run on" % world.trams.real.size())
	for id in races.line.roads:
		check(game.graph.shut.has(id) and races.holds(id), "road %d is open to traffic" % id)
	check(not is_instance_valid(in_the_way), "a car stands in the way")
	_nobody_is_left()
	await physics_frames(360)
	check(world.trams.real.is_empty(), "a tram has set out")
	game.director.abandon()
	await physics_frames(10)
	check(game.graph.shut.keys() == signs.keys(), "roads stay shut: %s, before %s" % [game.graph.shut.keys(), signs.keys()])
	check(not world.trams.held and not races.holds(road), "the trams stay at home")
	# Over the bridge without toll or police bars.
	await _bring(&"both_shores", &"sports")
	check(races.refusal(&"both_shores") == "", "over the bridge: " + races.refusal(&"both_shores"))
	await _begin(&"both_shores")
	var paid := game.profile.money
	var mine := game.player.car
	mine.global_position = Vector3(BridgeGates.PLAZA + 12.0, 13.5, -42.0)
	await physics_frames(6)
	game.heat.raise_to(4, mine.global_position)
	mine.global_position = Vector3(BridgeGates.PLAZA - 12.0, 13.0, -42.0)
	await physics_frames(130)
	check(game.profile.money == paid, "she paid the toll in a race")
	check(not world.gates.closed and not game.graph.shut.is_empty(), "the police closed the bridge under the racers")
	game.heat.clear()
	game.director.abandon()
	await physics_frames(10)
	# The tide.
	world.day.hour = 4.4
	await _bring(&"low_water", &"saloon")
	check(races.refusal(&"low_water").contains("Come back at"), "at high water: " + races.refusal(&"low_water"))
	world.day.hours_per_second = 0.0
	world.day.hour = Causeways.dry_from(4.4, 2.6) + 0.05
	await physics_frames(130)
	check(races.refusal(&"low_water") == "", "at low water: " + races.refusal(&"low_water"))
	if not await _begin(&"low_water"):
		return
	world.day.hour = 4.4 + 12.0  # another go, when the sea has come in
	await physics_frames(10)
	var money := game.profile.money
	game.director.mission.fail("Out of the race")
	await physics_frames(5)
	game.director._retry()
	await physics_frames(140)
	check(game.director.mission == null and game.profile.money == money and races._rivals.is_empty(), "she raced through the sea")
	await _close()
