class_name DeliveryCase
extends TestCase
## Shared steps for the tests that have cars driven to Ines.

const TICKS := 120

var save := ""  # each file has its own, so that they can run side by side
var _world: Node


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save + suffix):
			DirAccess.remove_absolute(save + suffix)


func _end() -> void:
	_world.queue_free()
	_clean()
	await get_tree().process_frame


func _keep(game: Game, type: StringName, health := 1.0) -> Dictionary:
	game.profile.garage.append({"type": type, "paint": Color(0.2, 0.24, 0.07, 0.55), "health": health, "tyres": &"slick"})
	return game.profile.garage[-1]


func _arrive(game: Game, seconds := 90) -> float:
	for i in seconds * 4:
		await physics_frames(TICKS / 4)
		if not game.delivery.is_busy():
			return i / 4.0
	return INF


## Places out over the water, where no car can come.
func _is_afloat(place: StringName) -> bool:
	return place == &"race_skerries" or Berths.LANDINGS.any(func(id: StringName) -> bool: return place == StringName(id + "_jetty"))


## A stop outside every named place.
func _places(game: Game) -> Dictionary:
	var spots := {}
	for place in game.places:
		if not _is_afloat(place):
			spots[place] = game.places[place] * Story.STAND
	return spots


## A spread of streets.
func _streets(game: Game) -> Dictionary:
	var spots := {}
	for i in 9:
		var id := (i * 37 + 5) % game.graph.roads.size()
		var line := game.graph.roads[id].points
		var middle := line.size() / 2
		var aside := (line[middle] - line[middle - 1]).normalized().cross(Vector3.UP) * (game.map.info[id].half_width + 1.0)
		spots["road %d" % id] = line[middle] + aside
	return spots


## Has a saloon driven to each spot in Port Maren, {name: position}, through its traffic. The spots are shared out between
## files that run side by side: this one takes every `of`th, starting from `part`.
func _deliver_to(pick: Callable, part := 0, of := 1) -> void:
	_clean()
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	_world = world
	var game := world.game
	game.director.save_path = save
	add_child(world)
	game.population.max_people = 0
	await physics_frames(20)
	var kept := _keep(game, &"saloon")
	var every: Dictionary = pick.call(game)
	var spots := {}
	for i in every.size():
		if i % of == part:
			spots[every.keys()[i]] = every.values()[i]
	var times: Array[float] = []
	for name in spots:
		var at: Vector3 = spots[name]
		game.profile.money = 500
		game.heat.clear()
		world.city.load_around(at, 260.0)
		game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.2))
		await physics_frames(TICKS)
		var why := game.delivery.order(kept)
		if why != "":
			check(false, "%s: %s" % [name, why])
			continue
		var car := game.delivery.coming
		var seconds := await _arrive(game, 150)
		if not is_instance_valid(car) or seconds == INF:
			check(false, "%s: never came" % name)
			break
		var away := car.global_position.distance_to(game.player.global_position)
		print("     %-16s %3.0f s, %4.1f m away, %d%% sound" % [str(name), seconds, away, roundi(car.health / car.spec.health * 100.0)])
		times.append(seconds)
		check(away < CarDelivery.ROAD_REACH and car.health > car.spec.health * 0.9, "%s: %.0f m away, health %.0f" % [name, away, car.health])
		kept.health = 1.0
		car.health = car.spec.health
		game.delivery._put_back(car)
	times.sort()
	print("     %d deliveries, %.0f s in the middle, %.0f s at worst" % [times.size(), times[times.size() / 2], times[-1]])
	await _end()
