extends TestCase
## The port of Tarrowmouth: its ground, water and roads, and that the rest of Skelmar stayed where it was when the port was added.

static var _map: SkelmarMap


func _plan() -> SkelmarMap:
	if _map == null:
		_map = SkelmarMap.plan(7)
	return _map


## Sums of every house and every older road, taken from the island as it was before the port.
func test_nothing_else_of_skelmar_moved() -> void:
	var map := _plan()
	check(map.lots.size() == 2835, "%d houses" % map.lots.size())
	var places := 0.0
	var order := 0.0
	for i in map.lots.size():
		var at := map.lots[i].transform.origin
		places += at.x + at.y + at.z
		order += (at.x - at.z) * (i % 97)
	check(absf(places - 11245678.72) < 2.0, "the houses add up to %.2f" % places)
	check(absf(order - 536650247.56) < 60.0, "the houses in their order add up to %.2f" % order)
	check(map.parking.size() == 3923, "%d parking places" % map.parking.size())
	check(map.port_road == 210, "the port's roads begin at %d" % map.port_road)
	var roads := 0.0
	for r in map.port_road:
		for p in map.graph.roads[r].points:
			roads += p.x - p.z + p.y * 10.0
	check(absf(roads - 53277385.72) < 10.0, "the old roads add up to %.2f" % roads)


func test_its_ground_is_level_and_its_basins_are_deep() -> void:
	var map := _plan()
	for pad in Tarrow.PADS:
		for ix in 7:
			for iz in 7:
				var p := pad.grow(-4.5)
				var at := SkelmarMap.at(p.position + p.size * Vector2(ix, iz) / 6.0)
				check(absf(map.height(at.x, at.y) - Tarrow.LEVEL) < 0.35, "%s lies at %.2f m" % [SkelmarMap.local(at.x, at.y), map.height(at.x, at.y)])
	for name: StringName in Tarrow.QUAYS:
		for i in 5:
			var at := Tarrow.quay(name, Tarrow.quay_length(name) * (0.1 + 0.2 * i), -16.0).origin
			if name != &"prospect" and name != &"mole_end":  # those two look out to sea
				check(map.height(at.x, at.z) < -9.0, "only %.1f m of water at %s" % [-map.height(at.x, at.z), name])


## From the open sea past the light, and up each basin.
func test_ships_find_deep_water_all_the_way_in() -> void:
	var map := _plan()
	for way: Array in [[Vector2(-1010, 2300), Vector2(-1010, 1880)], [Vector2(-1010, 1880), Vector2(-1400, 1880)], [Vector2(-1320, 1880), Vector2(-1320, 1380)], [Vector2(-920, 1880), Vector2(-920, 1380)],
			[Vector2(-1400, 1970), Vector2(-1780, 1970)]]:
		for i in 41:
			var p := SkelmarMap.at((way[0] as Vector2).lerp(way[1], i / 40.0))
			check(map.height(p.x, p.y) < -9.0, "%.1f m of water at %s" % [-map.height(p.x, p.y), SkelmarMap.local(p.x, p.y)])


func test_its_roads_join_the_island() -> void:
	var map := _plan()
	var ends := {}
	for r in range(map.port_road, map.graph.roads.size() - 2):
		ends[map.graph.roads[r].a] = true
		ends[map.graph.roads[r].b] = true
	check(ends.size() >= Tarrow.SPOTS.size(), "only %d junctions" % ends.size())
	for j: int in ends:
		check(j == 0 or not map.graph.route(0, j).is_empty(), "no road from the town to junction %d" % j)


func test_plots_keep_clear_of_roads_water_and_each_other() -> void:
	var map := _plan()
	var found: Array[Rect2] = []
	for row in TarrowSites.TABLE:
		var site: WorldMap.Site
		for one in map.sites:
			if one.id == row[0]:
				site = one
		check(site != null, "%s was not planned" % row[0])
		if site == null:
			continue
		var rect := Rect2(Vector2.INF, Vector2.ZERO)
		for corner: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(-0.5, 1), Vector2(0.5, 1)]:
			var at := site.front * Vector3(corner.x * site.width, 0, corner.y * site.depth)
			var p := SkelmarMap.local(at.x, at.z)
			rect = Rect2(p, Vector2.ZERO) if not rect.position.is_finite() else rect.expand(p)
			check(Tarrow.off(p) <= 0.0, "%s reaches into the water at %s" % [site.id, p])
			check(map.road_clearance(at.x, at.z) > 0.0, "%s stands on a road at %s" % [site.id, p])
		for other in found:
			check(not rect.grow(-0.1).intersects(other), "%s overlaps another plot" % site.id)
		found.append(rect)


func test_whoever_falls_in_gets_out_again() -> void:
	for name: StringName in Tarrow.QUAYS:
		check(TarrowQuays.is_climbable(Tarrow.quay(name, 8.0, -Tarrow.FACE - 1.0).origin), "no way up at %s" % name)
	check(not TarrowQuays.is_climbable(SkelmarMap.MIDDLE.x * Vector3.RIGHT), "a ladder in the middle of the town")


func test_the_timetable_keeps_its_ships_apart_from_the_sea() -> void:
	for ship: StringName in TarrowTimes.SHIPS:
		var seen := {}
		var before: Array = TarrowTimes.state(ship, 7, 0.0)
		for i in range(1, 7 * 24 * 20):
			var now: Array = TarrowTimes.state(ship, 7 + i / 480, (i % 480) / 20.0)
			seen[now[0]] = true
			if now[0] != before[0]:
				var fits: bool = [before[0], now[0]] in [[&"away", &"arriving"], [&"arriving", &"berthed"], [&"berthed", &"leaving"], [&"leaving", &"away"], [&"leaving", &"arriving"]]
				check(fits, "%s goes from %s to %s" % [ship, before[0], now[0]])
			before = now
		check(seen.size() == 4, "%s is only ever %s" % [ship, seen.keys()])
