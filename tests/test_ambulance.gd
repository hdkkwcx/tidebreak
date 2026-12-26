extends TestCase
## An ambulance comes to somebody who is down: from out of sight, with a crew that works, waits, runs or gives up as it should.

const TICKS := 120
const SAVE := "user://test_ambulance.save"

var _world: Node


func _start(cars := 0) -> Game:
	_clean()
	_world = (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	var game: Game = _world.game
	game.director.save_path = SAVE
	add_child(_world)
	game.population.max_cars = cars
	game.population.max_people = 0
	await physics_frames(30)
	return game


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _end() -> void:
	_world.queue_free()
	_clean()
	await get_tree().process_frame
	check(TrafficDriver.kept_clear.is_empty(), "room is still kept behind an ambulance that is gone")
	check(RouteDriver.sirens.is_empty(), "a siren is still on the list")


func _victim(game: Game, away := Vector3(3.0, 0.2, -4.0)) -> Pedestrian:
	var person := Pedestrian.new()
	person.model = CharacterModel.create(CharacterModel.random_look(game.population.rng, &"office"))
	person.position = game.player.global_position + away
	game.population.add_child(person)
	game.population.people.append(person)
	await physics_frames(20)
	person.take_damage(DamageInfo.make(500.0, &"fall", person.global_position + Vector3.UP, Vector3(1, 0, 0.3)))
	return person


## Until something is so, or so many seconds are over. Answers with the seconds it took, INF if it never happened.
func _until(condition: Callable, seconds: float) -> float:
	for tick in int(seconds * TICKS):
		if condition.call():
			return float(tick) / TICKS
		await physics_frames(1)
	return INF


func _call(game: Game) -> AmbulanceCall:
	return game.rescue.calls.get(&"ambulance")


func _arrive(game: Game) -> AmbulanceCall:
	await _until(func() -> bool: return _call(game) != null, 20.0)
	var call := _call(game)
	if call == null:
		check(false, "nobody was sent")
		return null
	var kept: Array = [call]  # a lambda complains about a captured object that is freed, an array does not
	var seconds := await _until(func() -> bool: return not is_instance_valid(kept[0]) or kept[0].stage != CallOut.Stage.DRIVING, 70.0)
	check(seconds < 60.0 and is_instance_valid(call) and call.stage == CallOut.Stage.WORKING, "it did not arrive in %.0f s" % seconds)
	return call if is_instance_valid(call) and call.stage == CallOut.Stage.WORKING else null


func test_somebody_down_is_fetched_and_driven_away() -> void:
	var game := await _start()
	var person := await _victim(game)
	var sent := await _until(func() -> bool: return _call(game) != null, 20.0)
	check(sent > 2.0 and sent < 12.0, "sent for after %.1f s" % sent)
	var call := _call(game)
	var car := call.car
	check(car.spec.id == &"ambulance" and car.beacons and RouteDriver.sirens.has(car), "no beacons or no siren")
	check(car.global_position.distance_to(game.player.global_position) > Rescue.APART - 5.0 and not game.population._in_view(car.global_position), "it appeared in her sight")
	check(Occupant.of(car) != null and car.has_node(CallOut.MATE), "the crew is not aboard")
	var knocks := [0]
	car.impact.connect(func(_strength: float, _at: Vector3) -> void: knocks[0] += 1)
	call = await _arrive(game)
	if call == null:
		await _end()
		return
	check(not RouteDriver.sirens.has(car) and car.beacons, "the siren should be off and the beacons on")
	check(car.global_position.distance_to(call._spot()) < 14.0, "stopped %.0f m away" % car.global_position.distance_to(call._spot()))
	check(TrafficDriver.kept_clear.has(car), "no room is kept behind it")
	var bed: MeshInstance3D = car.model.extras[&"Bed"]
	# Nobody and nothing may jump: every step of the bed, of the crew and of the patient's bones is a small one.
	var bones := [&"pelvis", &"Head", &"hand_l", &"foot_r"]
	var last := {}
	var furthest := {"bed": 0.0, "crew": 0.0, "bones": 0.0}
	var kneeling := [false]
	var widest := [0.0]
	var skeleton := person.model.skeleton
	var kept: Array = [call]
	var seconds := await _until(func() -> bool:
		if not is_instance_valid(kept[0]):
			return true
		for who in kept[0].crew:
			if last.has(who):
				furthest.crew = maxf(furthest.crew, last[who].distance_to(who.global_position))
			last[who] = who.global_position
			kneeling[0] = kneeling[0] or who.model.current_clip() == &"Fixing_Kneeling"
		widest[0] = maxf(widest[0], absf(car.model.extras[&"GateL"].rotation.y))
		if last.has(bed):
			var step: float = last[bed].distance_to(bed.global_position)
			if step > 0.08:
				print("     the bed jumps %.2f m with %d steps left" % [step, kept[0]._steps[kept[0].crew[0]].size()])
			furthest.bed = maxf(furthest.bed, step)
		last[bed] = bed.global_position
		if Engine.get_physics_frames() % 2 == 0 and person.model.ragdoll == null:  # once a drawn frame
			for bone: StringName in bones:
				var at: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
				if last.has(bone):
					furthest.bones = maxf(furthest.bones, last[bone].distance_to(at))
				last[bone] = at
		return false, 110.0)
	print("     fetched in %.0f s; furthest step: bed %.3f m, crew %.3f, bones %.3f" % [seconds, furthest.bed, furthest.crew, furthest.bones])
	check(seconds < 100.0, "the work took %.0f s" % seconds)
	check(kneeling[0] and widest[0] > 1.5, "nobody knelt down, or the doors stayed shut")
	check(furthest.bed < 0.08 and furthest.crew < 0.06, "the bed or the crew jumped: %s" % furthest)
	check(furthest.bones < 0.10, "the patient snapped into place, %.2f m in a frame" % furthest.bones)
	check(is_instance_valid(person) and car.is_ancestor_of(person) and bed.get_parent() == car.model, "the patient is not aboard")
	check(not game.population.people.has(person) and not person.is_in_group("pedestrians"), "still counted as somebody in the street")
	var lies := car.to_local(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("pelvis")).origin)
	check(absf(lies.x) < 0.7 and lies.y > 1.1 and lies.y < 1.8 and lies.z > 0.6 and lies.z < 2.7, "lies at %v in the vehicle" % lies)
	check(absf(car.model.extras[&"GateL"].rotation.y) < 0.02 and absf(car.model.extras[&"Ramp"].rotation.x) < 0.02, "it drives with its doors open")
	check(Occupant.of(car) != null and car.has_node(CallOut.MATE), "somebody of the crew was left behind")
	await physics_frames(TICKS * 2)
	check(absf(car.model.panels[&"DoorL"].rotation.y) < 0.02 and absf(car.model.panels[&"DoorR"].rotation.y) < 0.02, "a front door hangs open")
	check(not car.beacons and knocks[0] == 0, "beacons still on, or %d knocks" % knocks[0])
	var from := car.global_position
	await physics_frames(TICKS * 10)
	check(not is_instance_valid(car) or car.global_position.distance_to(from) > 15.0, "it did not drive off")
	game.player.place(Transform3D(Basis.IDENTITY, game.player.global_position + Vector3(0, 0, 400)))
	await physics_frames(TICKS * 2)
	check(not is_instance_valid(car) and not is_instance_valid(person) and not is_instance_valid(bed), "they were never cleared away")
	check(game.population.cars.is_empty() and game.population.people.is_empty(), "%d cars and %d people are left" % [game.population.cars.size(), game.population.people.size()])
	await _end()


