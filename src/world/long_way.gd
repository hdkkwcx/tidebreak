class_name LongWay
extends RefCounted
## What an articulated lorry sweeps over when it turns at a junction, worked out from the plan of the roads alone.
## A turn is a curve for the middle of the tractor's rear axle, from its lane on one road to its lane on the next. The front wheels, the pin
## and the trailer's axles follow from that, as they do on the road.

const BASE := 3.61  ## Between the tractor's axles.
const REAR := 1.95  ## The rear axle behind its middle,
const PIN := 0.40  ## the pin ahead of that axle,
const REACH := 6.85  ## and the trailer's axles behind the pin.
const HALF := 1.22
const NOSE := 2.95  ## Half the tractor's length.
const TAIL := 4.9  ## The trailer's middle to its doors.
const AXLES := 2.95  ## The trailer's middle to its axles.
const STEP := 0.5
const SHARPEST := deg_to_rad(33.0)  ## The front wheels turn no further in traffic.
const OVER_KERB := 0.3  ## A corner of the box may hang so far over the pavement. No wheel may touch it.
const RUN_IN := 26.0  ## Metres before and after that are looked at as well.

## The roads of Skelmar such a lorry uses in traffic, by their junctions: the whole coast road, and the haul roads of Landfall.
const WAYS: Array[Array] = [
	["T1", "S1", "S6", "Z1", "Z2", "Z3", "Z4", "Z5", "X1", "X2", "X3", "X4", "K14", "K13", "A3", "K12", "K11", "K10", "K9", "K8", "K7", "K6", "K5", "K4", "K3", "K2", "K1", "L1", "T1"],
	["T1", "T2", "T3", "S3", "S2", "S1"],
	["S2", "S4", "S5", "S3"],
	["S6", "S4"],
	["T2", "S2"],
]
## Every way through the junctions of Landfall by which the trailer keeps off the pavement and off the other half of the road, and how it is
## driven: see Turn. Found by `find`; what is not here does not fit. The rest of the coast road only bends, and is driven as PLAIN.
const TURNS: Dictionary[String, Array] = {
	"T2 T1 S1": [8, 8, 0.36], "L1 T1 T2": [8, 10, 0.45], "L1 T1 S1": [8, 8, 0.36], "S1 T1 L1": [8, 8, 0.36], "T1 T2 T3": [8, 8, 0.36],
	"T3 T2 T1": [8, 8, 0.36], "T3 T2 S2": [8, 8, 0.45], "S2 T2 T1": [8, 10, 0.36], "S3 T3 T2": [8, 10, 0.36], "T1 L1 K1": [13, 6, 0.36],
	"K1 L1 T1": [8, 8, 0.36], "T1 S1 S2": [8, 8, 0.36], "T1 S1 S6": [8, 8, 0.36], "S2 S1 T1": [13, 13, 0.36], "S6 S1 T1": [8, 17, 0.55],
	"S1 S2 S3": [8, 8, 0.36], "S3 S2 S1": [8, 8, 0.36], "T2 S2 S4": [8, 8, 0.36], "S4 S2 T2": [8, 8, 0.36], "S2 S3 T3": [8, 8, 0.36],
	"T3 S3 S2": [13, 13, 0.36], "T3 S3 S5": [13, 8, 0.36], "S5 S3 T3": [8, 8, 0.36], "S2 S4 S5": [8, 8, 0.36], "S5 S4 S2": [8, 13, 0.36],
	"S5 S4 S6": [8, 8, 0.45], "S4 S5 S3": [8, 8, 0.36], "S3 S5 S4": [13, 8, 0.36], "S1 S6 S4": [8, 8, 0.36], "S1 S6 Z1": [8, 8, 0.36],
	"S4 S6 S1": [8, 13, 0.36], "Z1 S6 S1": [8, 22, 0.55], "K3 K4 K5": [8, 8, 0.45], "K5 K4 K3": [8, 8, 0.45],
}
const TOWN: Array[String] = ["T1", "T2", "T3", "L1", "S1", "S2", "S3", "S4", "S5", "S6"]
const PLAIN: Array[float] = [8.0, 8.0, 0.36]

