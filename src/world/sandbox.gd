extends "res://src/world/test_block.gd"
## The proving ground with every gameplay system running, until the city is merged.

var game := Game.new()


func _ready() -> void:
	_light()
	var tarmac := surface("asphalt_02", 4.0)
	var plaster := surface("painted_plaster_wall", 3.0)
	var paving := surface("concrete_pavement", 3.0)
	_block(Vector3(0, -0.5, 0), Vector3(700, 1, 700), tarmac)
	var graph := RoadGraph.new()
	for x in 4:
		for z in 4:
			graph.add_junction(Vector3(x * 100 - 150, 0, z * 100 - 150), true)
	for i in 16:
		for j: int in [i + 4 if i < 12 else -1, i + 1 if i % 4 < 3 else -1]:
			if j >= 0:
				var road := RoadGraph.Road.new()
				road.a = i
				road.b = j
				road.points = PackedVector3Array([graph.junctions[i], graph.junctions[j]])
				graph.add_road(road)
	for x in 3:
		for z in 3:
			var centre := Vector3(x * 100 - 100, 0, z * 100 - 100)
			_block(centre + Vector3.UP * 0.02, Vector3(90, 0.04, 90), paving)
			_block(centre + Vector3.UP * (6 + (x + z) % 3 * 3), Vector3(66, 12 + (x + z) % 3 * 6, 66), plaster)
			var c := 40.0
			game.footpaths.append(PackedVector3Array([centre + Vector3(-c, 0.05, -c), centre + Vector3(c, 0.05, -c),
					centre + Vector3(c, 0.05, c), centre + Vector3(-c, 0.05, c), centre + Vector3(-c, 0.05, -c)]))
	game.graph = graph
	for spot: Array in [[&"boatyard", 43, 15], [&"ferry_terminal", 143, 15], [&"garage", -43, 60], [&"clothes_shop", 43, 115],
			[&"safehouse", -57, 15], [&"cable_car_base", 57, -85], [&"cable_car_top", 57, -130], [&"power_station", 143, -85],
			[&"lighthouse", -143, -85], [&"hospital", -57, 0], [&"police_station", 143, 40], [&"gun_shop", -43, -60]]:
		game.places[spot[0]] = Transform3D(Basis.IDENTITY, Vector3(spot[1], 0.1, spot[2]))
	player = game.player
	player.position = Vector3(43, 0.1, 30)
	add_child(game)
	player.give(&"pistol", 60)
	var car := Car.new()
	car.position = Vector3(46.2, 0.3, 29)
	add_child(car)
	for kind: Array in [[&"scooter", 36.0], [&"road_bike", 39.0]]:
		var bike := Car.create(kind[0])
		bike.position = Vector3(43.8, 0.1, kind[1])
		add_child(bike)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