func _bang(at: Vector3) -> void:
	Events.shot_fired.emit(at, [] as Array[Dictionary], &"pistol")


func test_the_crew_waits_while_there_is_shooting() -> void:
	var game := await _start()
	await _victim(game)
	var call := await _arrive_under_fire(game)
	if call:
		check(call._out == 0 and call.crew.is_empty(), "they got out into the shooting")
		var out := await _until(func() -> bool: return call._out == 2, 20.0)
		check(out > Rescue.HOT.y - 2.0 and out < 18.0, "out %.1f s after the last shot" % out)
		await physics_frames(TICKS)
		_bang(call._spot() + Vector3(0, 0, 9))
		await physics_frames(20)
		var stood: Array = call.crew.map(func(who: CrewMember) -> Vector3: return who.global_position)
		await physics_frames(TICKS * 4)
		for i in 2:
			check(call.crew[i].global_position.distance_to(stood[i]) < 0.5 and call.crew[i].model.current_clip() == &"Crouch_Idle", "one of them went on under fire")
		await physics_frames(TICKS * 8)
		check(call.crew.any(func(who: CrewMember) -> bool: return not who.ducks), "they never got up again")
	await _end()


func _arrive_under_fire(game: Game) -> AmbulanceCall:
	await _until(func() -> bool: return _call(game) != null, 20.0)
	var call := _call(game)
	for i in 80:
		if not is_instance_valid(call) or call.driver.arrived:
			break
		_bang(call._spot() + Vector3(0, 0, 12))
		await physics_frames(TICKS / 2)
	check(is_instance_valid(call) and call.driver.arrived, "it did not arrive")
	if not is_instance_valid(call):
		return null
	for i in 4:
		_bang(call._spot() + Vector3(0, 0, 12))
		await physics_frames(TICKS)
	_bang(call._spot() + Vector3(0, 0, 12))
	return call


