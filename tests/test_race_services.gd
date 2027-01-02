extends RaceCase
## What works in the streets makes room for a race on Skelmar: ambulance, fire engine, vans and long lorries are gone by the horn.
## Whoever waits for an ambulance gets one afterwards, a car that was being brought to Ines is back in its bay, and what is out of
## the way stays. Police left over from a chase go as well, but never while they want her.

const RACE := &"night_timetable"
const SIDE := 141  # a side road that turns into the course at the junction below, 110 m behind the grid
const INTO := 146
const JUNCTION := 87


## Opens the world with empty streets and Ines on the line.
func _ready_to_race(save: String, race := RACE, hour := 23.0) -> Game:
	var world := await _open(save, hour, Vector3(2865, 14, -39))
	var game := world.game
	game.population.max_cars = 0
	game.population.max_people = 0
	for car: Car in game.population.cars.duplicate():
		car.free()
	game.population.cars.clear()
	await _bring(race, &"tourer")
	game.player.rig.yaw = game.races.line_of(race).start.basis.get_euler().y
	await physics_frames(6)
	return game


## A drive in from the side road, so many metres before its end, and along the course.
func _way_in(game: Game, back: float, stop_at: float) -> Dictionary:
	var g := game.graph
	var way := {"first": {"road": SIDE, "from_a": g.roads[SIDE].b == JUNCTION}, "legs": [{"road": INTO, "from_a": g.roads[INTO].a == JUNCTION}] as Array[Dictionary],
		"lane": 0, "along": g.roads[SIDE].length - back, "road": INTO, "stop_at": stop_at}
	way.start = g.lane_transform(SIDE, way.first.from_a, 0, way.along).translated(Vector3.UP * 0.2)
	return way


func _call(game: Game, call: CallOut, target: Node3D, way: Dictionary) -> CallOut:
	call.rescue = game.rescue
	call.game = game
	call.target = target
	game.rescue.add_child(call)
	game.rescue.calls[call.kind()] = call
	call.set_out(way)
	return call


func _until_the_horn(game: Game, race := RACE) -> void:
	game.races.enter(race)
	for i in 1500:
		await physics_frames(1)
		if game.races.clock > 0.0 and not game.races._rivals.is_empty():
			return
	check(false, "the race did not start")


func _is_gone(what: Variant) -> bool:
	return not is_instance_valid(what) or (what as Node).is_queued_for_deletion()


func test_an_ambulance_makes_room_and_comes_again_after_the_race() -> void:
	var game := await _ready_to_race("user://test_race_ambulance.save")
	var way := _way_in(game, 40.0, 24.0)
	var g := game.graph
	var spot := g.lane_transform(INTO, way.legs[0].from_a, 0, 18.0)
	var patient := Pedestrian.new()
	patient.model = game.population.make_look_of.call(&"civilian")
	patient.position = spot.origin + spot.basis.x * 9.0 + Vector3.UP * 0.3
	game.population.add_child(patient)
	game.population.people.append(patient)
	await physics_frames(20)
	patient.take_damage(DamageInfo.make(500.0, &"fall", patient.global_position + Vector3.UP, Vector3(1, 0, 0.3)))
	await physics_frames(30)
	game.rescue._waiting[&"ambulance"].clear()  # this one is sent by hand
	var ambulance := _call(game, AmbulanceCall.new(), patient, way).car
	await _until_the_horn(game)
	check(_is_gone(ambulance), "the ambulance is at %s as the horn sounds" % [ambulance.global_position if not _is_gone(ambulance) else Vector3.ZERO])
	check(TrafficDriver.kept_clear.is_empty() and RouteDriver.sirens.is_empty(), "something of the ambulance is still on a list")
	var lay := patient.global_position if is_instance_valid(patient) else Vector3.INF
	# A long race takes her far away and lasts longer than anybody waits on other days.
	var car := game.player.car
	var home := car.global_transform
	game.player.place(Transform3D(home.basis, home.origin + Vector3(0, 400, 0)))
	await physics_frames(120 * 6)
	check(is_instance_valid(patient) and patient.global_position.distance_to(lay) < 1.0, "nobody lies there any more")
	check(game.rescue.calls.is_empty(), "an ambulance set out during the race")
	check(game.rescue._waiting[&"ambulance"].any(func(entry: Array) -> bool: return is_instance_valid(entry[0]) and entry[0] == patient and entry[1] < 1.0), "nobody rings for an ambulance again")
	game.director.abandon()
	game.player.place(home)
	var came := false
	for i in 120 * 60:
		await physics_frames(1)
		if game.rescue.calls.has(&"ambulance"):
			came = game.rescue.calls[&"ambulance"].target == patient
			break
	check(came, "no ambulance comes after the race")
	await _close()


