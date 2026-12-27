class_name LotPlan
extends RefCounted
## Divides the street fronts into building lots, reserves ground for the required places, and adds steps,
## footpaths and parking.

class Plot:
	var centre: Vector2
	var x: Vector2
	var half: Vector2

const BUCKET := 48.0

## width range, depth range, setback range, gap range, floors range
const SHAPES := {
	&"terrace": [8.0, 13.0, 9.5, 12.5, 0.0, 0.6, 0.0, 1.2, 2, 4],
	&"quay_house": [13.0, 22.0, 13.0, 17.0, 0.0, 0.5, 0.0, 3.0, 2, 4],
	&"warehouse": [20.0, 34.0, 17.0, 24.0, 1.0, 4.0, 3.0, 9.0, 1, 2],
	&"block": [20.0, 34.0, 18.0, 24.0, 0.0, 1.0, 0.0, 5.0, 4, 8],
	&"tower": [26.0, 36.0, 24.0, 26.0, 1.5, 4.0, 4.0, 9.0, 11, 19],
	&"shed": [24.0, 44.0, 18.0, 28.0, 4.0, 9.0, 8.0, 20.0, 1, 1],
	&"villa": [13.0, 20.0, 10.0, 14.0, 5.0, 10.0, 7.0, 17.0, 1, 2],
}

var _map: WorldMap
var _random := RandomNumberGenerator.new()
var _taken: Dictionary[Vector2i, Array] = {}


func _init(map: WorldMap) -> void:
	_map = map
	_random.seed = hash([map.seed, "lots"])


func build() -> void:
	_steps()
	_required_places()
	_clear_square()
	for r in _map.graph.roads.size():
		for side: float in [1.0, -1.0]:
			_front(r, side)
	_late_places()
	_paths_and_parking()
	# The map keeps this plan for is_built; holding the map in return would keep both alive for ever.
	_map = null


func _required_places() -> void:
	_building(&"police_station", "1:40", "1:58", 0.42, &"civic", 34, 24, 4)
	_building(&"hospital", "3:58", "3:78", 0.5, &"civic", 44, 26, 6)
	_building(&"clothes_shop", "1:22", "1:40", 0.4, &"block", 22, 18, 4)
	_building(&"safehouse", "2:-34", "2:-10", 0.6, &"terrace", 11, 11, 3)
	_building(&"garage", "1:-62", "A4", 0.5, &"warehouse", 24, 17, 1)
	_building(&"gun_shop", "1:-62", "1:-44", 0.5, &"terrace", 12, 11, 3)
	_building(&"boatyard", "0:-86", "0:-58", 0.45, &"warehouse", 34, 18, 2)
	_building(&"cable_car_base", "1:-20", "1:4", 0.5, &"landmark", 18, 24, 1)
	_building(&"cable_car_top", "K2", "K1", 0.12, &"landmark", 18, 20, 1)
	_building(&"power_station", "A3", "A5", 0.62, &"landmark", 92, 74, 1)
	_building(&"ferry_terminal", "0:18", "0:44", 0.5, &"landmark", 46, 40, 1)
	_building(&"lighthouse", "L1", "0:98", 0.12, &"landmark", 26, 30, 1)


## Which place, the kind of house, and near where. Their rooms are laid out for the very houses this finds.
const LATE := [
	[&"bar", &"quay_house", Vector2(350, 624)],  # on the east avenue, looking over the water at the cranes
	[&"noodles", &"quay_house", Vector2(154, 270)],  # up from the ferry
	[&"arcade", &"block", Vector2(233, 260)],
	[&"barber", &"terrace", Vector2(-101, 164)],  # by the safehouse
	[&"vesper", &"block", Vector2(244, 287)],
	[&"penrose", &"quay_house", Vector2(273, 363)],
	[&"dovecote", &"quay_house", Vector2(165, 283)],  # up from the ferry, for those who have just arrived
	[&"flat", &"terrace", Vector2(-87, 78)],  # above the town
	[&"cottage", &"villa", Vector2(465, 761)],  # its windows look at the lighthouse
	[&"laundry", &"terrace", Vector2(-189, 337)],
	[&"cab_office", &"warehouse", Vector2(313, 448)],
	[&"fire_house", &"shed", Vector2(-354, 406)],  # where the Ashworks begin
	[&"car_dealer", &"warehouse", Vector2(232, 354)],  # its windows look at the ferry
	[&"cinema", &"block", Vector2(209, 248)],
	[&"vinyl", &"terrace", Vector2(-28, 135)],
	[&"books", &"quay_house", Vector2(-92, 319)],
	[&"basalt", &"block", Vector2(255, 274)],
]


