class_name RaceLine
extends RefCounted
## The course of a race as one long line, laps and all, with its gates in order. Everybody's place is a distance along it.

const STEP := 5.0
const GATE_EVERY := 230.0  # a long road has gates along it too, or she could cut across country
const RUN_UP := 30.0  # metres of road behind the start line, for the grid
const WIDEST := 15.0  # radius of a turn from one road into another, where there is room, see `eased`
const ASIDE := 12.0  # metres before and after such a turn over which the line leaves its lane
const THROUGH := 20.0  # metres from the middle of a junction within which it runs through it: 14 on the widest bend, 30 where it starts beside one
const TURN := 16.0  # metres before a corner off the roads at which the line begins to bend

var points := PackedVector3Array()
var along := PackedFloat32Array()  # metres from the start line to each point
var length := 0.0
var lap_length := 0.0
var laps := 1
## {at: Transform3D on the middle of the road, along: float, half: half the width between the marks}. The last one is the finish.
var gates: Array[Dictionary] = []
var start := Transform3D.IDENTITY
var roads: Dictionary[int, bool] = {}  # those it runs along
## The way that leads up to the start line, backwards from it. Empty where that is simply the road behind the line.
var run_up := PackedVector3Array()
var _width := 0.0  # of the road driven last, from its middle to the edge of its lanes
var corners: Array[Dictionary] = []  # {at, index, half}: junctions it turns at


## Along the roads through junctions named as in WorldMap.names. A circuit names its first junction again at the end, and
## starts and ends on the road between the last two.
static func by_road(map: WorldMap, names: Array, rounds := 1, wide := 9.0) -> RaceLine:
	if names.any(func(name: Variant) -> bool: return name is Vector3):
		return _over_land(map, names, rounds, wide)
	var line := RaceLine.new()
	var graph := map.graph
	var circuit: bool = names[0] == names[-1]
	line.laps = rounds
	var legs: Array[Dictionary] = []  # road, forward, from and to in metres from the end driven from
	for i in range(1, names.size()):
		var a: int = map.names[names[i - 1]]
		var id := graph.road_joining(a, map.names[names[i]])
		assert(id >= 0, "No road from %s to %s" % [names[i - 1], names[i]])
		legs.append({"road": id, "forward": graph.roads[id].a == a, "from": 0.0, "to": graph.roads[id].length})
	var last := legs[-1]
	var spots: Array[Dictionary] = []  # driven in this order: leg pieces
	if circuit:
		var cut: float = last.to * 0.5
		spots.append({"road": last.road, "forward": last.forward, "from": cut, "to": last.to})
		for lap in rounds:
			spots.append_array(legs.slice(0, -1))
			spots.append(last if lap < rounds - 1 else {"road": last.road, "forward": last.forward, "from": 0.0, "to": cut})
	else:
		spots = legs
		spots[0].from = minf(RUN_UP, spots[0].to * 0.5)
		spots[-1].to = maxf(spots[-1].to - 35.0, spots[-1].to * 0.6)
	for i in spots.size():
		line._drive(map, spots[i], i > 0, i == spots.size() - 1)
	line._finish()
	line.lap_length = line.length / rounds
	var first := graph.lane_transform(spots[0].road, spots[0].forward, 0, spots[0].from)
	line.start = Transform3D(first.basis, first.origin - first.basis.x * graph.roads[spots[0].road].lane_width * 0.5)
	return line