func test_fire_engine_and_van_are_gone_by_the_horn() -> void:
	var game := await _ready_to_race("user://test_race_services.save")
	var g := game.graph
	var line := game.races.line_of(RACE)
	var wreck := Car.create(&"saloon")
	var way := _way_in(game, 40.0, 150.0)
	var beside := g.lane_transform(INTO, way.legs[0].from_a, 0, 165.0)
	wreck.position = beside.origin + beside.basis.x * 14.0 + Vector3.UP * 0.5
	game.add_child(wreck)
	wreck.freeze = true
	await physics_frames(5)
	wreck.damage.ignite()
	var engine := _call(game, FireCall.new(), wreck, way).car
	# A van at work on the course, where she sees it from the grid.
	var ahead := line.at(116.0)
	var on := g.nearest_road(ahead.origin)
	var road := g.roads[on.road]
	var from_a := (-g.lane_transform(on.road, true, 0, on.along).basis.z).dot(-ahead.basis.z) > 0.0
	var along: float = on.along if from_a else road.length - on.along
	var rounds: Rounds = _world.rounds
	var van := Delivery.new()
	var to := {"first": {"road": on.road, "from_a": from_a}, "legs": [] as Array[Dictionary], "lane": 0, "along": along, "road": on.road, "stop_at": along + 4.0}
	to.start = g.lane_transform(on.road, from_a, 0, along).translated(Vector3.UP * 0.2)
	van.door = g.lane_transform(on.road, from_a, 0, along + 9.0).translated_local(Vector3(6, 0, 0))
	rounds.start(van, to)
	var at_work := false
	for i in 120 * 20:
		await physics_frames(1)
		if not is_instance_valid(van) or van.stage == CallOut.Stage.OVER:
			break
		at_work = van.stage == CallOut.Stage.WORKING and not van.crew.is_empty()
		if at_work:
			break
	check(at_work, "the van is not at work")
	if not at_work:
		await _close()
		return
	var kept: Array = [van.car, van.crew[0]]
	# One that has nothing to do with the course.
	var far := {"first": {"road": way.first.road, "from_a": not way.first.from_a}, "legs": [] as Array[Dictionary], "lane": 0, "along": 30.0, "road": way.first.road, "stop_at": g.roads[SIDE].length - 20.0}
	far.start = g.lane_transform(SIDE, far.first.from_a, 0, 30.0).translated(Vector3.UP * 0.2)
	var patient := Pedestrian.new()
	patient.model = game.population.make_look_of.call(&"civilian")
	patient.position = g.lane_transform(SIDE, far.first.from_a, 0, far.stop_at).translated_local(Vector3(7, 0.3, 0)).origin
	game.population.add_child(patient)
	var aside := _call(game, AmbulanceCall.new(), patient, far).car
	var left_alone := [false]
	game.races.roads_taken.connect(func() -> void: left_alone[0] = not _is_gone(aside), CONNECT_ONE_SHOT)
	await _until_the_horn(game)
	check(_is_gone(engine), "the fire engine is still about")
	check(_is_gone(kept[0]), "the van is still about")
	check(_is_gone(kept[1]), "the courier was left on the pavement")
	check(left_alone[0], "an ambulance that does not come near the course was taken away")
	await _close()


