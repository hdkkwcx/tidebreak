class_name RoadGraph
extends RefCounted
## Junctions joined by roads. Traffic, police, missions and the map all read this.

class Road:
	var a: int
	var b: int
	var points: PackedVector3Array  # centre line from junction a to junction b
	var lanes := 1  # in each direction
	var lane_width := 3.4
	var speed_limit := 13.9  # m/s
	var district: StringName
	var length := 0.0

var junctions: PackedVector3Array = []
var signalled: Dictionary[int, bool] = {}
var roads: Array[Road] = []
var links: Dictionary[int, PackedInt32Array] = {}  # junction -> road indices


func add_junction(at: Vector3, signals := false) -> int:
	junctions.append(at)
	var id := junctions.size() - 1
	links[id] = PackedInt32Array()
	signalled[id] = signals
	return id


func add_road(road: Road) -> int:
	road.length = 0.0
	for i in range(1, road.points.size()):
		road.length += road.points[i - 1].distance_to(road.points[i])
	roads.append(road)
	var id := roads.size() - 1
	for end: int in [road.a, road.b]:
		var list := links[end]
		list.append(id)
		links[end] = list
	return id


## Point and heading on a lane, driving on the right. Lane 0 is nearest the centre line.
func lane_transform(road_id: int, from_a: bool, lane: int, distance: float) -> Transform3D:
	var road := roads[road_id]
	var left := clampf(distance if from_a else road.length - distance, 0.0, road.length)
	for i in range(1, road.points.size()):
		var start := road.points[i - 1]
		var end := road.points[i]
		var span := start.distance_to(end)
		if left <= span or i == road.points.size() - 1:
			var heading := (end - start).normalized() * (1.0 if from_a else -1.0)
			var basis := Basis.looking_at(heading, Vector3.UP)
			return Transform3D(basis, start.lerp(end, left / maxf(span, 0.001)) + basis.x * road.lane_width * (lane + 0.5))
		left -= span
	return Transform3D.IDENTITY


## Shortest route by road length, as junction ids. Empty if there is none.
func route(from: int, to: int) -> PackedInt32Array:
	var star := AStar3D.new()
	for i in junctions.size():
		star.add_point(i, junctions[i])
	for road in roads:
		star.connect_points(road.a, road.b)
	return PackedInt32Array(Array(star.get_id_path(from, to)))


func nearest_junction(at: Vector3) -> int:
	var best := -1
	var best_distance := INF
	for i in junctions.size():
		var distance := junctions[i].distance_squared_to(at)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best