## Places that move into a house already standing, so that the rest of the town stays as it was.
func _late_places() -> void:
	for late: Array in LATE:
		var best: WorldMap.Lot
		for lot in _map.lots:
			if lot.style == late[1] and lot.place == &"" and (best == null or _away(lot, late[2]) < _away(best, late[2])):
				best = lot
		if best:
			best.place = late[0]
			_map.places[late[0]] = best.transform


static func _away(lot: WorldMap.Lot, from: Vector2) -> float:
	return Vector2(lot.transform.origin.x, lot.transform.origin.z).distance_to(from)


## Tries both sides of the road and slides along it until the lot fits.
func _building(place: StringName, a: String, b: String, along: float, style: StringName, width: float, depth: float, floors: int) -> void:
	var r := _map.road_between(a, b)
	var sides: Array[float] = [1.0, -1.0]
	if place == &"ferry_terminal":
		# The only place that stands over water, on the bay side of the quay.
		var toward_bay := _map.frontage(r, 1.0, 40.0).origin
		if WorldMap.bearing(Vector2(toward_bay.x, toward_bay.z)).x > StreetPlan.RINGS[0]:
			sides = [-1.0]
		_add(r, _map.frontage(r, sides[0], _map.graph.roads[r].length * along), width, depth, floors, style, place)
		return
	for slide: float in [0.0, 0.1, -0.1, 0.2, -0.2, 0.3, -0.3]:
		for side in sides:
			var front := _map.frontage(r, side, _map.graph.roads[r].length * clampf(along + slide, 0.05, 0.95))
			if _fits(front, width, depth, style == &"landmark"):
				_add(r, front, width, depth, floors, style, place)
				if style == &"landmark":
					_map.level_area(front, width, depth)
				return
	push_error("No room for " + place)


func _clear_square() -> void:
	# Exchange Square: open ground inside the two middle rings.
	var middle := WorldMap.polar(464.0, 68.0)
	var out := (middle - WorldMap.BAY).normalized()
	_reserve(middle, out.orthogonal(), Vector2(58, 50))
	var level := 0.0
	for i in 16:
		var p := middle + Vector2.from_angle(TAU * i / 16.0) * 58.0
		level += _map.height(p.x, p.y) / 16.0
	_map.level_area(Transform3D(Basis.IDENTITY, Vector3(middle.x, level + WorldMap.PAVEMENT_RISE, middle.y - 27.0)), 54.0, 54.0)
	# The container yard behind the quay cranes.
	_reserve(Vector2(-210, 800), Vector2.RIGHT, Vector2(17, 72))


func _front(r: int, side: float) -> void:
	var road := _map.graph.roads[r]
	var facts := _map.info[r]
	var middle := road.points[road.points.size() / 2]
	if facts.kind == &"avenue" and WorldMap.bearing(Vector2(middle.x, middle.z)).x < 330.0:
		var seaward := _map.frontage(r, side, road.length * 0.5).origin
		if WorldMap.bearing(Vector2(seaward.x, seaward.z)).x < 300.0:
			return
	var at := facts.trims[0] + 3.5
	var end := road.length - facts.trims[1] - 3.5
	while at < end - 7.0:
		var point := road.points[clampi(int(at / road.length * road.points.size()), 0, road.points.size() - 1)]
		var style := _style(_map.district_at(point), facts.kind, Vector2(point.x, point.z))
		if style.is_empty():
			at += 20.0
			continue
		var shape := _shape_of(style)
		var width := minf(_random.randf_range(shape[0], shape[1]), end - at)
		var depth := _random.randf_range(shape[2], shape[3])
		if width < shape[0] * 0.8:
			at += 4.0
			continue
		var placed := false
		for attempt in 3:
			var front := _map.frontage(r, side, at + width * 0.5)
			front.origin += front.basis.z * _random.randf_range(shape[4], shape[5])
			if _fits(front, width, depth):
				_add(r, front, width, depth, _random.randi_range(shape[8], shape[9]), style, &"")
				placed = true
				break
			width = maxf(width * 0.85, shape[0] * 0.8)
			depth *= 0.88
		at += width + _random.randf_range(shape[6], shape[7]) if placed else 3.0