## A course that leaves the roads in places. Vector3s are points off them, with y = 0 for the height of the ground there; a road before or
## after such a stretch is left or joined where it comes nearest. `wide`: metres from the middle to the marks out there.
## A circuit names its first point again at the end; any other course that begins off the roads starts RUN_UP metres past its first point.
static func _over_land(map: WorldMap, route: Array, rounds: int, wide: float) -> RaceLine:
	var line := RaceLine.new()
	var graph := map.graph
	line.laps = rounds
	var stops := route.duplicate()
	for lap in rounds - 1:
		stops.append_array(route.slice(1))
	var i := 0
	while i < stops.size() - 1:
		if stops[i] is Vector3:
			var loose := PackedVector3Array()
			while i < stops.size() and stops[i] is Vector3:
				var p: Vector3 = stops[i]
				loose.append(p if p.y > 0.0 else Vector3(p.x, map.height(p.x, p.z), p.z))
				i += 1
			if i < stops.size():  # on towards the junction, but the corner there belongs to the road
				var turn := graph.junctions[map.names[stops[i]]]
				loose.append(turn - (turn - loose[-1]).normalized() * minf(TURN, turn.distance_to(loose[-1]) * 0.4))
			line._cross_land(loose, wide, i >= stops.size())
			continue
		if stops[i + 1] is Vector3:
			i += 1
			continue
		var from: int = map.names[stops[i]]
		var id := graph.road_joining(from, map.names[stops[i + 1]])
		assert(id >= 0, "No road from %s to %s" % [stops[i], stops[i + 1]])
		var piece := {"road": id, "forward": graph.roads[id].a == from, "from": 0.0, "to": graph.roads[id].length, "joins": i > 0 and stops[i - 1] is Vector3}
		if piece.joins:
			piece.from = _along(graph, piece, stops[i - 1]) + TURN
		if i + 2 < stops.size() and stops[i + 2] is Vector3:
			piece.to = _along(graph, piece, stops[i + 2]) - TURN
		var is_last := i + 2 >= stops.size()
		if is_last:
			piece.to = maxf(piece.to - 35.0, piece.to * 0.6)
		line._drive(map, piece, i > 0, is_last)
		i += 1
	if route[0] is Vector3 and not (route[-1] is Vector3 and route[0] == route[-1]):
		line._set_off()
	line._finish()
	line.lap_length = line.length / rounds
	line.start = Transform3D(Basis.looking_at((line.points[1] - line.points[0]) * Vector3(1, 0, 1), Vector3.UP), line.points[0])
	if line.run_up.is_empty():  # a circuit: the end of the lap leads up to it
		for back in 12:
			line.run_up.append(line.at(line.length - back * STEP).origin)
	return line


## Metres along a road, the way it is driven, to where it comes nearest to a place.
static func _along(graph: RoadGraph, piece: Dictionary, to: Vector3) -> float:
	var road := graph.roads[piece.road]
	var marks := road.marks()
	var least := INF
	var best := 0.0
	for i in range(1, road.points.size()):
		var near := Geometry3D.get_closest_point_to_segment(to, road.points[i - 1], road.points[i])
		if near.distance_to(to) < least:
			least = near.distance_to(to)
			best = marks[i - 1] + road.points[i - 1].distance_to(near)
	return best if piece.forward else road.length - best


## Straight from point to point, with its corners cut.
func _cross_land(loose: PackedVector3Array, wide: float, is_last: bool) -> void:
	var next_gate := 8.0 if not points.is_empty() else GATE_EVERY
	var gone := 0.0
	for i in range(1, loose.size()):
		var way := (loose[i] - loose[i - 1]).normalized()
		var bends_in := i > 1 and way.angle_to(loose[i - 1] - loose[i - 2]) > 0.02
		var bends_out := i + 1 < loose.size() and way.angle_to(loose[i + 1] - loose[i]) > 0.02
		var room := loose[i].distance_to(loose[i - 1])
		var from := loose[i - 1] + way * (minf(TURN, room * 0.3) if bends_in else 0.0)
		var to := loose[i] - way * (minf(TURN, room * 0.3) if bends_out else 0.0)
		if i == 1 and not points.is_empty() or bends_in:
			_bend_to(from, way)
		elif points.is_empty():
			points.append(from)
		var parts := maxi(roundi(from.distance_to(to) / STEP), 1)
		for k in range(1, parts + 1):
			points.append(from.lerp(to, float(k) / parts))
			gone += from.distance_to(to) / parts
			if gone >= next_gate and not (is_last and i == loose.size() - 1 and to.distance_to(points[-1]) < GATE_EVERY * 0.4):
				_loose_gate(way, wide)
				next_gate = gone + GATE_EVERY
	if is_last:
		_loose_gate(loose[-1] - loose[-2], wide)


