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
	var kerb := 0.0  # metres from the centre line to the kerb; 0 where nobody has said: then it lies just beyond the lanes
	var trims := Vector2.ZERO  # metres from either junction to where its kerbs begin to round the corner
	var raised := false  # carried over the ground, or through it: its height is its own, not that of the land

	var _marks := PackedFloat32Array()
	var _marked := -1.0  # the length they were worked out for

	## Metres from the start to each point.
	func marks() -> PackedFloat32Array:
		if _marked != length or _marks.size() != points.size():
			var out := PackedFloat32Array([0.0])
			for i in range(1, points.size()):
				out.append(out[-1] + points[i].distance_to(points[i - 1]))
			_marks = out
			_marked = length
		return _marks

	## Metres from the centre line to the kerb.
	func to_kerb() -> float:
		return kerb if kerb > 0.0 else lanes * lane_width + 0.35

	func copy() -> Road:
		var out := Road.new()
		for field: String in ["a", "b", "points", "lanes", "lane_width", "speed_limit", "district", "length", "kerb", "trims", "raised"]:
			out.set(field, get(field))
		return out

const KERB_CORNER := 3.4  # radius that decides where the kerbs of two roads begin to round the corner between them
const CELL := 128.0  # of the index by which roads are found

var junctions: PackedVector3Array = []
var signalled: Dictionary[int, bool] = {}
var roads: Array[Road] = []
var links: Dictionary[int, PackedInt32Array] = {}  # junction -> road indices
var crossing: Dictionary[int, Array] = {}  # junction -> the TrafficDrivers with the right to cross it now
var asked: Dictionary[int, Node] = {}  # per junction, the bus that has waited so long that it goes next
var raced: Dictionary[int, Dictionary] = {}  # junctions a street race has yet to come through -> the roads of its course

## Stop lines further back than usual, for the sake of trams that turn: (road, 1 if from its a, lane) -> metres.
var setbacks: Dictionary[Vector3i, float] = {}
var railed: Dictionary[int, bool] = {}  # roads with tram rails in them
var shut: Dictionary[int, bool] = {}  # roads nobody may choose to drive now
var barred: Dictionary[int, bool] = {}  # roads no civil driver ever uses, like those of the air base

var _cells: Dictionary[Vector2i, PackedInt32Array] = {}  # roads that pass through each cell
var _indexed := 0  # how many roads the index holds
var _bounds := Rect2i()
var _star: AStar3D  # open roads only
var _star_all: AStar3D
var _star_roads := 0
var _lock := Mutex.new()  # maps are planned on other threads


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
	if road.points.size() < 2:
		return Transform3D.IDENTITY
	var marks := road.marks()
	var i := clampi(marks.bsearch(left), 1, road.points.size() - 1)
	var start := road.points[i - 1]
	var end := road.points[i]
	var heading := (end - start).normalized() * (1.0 if from_a else -1.0)
	var basis := Basis.looking_at(heading, Vector3.UP)
	return Transform3D(basis, start.lerp(end, (left - marks[i - 1]) / maxf(marks[i] - marks[i - 1], 0.001)) + basis.x * road.lane_width * (lane + 0.5))


## Where the kerb between two roads comes furthest into the junction, for somebody who turns right from one into the other. As RoadBuilder draws it.
func kerb_tip(road_id: int, from_a: bool, into: int, into_from_a: bool) -> Vector3:
	var here := roads[road_id]
	var there := roads[into]
	var p := lane_transform(road_id, from_a, 0, here.length - (here.trims.y if from_a else here.trims.x))
	p = p.translated_local(Vector3.RIGHT * (here.to_kerb() - here.lane_width * 0.5))
	var q := lane_transform(into, into_from_a, 0, there.trims.x if into_from_a else there.trims.y)
	q = q.translated_local(Vector3.RIGHT * (there.to_kerb() - there.lane_width * 0.5))
	var on := Vector2(-p.basis.z.x, -p.basis.z.z)
	var off := Vector2(-q.basis.z.x, -q.basis.z.z)
	var between := Vector2(q.origin.x - p.origin.x, q.origin.z - p.origin.z)
	var corner := (p.origin + q.origin) * 0.5
	if absf(on.cross(off)) > 0.06:
		corner = p.origin - p.basis.z * between.cross(off) / on.cross(off)
	return (p.origin + q.origin) * 0.25 + corner * 0.5


