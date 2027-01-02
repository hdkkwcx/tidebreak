class_name WorldMap
extends RefCounted
## Everything the game needs to know about Port Maren without drawing it: ground, roads, lots and places.
## The street plan is authored around the harbour bay; the seed varies the ground, the coast and every building.
## Plan coordinates are Vector2(x, z).

## Extra facts about a road, by the same index as graph.roads.
class RoadInfo:
	var kind: StringName
	var half_width := 4.0  # centre line to kerb
	var pavement := 2.4  # width each side, 0 for a gravel verge
	var parking := false
	var trims: Array[float] = [0.0, 0.0]  # where the junction surface ends, from a and from b
	## For a raised road: metres above the sea it runs at, and over what distance from each end it gets there. NAN: straight from end to end.
	var deck := NAN
	var ramp := 60.0
	var tunnel := false  # raised, but under the ground: see Tunnel
	var apart := false  # drawn by something else than the city, as the great bridge is

	## Centre line to the outer edge of the pavement or verge.
	func reach() -> float:
		return half_width + maxf(pavement, VERGE)

## One road leaving a junction.
class Arm:
	var road: int
	var at_a: bool
	var direction: Vector2
	var half_width: float
	var pavement: float
	var trim := 2.0

## A plot with something of its own on it, see SiteKit.
class Site:
	var id: StringName
	var kind: StringName
	var front: Transform3D  # like a lot's
	var width: float
	var depth: float
	var road := -1
	# What a builder may leave here while the island is planned, all in the space of the site except the trees:
	var bare: Array[Array] = []  # no grass grows there: [middle, direction, half its size], each a Vector2 in x and z
	var trees: Array[Array] = []  # [prop, transform in the world], seen from near and far like all other trees
	var mouths: Array[Vector2] = []  # from and to along the front: ways in for cars, where nobody parks
	var far := MeshBatch.new()  # its outline from afar, for the skyline shader

	func middle() -> Vector3:
		return front * Vector3(0, 0, depth * 0.5)


## Ground reserved for a building or a landmark. Local -Z faces the road, origin at the middle of the front edge.
class Lot:
	var transform: Transform3D
	var width: float
	var depth: float
	var floors: int
	var style: StringName
	var district: StringName
	var road: int
	var id: int
	var place: StringName  # empty for ordinary buildings
	var footing: float  # lowest ground under the lot
	var design := 0  # which row of Tower.TABLE, for an office tower; above 0, an arcade that must have shops

const HALF := 1024.0  # Port Maren reaches this far from the middle of the world
const CELL := 4.0
const SIDE := 513  # height samples per side of Port Maren
const CHUNK := 128.0
const STEP := 4.0  # road sample spacing
const BAY := Vector2(40, 600)
const BAY_RADIUS := 272.0
const QUAY_HEIGHT := 3.4
const MAX_GRADE := 0.1
const PAVEMENT_RISE := 0.14
const VERGE := 1.6  # gravel beside roads that have no pavement
const DISTRICTS: Array[StringName] = [&"harbour", &"terraces", &"exchange", &"ashworks", &"northshore"]

## lanes, lane width, pavement, parking, speed limit
const KINDS := {
	&"avenue": [2, 3.3, 3.6, false, 13.9],
	&"street": [1, 3.4, 2.6, true, 11.1],
	&"lane": [1, 3.0, 2.0, false, 8.3],
	&"coast": [1, 3.7, 0.0, false, 22.2],
	&"haul": [1, 4.0, 2.0, false, 13.9],
	&"dock_road": [1, 5.0, 2.0, false, 13.9],  # for what carries containers
	&"great": [2, 3.5, 2.2, false, 22.2],  # the great bridge and the roads that lead to it
	&"farm": [1, 3.3, 0.0, false, 19.4],
}

var seed: int
var low := Vector2(-HALF, -HALF)  # the corner of the square this map covers
var samples := SIDE  # height samples per side
var graph := RoadGraph.new()
var info: Array[RoadInfo] = []
var arms: Dictionary[int, Array] = {}  # junction -> Array[Arm] sorted by angle
var places: Dictionary[StringName, Transform3D] = {}
var footpaths: Array[PackedVector3Array] = []
var stairs: Array[PackedVector3Array] = []  # the footpaths that climb between streets
var parking: Array[Transform3D] = []
var parking_mix: Dictionary[int, StringName] = {}  # a type or a mix of cars for some of them, else what is usual there
var sites: Array[Site] = []
var lots: Array[Lot] = []
var mouths: Array[Dictionary] = []  # of tunnels, two each: see Tunnel.plan
var interiors: Dictionary[StringName, Dictionary] = {}  # place -> marked spots of a room Ines can enter, see Interiors.plan