func _loose_gate(way: Vector3, wide: float) -> void:
	gates.append({"at": points[-1], "basis": Basis.looking_at(way * Vector3(1, 0, 1), Vector3.UP), "index": points.size() - 1, "half": wide})


## A curve from where the line ends now to a point ahead, which it reaches going `way`.
func _bend_to(to: Vector3, way: Vector3) -> void:
	var from := points[-1]
	var into := points[-1] - points[-2]
	var meet: Variant = Geometry2D.line_intersects_line(Vector2(from.x, from.z), Vector2(into.x, into.z), Vector2(to.x, to.z), Vector2(way.x, way.z))
	var bend := (from + to) * 0.5
	if meet != null:
		var p := Vector3(meet.x, bend.y, meet.y)
		if (p - from).dot(into) > 0.0 and (to - p).dot(way) > 0.0:
			bend = p
	var parts := maxi(ceili((from.distance_to(bend) + bend.distance_to(to)) / STEP), 3)
	for i in range(1, parts + 1):
		var t := float(i) / parts
		points.append(from.lerp(bend, t).lerp(bend.lerp(to, t), t))


## Moves the start RUN_UP metres on, and keeps what lies before it for the grid.
func _set_off() -> void:
	var gone := 0.0
	var first := 0
	while gone < RUN_UP:
		first += 1
		gone += points[first].distance_to(points[first - 1])
	run_up = points.slice(0, first + 1)
	run_up.reverse()
	points = points.slice(first)
	for mark in gates + corners:
		mark.index -= first


## The same course as a driver would choose it: wide arcs round the corners instead of lanes that meet at a point, even steps, and no
## small steps aside where roads of different width join, for which drivers would brake as for a bend.
func eased() -> RaceLine:
	var before := length
	var wide := PackedVector3Array()
	var i := 0
	for c in corners.size():
		var arc := _arc(c)
		if arc.is_empty():
			continue
		while along[i] < arc.from:
			wide.append(points[i])
			i += 1
		wide.append_array(arc.points)
		while along[i] < arc.to:
			i += 1
	wide.append_array(points.slice(i))
	points = wide
	_measure()
	var parts := maxi(roundi(length / STEP), 1)
	var even := PackedVector3Array()
	for k in parts + 1:
		even.append(at(length * k / parts).origin)
	var gives := PackedFloat32Array()
	for k in parts + 1:
		var into := even[k] - even[maxi(k - 3, 0)]
		var out := even[mini(k + 3, parts)] - even[k]
		gives.append(smoothstep(0.7, 0.3, absf(Vector2(into.x, into.z).angle_to(Vector2(out.x, out.z)))))
	for time in 3:
		var old := even.duplicate()
		for k in range(1, parts):
			even[k] = old[k].lerp((old[k - 1] + old[k + 1]) * 0.5, 0.5 * gives[k])
	points = even
	_measure()
	var last := 0
	for gate in gates:  # the same marks, found again on the new line
		var close := INF
		var guess: float = gate.along * length / before
		for k in range(last + 1, parts + 1):
			if along[k] > guess + 40.0:
				break
			var away := points[k].distance_to(gate.at.origin)
			if away < close and along[k] > guess - 60.0:
				close = away
				gate.index = k
		last = gate.index
		gate.basis = gate.at.basis
		gate.at = gate.at.origin
	gates[-1].index = parts
	_finish()
	lap_length = length / laps
	return self


