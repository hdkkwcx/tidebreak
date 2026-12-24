extends TestCase
## Saltmarsh: the tide comes in over the causeways and goes out again, and nowhere else.

const SAVE := "user://marsh_test.save"

var _world: PortMaren


func _start(hour: float) -> PortMaren:
	PortMaren.alone = false
	_world = PortMaren.new()
	_world.game.director.save_path = SAVE
	_world.game.profile.finished.append(Story.ORDER[-1])
	add_child(_world)
	PortMaren.alone = true
	_world.day.hours_per_second = 0.0
	_world.day.hour = hour
	_world.game.population.process_mode = Node.PROCESS_MODE_DISABLED
	var middle := SkelmarMap.at(Vector2(-60, 890))
	_world.load_around(Vector3(middle.x, 0, middle.y))
	return _world


func _end() -> void:
	_world.queue_free()
	await physics_frames(3)
	check(Sea.tide == 0.0, "the tide outlived its world")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


## The middle of the first causeway, where it lies lowest.
func _low_place() -> Transform3D:
	var map := _world.skelmar.map
	var r := map.road_between("X6", "X1")
	return map.graph.lane_transform(r, true, 0, map.graph.roads[r].length * 0.5)


func _count(node: Node) -> Causeways:
	for child in node.get_children():
		if child is Causeways:
			return child
	return null


func test_the_tide_reaches_the_marsh_only() -> void:
	Sea.tide = 1.3
	check(Sea.level(0, 0) == 0.0 and Sea.level(200, 640) == 0.0, "Port Maren's harbour rose")
	var gone := SkelmarMap.at(Vector2(-650, 200))
	check(Sea.level(gone.x, gone.y) == 0.0, "the canal rose in the city")
	var marsh := SkelmarMap.at(Vector2(100, 1000))
	check(absf(Sea.level(marsh.x, marsh.y) - 1.3) < 0.01, "the marsh stands at %.2f" % Sea.level(marsh.x, marsh.y))
	Sea.tide = 0.0
	for hour: float in [0.0, 3.0, 7.7, 13.0, 19.9]:
		for up: bool in [true, false]:
			var at := Causeways.passes(0.4, up, hour)
			check(absf(Causeways.level(at) - 0.4) < 0.01, "the water stands at %.2f at %.1f" % [Causeways.level(at), at])
			check((Causeways.level(at + 0.1) > Causeways.level(at)) == up, "wrong way at %.1f" % at)
			check(Causeways.level(hour) <= 0.4 or not up or fposmod(at - hour, 24.0) > 4.0, "too soon after %.1f" % hour)


func test_causeways_close_before_they_flood() -> void:
	var world := await _start(10.4)
	await physics_frames(70)
	var ways := _count(world)
	var low := _low_place()
	check(Sea.tide < -1.2, "low water stands at %.2f" % Sea.tide)
	check(not ways.closed and world.game.graph.shut.is_empty(), "closed at low water")
	check(low.origin.y > 0.5 and low.origin.y < 0.8, "the causeway lies at %.2f" % low.origin.y)
	check(Sea.depth(low.origin.x, low.origin.z) == 0.0, "a wet road at low water")
	world.day.hour = 13.0
	var shut_at := -1.0
	while world.day.hour < 16.4:
		world.day.hour += 0.1
		ways._wait = 0.0
		await physics_frames(3)
		if ways.closed and shut_at < 0.0:
			shut_at = world.day.hour
			check(Sea.depth(low.origin.x, low.origin.z) == 0.0, "closed only when the road was wet")
			check(world.game.graph.shut.size() == Saltmarsh.CAUSEWAYS.size(), "%d roads closed" % world.game.graph.shut.size())
	check(shut_at > 13.0, "never closed")
	check(Sea.depth(low.origin.x, low.origin.z) > 0.5, "only %.2f m of water at high tide" % Sea.depth(low.origin.x, low.origin.z))
	var shore := SkelmarMap.at(Vector2(130, 1120))
	check(Sea.depth(shore.x, shore.y) == 0.0, "the shore road floods as well")
	for site in world.skelmar.map.sites:
		if site.kind == &"stilts":
			check(site.front.origin.y + Saltmarsh.DECK > Tide.RANGE + 1.0, "the houses of %s get wet" % site.id)
	await _end()


func test_she_swims_where_the_sea_has_come_in() -> void:
	var world := await _start(16.4)
	var map := world.skelmar.map
	var spot := Vector3.ZERO
	for i in 4000:  # a creek near the first causeway
		var p := SkelmarMap.at(Vector2(-250.0 + (i % 80) * 6.0, 900.0 + (i / 80) * 4.0))
		if map.height(p.x, p.y) < -0.9 and map.height(p.x + 3.0, p.y) < -0.7 and map.height(p.x - 3.0, p.y) < -0.7 and not map.is_built(p.x, p.y, 4.0):
			spot = Vector3(p.x, 0.4, p.y)
			break
	check(spot != Vector3.ZERO, "no creek found")
	world.load_around(spot)
	world.game.player.place(Transform3D(Basis.IDENTITY, spot))
	await physics_frames(240)
	var player := world.game.player
	check(player.swimming, "she does not swim in %.1f m of water" % Sea.depth(spot.x, spot.z))
	check(absf(player.global_position.y - (Sea.tide - Sea.FLOAT_DEPTH)) < 0.3, "she floats at %.2f under a sea at %.2f" % [player.global_position.y, Sea.tide])
	world.day.hour = 22.4
	await physics_frames(240)
	check(not player.swimming or Sea.depth(player.global_position.x, player.global_position.z) > 1.0, "she swims in the mud")
	await _end()


func test_every_causeway_dips_and_the_shore_road_does_not() -> void:
	var map := SkelmarMap.plan(7)
	for way in Saltmarsh.CAUSEWAYS:
		var road := map.graph.roads[map.road_between(way[0], way[1])]
		var lowest := INF
		for p in road.points:
			lowest = minf(lowest, p.y)
		check(lowest > 0.5 and lowest < 0.75, "%s to %s lies at %.2f" % [way[0], way[1], lowest])
	for way: Array in [["X1", "X2"], ["X2", "X3"], ["X3", "X4"]]:
		for p in map.graph.roads[map.road_between(way[0], way[1])].points:
			check(p.y > Tide.RANGE + 0.3, "the shore road lies at %.2f" % p.y)