var names: Dictionary[String, int] = {}  # plan name -> junction, such as "K1" or "2:40" (ring 2, bearing 40)

var buses: BusLine  # Port Maren's, see BusLine
var fixed: Dictionary[int, float] = {}  # junction -> height, for those that raised roads hold up or carry down

var _lot_plan: LotPlan
var _graded: Dictionary[int, bool] = {}  # junctions whose height is settled: what is graded later has to meet them
var _ground := PackedFloat32Array()
var _edge := PackedFloat32Array()  # metres from the outer edge of the nearest road corridor, 99 when far
var _coast_noise := FastNoiseLite.new()
var _hill_noise := FastNoiseLite.new()
var _detail_noise := FastNoiseLite.new()


static func create(seed: int) -> WorldMap:
	var map := WorldMap.new()
	map.seed = seed
	map._set_noise(map._coast_noise, seed, 0.0042, 3)
	map._set_noise(map._hill_noise, seed + 11, 0.006, 4)
	map._set_noise(map._detail_noise, seed + 23, 0.03, 3)
	StreetPlan.new(map).build()
	map.shape()
	map.settle(LotPlan.new(map))
	map.buses = BusLine.on(map)
	return map


## Divides the finished land into lots and works out the rooms.
func settle(plan: LotPlan) -> void:
	_lot_plan = plan
	plan.build()
	interiors = Interiors.plan(self)


## Lays a road along points in plan. With a deck it is raised, see RoadInfo.
func add_road(kind: StringName, a: int, b: int, points: PackedVector3Array, deck := NAN, ramp := 60.0, raised := false) -> int:
	var values: Array = KINDS[kind]
	var road := RoadGraph.Road.new()
	road.a = a
	road.b = b
	road.points = points
	road.lanes = values[0]
	road.lane_width = values[1]
	road.speed_limit = values[4]
	road.district = district_at(points[(points.size() - 1) / 2])
	road.raised = raised or not is_nan(deck)
	var facts := RoadInfo.new()
	facts.kind = kind
	facts.pavement = values[2]
	facts.parking = values[3]
	facts.half_width = road.lanes * road.lane_width + (2.3 if facts.parking else 0.35)
	road.kerb = facts.half_width
	facts.deck = deck
	facts.ramp = ramp
	info.append(facts)
	return graph.add_road(road)


## Turns the roads laid down in plan into roads with heights, and the ground that goes with them.
func shape() -> void:
	_measure_junctions()
	_grade_roads()
	_shape_ground()


## Ground level. Exact road level inside a road corridor; pavements stand PAVEMENT_RISE above it.
func height(x: float, z: float) -> float:
	return _sample(_ground, x, z)


func position_on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)


## The same for the chart, on which a lake lies as far below zero as it is deep.
func chart_bytes() -> PackedByteArray:
	return ground_bytes()


## Height samples as raw 32-bit floats, for the water shader.
func ground_bytes() -> PackedByteArray:
	return _ground.to_byte_array()


## Metres from edge to edge.
func extent() -> float:
	return (samples - 1) * CELL


func covers(x: float, z: float) -> bool:
	return x >= low.x and z >= low.y and x <= low.x + extent() and z <= low.y + extent()


func chunks() -> int:
	return int(extent() / CHUNK)


func chunk_of(at: Vector3) -> Vector2i:
	var last := chunks() - 1
	return Vector2i(clampi(floori((at.x - low.x) / CHUNK), 0, last), clampi(floori((at.z - low.y) / CHUNK), 0, last))


## True where a building, a landmark or steps stand within margin of a point.
func is_built(x: float, z: float, margin := 0.0) -> bool:
	return _lot_plan.is_taken(Vector2(x, z), margin)


## The room a point is in, or an empty name out of doors.
func interior_at(position: Vector3) -> StringName:
	for place in interiors:
		var room := interiors[place]
		var local: Vector3 = (room.bounds as Transform3D).affine_inverse() * position
		var half: Vector3 = room.size * 0.5
		if absf(local.x) < half.x and absf(local.z) < half.z and local.y > -half.y - 0.3 and local.y < half.y:
			return place
	return &""


