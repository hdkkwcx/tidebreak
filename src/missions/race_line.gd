class_name RaceLine
extends RefCounted
## The course of a race as one long line, laps and all, with its gates in order. Everybody's place is a distance along it.

const STEP := 5.0
const GATE_EVERY := 230.0  # a long road has gates along it too, or she could cut across country
const RUN_UP := 30.0  # metres of road behind the start line, for the grid

var points := PackedVector3Array()
var along := PackedFloat32Array()  # metres from the start line to each point
var length := 0.0
var lap_length := 0.0
var laps := 1
## {at: Transform3D on the middle of the road, along: float, half: half the width between the marks}. The last one is the finish.
var gates: Array[Dictionary] = []
var start := Transform3D.IDENTITY


## Along the roads through junctions named as in WorldMap.names. A circuit names its first junction again at the end, and
## starts and ends on the road between the last two.
static func by_road(map: WorldMap, names: Array, rounds := 1) -> RaceLine:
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


## From buoy to buoy over the sea. Each is x, z.
static func by_sea(buoys: Array, rounds := 1, half := 11.0) -> RaceLine:
	var line := RaceLine.new()
	line.laps = rounds
	var stops: Array[Vector2] = []
	for lap in rounds:
		for buoy: Vector2 in buoys:
			stops.append(buoy)
	stops.append(buoys[0])
	for i in stops.size() - 1:
		var a := Vector3(stops[i].x, 0, stops[i].y)
		var b := Vector3(stops[i + 1].x, 0, stops[i + 1].y)
		var parts := maxi(roundi(a.distance_to(b) / STEP), 1)
		for k in parts:
			line.points.append(a.lerp(b, float(k) / parts))
		if i > 0:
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
	var half: float = map.info[piece.road].half_width + 0.7
	var inset := minf(7.0, road.length * 0.3)
	var from := maxf(piece.from, inset if gate_first else 0.0)
	var to := minf(piece.to, road.length - inset) if not is_last else piece.to as float
	if gate_first and not points.is_empty():
		_round_corner(graph, piece, graph.lane_transform(piece.road, piece.forward, 0, from))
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


## A curve through the junction, near its middle: a straight line would cut across the corner house.
func _round_corner(graph: RoadGraph, piece: Dictionary, next: Transform3D) -> void:
	var road := graph.roads[piece.road]
	var middle := graph.junctions[road.a if piece.forward else road.b]
	var from := points[-1]
	var into := (points[-1] - points[-2]).normalized() if points.size() > 1 else -next.basis.z
	var side := road.lane_width * 0.5
	var bend := middle + into.cross(Vector3.UP).normalized() * side + next.basis.x * side
	for i in range(1, 5):
		var t := i / 5.0
		points.append(from.lerp(bend, t).lerp(bend.lerp(next.origin, t), t))


func _gate(graph: RoadGraph, piece: Dictionary, at: float, half: float) -> void:
	var lane := graph.lane_transform(piece.road, piece.forward, 0, at)
	var middle := lane.origin - lane.basis.x * graph.roads[piece.road].lane_width * 0.5
	gates.append({"at": middle, "basis": lane.basis, "index": points.size() - 1, "half": half})


func _finish() -> void:
	along.resize(points.size())
	along[0] = 0.0
	for i in range(1, points.size()):
		along[i] = along[i - 1] + points[i - 1].distance_to(points[i])
	length = along[-1]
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
