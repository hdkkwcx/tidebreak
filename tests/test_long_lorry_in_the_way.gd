extends SkelmarCase
## A trailer that stands or lies in the road: others see it, get round it as they do a parked lorry, and it is towed once nobody looks.

const TICKS := 120
const ALONG := 95.0

var _road := -1
var _forward := true


## On the haul road between two junctions of Landfall, with Ines off to one side.
func _ground() -> void:
	await _open(11.0)
	_world.lorries.stopped = true
	var atlas := _world.atlas
	_road = atlas.road_between("S.S1", "S.S2")
	_forward = atlas.graph.roads[_road].a == atlas.names["S.S1"]
	var middle := atlas.graph.lane_transform(_road, _forward, 0, ALONG)
	_world.load_around(middle.origin)
	_world.game.player.set_physics_process(false)
	_world.game.player.place(Transform3D(Basis.IDENTITY, middle * Vector3(20, 25, 0)))
	await physics_frames(10)


func _leave(along: float, tipped := false) -> Trailer:
	var trailer := Car.create(&"trailer") as Trailer
	var at := _world.game.graph.lane_transform(_road, _forward, 0, along)
	trailer.transform = at.translated(Vector3.UP * 0.1)
	if tipped:
		trailer.transform = Transform3D(at.basis * Basis(Vector3.BACK, -PI * 0.5), at.origin + at.basis.x * 0.4 + Vector3.UP * 1.4)
	_world.game.add_child(trailer)
	await physics_frames(TICKS * 2)
	check(trailer.is_tipped() == tipped, "it does not %s" % ("lie" if tipped else "stand"))
	return trailer


func test_an_ambulance_gets_round_it() -> void:
	await _ground()
	var game := _world.game
	game.population.set_physics_process(false)  # it would take the ambulance off the empty streets
	for tipped: bool in [false, true]:
		var trailer := await _leave(ALONG, tipped)
		var car := Car.create(&"ambulance")
		car.transform = game.graph.lane_transform(_road, _forward, 0, ALONG - 22.0).translated(Vector3.UP * 0.1)
		game.add_child(car)
		await physics_frames(30)
		check(trailer in game.rescue.in_the_way(car), "it does not see the trailer")
		game.rescue.send_off(car)
		var past := INF
		for i in 60 * 10:
			await physics_frames(12)
			if not is_instance_valid(car):
				break
			if (trailer.global_position - car.global_position).dot(game.graph.lane_transform(_road, _forward, 0, ALONG).basis.z) > 12.0:
				past = i * 0.1
				break
		print("     %s: past it after %.0f s, %.0f of %.0f whole" % ["lying" if tipped else "standing", past, car.health if is_instance_valid(car) else 0.0, car.spec.health if is_instance_valid(car) else 0.0])
		check(past < 45.0, "the ambulance does not get past a trailer that %s" % ("lies there" if tipped else "stands there"))
		if is_instance_valid(car):
			check(car.health > car.spec.health * 0.97, "it scrapes along it")
			game.population.cars.erase(car)
			car.queue_free()
		trailer.queue_free()
		await physics_frames(5)


func test_traffic_stops_before_it_and_nothing_appears_in_it() -> void:
	await _ground()
	var game := _world.game
	for tipped: bool in [false, true]:
		var trailer := await _leave(ALONG, tipped)
		var car := Car.create(&"saloon")
		car.transform = game.graph.lane_transform(_road, _forward, 0, ALONG - 60.0).translated(Vector3.UP * 0.1)
		game.add_child(car)
		var driver := TrafficDriver.new()
		driver.graph = game.graph
		driver.signals = game.population.signals
		car.add_child(driver)
		driver.start(_road, _forward, 0, ALONG - 60.0)
		car.linear_velocity = -car.global_basis.z * 9.0
		await physics_frames(TICKS * 12)
		var gap := trailer.global_position.distance_to(car.global_position)
		check(car.health == car.spec.health and gap < 16.0, "it stands %.1f m off, %.0f whole" % [gap, car.health])
		check(not game.dispatch._is_clear(trailer.global_position + Vector3(3, 0, 0), 8.0), "a patrol car would appear in it")
		check(not game.rescue._is_hidden(trailer.global_position), "an ambulance would appear in it")
		car.queue_free()
		trailer.queue_free()
		await physics_frames(5)


func test_it_is_towed_once_nobody_looks() -> void:
	await _ground()
	var game := _world.game
	var trailer := await _leave(ALONG)
	var pair := _world.lorries.put(Vector2i(_road, int(_forward)), 60.0, true)
	_world.buses._tow(pair.trailer)
	await physics_frames(3)
	check(is_instance_valid(pair.trailer) and pair.tractor.trailer == pair.trailer, "a trailer is towed off its tractor")
	game.player.place(Transform3D(Basis.IDENTITY, trailer.global_position + Vector3(0, 30, 250)))
	await physics_frames(3)
	_world.buses._tow(trailer)
	await physics_frames(3)
	check(not is_instance_valid(trailer), "a bus waits for it for ever")
	_world.lorries.remove(pair)
	await physics_frames(3)
	check(get_tree().get_nodes_in_group("trailers").filter(func(one: Trailer) -> bool: return one.global_position.distance_to(game.graph.lane_transform(_road, _forward, 0, ALONG).origin) < 60.0).is_empty(), "half of the pair is left")
	_world.queue_free()
	_world = null
	await physics_frames(3)