## The widest turn through a junction that stays on the tarmac, and the stretch of the line it takes the place of. Empty for a slight bend.
func _arc(which: int) -> Dictionary:
	var corner := corners[which]
	var middle: Vector3 = corner.at
	var here: float = along[corner.index]
	var into := ((corner.into as Vector3) * Vector3(1, 0, 1)).normalized()
	var out := ((corner.out as Vector3) * Vector3(1, 0, 1)).normalized()
	var turn := into.signed_angle_to(out, Vector3.UP)
	if absf(turn) < 0.7:
		return {}
	var before := (here - along[corners[which - 1].index]) * 0.5 if which > 0 else here
	var after := (along[corners[which + 1].index] - here) * 0.5 if which + 1 < corners.size() else length - here
	var half := maxf((PI - absf(turn)) * 0.5, 0.2)
	var radius := minf(maxf(corner.half - 0.3, 2.8) / (1.0 - sin(half)), WIDEST)
	var reach := radius / tan(half)
	if reach > minf(before, after) - 2.0:
		reach = minf(before, after) - 2.0
		radius = reach * tan(half)
	var from := middle - into * reach
	var centre := middle + (out - into).normalized() * radius / sin(half)
	var made := PackedVector3Array()
	var parts := maxi(ceili(radius * absf(turn) / 4.0), 3)
	for i in parts + 1:
		made.append(centre + (from - centre).rotated(Vector3.UP, turn * i / parts))
		made[-1].y = middle.y
	return {"points": made, "from": here - minf(reach + ASIDE, before), "to": here + minf(reach + ASIDE, after)}


## A place some metres before the start line, where there is a run-up of its own.
func behind(back: float) -> Transform3D:
	for i in range(1, run_up.size()):
		var span := run_up[i].distance_to(run_up[i - 1])
		if back <= span or i == run_up.size() - 1:
			return Transform3D(Basis.looking_at((run_up[i - 1] - run_up[i]) * Vector3(1, 0, 1), Vector3.UP), run_up[i - 1] + (run_up[i] - run_up[i - 1]).normalized() * back)
		back -= span
	return start


## From buoy to buoy over the water, each x and z. A Vector3 among them only bends the line and has no marks. `open`: it does not come back.
static func by_sea(buoys: Array, rounds := 1, half := 11.0, open := false) -> RaceLine:
	var line := RaceLine.new()
	line.laps = rounds
	var stops: Array[Vector2] = []
	var bends: Dictionary[int, bool] = {}
	for lap in rounds:
		for buoy: Variant in buoys:
			if buoy is Vector3:
				bends[stops.size()] = true
			stops.append(Vector2(buoy.x, buoy.z) if buoy is Vector3 else buoy)
	if not open:
		stops.append(stops[0])
	for i in stops.size() - 1:
		var a := Vector3(stops[i].x, 0, stops[i].y)
		var b := Vector3(stops[i + 1].x, 0, stops[i + 1].y)
		var parts := maxi(roundi(a.distance_to(b) / STEP), 1)
		for k in parts:
			line.points.append(a.lerp(b, float(k) / parts))
		if i > 0 and not bends.has(i):
			line.gates.append({"at": a, "index": line.points.size() - parts, "half": half})
	line.points.append(Vector3(stops[-1].x, 0, stops[-1].y))
	line.gates.append({"at": line.points[-1], "index": line.points.size() - 1, "half": half})
	line._finish()
	line.lap_length = line.length / rounds
	line.start = Transform3D(Basis.looking_at(line.points[1] - line.points[0], Vector3.UP), line.points[0])
	return line


func _drive(map: WorldMap, piece: Dictionary, gate_first: bool, is_last: bool) -> void:
	var graph := map.graph
	var road := graph.roads[piece.road]
	roads[piece.road] = true
	var half: float = map.info[piece.road].half_width + 0.7
	var inset := minf(7.0, road.length * 0.3)
	var from := maxf(piece.from, inset if gate_first else 0.0)
	var to := minf(piece.to, road.length - inset) if not is_last else piece.to as float
	if gate_first and not points.is_empty():
		var lane := graph.lane_transform(piece.road, piece.forward, 0, from)
		if piece.get("joins", false):
			_bend_to(lane.origin, -lane.basis.z)
		else:
			_round_corner(graph, piece, lane)
	var parts := maxi(roundi((to - from) / STEP), 1)
	var gate_at := from + 8.0 if gate_first else INF  # just round the corner, facing down the new road
	var next_gate := minf(gate_at, from + GATE_EVERY)
	for i in parts + 1:
		var at := lerpf(from, to, float(i) / parts)
		points.append(graph.lane_transform(piece.road, piece.forward, 0, at).origin)
		if at >= next_gate and to - at > (GATE_EVERY * 0.4 if at > gate_at + 1.0 else -1.0):
			_gate(graph, piece, at, half)
			next_gate = at + GATE_EVERY
	if is_last:
		_gate(graph, piece, to, half)
	_width = road.lane_width * road.lanes