## [width range, depth range, setback range, gap range, floors range]
func _shape_of(style: StringName) -> Array:
	return SHAPES[style]


func _style(district: StringName, kind: StringName, at: Vector2) -> StringName:
	var roll := _random.randf()
	match district:
		&"harbour":
			return &"warehouse" if kind == &"haul" or roll < 0.25 else &"quay_house"
		&"terraces":
			return &"" if kind == &"coast" else &"terrace"
		&"exchange":
			var polar := WorldMap.bearing(at)
			if kind == &"coast":
				return &"villa" if roll < 0.3 else &""
			if polar.x > 745.0 or polar.y > 100.0:
				return &"villa" if roll < 0.5 else &""
			return &"tower" if polar.x < 600.0 and polar.y > 34.0 and polar.y < 84.0 and roll < 0.4 else &"block"
		&"ashworks":
			return &"" if kind == &"coast" or roll < 0.12 else (&"shed" if roll < 0.75 or kind != &"lane" else &"warehouse")
	if at.y > -480.0 or absf(at.x) > 640.0:
		return &"villa" if roll < 0.12 else &""
	return &"villa" if kind == &"lane" or roll < 0.35 else &""


func _fits(front: Transform3D, width: float, depth: float, landmark := false) -> bool:
	var x := Vector2(front.basis.x.x, front.basis.x.z)
	var out := Vector2(front.basis.z.x, front.basis.z.z)
	var origin := Vector2(front.origin.x, front.origin.z)
	var low := INF
	var high := -INF
	for along: float in [-0.5, -0.17, 0.17, 0.5]:
		for back: float in [0.0, 0.5, 1.0]:
			var p := origin + x * width * along + out * depth * back
			if _map.road_clearance(p.x, p.y) < (-0.7 if back == 0.0 else 1.0):
				return false
			var coast := _map.coast_distance(p)
			if minf(coast.x, coast.y) < (3.0 if landmark else 9.0):
				return false
			var h := _map.height(p.x, p.y)
			low = minf(low, h)
			high = maxf(high, h)
	if not landmark and high - front.origin.y > 4.5 or not landmark and front.origin.y - low > 7.0:
		return false
	return not _overlaps(_plot(origin + out * depth * 0.5, x, Vector2(width, depth) * 0.5 - Vector2(0.05, 0.05)))


func _add(r: int, front: Transform3D, width: float, depth: float, floors: int, style: StringName, place: StringName) -> void:
	var lot := WorldMap.Lot.new()
	lot.transform = front
	lot.width = width
	lot.depth = depth
	lot.floors = floors
	lot.style = style
	lot.district = _map.district_at(front.origin)
	lot.road = r
	lot.id = _map.lots.size()
	lot.place = place
	lot.footing = front.origin.y
	for along: float in [-0.5, 0.0, 0.5]:
		for back: float in [0.0, 0.5, 1.0]:
			var p := front * Vector3(width * along, 0, depth * back)
			lot.footing = minf(lot.footing, _map.height(p.x, p.z))
	_map.lots.append(lot)
	if not place.is_empty():
		_map.places[place] = front
	_reserve(Vector2(front.origin.x, front.origin.z) + Vector2(front.basis.z.x, front.basis.z.z) * depth * 0.5,
			Vector2(front.basis.x.x, front.basis.x.z), Vector2(width, depth) * 0.5)


