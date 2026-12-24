extends DeliveryCase
## Cars sent for from a spread of streets in Port Maren.


func test_cars_find_their_way_along_the_streets() -> void:
	save = "user://test_delivery_streets.save"
	await _deliver_to(func(game: Game) -> Dictionary:
		var spots := {}
		for i in 9:
			var id := (i * 37 + 5) % game.graph.roads.size()
			var line := game.graph.roads[id].points
			var middle := line.size() / 2
			var aside := (line[middle] - line[middle - 1]).normalized().cross(Vector3.UP) * (game.map.info[id].half_width + 1.0)
			spots["road %d" % id] = line[middle] + aside
		return spots)