class Turn:
	var from: int  # road
	var into: int
	var junction: int
	var leaves := 8.0  # metres before the junction at which the rear axle leaves its lane,
	var joins := 8.0  # and behind it at which it is on the next
	var bow := 0.4  # how far the curve is drawn out, as a share of the distance between the two
	var curve := PackedVector3Array()
	var length := 0.0  # of the curve
	var angle := 0.0  # radians, to the right
	var swept := PackedVector3Array()  # places its outline passes over, for others to keep clear of
	var worst := Vector3(INF, INF, INF)  # metres beyond what is allowed: wheels off the road, body over the kerb, body over the middle line


var map: WorldMap
var _builder: RoadBuilder


func _init(of: WorldMap) -> void:
	map = of
	_builder = RoadBuilder.new(of)


static func lane_of(road: RoadGraph.Road) -> int:
	return road.lanes - 1


## The curve of the rear axle, with a straight piece of lane before and behind it.
static func lay(graph: RoadGraph, turn: Turn) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := graph.roads[turn.from]
	var b := graph.roads[turn.into]
	var ends := a.b == turn.junction  # it drives this road from its a to its b
	var begins := b.a == turn.junction
	var start := graph.lane_transform(turn.from, ends, lane_of(a), a.length - turn.leaves)
	var end := graph.lane_transform(turn.into, begins, lane_of(b), turn.joins)
	var gap := start.origin.distance_to(end.origin)
	var p1 := start.origin - start.basis.z * gap * turn.bow
	var p2 := end.origin + end.basis.z * gap * turn.bow
	var pieces := maxi(roundi(gap / STEP), 4)
	for i in pieces + 1:
		out.append(start.origin.bezier_interpolate(p1, p2, end.origin, float(i) / pieces))
	return out


## The way of the rear axle through a turn, with straight pieces of lane before and behind it.
static func track(graph: RoadGraph, turn: Turn) -> PackedVector2Array:
	var a := graph.roads[turn.from]
	var b := graph.roads[turn.into]
	var ends := a.b == turn.junction
	var begins := b.a == turn.junction
	var way := PackedVector2Array()
	var on := minf(a.length - 2.0, turn.leaves + RUN_IN)
	while on > turn.leaves:
		way.append(_flat(graph.lane_transform(turn.from, ends, lane_of(a), a.length - on).origin))
		on -= STEP
	turn.curve = lay(graph, turn)
	for p in turn.curve:
		way.append(_flat(p))
	on = turn.joins + STEP
	while on < minf(b.length - 2.0, turn.joins + RUN_IN):
		way.append(_flat(graph.lane_transform(turn.into, begins, lane_of(b), on).origin))
		on += STEP
	return way