## Exact height of a road's pavement beside a point, without the rounding of the ground samples.
func pavement_level(road: int, at: Vector3) -> float:
	var points := graph.roads[road].points
	var best := INF
	var level := at.y
	for i in range(1, points.size()):
		var a := Vector2(points[i - 1].x, points[i - 1].z)
		var b := Vector2(points[i].x, points[i].z)
		var t := clampf((Vector2(at.x, at.z) - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
		var d := a.lerp(b, t).distance_squared_to(Vector2(at.x, at.z))
		if d < best:
			best = d
			level = lerpf(points[i - 1].y, points[i].y, t)
	return level + (PAVEMENT_RISE if info[road].pavement > 0.0 else 0.0)


## Metres outside the nearest road corridor (carriageway plus pavement); negative inside it.
func road_clearance(x: float, z: float) -> float:
	return _sample(_edge, x, z)


func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 2, z) - height(x + 2, z), 4.0, height(x, z - 2) - height(x, z + 2)).normalized()


func district_at(position: Vector3) -> StringName:
	var p := Vector2(position.x, position.z)
	var polar := bearing(p)
	var ridge_z := lerpf(-300.0, -430.0, clampf((p.x + 640.0) / 970.0, 0.0, 1.0))
	if p.y < ridge_z or (p.x > 640.0 and p.y < 90.0):
		return &"northshore"
	if p.x < -520.0 - maxf(0.0, -p.y) * 0.25 or (p.x < -330.0 and p.y > 400.0 and p.y < 560.0) or (p.x < -410.0 and p.y > 330.0 and p.y < 560.0):
		return &"ashworks"
	if polar.y > 21.0 and polar.y < 130.0 and polar.x > 322.0:
		return &"exchange"
	if polar.x < 342.0 or p.y > 500.0:
		return &"harbour"
	return &"terraces"


## Distance and compass bearing (degrees, 0 north, clockwise) from the middle of the bay.
static func bearing(p: Vector2) -> Vector2:
	var d := p - BAY
	return Vector2(d.length(), rad_to_deg(atan2(d.x, -d.y)))


static func polar(radius: float, degrees: float) -> Vector2:
	var a := deg_to_rad(degrees)
	return BAY + Vector2(sin(a), -cos(a)) * radius


## Metres inland from the outer coast (x) and from the bay (y). Negative is sea.
func coast_distance(p: Vector2) -> Vector2:
	var n := pow(pow(absf(p.x) / 930.0, 2.6) + pow(absf(p.y) / 930.0, 2.6), 1.0 / 2.6)
	var outer := (1.0 - n) * 930.0 + _coast_noise.get_noise_2d(p.x, p.y) * 62.0 * smoothstep(900.0, 500.0, p.y)
	var along := clampf((p.y - 640.0) / 460.0, 0.0, 1.0)
	var channel := Vector2(p.x - 40.0 - along * 50.0, minf(p.y - 640.0, 0.0)).length() - 250.0
	return Vector2(outer, minf(p.distance_to(BAY) - BAY_RADIUS, channel))


