extends PlaceCase
## Riders of the traffic on the steep and winding streets of Port Maren, down and up: they once ran metres wide downhill.

const ROADS: Array[int] = [88, 11, 26]
const TICKS := 1500


func test_they_keep_to_their_lane_on_hills() -> void:
	var world := await _open()
	var graph := world.atlas.graph
	for road in ROADS:
		var spot := graph.lane_transform(road, true, 0, 60.0).origin
		world.load_around(spot)
		world.game.player.set_physics_process(false)
		world.game.player.place(Transform3D(Basis.IDENTITY, spot + Vector3(0, 60, 0)))
		await physics_frames(20)
		for type: StringName in BikeSpec.KINDS:
			for from_a: bool in [true, false]:
				await _ride(graph, road, from_a, type)


func _ride(graph: RoadGraph, road: int, from_a: bool, type: StringName) -> void:
	var bike := Car.create(type) as Bike
	bike.transform = graph.lane_transform(road, from_a, 0, 12.0).translated(Vector3.UP * 0.2)
	_world.game.population.add_child(bike)
	var driver := RiderDriver.new()
	driver.graph = graph
	bike.add_child(driver)
	driver.start(road, from_a, 0, 12.0)
	bike.linear_velocity = -bike.global_basis.z * 8.0
	var worst := 0.0
	var came := 0.0
	for i in TICKS:
		await physics_frames(1)
		if not is_instance_valid(driver) or driver.road_id != road:
			break
		worst = maxf(worst, driver.off_line)
		came = driver.distance
	print("    road %d %s %s: %.2f m off its line at most" % [road, type, "one way" if from_a else "the other way", worst])
	check(not bike.fallen, "road %d: the %s fell" % [road, type])
	check(came > 60.0, "road %d: the %s came only %.0f m far" % [road, type, came])
	check(worst < 0.9, "road %d: the %s was %.2f m off its line" % [road, type, worst])
	bike.free()
