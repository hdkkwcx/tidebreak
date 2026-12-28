extends PlaceCase
## Motorcycles standing in the streets: where they are, that they stay up and out of the way, and that she can take one.

const TICKS := 120


func _everywhere() -> Array[ParkedBikes.Place]:
	var out: Array[ParkedBikes.Place] = []
	for i in _world.atlas.parking.size():
		if _world.bikes.takes(i):
			out.append(_world.bikes._slot(i))
	for road in _world.atlas.graph.roads.size():
		out.append_array(_world.bikes._beside(road))
	return out


func test_the_places_are_out_of_the_way() -> void:
	var world := await _open()
	var map := world.atlas
	var places := _everywhere()
	var types := {&"scooter": 0, &"road_bike": 0}
	for place in places:
		for i in place.at.size():
			types[place.types[i]] += 1
			var at := place.at[i]
			var spec := CarSpec.named(place.types[i])
			var ends: Array[Vector3] = [at * Vector3(0, 0, -spec.body_size.z * 0.5), at * Vector3(0, 0, spec.body_size.z * 0.5)]
			for road in map.graph.roads_near(at.origin, 12.0):
				var lanes := map.graph.roads[road].lanes * map.graph.roads[road].lane_width
				for end in ends:
					var line := map.graph.roads[road].points
					for k in range(1, line.size()):
						var away := Geometry2D.get_closest_point_to_segment(Vector2(end.x, end.z), Vector2(line[k - 1].x, line[k - 1].z), Vector2(line[k].x, line[k].z)).distance_to(Vector2(end.x, end.z))
						if away < lanes + 0.05:
							check(false, "a %s at %v stands %.2f m into the lanes of road %d" % [place.types[i], at.origin, lanes - away, road])
							break
			for id in map.interiors:
				check((map.interiors[id].door as Transform3D).origin.distance_to(at.origin) > 3.0, "one stands in the door of %s" % id)
	print("     %d places with %d scooters and %d road bikes, of %d parking places" % [places.size(), types[&"scooter"], types[&"road_bike"], map.parking.size()])
	check(types[&"scooter"] > 4 * types[&"road_bike"] and types[&"road_bike"] > 5, "not more scooters: %s" % types)
	check(places.size() > 60, "only %d places" % places.size())


func test_they_stand_there_and_can_be_taken() -> void:
	var world := await _open()
	var game := world.game
	var spot := map_street(world)
	world.load_around(spot.origin)
	game.player.place(spot.translated(Vector3.UP * 0.3))
	await physics_frames(TICKS * 3)
	var bikes := world.bikes.get_children()
	check(bikes.size() >= 2 and bikes.size() <= ParkedBikes.MOST + 2, "%d bikes near her" % bikes.size())
	var before := bikes.map(func(bike: Bike) -> Vector3: return bike.global_position)
	await physics_frames(TICKS * 8)
	for i in bikes.size():
		var bike := bikes[i] as Bike
		check(not bike.fallen and bike.health == bike.spec.health, "the %s at %v fell over" % [bike.spec.id, before[i]])
		check(bike.global_position.distance_to(before[i]) < 0.05, "the %s at %v crept %.2f m" % [bike.spec.id, before[i], bike.global_position.distance_to(before[i])])
		for node in get_tree().get_nodes_in_group("vehicles"):
			if node != bike and not node is Bike:
				check((node as Node3D).global_position.distance_to(bike.global_position) > 2.2, "a %s stands on a bike" % node.spec.id)
	var crimes: Array[StringName] = []
	var note := func(kind: StringName, _at: Vector3, _severity: float) -> void: crimes.append(kind)
	Events.crime_committed.connect(note)
	var mine := bikes[0] as Bike
	game.player.place(Transform3D(Basis.IDENTITY, mine.exit_position()))
	await physics_frames(5)
	check(game.player.nearest_car() == mine, "she cannot reach it")
	game.player.enter_car(mine)
	check(crimes.is_empty(), "taking an empty one is a crime, unlike taking an empty car: %s" % [crimes])
	Events.crime_committed.disconnect(note)
	# It stays hers when she has ridden off and stands still far from its place.
	mine.global_transform = Transform3D(Basis.IDENTITY, spot.origin + Vector3(0, 40, 0))
	await physics_frames(TICKS)
	check(is_instance_valid(mine) and game.player.car == mine, "it was taken away under her")
	game.player.leave_car()


func test_one_run_over_is_fetched() -> void:
	var world := await _open()
	var spot := map_street(world)
	world.load_around(spot.origin)
	world.game.player.place(spot.translated(Vector3.UP * 0.3))
	await physics_frames(TICKS * 2)
	var bike := world.bikes.get_children().filter(func(one: Bike) -> bool: return one.driver == null and not one.has_meta(ParkedBikes.RIDDEN))[0] as Bike
	bike.linear_velocity = Vector3(3, 1, 0)
	bike._jolt = 5.0
	await physics_frames(TICKS * 2)
	check(bike.fallen, "a blow leaves it standing")
	bike.set_meta(ParkedBikes.LAIN, ParkedBikes.LEFT_LYING)
	world.game.player.rig.yaw += 0.0
	var eye := Camera3D.new()
	add_child(eye)
	eye.look_at_from_position(bike.global_position + Vector3(0, 2, 0.1), bike.global_position + Vector3(0, 30, 9))
	eye.make_current()
	await physics_frames(TICKS * 2)
	check(not is_instance_valid(bike), "it lies there for ever")


## One she has ridden off on stays where she leaves it as long as she is near, and no longer.
func test_one_left_far_from_its_place_is_cleared() -> void:
	var world := await _open()
	var player := world.game.player
	var spot := map_street(world)
	world.load_around(spot.origin)
	player.place(spot.translated(Vector3.UP * 0.3))
	await physics_frames(TICKS * 2)
	var bike := world.bikes.get_children().filter(func(one: Bike) -> bool: return one.driver == null and not one.fallen)[0] as Bike
	player.enter_car(bike)
	await physics_frames(TICKS)
	var far := Transform3D.IDENTITY
	for road in world.atlas.graph.roads.size():
		var there := world.atlas.graph.lane_transform(road, true, 0, world.atlas.graph.roads[road].length * 0.5)
		if there.origin.distance_to(spot.origin) > ParkedBikes.RANGE * 3.0 and there.origin.distance_to(spot.origin) < ParkedBikes.RANGE * 5.0:
			far = there
			break
	world.load_around(far.origin)
	bike.global_transform = far.translated(Vector3.UP * 0.2)
	bike.linear_velocity = Vector3.ZERO
	await physics_frames(TICKS * 2)
	check(is_instance_valid(bike) and player.car == bike, "it was taken away under her")
	player.leave_car()
	await physics_frames(TICKS * 3)
	check(is_instance_valid(bike), "it is gone while she stands beside it")
	world.load_around(spot.origin)
	player.place(spot.translated(Vector3.UP * 0.3))
	await physics_frames(TICKS * 2)
	check(not is_instance_valid(bike), "nobody ever clears it away")


## The middle of a street with several places of theirs.
func map_street(world: PortMaren) -> Transform3D:
	var best := Transform3D.IDENTITY
	var most := 0
	for road in world.atlas.graph.roads.size():
		if not world.atlas.info[road].parking:
			continue
		var line := world.atlas.graph.roads[road].points
		var middle := line[line.size() / 2]
		var near := 0
		for i in world.atlas.parking.size():
			if world.atlas.parking[i].origin.distance_to(middle) < 50.0 and world.bikes.takes(i):
				near += 1
		if near > most:
			most = near
			best = Transform3D(Basis.IDENTITY, middle)
	return best