## The island before any road is cut into it.
func natural_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var coast := coast_distance(p)
	var hills := _hill_noise.get_noise_2d(x, z)
	var detail := _detail_noise.get_noise_2d(x, z)
	# Quays drop straight into the bay; the open coast is black sand to the north and cliffs elsewhere.
	if coast.y < 0.0:
		return maxf(-9.0, coast.y * 1.6)
	if coast.x < 0.0:
		return maxf(-34.0, coast.x * 0.13 + minf(coast.x + 26.0, 0.0) * 0.12) - 0.15
	var around := bearing(p)
	var northward := smoothstep(-560.0, -700.0, z) * (1.0 - smoothstep(420.0, 640.0, absf(x)))
	var cliff := (1.0 - northward) * smoothstep(-0.25, 0.3, _coast_noise.get_noise_2d(x * 0.6 + 900.0, z * 0.6)) * smoothstep(700.0, 560.0, z)
	var beach := minf(coast.x * 0.085, 4.2)
	var bluff := minf(coast.x * 1.3, 11.0 + hills * 9.0)
	var land := lerpf(beach, bluff, cliff)
	var inland := smoothstep(30.0, 260.0, coast.x)
	# Harbour bowl: steep to the north, nearly flat to the east, a plateau to the west.
	var town := smoothstep(-520.0, -330.0, z)
	var steep := smoothstep(-105.0, -40.0, around.y) * (1.0 - smoothstep(0.0, 48.0, around.y))
	var climb := maxf(around.x - 322.0, 0.0)
	land += minf(climb, 430.0) * lerpf(0.036, 0.128, steep) * town * smoothstep(20.0, 160.0, coast.x)
	# The volcanic ridge, broken by one pass.
	var along := clampf((x + 660.0) / 1010.0, 0.0, 1.0)
	var crest := lerpf(-300.0, -430.0, along)
	var across := (z - crest) / lerpf(135.0, 95.0, along)
	var peak := 95.0 + 62.0 * exp(-pow((x + 330.0) / 150.0, 2.0)) + 34.0 * exp(-pow((x - 210.0) / 95.0, 2.0)) + hills * 34.0
	peak *= 1.0 - 0.76 * exp(-pow((x - 20.0) / 120.0, 2.0))
	peak *= smoothstep(-860.0, -560.0, x) * (1.0 - smoothstep(270.0, 520.0, x))
	land += peak * exp(-across * across) * inland
	var roughness := inland * smoothstep(330.0, 560.0, around.x)
	land += (hills * 9.0 + 3.0) * roughness * (1.0 - 0.8 * town * smoothstep(-110.0, -80.0, around.y) * (1.0 - smoothstep(95.0, 125.0, around.y))) + detail * (0.5 + 2.4 * exp(-across * across)) * roughness
	# Level ground right behind the quays.
	var quay := 1.0 - smoothstep(0.0, 60.0, coast.y)
	return maxf(lerpf(land, QUAY_HEIGHT, quay), minf(coast.x * 0.085, 1.2))


## The road joining two junctions by plan name, or -1.
func road_between(a: String, b: String) -> int:
	for r in graph.links[names[a]]:
		if graph.roads[r].a == names[b] or graph.roads[r].b == names[b]:
			return r
	return -1


## Point on the outer edge of a road's pavement, at pavement height, with -Z facing the road.
## side is 1 for the right going from a to b, -1 for the left.
func frontage(r: int, side: float, distance: float) -> Transform3D:
	var road := graph.roads[r]
	var middle := graph.lane_transform(r, true, 0, distance)
	middle.origin -= middle.basis.x * road.lane_width * 0.5
	var out := middle.basis.x * side
	out.y = 0.0
	out = out.normalized()
	var at := middle.origin + out * info[r].reach() + Vector3.UP * PAVEMENT_RISE
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at)


## Lowers or raises the ground to a straight run between two points, for steps and paths.
func level_strip(from: Vector3, to: Vector3, width: float) -> void:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var reach := width + 7.0
	for gz in range(int((minf(a.y, b.y) - reach - low.y) / CELL), int((maxf(a.y, b.y) + reach - low.y) / CELL) + 2):
		for gx in range(int((minf(a.x, b.x) - reach - low.x) / CELL), int((maxf(a.x, b.x) + reach - low.x) / CELL) + 2):
			var p := Vector2(gx * CELL + low.x, gz * CELL + low.y)
			var t := clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
			var d := p.distance_to(a.lerp(b, t))
			var at := gz * samples + gx
			if d < reach:
				_ground[at] = lerpf(_ground[at], lerpf(from.y, to.y, t), smoothstep(reach, width, d) * smoothstep(3.0, 6.0, _edge[at]))


## Flattens the ground under a landmark to its front edge height.
func level_area(front: Transform3D, width: float, depth: float) -> void:
	var into := front.affine_inverse()
	var reach := maxf(width, depth) + 20.0
	var middle := front * Vector3(0, 0, depth * 0.5)
	for gz in range(int((middle.z - reach - low.y) / CELL), int((middle.z + reach - low.y) / CELL) + 1):
		for gx in range(int((middle.x - reach - low.x) / CELL), int((middle.x + reach - low.x) / CELL) + 1):
			var local := into * Vector3(gx * CELL + low.x, front.origin.y, gz * CELL + low.y)
			var d := Vector2(maxf(absf(local.x) - width * 0.5, 0.0), maxf(absf(local.z - depth * 0.5) - depth * 0.5, 0.0)).length()
			var at := gz * samples + gx
			if d < 18.0:
				_ground[at] = lerpf(_ground[at], front.origin.y - PAVEMENT_RISE, smoothstep(18.0, 3.0, d) * smoothstep(4.0, 9.0, _edge[at]))