func test_a_long_lorry_in_sight_is_gone_by_the_horn() -> void:
	var race := &"low_water"  # its first road is one of theirs
	var game := await _ready_to_race("user://test_race_lorry.save", race, Causeways.dry_from(12.0, SkelmarRaces.RACES[&"low_water"].dry))
	var g := game.graph
	var ahead := game.races.line_of(race).at(120.0)
	var on := g.nearest_road(ahead.origin)
	var from_a := (-g.lane_transform(on.road, true, 0, on.along).basis.z).dot(-ahead.basis.z) > 0.0
	# It comes towards her: one that drives on is soon too far off to be seen, and goes by itself.
	var lorry: LongLorries.Pair = _world.lorries.put(Vector2i(on.road, int(not from_a)), g.roads[on.road].length - on.along if from_a else on.along, true)
	await physics_frames(5)
	check(game.population._in_view(lorry.tractor.global_position), "she does not see it, so this shows nothing")
	var parts: Array = [lorry.tractor, lorry.trailer]
	await _until_the_horn(game, race)
	check(_is_gone(parts[0]) and _is_gone(parts[1]), "the long lorry is still about: tractor %s, trailer %s" % [not _is_gone(parts[0]), not _is_gone(parts[1])])
	await _close()


func test_a_car_on_its_way_to_her_goes_back_into_its_bay() -> void:
	var game := await _ready_to_race("user://test_race_delivery.save")
	var way := _way_in(game, 10.1, 150.0)
	way.stop = game.graph.lane_transform(INTO, way.legs[0].from_a, 0, 150.0).origin
	var kept := {"type": &"saloon", "paint": Color.WHITE, "health": 1.0, "tyres": &"harbour", "id": 7, "out": true}
	game.profile.garage.append(kept)
	var car := CarShop.bring_out(kept, way.start, game)
	CarDelivery.link(car, kept)
	game.delivery.coming = car
	Occupant.seat(car, CharacterModel.create(CharacterModel.random_look(game.population.rng, &"dockworker")))
	game.delivery._send(car, way)
	car.linear_velocity = -way.start.basis.z * 7.0
	var had := game.profile.money
	await _until_the_horn(game)
	check(_is_gone(car), "the car is at %s as the horn sounds" % [car.global_position if not _is_gone(car) else Vector3.ZERO])
	check(game.profile.garage.any(func(entry: Dictionary) -> bool: return is_same(entry, kept)) and not kept.out, "it is not back in its bay")
	check(not game.delivery.is_busy() and game.delivery.coming == null, "it still counts as on its way")
	var fee: int = game.races.course(RACE).fee
	check(game.profile.money == had - fee + CarDelivery.PRICE, "she has %d marks, not %d" % [game.profile.money, had - fee + CarDelivery.PRICE])
	game.player.leave_car()
	check(game.delivery.refusal() != "", "a car can be sent for during the race")
	await _close()


## The points of its way lie far apart over a junction, so one that only crosses the course is easily overlooked.
func test_whoever_only_crosses_the_course_is_noticed() -> void:
	var game := await _ready_to_race("user://test_race_crossing.save")
	var g := game.graph
	var races := game.races
	var found := 0
	for id: StringName in [RACE, &"both_shores", &"cold_side", &"low_water", &"graveyard_shift"]:
		races.line = races.line_of(id)
		for junction: int in races.line.passes(g):
			var sides: Array = Array(g.links[junction]).filter(func(road: int) -> bool: return not races.line.roads.has(road) and g.roads[road].a != g.roads[road].b)
			for one: int in sides:
				for two: int in sides:
					if one == two:
						continue
					var driver := ServiceDriver.new()
					driver.lay(g, {"first": {"road": one, "from_a": g.roads[one].b == junction}, "legs": [{"road": two, "from_a": g.roads[two].a == junction}] as Array[Dictionary],
						"lane": 0, "along": maxf(g.roads[one].length - 30.0, 0.0), "road": two, "stop_at": minf(g.roads[two].length * 0.8, 40.0)}, 0.0)
					var crosses := false
					for i in range(1, driver._path.size()):
						for k in range(1, races.line.points.size()):
							var a := driver._path[i - 1]
							var b := driver._path[i]
							var c := races.line.points[k - 1]
							var d := races.line.points[k]
							crosses = crosses or Geometry2D.segment_intersects_segment(Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(d.x, d.z)) != null
					found += int(crosses)
					var car := Car.create(&"ambulance")
					car.add_child(driver)
					check(not crosses or races._drives_in(car), "%s: nobody notices who crosses from road %d into %d" % [id, one, two])
					car.free()
	races.line = null
	check(found > 15, "only %d ways across, so this shows little" % found)
	await _close()