func test_taking_it_is_theft_and_frightens_the_crew() -> void:
	var game := await _start()
	var person := await _victim(game)
	var call := await _arrive(game)
	await _until(func() -> bool: return call._bed_there, 40.0)
	var crew := call.crew.duplicate()
	var car := call.car
	var bed := call.bed
	var crimes: Array[float] = []
	var count := func(kind: StringName, _at: Vector3, severity: float) -> void:
		if kind == &"car_theft":
			crimes.append(severity)
	Events.crime_committed.connect(count)
	game.player.enter_car(car)
	await physics_frames(5)
	Events.crime_committed.disconnect(count)
	check(crimes == [3.0], "counted as %s" % [crimes])
	check(not is_instance_valid(call) and game.rescue.calls.is_empty(), "the call goes on without its vehicle")
	check(is_instance_valid(car) and car.driver == game.player, "she is not at the wheel")
	for who: CrewMember in crew:
		check(is_instance_valid(who) and game.population.people.has(who) and who.mood == Pedestrian.Mood.FLEE, "one of the crew does not run")
	check(is_instance_valid(bed) and not car.is_ancestor_of(bed) and is_instance_valid(person), "the bed vanished from the street")
	car.linear_velocity = Vector3.ZERO
	game.player.leave_car()
	game.player.place(Transform3D(Basis.IDENTITY, game.player.global_position + Vector3(0, 0, 420)))
	await physics_frames(TICKS * 3)
	check(not is_instance_valid(bed) and game.population.people.is_empty(), "the bed or the crew was never cleared away")
	await _end()


func test_a_parked_one_is_public_property_too() -> void:
	var game := await _start()
	var car := Car.create(&"ambulance")
	car.position = game.player.global_position + Vector3(0, 0.4, 14)
	_world.add_child(car)
	await physics_frames(TICKS)
	var crimes: Array[float] = []
	var count := func(_kind: StringName, _at: Vector3, severity: float) -> void: crimes.append(severity)
	Events.crime_committed.connect(count)
	game.player.enter_car(car)
	Events.crime_committed.disconnect(count)
	check(crimes == [3.0], "taking an empty one counts as %s" % [crimes])
	game.player.leave_car()
	await _end()


func test_a_crash_or_a_missing_patient_ends_the_call() -> void:
	var game := await _start()
	var person := await _victim(game)
	await _until(func() -> bool: return _call(game) != null, 20.0)
	var car := _call(game).car
	await physics_frames(TICKS * 2)
	person.free()
	await physics_frames(TICKS)
	check(_call(game) == null and is_instance_valid(car) and not car.beacons and not RouteDriver.sirens.has(car), "it goes on to nobody")
	check(car.find_children("*", "TrafficDriver", false, false).size() == 1, "it does not join the traffic")
	game.rescue._pause.clear()
	car.free()
	game.population.cars.clear()
	await _victim(game, Vector3(-3, 0.2, 4))
	await _until(func() -> bool: return _call(game) != null, 20.0)
	car = _call(game).car
	await physics_frames(TICKS * 2)
	car.damage.explode()
	await physics_frames(TICKS)
	check(_call(game) == null and car.wrecked and not RouteDriver.sirens.has(car), "a wreck is still on its way")
	check(game.population.cars.has(car), "the wreck will never be cleared away")
	await _end()


func test_none_comes_during_a_job_and_one_at_a_time() -> void:
	var game := await _start()
	game.director.start(&"slack_water")
	await _victim(game)
	await physics_frames(TICKS * 12)
	check(_call(game) == null, "it came in the middle of a job")
	game.director.abandon()
	await _victim(game, Vector3(-3, 0.2, 4))
	await _until(func() -> bool: return _call(game) != null, 20.0)
	await physics_frames(TICKS * 8)
	var out := get_tree().get_nodes_in_group("cars").filter(func(car: Car) -> bool: return car.spec.id == &"ambulance")
	check(out.size() == 1, "%d ambulances came for two people" % out.size())
	await _end()


## Whoever drives up behind stays well away from the ramp, and backs off if they already stand there.
func test_traffic_keeps_off_the_ramp() -> void:
	var game := await _start()
	await _victim(game)
	var call := await _arrive(game)
	if call == null:
		await _end()
		return
	var car := call.car
	var here := game.graph.nearest_road(car.global_position)
	var road := game.graph.roads[here.road]
	var from_a := game.graph.lane_transform(here.road, true, 0, here.along).basis.z.dot(car.global_basis.z) > 0.0
	var along: float = here.along if from_a else road.length - here.along
	var other := Car.create(&"saloon")
	other.transform = game.graph.lane_transform(here.road, from_a, 0, along - 11.0).translated(Vector3.UP * 0.2)
	_world.add_child(other)
	var driver := TrafficDriver.new()
	driver.graph = game.graph
	other.add_child(driver)
	driver.start(here.road, from_a, 0, along - 11.0)
	var nearest := [INF]
	await _until(func() -> bool:
		nearest[0] = car.to_local(other.global_position).z - (car.body_size.z + other.body_size.z) * 0.5
		return call.stage == CallOut.Stage.OVER, 8.0)
	print("     the next car stands %.1f m behind" % nearest[0])
	check(nearest[0] > TrafficDriver.WORK_ROOM - 2.0, "a car stands %.1f m behind the ramp" % nearest[0])
	await _end()