## Cuts the ground back from under a raised road where it would stand above the deck, and keeps trees from growing there.
func clear_under(r: int) -> void:
	var points := graph.roads[r].points
	var width := info[r].reach()
	var margin := width + 16.0
	for i in range(1, points.size()):
		var a := Vector2(points[i - 1].x, points[i - 1].z)
		var b := Vector2(points[i].x, points[i].z)
		for gz in range(maxi(floori((minf(a.y, b.y) - margin - low.y) / CELL), 0), mini(ceili((maxf(a.y, b.y) + margin - low.y) / CELL), samples - 1) + 1):
			for gx in range(maxi(floori((minf(a.x, b.x) - margin - low.x) / CELL), 0), mini(ceili((maxf(a.x, b.x) + margin - low.x) / CELL), samples - 1) + 1):
				var p := Vector2(gx * CELL + low.x, gz * CELL + low.y)
				var t := clampf((p - a).dot(b - a) / a.distance_squared_to(b), 0.0, 1.0)
				var d := p.distance_to(a.lerp(b, t))
				var most := lerpf(points[i - 1].y, points[i].y, t) - 0.3
				var at := gz * samples + gx
				if d < margin and _ground[at] > most and _edge[at] > 0.0:
					_ground[at] = lerpf(most, _ground[at], smoothstep(width + 1.0, margin, d))
				_edge[at] = minf(_edge[at], d - width)


## Keeps everything else off a straight strip of land.
func reserve(from: Vector2, to: Vector2, half: float) -> void:
	_lot_plan._reserve((from + to) * 0.5, (to - from).normalized(), Vector2(from.distance_to(to) * 0.5, half))


func _set_noise(noise: FastNoiseLite, seed: int, frequency: float, octaves: int) -> void:
	noise.seed = seed
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves


