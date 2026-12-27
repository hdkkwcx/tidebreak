class_name Course
extends RefCounted
## A course along the roads to a waypoint or an objective. Call `advance` as the traveller moves; it plots again when they leave it.

signal arrived

const OFF_COURSE := 45.0
const REPLOT_EVERY := 1.5  # seconds, at the soonest
const ARRIVAL := 16.0

var graph: RoadGraph
var target := Vector3.INF
var tint := UiStyle.BUFF
var points: PackedVector3Array = []
var travelled := 0.0  # metres along `points`
var length := 0.0
var plotted := 0  # goes up with each new plot, so drawings know when to rebuild

var _given: PackedVector3Array = []  # a way laid down by a race, in place of the shortest by road
var _since := INF


func is_set() -> bool:
	return target.is_finite()


func set_target(at: Vector3, from: Vector3) -> void:
	_given = PackedVector3Array()
	target = at
	plot(from)


## A way that is already known.
func follow(way: PackedVector3Array) -> void:
	_given = way
	target = way[-1]
	plot(way[0])


func clear() -> void:
	target = Vector3.INF
	points.clear()
	length = 0.0
	travelled = 0.0
	plotted += 1


## Metres still to go.
func left() -> float:
	return maxf(length - travelled, 0.0)


func plot(from: Vector3) -> void:
	points = PackedVector3Array() if not is_set() else route_points(graph, from, target) if _given.is_empty() else _given
	length = 0.0
	for i in range(1, points.size()):
		length += _flat(points[i - 1], points[i])
	travelled = 0.0
	plotted += 1
	_since = 0.0


func advance(delta: float, here: Vector3) -> void:
	if not is_set():
		return
	_since += delta
	if _given.is_empty() and _flat(here, target) < ARRIVAL:
		clear()
		arrived.emit()
		return
	var nearest := INF
	var gone := 0.0
	var best := travelled
	for i in range(1, points.size()):
		var span := _flat(points[i - 1], points[i])
		var on := Geometry3D.get_closest_point_to_segment(Vector3(here.x, 0, here.z), Vector3(points[i - 1].x, 0, points[i - 1].z), Vector3(points[i].x, 0, points[i].z))
		var away := _flat(on, here)
		if away < nearest - 0.01:
			nearest = away
			best = gone + _flat(points[i - 1], on)
		gone += span
	if nearest > OFF_COURSE and _since > REPLOT_EVERY:
		plot(here)
	else:
		travelled = best


## Points from one place to another: to the nearest road, along roads by the shortest way, and off again at the end.
static func route_points(graph: RoadGraph, from: Vector3, to: Vector3) -> PackedVector3Array:
	var direct := PackedVector3Array([from, to])
	if graph == null or graph.roads.is_empty():
		return direct
	var start := nearest_on_road(graph, from)
	var end := nearest_on_road(graph, to)
	var middle := PackedVector3Array()
	if start.road == end.road:
		middle = _slice(graph.roads[start.road].points, start.along, end.along)
	else:
		var beyond := graph.barred.has(start.road) or graph.barred.has(end.road)  # only the garrison's roads lead to or from its base
		var least := INF
		var a := graph.roads[start.road]
		var b := graph.roads[end.road]
		for first: int in [a.a, a.b]:
			for last: int in [b.a, b.b]:
				var way := graph.route(first, last, beyond)
				if way.is_empty():
					continue
				var line := _slice(a.points, start.along, 0.0 if first == a.a else INF)
				for i in range(1, way.size()):
					line.append_array(_between(graph, way[i - 1], way[i]))
				line.append_array(_slice(b.points, 0.0 if last == b.a else INF, end.along))
				var total := 0.0
				for i in range(1, line.size()):
					total += _flat(line[i - 1], line[i])
				if total < least:
					least = total
					middle = line
		if middle.is_empty():
			return direct
	var out := PackedVector3Array([from])
	out.append_array(middle)
	out.append(to)
	return out


## Nearest road and how far along it, by plan distance: {road, along, at, away}.
static func nearest_on_road(graph: RoadGraph, at: Vector3) -> Dictionary:
	var best := {"road": -1, "along": 0.0, "at": at, "away": INF}
	var flat := Vector2(at.x, at.z)
	var reach := maxf(graph.nearest_road(at).distance + 40.0, 200.0)  # what is nearest in plan is never much further than what is nearest
	var near := graph.roads_near(at, reach)
	var levels := false  # height only matters where one road passes over another
	for r in near:
		levels = levels or graph.roads[r].raised
	for r in near:
		var line := graph.roads[r].points
		var gone := 0.0
		for i in range(1, line.size()):
			var a := Vector2(line[i - 1].x, line[i - 1].z)
			var b := Vector2(line[i].x, line[i].z)
			var on := Geometry2D.get_closest_point_to_segment(flat, a, b)
			var away := on.distance_to(flat)
			if levels:  # not the bridge overhead, for someone in the street below it
				away += maxf(absf(lerpf(line[i - 1].y, line[i].y, a.distance_to(on) / maxf(a.distance_to(b), 0.001)) - at.y) - 2.5, 0.0) * 4.0
			if away < best.away:
				var share := a.distance_to(on) / maxf(a.distance_to(b), 0.001)
				best = {"road": r, "along": gone + a.distance_to(on), "at": line[i - 1].lerp(line[i], share), "away": away}
			gone += a.distance_to(b)
	return best


## The part of a line between two distances along it, in that order.
static func _slice(line: PackedVector3Array, from: float, to: float) -> PackedVector3Array:
	var low := minf(from, to)
	var high := maxf(from, to)
	var out := PackedVector3Array()
	var gone := 0.0
	for i in range(1, line.size()):
		var span := maxf(_flat(line[i - 1], line[i]), 0.0001)
		if gone + span >= low and gone <= high:
			var a := line[i - 1].lerp(line[i], clampf((low - gone) / span, 0.0, 1.0))
			if out.is_empty() or out[-1].distance_to(a) > 0.01:
				out.append(a)
			out.append(line[i - 1].lerp(line[i], clampf((high - gone) / span, 0.0, 1.0)))
		gone += span
	if from > to:
		out.reverse()
	return out


static func _between(graph: RoadGraph, a: int, b: int) -> PackedVector3Array:
	var best: RoadGraph.Road
	for id in graph.links[a]:
		var road := graph.roads[id]
		if (road.a == b or road.b == b) and (best == null or road.length < best.length):
			best = road
	if best == null:
		return PackedVector3Array()
	var line := best.points.duplicate()
	if best.a != a:
		line.reverse()
	return line


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
