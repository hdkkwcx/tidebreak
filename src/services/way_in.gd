class_name WayIn
extends RefCounted
## Where a car can stop near a place, and a drive to there that starts out of sight. Cars from the garage, ambulances and fire engines use it.

const SHARPEST := 2.3  # radians; no driver takes a tighter turn
const STEP := 10.0  # metres between the places looked at along a road


## Both lanes of the roads near a place, nearest first: {road, from_a, along, at}. `past` moves the stop so many metres on.
static func stops(graph: RoadGraph, here: Vector3, reach: float, past := 0.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if graph == null:
		return out
	for id in graph.roads_near(here, reach):
		var road := graph.roads[id]
		if road.length < TrafficDriver.INSET * 3.0 or road.points[0].distance_to(here) - road.length > reach:
			continue
		var along := 0.0
		var best := INF
		var best_along := 0.0
		for i in range(1, road.points.size()):
			var near := Geometry3D.get_closest_point_to_segment(here, road.points[i - 1], road.points[i])
			if near.distance_to(here) < best:
				best = near.distance_to(here)
				best_along = along + road.points[i - 1].distance_to(near)
			along += road.points[i - 1].distance_to(road.points[i])
		if best > reach:
			continue
		for from_a: bool in [true, false]:
			var spot := clampf((best_along if from_a else road.length - best_along) + past, TrafficDriver.INSET + 2.0, road.length - TrafficDriver.INSET - 4.0)
			out.append({"road": id, "from_a": from_a, "along": spot, "at": graph.lane_transform(id, from_a, road.lanes - 1, spot).origin})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.distance_squared_to(here) < b.at.distance_squared_to(here))
	return out


## A drive to a stop: {start, first, lane, along, legs, road, stop_at, stop}, or empty. Searches backwards from the stop, so that no
## driver ever has to turn round in the road. `hidden` says whether a car may appear at a place, `solid` whether the ground is loaded
## there: whoever drives over an edge of it falls out of the world. `avoid` names a road to keep off.
static func search(graph: RoadGraph, stop: Dictionary, lengths: Vector2, hidden: Callable, solid: Callable, avoid := -1) -> Dictionary:
	# Each entry is a road to be driven whole, but for the first, and the metres from its far end to the stop.
	var open: Array[Dictionary] = [{"road": stop.road, "from_a": stop.from_a, "end": stop.along, "after": 0.0, "legs": [] as Array[Dictionary]}]
	var seen := {}
	while not open.is_empty():
		var next: Dictionary = open.pop_front()
		var key := Vector2i(next.road, int(next.from_a))
		if seen.has(key):
			continue
		seen[key] = true
		var road := graph.roads[next.road]
		var edge := _edge(graph, next, solid)
		var along: float = next.end - maxf(lengths.x - next.after, 0.0)
		while along >= edge and along >= TrafficDriver.INSET and next.after + next.end - along <= lengths.y:
			var lane := road.lanes - 1
			var start := graph.lane_transform(next.road, next.from_a, lane, along)
			if hidden.call(start.origin):
				return {"start": start.translated(Vector3.UP * 0.3), "first": {"road": next.road, "from_a": next.from_a}, "lane": lane, "along": along,
					"legs": next.legs, "road": stop.road, "stop_at": stop.along, "stop": stop.at}
			along -= STEP
		var driven: float = next.after + next.end
		if driven > lengths.y or edge > 0.0:
			continue
		var junction := road.a if next.from_a else road.b
		var into := -graph.lane_transform(next.road, next.from_a, 0, TrafficDriver.INSET).basis.z
		for id in graph.links[junction]:
			var other := graph.roads[id]
			if id == next.road or id == avoid or other.a == other.b or other.length < TrafficDriver.INSET * 3.0:
				continue
			var from_a := other.b == junction
			var way_out := -graph.lane_transform(id, from_a, 0, other.length - TrafficDriver.INSET).basis.z
			if way_out.angle_to(into) > SHARPEST:
				continue
			var legs: Array[Dictionary] = [{"road": next.road, "from_a": next.from_a}]
			legs.append_array(next.legs)
			open.append({"road": id, "from_a": from_a, "end": other.length - TrafficDriver.INSET, "after": driven + TrafficDriver.INSET, "legs": legs})
		open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.after < b.after)
	return {}


## How far back from the end of a stretch the ground is there, in metres along its road: 0 if it is there all the way.
static func _edge(graph: RoadGraph, stretch: Dictionary, solid: Callable) -> float:
	var lane := graph.roads[stretch.road].lanes - 1
	var along: float = stretch.end
	while along > 0.0:
		if not solid.call(graph.lane_transform(stretch.road, stretch.from_a, lane, along).origin):
			return along + STEP
		along -= STEP
	return 0.0


## How far to the right of its lane a car of this width stands when it is drawn in to the kerb.
static func to_kerb(road: RoadGraph.Road, half_width: float, wide: float) -> float:
	return maxf(half_width - 0.35 - wide * 0.5 - road.lane_width * (road.lanes - 0.5), 0.0)


## Whether no other car stands on a stretch that begins `ahead` of a place and ends `behind` it.
static func is_free(car: Car, spot: Transform3D, ahead: float, behind: float) -> bool:
	for node in car.get_tree().get_nodes_in_group("vehicles"):
		var other := node as Car
		if other == car:
			continue
		var local := spot.affine_inverse() * other.global_position
		if absf(local.x) < 1.9 and absf(local.y) < 3.0 and local.z > -ahead and local.z < behind:
			return false
	return true