func _sample(grid: PackedFloat32Array, x: float, z: float) -> float:
	# Matches the triangles of the ground mesh, whose diagonal joins (1, 0) and (0, 1).
	var gx := clampf((x - low.x) / CELL, 0.0, samples - 1.001)
	var gz := clampf((z - low.y) / CELL, 0.0, samples - 1.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var i := iz * samples + ix
	if fx + fz <= 1.0:
		return grid[i] + (grid[i + 1] - grid[i]) * fx + (grid[i + samples] - grid[i]) * fz
	var far := grid[i + samples + 1]
	return far + (grid[i + samples] - far) * (1.0 - fx) + (grid[i + 1] - far) * (1.0 - fz)


func _measure_junctions() -> void:
	for j in graph.junctions.size():
		measure_junction(j)


## Works out the arms of a junction and where each road ends at it.
func measure_junction(j: int) -> void:
	var list: Array[Arm] = []
	for r in graph.links[j]:
		var road := graph.roads[r]
		var arm := Arm.new()
		arm.road = r
		arm.at_a = road.a == j
		var count := road.points.size()
		var ahead := mini(3, count - 1)
		var to := road.points[ahead] if arm.at_a else road.points[count - 1 - ahead]
		arm.direction = Vector2(to.x - graph.junctions[j].x, to.z - graph.junctions[j].z).normalized()
		arm.half_width = info[r].half_width
		arm.pavement = info[r].pavement
		list.append(arm)
	list.sort_custom(func(p: Arm, q: Arm) -> bool: return p.direction.angle() < q.direction.angle())
	for i in list.size():
		var here := list[i]
		var next := list[(i + 1) % list.size()]
		var angle := wrapf(next.direction.angle() - here.direction.angle(), 0.001, TAU + 0.001)
		if angle > 2.75 or here == next:
			continue
		# Distance along each arm to where the two kerb lines meet, plus room for a rounded corner.
		var fillet := RoadGraph.KERB_CORNER / tan(angle * 0.5)
		here.trim = maxf(here.trim, (next.half_width + here.half_width * cos(angle)) / sin(angle) + fillet)
		next.trim = maxf(next.trim, (here.half_width + next.half_width * cos(angle)) / sin(angle) + fillet)
	for arm in list:
		arm.trim = minf(arm.trim, graph.roads[arm.road].length * 0.4)
		info[arm.road].trims[0 if arm.at_a else 1] = arm.trim
		graph.roads[arm.road].trims[0 if arm.at_a else 1] = arm.trim
	arms[j] = list


## Gives every road sample the highest height that stays at or below the natural ground and never climbs faster
## than MAX_GRADE along any route. Roads therefore cut into hills instead of standing on banks.
## No road lies lower than this, whatever the ground does.
func lowest_road(_x: float, _z: float) -> float:
	return QUAY_HEIGHT


func _grade_roads(first := 0, until := -1) -> void:
	until = graph.roads.size() if until < 0 else until
	var level := PackedFloat32Array()
	for j in graph.junctions.size():
		var at := graph.junctions[j]
		level.append(at.y if _graded.has(j) else fixed.get(j, maxf(natural_height(at.x, at.z), lowest_road(at.x, at.z))))
	var lines: Array[PackedFloat32Array] = []
	var rises: Array[PackedFloat32Array] = []
	for r in range(first, until):
		var points := graph.roads[r].points
		var line := PackedFloat32Array()
		var rise := PackedFloat32Array([0.0])
		var travelled := 0.0
		for i in points.size():
			line.append(maxf(natural_height(points[i].x, points[i].z), lowest_road(points[i].x, points[i].z)))
			if i == 0:
				continue
			var span := points[i].distance_to(points[i - 1])
			travelled += span
			var flat := travelled - span * 0.5 < info[r].trims[0] + 3.0 or graph.roads[r].length - travelled + span * 0.5 < info[r].trims[1] + 3.0
			rise.append(0.0 if flat else span * MAX_GRADE)
		lines.append(line)
		rises.append(rise)
	var moved := true
	while moved:
		moved = false
		for r in range(first, until):
			var road := graph.roads[r]
			if road.raised:
				continue
			var line := lines[r - first]
			var rise := rises[r - first]
			var last := line.size() - 1
			line[0] = minf(line[0], level[road.a])
			line[last] = minf(line[last], level[road.b])
			for i in range(1, last + 1):
				line[i] = minf(line[i], line[i - 1] + rise[i])
			for i in range(last - 1, -1, -1):
				line[i] = minf(line[i], line[i + 1] + rise[i + 1])
			if line[0] < level[road.a] - 0.0001 or line[last] < level[road.b] - 0.0001:
				moved = true
				level[road.a] = minf(level[road.a], line[0])
				level[road.b] = minf(level[road.b], line[last])
			lines[r - first] = line
	for j in graph.junctions.size():
		var at := graph.junctions[j]
		at.y = level[j]
		graph.junctions[j] = at
	for r in range(first, until):
		var road := graph.roads[r]
		var last := road.points.size() - 1
		if road.raised:
			_grade_deck(r)
			continue
		var line := lines[r - first]
		line[0] = graph.junctions[road.a].y
		line[last] = graph.junctions[road.b].y
		# Ease the vertical curves; the level part inside each junction stays put.
		var spacing := road.length / last
		var start := clampi(ceili(info[r].trims[0] / spacing) + 1, 1, last)
		var final := clampi(last - ceili(info[r].trims[1] / spacing) - 1, 0, last - 1)
		for pass_index in 10:
			var before := line.duplicate()
			for i in range(start, final + 1):
				line[i] = before[i] * 0.5 + (before[i - 1] + before[i + 1]) * 0.25
		road.length = 0.0
		for i in last + 1:
			road.points[i].y = line[i]
			if i > 0:
				road.length += road.points[i].distance_to(road.points[i - 1])
	for r in range(first, until):
		_graded[graph.roads[r].a] = true
		_graded[graph.roads[r].b] = true


## A raised road leaves its junctions level, and climbs or dives to its own height whatever the land does.
func _grade_deck(r: int) -> void:
	var road := graph.roads[r]
	var facts := info[r]
	var from := graph.junctions[road.a].y
	var to := graph.junctions[road.b].y
	var whole := 0.0
	for i in range(1, road.points.size()):
		whole += Vector2(road.points[i].x - road.points[i - 1].x, road.points[i].z - road.points[i - 1].z).length()
	var level_a := facts.trims[0] + 3.0
	var level_b := whole - facts.trims[1] - 3.0
	var gone := 0.0
	road.length = 0.0
	for i in road.points.size():
		if i > 0:
			gone += Vector2(road.points[i].x - road.points[i - 1].x, road.points[i].z - road.points[i - 1].z).length()
		var y := lerpf(from, to, smoothstep(level_a, level_b, gone))
		if not is_nan(facts.deck):
			y = lerpf(from, facts.deck, smoothstep(level_a, level_a + facts.ramp, gone))
			y = lerpf(y, to, smoothstep(level_b - facts.ramp, level_b, gone))
		road.points[i].y = y
		if i > 0:
			road.length += road.points[i].distance_to(road.points[i - 1])


func _shape_ground() -> void:
	_ground.resize(samples * samples)
	_edge.resize(samples * samples)
	_edge.fill(99.0)
	var rows: Array[PackedFloat32Array] = []
	rows.resize(samples)
	var task := WorkerThreadPool.add_group_task(func(row: int) -> void:
		var line := PackedFloat32Array()
		line.resize(samples)
		for i in samples:
			line[i] = natural_height(i * CELL + low.x, row * CELL + low.y)
		rows[row] = line, samples)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var marks: Array[Dictionary] = []
	marks.resize(graph.roads.size())
	task = WorkerThreadPool.add_group_task(func(r: int) -> void: marks[r] = _road_reach(r), graph.roads.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var weights := PackedFloat32Array()
	var totals := PackedFloat32Array()
	var tight := PackedFloat32Array()  # how quickly the ground returns to its own shape
	weights.resize(samples * samples)
	totals.resize(samples * samples)
	tight.resize(samples * samples)
	for r in marks.size():
		var open := info[r].kind in [&"coast", &"farm"]
		for i: int in marks[r]:
			var mark: Vector2 = marks[r][i]
			var out := maxf(mark.x - 2.5, 0.0) + 0.35
			var weight := 1.0 / (out * out * out * out)
			weights[i] += weight
			totals[i] += weight * mark.y
			if mark.x < _edge[i]:
				_edge[i] = mark.x
				tight[i] = 1.0 if open else 0.0
	for row in samples:
		for i in samples:
			var at := row * samples + i
			var own := rows[row][i]
			if weights[at] > 0.0:
				var keep := smoothstep(4.0, 22.0, _edge[at]) if tight[at] > 0.5 else smoothstep(15.0, 38.0, _edge[at])
				var level := totals[at] / weights[at]
				# Never raise the bay floor into the quay edge.
				own = lerpf(level, own, maxf(keep, 1.0 if own < -0.2 and _edge[at] > 3.0 else 0.0))
			_ground[at] = own


## Grid index -> (metres outside the corridor, road height there) for the ground near a road.
func _road_reach(r: int) -> Dictionary:
	var out := {}
	var points := graph.roads[r].points
	if graph.roads[r].raised and not info[r].tunnel:
		return out
	var width := info[r].reach()
	var reach := width + 40.0
	var last := points.size() - 1
	var i := 0
	while i < last:
		var j := mini(i + 2, last)
		if info[r].tunnel and minf(points[i].distance_to(points[0]), points[j].distance_to(points[last])) > 8.0:  # only outside its mouths
			i = j
			continue
		var ax := points[i].x
		var az := points[i].z
		var ah := points[i].y
		var bx := points[j].x - ax
		var bz := points[j].z - az
		var bh := points[j].y - ah
		var square := bx * bx + bz * bz
		var x0 := maxi(ceili((minf(ax, ax + bx) - reach - low.x) / CELL), 0)
		var x1 := mini(floori((maxf(ax, ax + bx) + reach - low.x) / CELL), samples - 1)
		var z0 := maxi(ceili((minf(az, az + bz) - reach - low.y) / CELL), 0)
		var z1 := mini(floori((maxf(az, az + bz) + reach - low.y) / CELL), samples - 1)
		for gz in range(z0, z1 + 1):
			var pz := gz * CELL + low.y - az
			for gx in range(x0, x1 + 1):
				var px := gx * CELL + low.x - ax
				var t := clampf((px * bx + pz * bz) / square, 0.0, 1.0)
				var dx := px - bx * t
				var dz := pz - bz * t
				var d := sqrt(dx * dx + dz * dz)
				if d > reach:
					continue
				d -= width
				var at := gz * samples + gx
				var old: Variant = out.get(at)
				if old == null or d < (old as Vector2).x:
					out[at] = Vector2(d, ah + bh * t)
		i = j
	return out