## A curve through the junction, near its middle: a straight line would cut across the corner house.
func _round_corner(graph: RoadGraph, piece: Dictionary, next: Transform3D) -> void:
	var road := graph.roads[piece.road]
	var middle := graph.junctions[road.a if piece.forward else road.b]
	var from := points[-1]
	var into := (points[-1] - points[-2]).normalized() if points.size() > 1 else -next.basis.z
	var side := road.lane_width * 0.5
	var bend := middle + into.cross(Vector3.UP).normalized() * side + next.basis.x * side
	corners.append({"at": middle, "into": into, "out": -next.basis.z, "index": points.size() + 1, "half": minf(_width, road.lane_width * road.lanes)})
	for i in range(1, 5):
		var t := i / 5.0
		points.append(from.lerp(bend, t).lerp(bend.lerp(next.origin, t), t))


func _gate(graph: RoadGraph, piece: Dictionary, at: float, half: float) -> void:
	var lane := graph.lane_transform(piece.road, piece.forward, 0, at)
	var middle := lane.origin - lane.basis.x * graph.roads[piece.road].lane_width * 0.5
	gates.append({"at": middle, "basis": lane.basis, "index": points.size() - 1, "half": half})


func _measure() -> void:
	along.resize(points.size())
	along[0] = 0.0
	for i in range(1, points.size()):
		along[i] = along[i - 1] + points[i - 1].distance_to(points[i])
	length = along[-1]


func _finish() -> void:
	_measure()
	for gate in gates:
		gate.along = along[gate.index]
		var basis: Basis = gate.get("basis", Basis.IDENTITY)
		if not gate.has("basis"):
			var a := points[maxi(gate.index - 2, 0)]
			var b := points[mini(gate.index + 2, points.size() - 1)]
			basis = Basis.looking_at((b - a) * Vector3(1, 0, 1), Vector3.UP)
		gate.at = Transform3D(basis, gate.at)


## The spot a distance along the line.
func at(metres: float) -> Transform3D:
	var i := clampi(along.bsearch(metres), 1, points.size() - 1)
	var span := along[i] - along[i - 1]
	var spot := points[i - 1].lerp(points[i], clampf((metres - along[i - 1]) / maxf(span, 0.01), 0.0, 1.0))
	var way := (points[i] - points[i - 1]) * Vector3(1, 0, 1)
	return Transform3D(Basis.looking_at(way if way.length() > 0.01 else Vector3.FORWARD, Vector3.UP), spot)


## The junctions it runs through -> how far along it does so for the last time.
func passes(graph: RoadGraph) -> Dictionary[int, float]:
	var out: Dictionary[int, float] = {}
	for road in roads:
		for junction: int in [graph.roads[road].a, graph.roads[road].b]:
			var middle := graph.junctions[junction] * Vector3(1, 0, 1)
			for i in range(points.size() - 1, 0, -1):
				if out.has(junction):
					break
				var near := Geometry3D.get_closest_point_to_segment(middle, points[i - 1] * Vector3(1, 0, 1), points[i] * Vector3(1, 0, 1))
				if near.distance_to(middle) < THROUGH:
					out[junction] = along[i]
	return out


## How far along someone is, looking only near where they last were: a course may cross itself, and laps repeat.
func find(where: Vector3, last: float) -> float:
	var best := last
	var least := INF
	for i in range(clampi(along.bsearch(last - 12.0), 1, points.size() - 1), points.size()):
		if along[i - 1] > last + 45.0:
			break
		var near := Geometry3D.get_closest_point_to_segment(where, points[i - 1], points[i])
		var apart := near.distance_squared_to(where)
		if apart < least:
			least = apart
			best = along[i - 1] + points[i - 1].distance_to(near)
	return best
