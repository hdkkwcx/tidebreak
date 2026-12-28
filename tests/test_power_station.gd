extends TestCase
## The road from A2 to A5 leads through the yard of the power station: it is open, and the job at the station has its room beside it.

const SAVE := "user://test_power_station.save"
const TICKS := 120
const CLEAR := 5.0  # metres over the lanes


## Drives to one point, by the lanes.
class Through extends RouteDriver:
	var to := Vector3.ZERO

	func _ready() -> void:
		_car = get_parent() as Car

	func _goal() -> Vector3:
		return to

	func _physics_process(delta: float) -> void:
		if _back > 0.0:
			_reverse(delta)
			return
		if _path.is_empty():
			_plan(to)
		_check_stuck(delta)
		_steer_past(_ahead(5.0 + maxf(_car.speed, 0.0) * 0.55), minf(_bend_speed(), 14.0), delta)


func _station() -> PortMaren:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	var yard := world.game.map.places[&"power_station"] * Vector3(0, 0, 20)
	world.city.load_around(yard)
	world.game.player.place(Transform3D(Basis.IDENTITY, world.game.map.places[&"power_station"] * Vector3(8, 0.3, 0)))
	await physics_frames(20)
	return world


func test_nothing_stands_on_the_road() -> void:
	var world := await _station()
	var map := world.game.map
	var id := map.road_between("A2", "A5")
	check(id >= 0, "no road from A2 to A5")
	var road := map.graph.roads[id]
	world.game.player.place(Transform3D(Basis.IDENTITY, road.points[0] + Vector3.UP * 40.0))
	var space := world.get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	room.shape = box
	room.collision_mask = 1
	var yard: Transform3D = map.places[&"power_station"].affine_inverse()
	var inside := 0
	for i in range(1, road.points.size()):
		var a := road.points[i - 1]
		var b := road.points[i]
		world.city.load_around(a)
		await physics_frames(1)
		var along := (b - a).normalized()
		box.size = Vector3(map.info[id].half_width * 2.0, CLEAR - 0.6, a.distance_to(b))
		room.transform = Transform3D(Basis.looking_at(along, Vector3.UP), (a + b) * 0.5)
		room.transform.origin += room.transform.basis.y * (0.6 + box.size.y * 0.5)
		var hits := space.intersect_shape(room, 4)
		check(hits.is_empty(), "something stands on the road at (%.0f, %.0f)" % [a.x, a.z])
		# And over the pavements Ines can walk.
		for side: float in [-1.0, 1.0]:
			var walk := a + room.transform.basis.x * side * (map.info[id].half_width + 1.2)
			var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(walk + Vector3.UP * 2.2, walk + Vector3.DOWN * 2.0, 1))
			check(not ground.is_empty() and absf(ground.position.y - a.y) < 0.6, "the pavement is blocked or missing at (%.0f, %.0f)" % [walk.x, walk.z])
		var local := yard * a
		if absf(local.x) < 47.0 and local.z > 1.0 and local.z < 73.0:
			inside += 1
	check(inside > 10, "the road no longer leads through the yard: this test looks at the wrong one")
	world.queue_free()
	await get_tree().process_frame


func test_a_car_gets_through_both_ways() -> void:
	var world := await _station()
	var graph := world.game.graph
	var id := world.game.map.road_between("A2", "A5")
	var long := graph.roads[id].length
	for from_a: bool in [true, false]:
		var start := graph.lane_transform(id, from_a, 0, 14.0)
		var goal := graph.lane_transform(id, from_a, 0, long - 12.0).origin
		world.city.load_around(start.origin)
		world.city.load_around(goal)
		var car := Car.create(&"saloon")
		car.transform = Transform3D(start.basis, start.origin + Vector3.UP * 0.4)
		world.game.add_child(car)
		world.game.player.place(Transform3D(Basis.IDENTITY, start.origin + start.basis.x * 5.0 + Vector3.UP * 0.3))
		var driver := Through.new()
		driver.graph = graph
		driver.to = goal
		car.add_child(driver)
		var took := 0
		while took < 40 * TICKS and car.global_position.distance_to(goal) > 6.0:
			took += 1
			await get_tree().physics_frame
		check(car.global_position.distance_to(goal) <= 6.0, "stopped %.0f m short of the end, at %s" % [car.global_position.distance_to(goal), car.global_position])
		check(took < 25 * TICKS, "took %.0f s for %.0f m" % [took / float(TICKS), long])
		check(car.health > 950.0, "the car was damaged on the way: %.0f" % car.health)
		print("     %.0f m in %.1f s" % [long - 26.0, took / float(TICKS)])
		car.queue_free()
		await physics_frames(2)
	world.queue_free()
	await get_tree().process_frame


func test_the_yard_has_room_for_the_job() -> void:
	var world := await _station()
	var game := world.game
	var front: Transform3D = game.map.places[&"power_station"]
	var director := game.director
	director._spawn_guards(5, &"pistol", front.origin)
	var apart := 0
	for guard in director.guards:
		check(guard.global_position.distance_to(front.origin) > 8.0, "a guard found no place of its own")
		check(absf(guard.global_position.y - front.origin.y) < 3.5, "a guard stands in the hollow or on a roof")
		apart += 1
	check(apart == 5, "%d guards" % apart)
	# None of the job's spots lies in the lanes, and the two valves are an easy run apart.
	var spots: Array[Vector3] = []
	for step in Story.build(&"pressure_drop", game.places).steps:
		if step.kind != "use":
			continue
		spots.append(step.at)
		var near := game.graph.nearest_road(step.at)
		check(near.distance > game.map.info[near.road].half_width + 0.3, "'%s' is %.1f m from the middle of a road" % [step.goal, near.distance])
	check(spots.size() == 3, "%d spots in the job" % spots.size())
	check(spots[0].distance_to(spots[1]) < 30.0, "%.0f m between the valves" % spots[0].distance_to(spots[1]))
	# On foot from the first valve to the second, and into the yard on either side of the road.
	var space := world.get_world_3d().direct_space_state
	for step: Array in [[Vector3(-16, 1, 5), Vector3(8, 1, -1.3)], [Vector3(-14, 1, 0), Vector3(-14, 1, 8)], [Vector3(12, 1, 0), Vector3(12, 1, 6)]]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(front * step[0], front * step[1], 1))
		check(hit.is_empty(), "no way from %s to %s" % step)
	world.queue_free()
	await get_tree().process_frame
