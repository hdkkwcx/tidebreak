class_name OverpassBlock
extends Node3D
## The overpass proving ground with every gameplay system running on it.

var map := OverpassMap.build()
var city := City.new()
var game := Game.new()
var day := DayCycle.new()


func _ready() -> void:
	city.map = map
	city.has_landmarks = false
	day.hour = 11.0
	add_child(day)
	game.director.save_path = "user://overpass.save"
	game.map = map
	game.graph = map.graph
	game.footpaths = map.footpaths
	for id: StringName in [&"boatyard", &"ferry_terminal", &"garage", &"clothes_shop", &"safehouse", &"cable_car_base", &"cable_car_top", &"power_station",
			&"lighthouse", &"hospital", &"police_station", &"gun_shop"]:
		game.places[id] = map.places[&"boatyard"]
	game.floor_at = func(at: Vector3) -> float: return map.height(at.x, at.z)
	game.prepare_ground = func(at: Vector3) -> void: city.load_around(at)
	game.dispatch.is_ready = func(at: Vector3) -> bool: return city.is_loaded(at)
	game.player.position = map.position_on_ground(-20, 9) + Vector3.UP * 0.3
	add_child(city)
	city.load_around(Vector3.ZERO, 400.0)
	add_child(game)
	city.focus = game.player
