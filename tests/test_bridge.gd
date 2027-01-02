extends TestCase
## Who may cross the great bridge, what it costs, the ladder up its tower and the ships beneath it.

const SAVE := "user://bridge_test.save"

var _world: PortMaren


func _start(finished: bool) -> PortMaren:
	_world = PortMaren.new()
	_world.game.director.save_path = SAVE
	_world.game.population.max_cars = 0
	_world.game.population.max_people = 0
	if finished:
		_world.game.profile.finished.append(Story.ORDER[-1])
	add_child(_world)
	await physics_frames(5)
	return _world


func _end() -> void:
	for action: StringName in [&"move_forward", &"move_back", &"sprint"]:
		Input.action_release(action)
	_world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


## Puts Ines at the wheel on the bridge, heading east unless told otherwise.
func _drive_at(x: float, speed: float, way := 1.0) -> Car:
	var spot := Vector3(x, _world.bridge.road_level(x) + 0.4, Crossing.WEST.z + way * 3.0)
	_world.load_around(spot)
	var car := Car.new()
	car.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5 * way), spot)
	_world.add_child(car)
	await physics_frames(2)
	_world.game.player.place(Transform3D(Basis.IDENTITY, spot + Vector3(0, 0.2, way * 2.5)))
	await physics_frames(4)
	_world.game.player.enter_car(car)
	await physics_frames(4)
	car.linear_velocity = Vector3(speed * way, 0, 0)
	return car


func test_the_bridge_is_shut_until_the_story_ends() -> void:
	var world := await _start(false)
	var graph := world.game.graph
	var road := graph.roads[world.gates.road]
	check(world.city.map.info[world.gates.road].kind == &"great", "road %d is not the bridge" % world.gates.road)
	check(graph.route(road.a, road.b).is_empty(), "a route leads over the closed bridge")
	check(graph.route(road.a, road.b, true).size() == 2, "police cannot get onto it")
	var car: Car = await _drive_at(862.0, 22.0)
	for i in 240:
		await get_tree().physics_frame
		if i < 100:
			car.linear_velocity.x = maxf(car.linear_velocity.x, 18.0) if car.global_position.x < 885.0 else car.linear_velocity.x
	check(car.global_position.x < 897.0, "a car broke in as far as %.0f" % car.global_position.x)
	world.game.profile.finished.append(Story.ORDER[-1])
	await physics_frames(330)
	check(not world.gates.shut, "it stayed shut after the story")
	check(graph.route(road.a, road.b).size() == 2, "no route over the open bridge")
	check(world.gates._swing == 1.0, "the arms are still down")
	await _end()


func test_police_close_it_and_a_fast_car_breaks_through() -> void:
	var world := await _start(true)
	var road := world.game.graph.roads[world.gates.road]
	check(not world.gates.shut, "shut although the story is done")
	world.game.heat.raise_to(4, Vector3(826, 16, -40))
	world.game.dispatch.process_mode = Node.PROCESS_MODE_DISABLED  # only the arm matters here
	await physics_frames(300)
	check(world.gates.closed, "still open at four stars")
	check(world.game.graph.route(road.a, road.b).is_empty(), "traffic would still drive on")
	var car: Car = await _drive_at(860.0, 20.0)
	for i in 300:
		await get_tree().physics_frame
		car.linear_velocity.x = maxf(car.linear_velocity.x, 18.0)
		if car.global_position.x > 905.0:
			break
	check(car.global_position.x > 900.0, "the arm held her at %.0f" % car.global_position.x)
	check(world.gates.broken.size() == 1, "%d arms broke" % world.gates.broken.size())
	var loose := world.gates.get_children().filter(func(node: Node) -> bool: return node is RigidBody3D)
	check(loose.size() == 1 and (loose[0] as RigidBody3D).collision_mask & (1 << 2) != 0, "the broken arm does not give way to cars: whoever drives into it stops dead")
	world.game.heat.clear()
	await physics_frames(400)
	check(not world.gates.closed, "still closed once the search was over")
	check(world.gates.broken.is_empty(), "nobody mended the arm")
	await _end()


func test_the_toll_is_taken_once() -> void:
	PortMaren.alone = false
	var world := await _start(true)
	PortMaren.alone = true
	world.load_around(Vector3(2466, 9, -40))
	await physics_frames(5)
	world.game.profile.money = 100
	var car: Car = await _drive_at(2380.0, 16.0)
	for i in 900:
		await get_tree().physics_frame
		car.linear_velocity.x = maxf(car.linear_velocity.x, 15.0)
		if car.global_position.x > BridgeGates.PLAZA + 25.0:
			break
	check(car.global_position.x > BridgeGates.PLAZA + 20.0, "she only got to %s" % car.global_position)
	check(world.game.profile.money == 100 - BridgeGates.TOLL, "%d marks left of 100" % world.game.profile.money)
	await _end()


func test_she_climbs_the_tower_and_comes_down() -> void:
	var world := await _start(true)
	var player := world.game.player
	var ladder := world.bridge._climb
	player.place(ladder.foot.translated(Vector3.UP * 0.1))
	await physics_frames(20)
	check(Ladder.near(player.global_position) == ladder, "the ladder is out of reach at %s" % player.global_position)
	player.take_ladder(ladder)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	for i in int(ladder.high / 3.4 * 120.0) + 240:
		await get_tree().physics_frame
		if player.ladder == null:
			break
	Input.action_release(&"move_forward")
	await physics_frames(60)
	check(player.ladder == null, "she is still on it, at %.0f of %.0f m" % [player._climbed, ladder.high])
	check(absf(player.global_position.y - ladder.top.y) < 0.4, "she stands at %s, the platform is at %s" % [player.global_position, ladder.top])
	player.take_ladder(Ladder.near(player.global_position))
	check(player.ladder == ladder, "she cannot go back down")
	Input.action_press(&"move_back")
	await physics_frames(120)
	Input.action_release(&"move_back")
	check(player.global_position.y < ladder.top.y - 2.0, "she did not come down")
	await _end()


func test_ships_keep_clear_of_the_piers() -> void:
	for x: float in Ships.LANES:
		for tower: float in GreatBridge.TOWERS:
			check(absf(x - tower) > 30.0, "the course at %.0f passes the tower at %.0f too close" % [x, tower])
	check(Crossing.DECK - 6.0 > 19.8, "the masts would touch the deck")
