extends BusCase
## The way of Port Maren's bus, its stops and its hours, all of it worked out from the plan of the town.

static var _map: WorldMap


func _plan() -> WorldMap:
	if _map == null:
		_map = WorldMap.create(7)
	return _map


func test_the_ring_is_whole_and_fits_a_long_bus() -> void:
	var map := _plan()
	var line := map.buses
	check(line != null and line.stops.size() == 12 and line.legs.size() == BusLine.WAY.size(), "no line, or not all of it")
	var builder := RoadBuilder.new(map)
	var wheels := 0
	var where := PackedFloat32Array()
	var most := 0.0
	var tightest := INF
	var steepest := 0.0
	var before := line.pose(-0.5)
	for i in int(line.track.length / 0.5):
		var at := line.pose(i * 0.5)
		check(at.origin.distance_to(before.origin) < 1.0, "a jump at %.0f m" % (i * 0.5))
		var turn := absf(at.basis.z.signed_angle_to(before.basis.z, Vector3.UP))
		tightest = minf(tightest, 0.5 / maxf(turn, 0.0001))
		steepest = maxf(steepest, absf(at.basis.z.y))
		before = at
		for x: float in [-1.22, 1.22]:
			for z: float in [-2.45, 2.35]:
				if not builder.is_tarmac(at * Vector3(x, 0, z), 0.0):
					wheels += 1
					where.append(i * 0.5)
		for x: float in [-1.25, 1.25]:
			for z: float in [-5.0, 5.0]:
				if not builder.is_tarmac(at * Vector3(x, 0, z), 0.0):
					var over := 0.1
					while over < 1.0 and not builder.is_tarmac(at * Vector3(x - signf(x) * over, 0, z), 0.0):
						over += 0.1
					most = maxf(most, over)
	# What its front wheels have to turn for that, against what they can.
	var angle := atan(BusLine.BASE / tightest)
	print("     %.0f m, tightest %.1f m, wheels at %.0f degrees, steepest %.0f%%, corners %.1f m over the kerb" % [line.track.length, tightest, rad_to_deg(angle), steepest * 100.0, most])
	check(angle < CarSpec.named(&"city_bus").max_steer * 0.85, "it cannot turn that tightly: %.1f m" % tightest)
	check(wheels == 0, "%d times a wheel on the pavement, at %s" % [wheels, where])
	check(most < 0.35, "a corner hangs %.1f m over the kerb" % most)
	check(steepest < 0.12, "a street of %.0f%%" % (steepest * 100.0))


func test_it_keeps_to_its_own_half_between_the_corners() -> void:
	var line := _plan().buses
	for i in line.legs.size():
		var leg := line.legs[i]
		var from := line.starts[i] + BusLine.EASE + 4.0
		var length := fposmod(line.gates[i].enter - BusLine.EASE - from, line.track.length)
		if length > line.track.length * 0.5:
			continue
		var on := 0.0
		while on < length:
			var at := line.pose(from + on)
			var near := _plan().graph.nearest_road(at.origin)
			check(near.road == leg.road, "it leaves its street at %.0f m" % (from + on))
			var left: float = near.distance - BusLine.HALF_WIDE if near.road == leg.road else 1.0
			check(left > -0.05, "%.1f m over the middle line at %.0f m" % [-left, from + on])
			on += 4.0


func test_the_plan_only_looks() -> void:
	var map := _plan()
	var before := _print_of(map)
	BusLine.on(map)
	check(before == _print_of(map), "laying the line has moved something in the town")


func _print_of(map: WorldMap) -> String:
	var tool: GDScript = load("res://src/tools/plan_print.gd")
	return tool.fingerprint(map)


func test_the_stops_are_where_a_bus_can_stand() -> void:
	var map := _plan()
	var line := map.buses
	var builder := RoadBuilder.new(map)
	for i in line.stops.size():
		var stop := line.stops[i]
		var gap := fposmod(line.stops[(i + 1) % line.stops.size()].halt - stop.halt, line.track.length)
		check(gap > 100.0 and gap < 450.0, "%.0f m from %s to the next" % [gap, stop.name])
		var at := line.pose(stop.halt)
		for z in BusLine.DOORS:
			check(not builder.is_tarmac(at * Vector3(BusLine.HALF_WIDE + 0.45, 0, z), 0.0), "%s: no kerb by the door" % stop.name)
			check(builder.is_tarmac(at * Vector3(BusLine.HALF_WIDE - 0.05, 0, z), 0.0), "%s: it stands on the pavement" % stop.name)
		for ahead: float in [stop.flag, stop.shelter, stop.bench]:
			if not is_nan(ahead):
				check(not builder.is_tarmac(stop.spot(ahead, 0.62), 0.0), "%s: something of it stands in the road" % stop.name)
		for one in BusStops.waiting(stop):
			for z in BusLine.DOORS:
				check(absf(float(one[0]) + z) > 0.6 or float(one[1]) > 1.6, "%s: somebody waits right before a door" % stop.name)


func test_the_timetable() -> void:
	var line := _plan().buses
	check(BusLine.service(8.0) == 6 and BusLine.service(17.0) == 6 and BusLine.service(12.0) == 4 and BusLine.service(3.0) == 1, "not the right number of buses")
	check(line.round > 450.0 and line.round < 720.0, "a round of %.0f s" % line.round)
	var before := line.along(0.0)
	var gone := 0.0
	for second in range(1, int(line.round)):
		var now := line.along(second)
		var step := fposmod(now - before, line.track.length)
		check(step < BusLine.FASTEST + 0.5, "%.0f m in the %dth second" % [step, second])
		gone += step
		before = now
		if step > 1.0:
			check(absf(wrapf(line.seconds_at(now) - second, -line.round * 0.5, line.round * 0.5)) < 1.0, "the place and the time do not agree at %d s" % second)
	check(absf(gone - line.track.length) < 30.0, "it makes %.0f of %.0f m in a round" % [gone, line.track.length])


## A car that waits at a junction leaves the bus room to turn.
func test_cars_wait_clear_of_a_turning_bus() -> void:
	var map := _plan()
	var line := map.buses
	for i in line.gates.size():
		var gate := line.gates[i]
		if absf(gate.turn) < 0.45:
			continue
		for road in map.graph.links[gate.junction]:
			var facts := map.graph.roads[road]
			for lane in facts.lanes:
				if road == line.legs[i].road and lane == facts.lanes - 1:
					continue
				var forward := facts.b == gate.junction
				var back: float = line.setbacks.get(Vector3i(road, int(forward), lane), 0.0)
				check(back < facts.length * 0.4, "cars wait %.1f m back at %s" % [back, gate.name])
				var car := TramLines._outline(map.graph.lane_transform(road, forward, lane, facts.length - TrafficDriver.INSET - 2.5 - back), 0.9, -2.3, 2.3)
				var at := gate.enter
				while at < gate.enter + fposmod(gate.leave - gate.enter, line.track.length) + 8.0:
					if not Geometry2D.intersect_polygons(car, line.outline(at)).is_empty():
						check(false, "it would touch a car that waits at %s" % gate.name)
						break
					at += 1.0


func test_only_the_driver_is_reached_from_the_left() -> void:
	var spec := CarSpec.named(&"city_bus")
	check(spec.get_in.x < -1.25 and spec.get_in.z < -2.5, "the door to the wheel is at %v" % spec.get_in)
	check(CarSpec.named(&"school_bus").get_in == Vector3.ZERO and CarSpec.named(&"saloon").get_in == Vector3.ZERO, "others have changed")