## Four numbers for each point of that way: where the rear axle heads, and where the trailer's axles are.
static func follow(way: PackedVector2Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	var ahead := (way[1] - way[0]).normalized()
	var tail := way[0] + ahead * (PIN - REACH)
	for i in way.size():
		ahead = (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		var pin := way[i] + ahead * PIN
		tail = pin - (pin - tail).normalized() * REACH
		out.append(Vector4(ahead.x, ahead.y, tail.x, tail.y))
	return out


## Works out what the pair sweeps over. Stops at the first fault if `quick`.
func measure(turn: Turn, quick := false) -> Vector3:
	var graph := map.graph
	var ends := graph.roads[turn.from].b == turn.junction
	var begins := graph.roads[turn.into].a == turn.junction
	var way := track(graph, turn)
	var poses := follow(way)
	var worst := Vector3(-1, -1, -1)
	var before := _centre(turn.from, turn.junction)
	var after := _centre(turn.into, turn.junction)
	var trims := Vector2(map.info[turn.from].trims[1 if ends else 0], map.info[turn.into].trims[0 if begins else 1])
	var widths := Vector2(map.info[turn.from].half_width, map.info[turn.into].half_width)
	for i in range(1, way.size()):
		var ahead := Vector2(poses[i].x, poses[i].y)
		var bend := absf(Vector2(poses[i - 1].x, poses[i - 1].y).angle_to(ahead))
		var wheel := atan(BASE * bend / maxf(way[i].distance_to(way[i - 1]), 0.05))
		worst.x = maxf(worst.x, wheel - SHARPEST)
		if i % 2 == 1:
			continue
		var tail := Vector2(poses[i].z, poses[i].w)
		var box := (way[i] + ahead * PIN - tail).normalized()
		var right := Vector2(-ahead.y, ahead.x)
		var off := Vector2(-box.y, box.x)
		var middle := tail + box * AXLES
		for side: float in [-1.0, 1.0]:
			for spot: Vector2 in [way[i] + ahead * BASE + right * side * 1.1, way[i] + right * side * 1.1, tail + box * 0.6 + off * side * 1.1, tail - box * 0.6 + off * side * 1.1]:
				worst.x = maxf(worst.x, _off_road(spot))
			for corner: Vector2 in [way[i] + ahead * (REAR + NOSE) + right * side * HALF, middle + box * TAIL + off * side * HALF, middle + off * side * HALF, middle - box * TAIL + off * side * HALF]:
				worst.y = maxf(worst.y, _off_road(corner) - OVER_KERB)
				worst.z = maxf(worst.z, maxf(_over(corner, before, trims.x, widths.x, -1.0), _over(corner, after, trims.y, widths.y, 1.0)))
		if quick and not fits(worst):
			break
	turn.worst = worst
	return worst


static func fits(worst: Vector3) -> bool:
	return worst.x <= 0.0 and worst.y <= 0.0 and worst.z <= 0.05


## Tries all curves between two roads. Null if the pair fits through by none.
func find(from: int, into: int, junction: int) -> Turn:
	for leaves: float in [8.0, 6.0, 10.0, 4.0, 13.0, 2.0, 17.0]:
		for joins: float in [8.0, 10.0, 6.0, 13.0, 4.0, 17.0, 22.0]:
			for bow: float in [0.36, 0.45, 0.55, 0.65]:
				var turn := Turn.new()
				turn.from = from
				turn.into = into
				turn.junction = junction
				turn.leaves = leaves
				turn.joins = joins
				turn.bow = bow
				if fits(measure(turn, true)):
					return turn
	return null


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## The middle line of a road from the junction on, as far as it matters here.
func _centre(road: int, junction: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var points := map.graph.roads[road].points
	var forward := map.graph.roads[road].a == junction
	var gone := 0.0
	for i in points.size():
		var p := _flat(points[i if forward else points.size() - 1 - i])
		if not out.is_empty():
			gone += p.distance_to(out[-1])
		out.append(p)
		if gone > RUN_IN + 30.0:
			break
	return out


## How far a corner is over the middle line of a road, beyond the junction. `own` is 1 if its half lies right of the way out.
static func _over(p: Vector2, line: PackedVector2Array, trim: float, half_width: float, own: float) -> float:
	var best := INF
	var along := 0.0
	var gone := 0.0
	var side := 0.0
	for i in range(1, line.size()):
		var on := Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i])
		var far := on.distance_squared_to(p)
		if far < best:
			best = far
			along = gone + on.distance_to(line[i - 1])
			side = (line[i] - line[i - 1]).normalized().cross(p - line[i - 1])
		gone += line[i].distance_to(line[i - 1])
	return -1.0 if along < trim or best > half_width * half_width else -side * own


## How far a point is from the tarmac, or -1 on it.
func _off_road(p: Vector2) -> float:
	var at := Vector3(p.x, 0, p.y)
	if _builder.is_tarmac(at):
		return -1.0
	var over := 0.1
	while over < 1.2 and not _builder.is_tarmac(at, over):
		over += 0.1
	return over


# --- The roads such lorries use ------------------------------------------------------------------------------------

## Which turns a lorry may take next, by the road it is on and whether it drives it from its a. Only those from which it can always go on.
## `before` stands before the names of the island in this map, see Atlas.
static func net(of: WorldMap, before := "") -> Dictionary[Vector2i, Array]:
	var graph := of.graph
	var names := {}
	var roads := {}
	for chain in WAYS:
		for i in chain.size():
			names[of.names[before + chain[i]]] = chain[i]
			if i > 0:
				roads[of.road_between(before + chain[i - 1], before + chain[i])] = true
	var out: Dictionary[Vector2i, Array] = {}
	for from: int in roads:
		for forward: bool in [true, false]:
			var road := graph.roads[from]
			var list := []
			for into in graph.links[road.b if forward else road.a]:
				if into != from and roads.has(into):
					var turn := _turn(graph, names, from, into, road.b if forward else road.a)
					if turn:
						list.append(turn)
			out[Vector2i(from, int(forward))] = list
	var changed := true
	while changed:  # nothing that ends where it cannot turn
		changed = false
		for key: Vector2i in out.keys():
			for turn: Turn in out[key].duplicate():
				if not out.has(onto(graph, turn)):
					out[key].erase(turn)
			if out[key].is_empty():
				out.erase(key)
				changed = true
	for list: Array in out.values():
		for turn: Turn in list:
			_finish(graph, turn)
	return out


## The road and direction a turn leads to.
static func onto(graph: RoadGraph, turn: Turn) -> Vector2i:
	return Vector2i(turn.into, int(graph.roads[turn.into].a == turn.junction))


static func _turn(graph: RoadGraph, names: Dictionary, from: int, into: int, junction: int) -> Turn:
	var a := graph.roads[from]
	var b := graph.roads[into]
	var key := "%s %s %s" % [names[a.a if a.b == junction else a.b], names[junction], names[b.b if b.a == junction else b.a]]
	if names[junction] in TOWN and not TURNS.has(key):
		return null
	var row: Array = TURNS.get(key, PLAIN)
	var turn := Turn.new()
	turn.from = from
	turn.into = into
	turn.junction = junction
	turn.leaves = row[0]
	turn.joins = row[1]
	turn.bow = row[2]
	return turn


static func _finish(graph: RoadGraph, turn: Turn) -> void:
	var way := track(graph, turn)
	var poses := follow(way)
	var high := graph.junctions[turn.junction].y
	turn.length = 0.0
	for i in range(1, turn.curve.size()):
		turn.length += turn.curve[i].distance_to(turn.curve[i - 1])
	var middle := _flat(graph.junctions[turn.junction])
	turn.angle = Vector2(poses[0].x, poses[0].y).angle_to(Vector2(poses[-1].x, poses[-1].y))
	for i in range(0, way.size(), 4):
		var ahead := Vector2(poses[i].x, poses[i].y)
		var tail := Vector2(poses[i].z, poses[i].w)
		for p: Vector2 in [way[i] + ahead * (REAR + 1.5), way[i], tail.lerp(way[i], 0.5), tail]:
			if p.distance_to(middle) < 13.0:
				turn.swept.append(Vector3(p.x, high, p.y))


## How much further back others wait where such a lorry turns: (road, 1 if from its a, lane) -> metres, see RoadGraph.
static func hold_back(graph: RoadGraph, all: Dictionary[Vector2i, Array]) -> Dictionary[Vector3i, float]:
	const WAITS := Vector3(1.0, -4.3, 5.2)
	const MOST := 14.0
	var out: Dictionary[Vector3i, float] = {}
	for list: Array in all.values():
		for turn: Turn in list:
			if absf(turn.angle) < 0.45:
				continue
			var bodies: Array[PackedVector2Array] = []
			var way := track(graph, turn)
			var poses := follow(way)
			for i in range(0, way.size(), 2):
				var ahead := Vector2(poses[i].x, poses[i].y)
				var tail := Vector2(poses[i].z, poses[i].w)
				var box := (way[i] + ahead * PIN - tail).normalized()
				bodies.append(_outline(way[i] + ahead * REAR, ahead, NOSE))
				bodies.append(_outline(tail + box * AXLES, box, TAIL))
			for road in graph.links[turn.junction]:
				var facts := graph.roads[road]
				var forward := facts.b == turn.junction
				for lane in facts.lanes:
					if road == turn.from and lane == facts.lanes - 1:
						continue
					var spot := graph.lane_transform(road, forward, lane, facts.length - TrafficDriver.INSET - 2.5)
					var back := 0.0
					while back < MOST and bodies.any(func(body: PackedVector2Array) -> bool:
							return not Geometry2D.intersect_polygons(body, TramLines._outline(spot.translated_local(Vector3(0, 0, back)), WAITS.x, WAITS.y, WAITS.z)).is_empty()):
						back += 0.5
					var key := Vector3i(road, int(forward), lane)
					if back > out.get(key, 0.0):
						out[key] = back
	return out


static func _outline(middle: Vector2, ahead: Vector2, half: float) -> PackedVector2Array:
	var right := Vector2(-ahead.y, ahead.x) * (HALF + 0.2)
	return PackedVector2Array([middle + ahead * half - right, middle + ahead * half + right, middle - ahead * half + right, middle - ahead * half - right])