## Closes a road to traffic and to the route finder, or opens it again.
func shut_road(id: int, closed: bool) -> void:
	if shut.has(id) == closed:
		return
	if closed:
		shut[id] = true
	else:
		shut.erase(id)
	_star = null


## Keeps civil traffic off a road for good, whatever tide or bridge gates do.
func bar_road(id: int) -> void:
	barred[id] = true
	_star = null


## Whether an ordinary driver may go there.
func is_open(id: int) -> bool:
	return not shut.has(id) and not barred.has(id)


## Shortest route by road length, as junction ids. Empty if there is none. Police and those who flee them go over closed roads too.
func route(from: int, to: int, closed_too := false) -> PackedInt32Array:
	if _star == null or _star_roads != roads.size() or _star.get_point_count() != junctions.size():
		_star = AStar3D.new()
		_star_all = AStar3D.new()
		for i in junctions.size():
			_star.add_point(i, junctions[i])
			_star_all.add_point(i, junctions[i])
		for id in roads.size():
			_star_all.connect_points(roads[id].a, roads[id].b)
			if is_open(id):
				_star.connect_points(roads[id].a, roads[id].b)
		_star_roads = roads.size()
	return PackedInt32Array(Array((_star_all if closed_too else _star).get_id_path(from, to)))


## Roads that may come within a distance of a point, without looking at the rest. Some of them may be a little further off.
func roads_near(at: Vector3, reach: float) -> PackedInt32Array:
	_index()
	var seen := {}
	var from := _cell(at - Vector3(reach, 0, reach))
	var to := _cell(at + Vector3(reach, 0, reach))
	for x in range(maxi(from.x, _bounds.position.x), mini(to.x, _bounds.end.x) + 1):
		for z in range(maxi(from.y, _bounds.position.y), mini(to.y, _bounds.end.y) + 1):
			for id in _cells.get(Vector2i(x, z), PackedInt32Array()):
				seen[id] = true
	var out := PackedInt32Array(seen.keys())
	out.sort()
	return out


static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / CELL), floori(at.z / CELL))


## Takes in the roads added since the last time.
func _index() -> void:
	if _indexed == roads.size():
		return
	_lock.lock()
	for id in range(_indexed, roads.size()):
		var points := roads[id].points
		for i in range(1, points.size()):
			var low := _cell(points[i - 1].min(points[i]))
			var high := _cell(points[i - 1].max(points[i]))
			for x in range(low.x, high.x + 1):
				for z in range(low.y, high.y + 1):
					var key := Vector2i(x, z)
					var list: PackedInt32Array = _cells.get(key, PackedInt32Array())
					if list.is_empty() or list[-1] != id:
						list.append(id)
						_cells[key] = list
			_bounds = Rect2i(low, high - low) if _bounds == Rect2i() and _cells.size() < 3 else _bounds.expand(low).expand(high)
	_indexed = roads.size()
	_lock.unlock()


func nearest_junction(at: Vector3) -> int:
	var best := -1
	var best_distance := INF
	for i in junctions.size():
		var distance := junctions[i].distance_squared_to(at)
		if distance < best_distance:
			best = i
			best_distance = distance
	return best


func route_length(way: PackedInt32Array) -> float:
	var length := 0.0
	for i in range(1, way.size()):
		length += roads[road_joining(way[i - 1], way[i])].length
	return length


## The shortest road between two neighbouring junctions, or -1.
func road_joining(from: int, to: int) -> int:
	var best := -1
	for id in links[from]:
		var road := roads[id]
		if (road.a == to or road.b == to) and road.a != road.b and (best < 0 or road.length < roads[best].length):
			best = id
	return best


## The road closest to a point: its id, how far along it from end a, and the distance away.
func nearest_road(at: Vector3) -> Dictionary:
	var best := {"road": -1, "along": 0.0, "distance": INF}
	if roads.is_empty():
		return best
	var reach := CELL * 0.5
	while true:
		for id in roads_near(at, reach):
			var points := roads[id].points
			var along := 0.0
			for i in range(1, points.size()):
				var near := Geometry3D.get_closest_point_to_segment(at, points[i - 1], points[i])
				var distance := near.distance_to(at)
				if distance < best.distance:
					best = {"road": id, "along": along + points[i - 1].distance_to(near), "distance": distance}
				along += points[i - 1].distance_to(points[i])
		if best.distance <= reach or reach > 40000.0:
			return best
		reach = minf(best.distance, reach * 4.0) if best.road >= 0 else reach * 4.0
	return best
