extends TestCase
## The city plan: same seed same city, everything connected, nothing too steep, ground meets the roads.

static var _map: WorldMap


func _world() -> WorldMap:
	if _map == null:
		_map = WorldMap.create(7)
	return _map


func test_same_seed_same_city() -> void:
	var map := _world()
	var again := WorldMap.create(7)
	var other := WorldMap.create(8)
	var differs := 0.0
	for i in 400:
		var x := -1000.0 + (i % 20) * 105.0
		var z := -1000.0 + (i / 20) * 105.0
		check(map.height(x, z) == again.height(x, z), "height differs at %d, %d" % [x, z])
		differs = maxf(differs, absf(map.height(x, z) - other.height(x, z)))
	check(differs > 1.0, "another seed gives the same ground")
	check(map.graph.junctions == again.graph.junctions, "junctions differ")
	check(map.places == again.places, "places differ")
	check(map.parking == again.parking, "parking differs")
	check(map.footpaths == again.footpaths, "footpaths differ")
	check(map.lots.size() == again.lots.size(), "lots differ")
	for i in mini(map.lots.size(), again.lots.size()):
		if map.lots[i].transform != again.lots[i].transform or map.lots[i].floors != again.lots[i].floors:
			check(false, "lot %d differs" % i)
			break


func test_every_junction_can_be_reached() -> void:
	var graph := _world().graph
	for i in graph.junctions.size():
		check(i == 0 or graph.route(0, i).size() > 1, "junction %d is cut off" % i)
		check(graph.links[i].size() >= 2, "junction %d is a dead end" % i)


func test_roads_are_gentle_and_inside_the_island() -> void:
	var map := _world()
	var steepest := 0.0
	var total := 0.0
	for road in map.graph.roads:
		total += road.length
		for i in range(1, road.points.size()):
			var a := road.points[i - 1]
			var b := road.points[i]
			var run := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
			steepest = maxf(steepest, absf(a.y - b.y) / run)
			check(maxf(absf(b.x), absf(b.z)) < 985.0, "road leaves the island at %s" % b)
			check(b.y > 2.0, "road under water at %s" % b)
	check(steepest <= 0.12, "steepest grade %.3f" % steepest)
	print("     %d junctions, %d roads, %.1f km, steepest %.1f%%, %d lots" % [map.graph.junctions.size(), map.graph.roads.size(),
			total / 1000.0, steepest * 100.0, map.lots.size()])


func test_roads_only_meet_at_junctions() -> void:
	var graph := _world().graph
	for r in graph.roads.size():
		for s in range(r + 1, graph.roads.size()):
			var one := graph.roads[r]
			var two := graph.roads[s]
			var shared := one.a in [two.a, two.b] or one.b in [two.a, two.b]
			for i in range(1, one.points.size()):
				var a := Vector2(one.points[i - 1].x, one.points[i - 1].z)
				var b := Vector2(one.points[i].x, one.points[i].z)
				for j in range(1, two.points.size()):
					var c := Vector2(two.points[j - 1].x, two.points[j - 1].z)
					if absf(c.x - a.x) + absf(c.y - a.y) > 14.0:
						continue
					var d := Vector2(two.points[j].x, two.points[j].z)
					var hit: Variant = Geometry2D.segment_intersects_segment(a, b, c, d)
					if hit != null and not (shared and _near_end(graph, one, hit)):
						check(false, "roads %d and %d cross at %s" % [r, s, hit])


func _near_end(graph: RoadGraph, road: RoadGraph.Road, at: Vector2) -> bool:
	for j: int in [road.a, road.b]:
		if Vector2(graph.junctions[j].x, graph.junctions[j].z).distance_to(at) < 1.0:
			return true
	return false


func test_ground_meets_the_roads() -> void:
	var map := _world()
	var worst := 0.0
	for r in map.graph.roads.size():
		var road := map.graph.roads[r]
		for i in range(1, road.points.size() - 1):
			var side := (road.points[i + 1] - road.points[i - 1]).cross(Vector3.UP).normalized()
			for across: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var p := road.points[i] + side * across * map.info[r].half_width
				worst = maxf(worst, absf(map.height(p.x, p.z) - road.points[i].y))
	check(worst < 0.35, "ground and road differ by %.2f m" % worst)
	print("     largest gap between ground and road %.3f m" % worst)


func test_required_places_are_beside_roads() -> void:
	var map := _world()
	for place: StringName in [&"boatyard", &"safehouse", &"police_station", &"hospital", &"garage", &"gun_shop", &"clothes_shop",
			&"ferry_terminal", &"cable_car_base", &"cable_car_top", &"power_station", &"lighthouse"]:
		check(map.places.has(place), "missing " + place)
		if not map.places.has(place):
			continue
		var at := map.places[place].origin
		check(absf(map.road_clearance(at.x, at.z)) < 6.0, "%s is %.1f m from a road" % [place, map.road_clearance(at.x, at.z)])
		check(absf(at.y - map.height(at.x, at.z)) < 0.5, "%s floats %.2f m" % [place, at.y - map.height(at.x, at.z)])


## LotPlan looks at twelve points of a plot, so a road can slip between them under a large one. This looks every two metres.
func test_no_plot_lies_over_a_road() -> void:
	var maps: Dictionary[String, WorldMap] = {"Port Maren": _world(), "Skelmar": SkelmarMap.plan(7)}
	for island: String in maps:
		var map := maps[island]
		for lot in map.lots:
			if lot.place == &"power_station":
				continue  # built round the road through its yard: see test_power_station
			var worst := INF
			var across := maxi(ceili((lot.width - 2.0) / 2.0), 1)
			var back := maxi(ceili((lot.depth - 2.0) / 2.0), 1)
			for i in across + 1:
				for j in back + 1:
					var p := lot.transform * Vector3(lerpf(1.0 - lot.width * 0.5, lot.width * 0.5 - 1.0, float(i) / across), 0, lerpf(1.0, lot.depth - 1.0, float(j) / back))
					worst = minf(worst, map.road_clearance(p.x, p.z))
			check(worst > -1.0, "%s: plot %d (%s %s) at (%.0f, %.0f) lies %.1f m over a road" % [island, lot.id, lot.style, lot.place, lot.transform.origin.x, lot.transform.origin.z, -worst])


func test_all_districts_exist() -> void:
	var map := _world()
	var seen := {}
	for road in map.graph.roads:
		seen[road.district] = true
	for lot in map.lots:
		check(lot.district in WorldMap.DISTRICTS, "unknown district " + lot.district)
	for district in WorldMap.DISTRICTS:
		check(seen.has(district), "no road in " + district)
	check(map.parking.size() > 200, "only %d parking spots" % map.parking.size())
	check(map.footpaths.size() > 100, "only %d footpaths" % map.footpaths.size())