func _steps() -> void:
	# Four long stairs run straight up through the terraces, crossing every street on the way.
	for degrees: float in [-52.5, -27.0, -4.0, 15.0]:
		for ring in 5:
			var line := PackedVector3Array()
			for end in 2:
				var radius: float = StreetPlan.RINGS[ring + end] + (1.0 if end == 0 else -1.0) * _corridor(ring + end, degrees)
				var p := WorldMap.polar(radius, degrees)
				line.append(Vector3(p.x, _map.height(p.x, p.y) + WorldMap.PAVEMENT_RISE, p.y))
			var middle := (line[0] + line[1]) * 0.5
			if _map.road_clearance(middle.x, middle.z) < 4.0:
				continue
			_map.level_strip(line[0] - Vector3.UP * 0.3, line[1] - Vector3.UP * 0.3, 2.6)
			_map.stairs.append(line)
			_map.footpaths.append(line)
			var run := Vector2(line[1].x - line[0].x, line[1].z - line[0].z)
			_reserve(Vector2(middle.x, middle.z), run.normalized().orthogonal(), Vector2(2.1, run.length() * 0.5))


## Half the width of the ring street at a bearing, pavement included.
func _corridor(ring: int, degrees: float) -> float:
	var at := WorldMap.polar(StreetPlan.RINGS[ring], degrees)
	var best := INF
	var width := 0.0
	for r in _map.graph.roads.size():
		for p in _map.graph.roads[r].points:
			var d := Vector2(p.x, p.z).distance_squared_to(at)
			if d < best:
				best = d
				width = _map.info[r].reach()
	return width


func _paths_and_parking() -> void:
	for r in _map.graph.roads.size():
		var road := _map.graph.roads[r]
		var facts := _map.info[r]
		for side: float in [1.0, -1.0]:
			if facts.pavement > 0.0:
				var line := PackedVector3Array()
				var from := facts.trims[0]
				var to := road.length - facts.trims[1]
				var count := maxi(roundi((to - from) / 8.0), 1)
				for i in count + 1:
					var edge := _map.frontage(r, side, lerpf(from, to, float(i) / count))
					line.append(edge.origin - edge.basis.z * facts.pavement * 0.5)
				_map.footpaths.append(line)
			if facts.parking:
				var at := facts.trims[0] + 11.0
				while at < road.length - facts.trims[1] - 11.0:
					var lane := _map.graph.lane_transform(r, side > 0.0, 0, at if side > 0.0 else road.length - at)
					lane.origin += lane.basis.x * (facts.half_width - 1.12 - road.lane_width * 0.5)
					_map.parking.append(lane)
					at += 6.4


func _plot(centre: Vector2, x: Vector2, half: Vector2) -> Plot:
	var plot := Plot.new()
	plot.centre = centre
	plot.x = x.normalized()
	plot.half = half
	return plot


func _reserve(centre: Vector2, x: Vector2, half: Vector2) -> void:
	var plot := _plot(centre, x, half)
	var reach := half.length()
	for bx in range(floori((centre.x - reach) / BUCKET), floori((centre.x + reach) / BUCKET) + 1):
		for by in range(floori((centre.y - reach) / BUCKET), floori((centre.y + reach) / BUCKET) + 1):
			_taken.get_or_add(Vector2i(bx, by), []).append(plot)


func is_taken(at: Vector2, margin: float) -> bool:
	return _overlaps(_plot(at, Vector2.RIGHT, Vector2.ONE * maxf(margin, 0.01)))


func _overlaps(plot: Plot) -> bool:
	var reach := plot.half.length()
	for bx in range(floori((plot.centre.x - reach) / BUCKET), floori((plot.centre.x + reach) / BUCKET) + 1):
		for by in range(floori((plot.centre.y - reach) / BUCKET), floori((plot.centre.y + reach) / BUCKET) + 1):
			for other: Plot in _taken.get(Vector2i(bx, by), []):
				if _touch(plot, other):
					return true
	return false


static func _touch(a: Plot, b: Plot) -> bool:
	var between := b.centre - a.centre
	for axis: Vector2 in [a.x, a.x.orthogonal(), b.x, b.x.orthogonal()]:
		var ra := absf(axis.dot(a.x)) * a.half.x + absf(axis.dot(a.x.orthogonal())) * a.half.y
		var rb := absf(axis.dot(b.x)) * b.half.x + absf(axis.dot(b.x.orthogonal())) * b.half.y
		if absf(axis.dot(between)) > ra + rb:
			return false
	return true