## After a chase the police park and stand where they were, until she does not see them.
func test_police_left_over_from_a_chase_are_gone_by_the_horn() -> void:
	var game := await _ready_to_race("user://test_race_police.save")
	var dispatch := game.dispatch
	var line := game.races.line_of(RACE)
	var beside := func(along: float, side: float) -> Transform3D:
		var at := line.at(along)
		return at.translated_local(Vector3(side, 0.3, 0))
	# One whose crew got out, one without a crew, and somebody who ran after her into the road.
	var patrol := dispatch._place_car(beside.call(100.0, 2.0))
	dispatch._on_unload(patrol)
	var crew := dispatch.constables.duplicate()
	var empty := dispatch._place_car(beside.call(116.0, -2.0))
	var runner := dispatch._place_constable((beside.call(108.0, 0.0) as Transform3D).origin)
	await physics_frames(5)
	check(crew.size() == 2, "%d got out" % crew.size())
	check(game.population._in_view(patrol.global_position) and game.population._in_view(empty.global_position), "she does not see them, so this shows nothing")
	var kept: Array = [patrol, empty, runner, crew[0], crew[1]]
	await _until_the_horn(game)
	check(_is_gone(kept[0]) and _is_gone(kept[1]), "a patrol car is still about: %s %s" % [not _is_gone(kept[0]), not _is_gone(kept[1])])
	check(_is_gone(kept[3]) and _is_gone(kept[4]), "its crew was left behind")
	check(_is_gone(kept[2]), "a constable stands on the course")
	await _close()


func test_police_stay_who_want_her_or_are_not_in_the_way() -> void:
	var game := await _ready_to_race("user://test_race_wanted.save")
	var races := game.races
	races.running = RACE
	races.line = races.line_of(RACE)
	races._ride = {"node": null}
	var patrol := game.dispatch._place_car(races.line.at(100.0).translated_local(Vector3(2, 0.3, 0)))
	game.dispatch._on_unload(patrol)
	var off := game.dispatch._place_car(game.graph.lane_transform(SIDE, true, 0, game.graph.roads[SIDE].length * 0.5).translated(Vector3.UP * 0.3))
	game.dispatch._on_unload(off)
	game.heat.level = 1
	races.clearing.emit(races._meets)
	check(not _is_gone(patrol) and game.dispatch.constables.size() == 4, "they gave up a chase for a race")
	game.heat.level = 0
	races.clearing.emit(races._meets)
	check(_is_gone(patrol), "the car on the course stays although nobody wants her")
	check(not _is_gone(off) and game.dispatch.constables.size() == 2 and game.dispatch.constables.all(func(one: Constable) -> bool: return one.came_in == off), "police who were not in the way were taken away")
	races.running = &""
	races.line = null
	await _close()


## A list may still hold something that was deleted a moment before. The rest has to go all the same.
func test_something_just_deleted_does_not_stop_the_clearing() -> void:
	var game := await _ready_to_race("user://test_race_deleted.save")
	var races := game.races
	races.running = RACE
	races.line = races.line_of(RACE)
	races._ride = {"node": null}
	var spot := func(along: float) -> Transform3D: return races.line.at(along).translated_local(Vector3(2, 0.3, 0))
	var patrols: Array[Car] = [game.dispatch._place_car(spot.call(90.0)), game.dispatch._place_car(spot.call(100.0))]
	var officers: Array[Constable] = [game.dispatch._place_constable(spot.call(108.0).origin), game.dispatch._place_constable(spot.call(110.0).origin)]
	var cars: Array[Car] = []
	var people: Array[Pedestrian] = []
	for i in 2:
		var car := Car.create(&"saloon")
		car.transform = spot.call(120.0 + 10.0 * i)
		game.population.add_child(car)
		game.population.cars.append(car)
		cars.append(car)
		var person := Pedestrian.new()
		person.model = game.population.make_look_of.call(&"civilian")
		person.position = spot.call(140.0 + 4.0 * i).origin
		game.population.add_child(person)
		game.population.people.append(person)
		people.append(person)
	await physics_frames(2)
	for list: Array in [patrols, officers, cars, people]:
		(list[0] as Node).free()
	races.clearing.emit(races._meets)
	races._close_roads()
	check(_is_gone(patrols[1]), "a patrol car stays")
	check(_is_gone(cars[1]), "a car stays")
	check(_is_gone(people[1]), "somebody on foot stays")
	check(_is_gone(officers[1]), "a constable stays")
	races._clear()
	races.running = &""
	races.line = null
	await _close()
