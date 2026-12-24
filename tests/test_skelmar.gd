extends TestCase
## The second island: its plan, the bridge that leads there, and the two islands as one world.

const TICKS := 120

static var _map: SkelmarMap

var _world: PortMaren


func _plan() -> SkelmarMap:
	if _map == null:
		_map = SkelmarMap.plan(7)
	return _map


func _start() -> PortMaren:
	PortMaren.alone = false
	_world = PortMaren.new()
	_world.game.director.save_path = "user://skelmar_test.save"
	_world.game.population.max_cars = 0
	_world.game.population.max_people = 0
	_world.game.profile.finished.append(Story.ORDER[-1])  # so the bridge is open
	add_child(_world)
	PortMaren.alone = true
	_world.load_around(Vector3(2700, 0, -40))
	await physics_frames(5)
	return _world


func _end() -> void:
	_world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://skelmar_test.save" + suffix):
			DirAccess.remove_absolute("user://skelmar_test.save" + suffix)


func test_the_plan_holds_together() -> void:
	var map := _plan()
	var graph := map.graph
	check(map.lots.size() > 1900, "%d buildings" % map.lots.size())
	for r in graph.roads.size():
		var road := graph.roads[r]
		var kind := map.info[r].kind
		for i in range(1, road.points.size()):
			var a := road.points[i - 1]
			var b := road.points[i]
			var grade := absf(b.y - a.y) / maxf(Vector2(b.x - a.x, b.z - a.z).length(), 0.1)
			if grade > 0.19:
				check(false, "road %d (%s) climbs %.0f%% at %s" % [r, kind, grade * 100.0, SkelmarMap.local(a.x, a.z)])
				break
	for j in graph.junctions.size() - 1:
		check(graph.route(0, j).size() > 0, "no way to junction %d at %s" % [j, SkelmarMap.local(graph.junctions[j].x, graph.junctions[j].z)])
	var wet := 0
	for lot in map.lots:
		wet += int(lot.footing < 0.0)
	check(wet == 0, "%d buildings stand in the water" % wet)


func test_both_islands_are_one_world() -> void:
	var world := await _start()
	var graph := world.atlas.graph
	var first := world.city.map.graph
	var far := world.skelmar.map.graph
	check(graph.roads.size() == first.roads.size() + far.roads.size() - 1, "%d roads" % graph.roads.size())
	check(graph.junctions.size() == first.junctions.size() + far.junctions.size() - 2, "%d junctions" % graph.junctions.size())
	var town := graph.nearest_junction(Vector3(0, 5, 300))
	for name: String in ["T3", "H0:0", "X2", "K8", "U7"]:
		var at := far.junctions[world.skelmar.map.names[name]]
		var there := graph.nearest_junction(at)
		check(graph.junctions[there].distance_to(at) < 0.1, "%s moved" % name)
		check(graph.route(town, there).size() > 5, "no way over to %s" % name)
	for j: int in graph.junctions.size():
		var region := world.atlas.region_of_junction(j)
		if graph.signalled[j]:
			for r in graph.links[j]:
				world.game.population.signals.may_go(j, Vector3.FORWARD, r)
		check(region.map.graph.junctions[j - region.first_junction].distance_to(graph.junctions[j]) < 0.1, "junction %d belongs elsewhere" % j)
	check(world.atlas.district_at(Vector3(1500, 0, -40)) == &"sound", "the sound is called %s" % world.atlas.district_at(Vector3(1500, 0, -40)))
	check(world.is_loaded(Vector3(1500, 38, -40)), "the bridge is not solid")
	await _end()


## Drives a car over the last part of the bridge, off it and into Landfall.
func test_a_car_crosses_the_bridge() -> void:
	var world := await _start()
	var bridge := world.city.map.graph.roads.size() - 1
	var road := world.atlas.graph.roads[bridge]
	for ends: Array in [[true, road.length - 160.0], [false, road.length - 160.0]]:
		var spot := world.atlas.graph.lane_transform(bridge, ends[0], 1, ends[1])
		world.load_around(spot.origin)
		world.city.focus = world.game.player
		world.game.player.place(Transform3D(Basis.IDENTITY, spot.origin + spot.basis.x * 3.0 + Vector3.UP * 0.4))
		var car := Car.new()
		car.transform = spot.translated(Vector3.UP * 0.3)
		world.add_child(car)
		var driver := TrafficDriver.new()
		driver.graph = world.atlas.graph
		car.add_child(driver)
		driver.start(bridge, ends[0], 1, ends[1])
		var worst := 0.0
		for i in TICKS * 22:
			await get_tree().physics_frame
			worst = maxf(worst, absf(car.linear_velocity.y))
			if driver.roads_driven > 0 and driver.distance > 25.0:
				break
		check(driver.roads_driven > 0, "the car stopped at %s, %.0f m along" % [car.global_position, driver.distance])
		check(worst < 4.5, "it was thrown at %.1f m/s" % worst)
		check(world.game.player.global_position.y > spot.origin.y - 1.0, "she fell off the pavement to %s" % world.game.player.global_position)
		car.queue_free()
		await physics_frames(2)
	await _end()


func test_no_step_along_the_bridge() -> void:
	var world := await _start()
	var bridge := world.city.map.graph.roads.size() - 1
	var road := world.atlas.graph.roads[bridge]
	var space := world.get_world_3d().direct_space_state
	var worst := 0.0
	var along := 3.0
	while along < road.length - 3.0:
		if along == 3.0 or absf(along - road.length * 0.5) < 2.0:  # each end in turn needs its island's ground
			var end := world.atlas.graph.lane_transform(bridge, true, 1, 20.0 if along == 3.0 else road.length - 20.0).origin
			world.load_around(end)
			world.city.focus = world.game.player
			world.game.player.place(Transform3D(Basis.IDENTITY, end + Vector3.UP * 0.5))
			await physics_frames(3)
		var at := world.atlas.graph.lane_transform(bridge, true, 1, along).origin
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 3.0, 1))
		var off := absf(hit.position.y - at.y) if hit else INF
		# Inside the junctions the surface leans with the roads that meet there.
		if off > (0.15 if along > 16.0 and along < road.length - 16.0 else 0.3) and worst <= 0.3:
			check(false, "%.2f m off, %.0f m along" % [off, along])
		worst = maxf(worst, off)
		along += 4.0
	await _end()
