extends TestCase


func _corner() -> RoadGraph:
	var graph := RoadGraph.new()
	for at: Vector3 in [Vector3.ZERO, Vector3(0, 0, -100), Vector3(100, 0, -100)]:
		graph.add_junction(at)
	for pair: Array in [[0, 1], [1, 2]]:
		var road := RoadGraph.Road.new()
		road.a = pair[0]
		road.b = pair[1]
		road.points = PackedVector3Array([graph.junctions[pair[0]], graph.junctions[pair[1]]])
		graph.add_road(road)
	return graph


func test_lanes_keep_right_both_ways() -> void:
	var graph := _corner()
	var out := graph.lane_transform(0, true, 0, 25.0)
	var back := graph.lane_transform(0, false, 0, 25.0)
	check(out.origin.is_equal_approx(Vector3(1.7, 0, -25)), "outbound lane at %s" % out.origin)
	check(back.origin.is_equal_approx(Vector3(-1.7, 0, -75)), "return lane at %s" % back.origin)
	check((-out.basis.z).is_equal_approx(Vector3(0, 0, -1)), "outbound heading %s" % -out.basis.z)


func test_route_follows_roads() -> void:
	var graph := _corner()
	check(graph.route(0, 2) == PackedInt32Array([0, 1, 2]), "route was %s" % graph.route(0, 2))
	check(graph.nearest_junction(Vector3(90, 0, -80)) == 2, "wrong nearest junction")
