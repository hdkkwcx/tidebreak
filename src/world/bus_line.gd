class_name BusLine
extends RefCounted
## The way of Port Maren's bus: a ring from the old waterfront through the Exchange and back along the terraces. Laid once with the
## town's plan, which it only reads; no house, parked car or lamp gives way to it.
## The track is where the middle of the rear axle goes. A long vehicle's front follows from that, so what it sweeps over is known
## beforehand. Everywhere else a place on the line is given for the middle of the bus, which is `REAR` further on.

## Junctions along the line; the last leads back to the first. Round this way it turns left all but twice, which a long bus does best.
const WAY: Array[String] = ["0:-58", "0:-32", "0:-8", "0:18", "0:44", "0:70", "1:78", "2:78", "3:78", "3:58", "3:40", "3:22", "2:22", "2:10", "2:-10",
	"2:-34", "2:-62", "1:-62"]
## [name, from, to, metres along, middle of its shelter, middle of its bench]. The last two are metres ahead of the middle of the bus.
## No lamp, tree or bench of the street stands before a door of a bus here; captured from the finished pavements, see test_bus_line.
const STOPS: Array[Array] = [
	["Boatyard", "0:-58", "0:-32", 52.0, 1.7, NAN],
	["Fish Steps", "0:-32", "0:-8", 50.0, 1.7, NAN],
	["Cable Car", "0:-8", "0:18", 50.0, 1.7, NAN],
	["Ferry Terminal", "0:18", "0:44", 57.0, 1.7, NAN],
	["East Quay", "0:44", "0:70", 56.0, 1.7, NAN],
	["Hospital", "3:78", "3:58", 101.0, 1.7, NAN],
	["The Exchange", "3:58", "3:40", 80.5, -5.0, NAN],
	["Tower Walk", "3:40", "3:22", 98.0, NAN, NAN],
	["High Terrace", "2:10", "2:-10", 82.0, NAN, 4.45],
	["Barber's Row", "2:-10", "2:-34", 95.0, NAN, 2.4],
	["Wash Lane", "2:-34", "2:-62", 114.0, NAN, -4.6],
	["Fire House", "2:-62", "1:-62", 35.0, NAN, 1.9],
]
const NAME := "Harbour Ring"
const NUMBER := 7
const COLOUR := Color(0.93, 0.68, 0.18)

const NOSE := 5.0  # half its length
const HALF_WIDE := 1.25
const REAR := 2.35  # the rear axle behind its middle
const BASE := 4.8  # between the axles
const DOORS: Array[float] = [-3.86, 0.05]  # their middles along the bus
const KERB_GAP := 0.14
const DRAW_IN := 22.0  # metres in which it moves over to the kerb: in less, its front wheels would climb it
const DRAW_OUT := 13.0
const HALF_STOP := 6.0  # half the length of kerb that belongs to a stop
const FASTEST := 11.0
const SIDEWAYS := 1.15  # m/s2 that people standing put up with in a bend
const PULL := 1.1  # m/s2 when setting off, and in the timetable when stopping
const DWELL := 9.0
const WAIT_AT_LIGHTS := 5.0
const SIGNAL_LINE := 3.4  # metres before a junction with lights at which its nose stops
const PLAIN_LINE := 1.0
## How it takes the corners: radius, and how far right of its lane it is before and after. Found by trying them all, see test_bus_line.
const TURNS := {"0:70": [12.0, 0.0, 0.0], "3:78": [9.5, 0.0, -1.6], "3:22": [12.0, 0.0, 0.0], "2:22": [9.5, 0.0, 0.0], "2:-62": [13.5, 0.2, -1.1], "0:-58": [11.0, -0.7, -1.6]}
const EASE := 12.0  # metres in which it moves over for that

## From this hour on so many buses are out.
const SERVICE: Array[Vector2i] = [Vector2i(0, 1), Vector2i(5, 2), Vector2i(7, 6), Vector2i(10, 4), Vector2i(15, 6), Vector2i(19, 4), Vector2i(21, 2)]


class Stop:
	var name: String
	var leg: TramLines.Leg
	var number := 0  # its place in the order of the line
	var along: float  # the middle of a bus that stands there, on the leg
	var halt: float  # the same on the line
	var shelter := NAN  # metres ahead, or none
	var bench := NAN
	var flag := 5.4  # its sign, just ahead of the front door
	var at: Transform3D  # that middle on the road; -Z is the way the buses go, so +X is the pavement

	## A place on the pavement: metres ahead of the middle of the bus, and out from the kerb.
	func spot(ahead: float, out: float) -> Vector3:
		return leg.point(along + ahead, leg.kerb + out) + Vector3.UP * WorldMap.PAVEMENT_RISE

	## The same as a frame that looks at the road.
	func frame(ahead: float, out: float) -> Transform3D:
		var right := leg.heading(along + ahead).cross(Vector3.UP).normalized()
		return Transform3D(Basis(Vector3.UP.cross(right), Vector3.UP, right), spot(ahead, out))


## A junction on the line, by where the middle of the bus is.
class Gate:
	var junction: int
	var name: String
	var enter: float  # its nose comes into the junction
	var leave: float  # its tail is as good as out of it
	var line: float  # how far before `enter` it waits
	var turn: float  # radians, to the right


var track := TramLines.Track.new()
var legs: Array[TramLines.Leg] = []
var gates: Array[Gate] = []  # gates[i] ends legs[i]
var starts := PackedFloat32Array()  # where each leg begins, for the middle of the bus: at the end of the gate before it
var stops: Array[Stop] = []
var pace := PackedFloat32Array()  # m/s allowed with the middle of the bus at each point
var arrive := PackedFloat32Array()
var depart := PackedFloat32Array()
var round := 0.0
var setbacks: Dictionary[Vector3i, float] = {}  # where cars wait further back for a bus that turns, see RoadGraph

var _map: WorldMap


## Null for a plan that has no such streets.
static func on(map: WorldMap) -> BusLine:
	return BusLine.new(map) if WAY.all(func(name: String) -> bool: return map.names.has(name)) else null


func _init(map: WorldMap, turns := TURNS) -> void:
	_map = map
	for i in WAY.size():
		legs.append(_leg(WAY[i], WAY[(i + 1) % WAY.size()]))
	for i in STOPS.size():
		_add_stop(STOPS[i])
	_lay(turns)
	_time()
	_hold_back()
	_map = null


func _leg(from: String, to: String) -> TramLines.Leg:
	var leg := TramLines.Leg.new()
	leg.road = _map.road_between(from, to)
	var road := _map.graph.roads[leg.road]
	var facts := _map.info[leg.road]
	leg.forward = road.a == _map.names[from]
	leg.length = road.length
	leg.junction = _map.names[to]
	leg.trim_in = facts.trims[0 if leg.forward else 1]
	leg.trim_out = facts.trims[1 if leg.forward else 0]
	leg.kerb = facts.half_width
	leg.pavement = facts.pavement
	leg.lane = road.lane_width * (road.lanes - 0.5)
	leg.centre = road.points.duplicate()
	if not leg.forward:
		leg.centre.reverse()
	var gone := 0.0
	for i in leg.centre.size():
		if i > 0:
			gone += leg.centre[i].distance_to(leg.centre[i - 1])
		leg.at.append(gone)
		var ahead := leg.centre[mini(i + 1, leg.centre.size() - 1)] - leg.centre[maxi(i - 1, 0)]
		ahead.y = 0.0
		leg.right.append(ahead.cross(Vector3.UP).normalized())
	return leg


func _add_stop(row: Array) -> void:
	for i in WAY.size():
		if WAY[i] == row[1] and WAY[(i + 1) % WAY.size()] == row[2]:
			var stop := Stop.new()
			stop.name = row[0]
			stop.leg = legs[i]
			stop.along = row[3]
			stop.shelter = row[4]
			stop.bench = row[5]
			stop.number = stops.size()
			stops.append(stop)


# --- The track ---------------------------------------------------------------------------------------------------

## How far from the middle of the road it drives on a leg, for the rear axle: over to the kerb at stops.
func _out(leg: TramLines.Leg, along: float) -> float:
	var out := leg.lane
	for stop in stops:
		if stop.leg == leg:
			var ahead := stop.along - along
			var dock := maxf(leg.kerb - KERB_GAP - HALF_WIDE, leg.lane)
			out = lerpf(out, dock, smoothstep(minf(DRAW_IN, stop.along - 20.0), 3.0, ahead) * smoothstep(-DRAW_OUT, -REAR, ahead))
	return out


func _lay(turns: Dictionary) -> void:
	var corners: Array[Dictionary] = []
	for i in legs.size():
		corners.append(_corner(legs[i], legs[(i + 1) % legs.size()], turns.get(WAY[(i + 1) % WAY.size()], [])))
	for i in legs.size():
		var leg := legs[i]
		var before := corners[i - 1]
		var after := corners[i]
		leg.first = track.points.size()
		var stations := maxi(ceili((float(after.from) - float(before.to)) / 1.5), 1)
		for k in stations + 1:
			var at := lerpf(before.to, after.from, float(k) / stations)
			var out := _out(leg, at) + float(before.after) * smoothstep(EASE, 0.0, at - float(before.to)) + float(after.before) * smoothstep(EASE, 0.0, float(after.from) - at)
			TramLines._append(track, leg.point(at, out))
		leg.last = track.points.size() - 1
		for p: Vector3 in after.points:
			TramLines._append(track, p)
	TramLines._append(track, track.points[0])
	track.length = track.marks[-1]
	for i in legs.size():
		var a := legs[i]
		var b := legs[(i + 1) % legs.size()]
		var gate := Gate.new()
		gate.junction = a.junction
		gate.name = WAY[(i + 1) % WAY.size()]
		gate.turn = corners[i].angle
		gate.enter = _mark(a, a.length - a.trim_out) - NOSE
		gate.leave = _mark(b, b.trim_in) + 1.0
		gate.line = SIGNAL_LINE if _map.graph.signalled[a.junction] else PLAIN_LINE
		gates.append(gate)
	for i in legs.size():
		starts.append(gates[i - 1].leave)
	for stop in stops:
		stop.halt = _mark(stop.leg, stop.along)
		var way := pose(stop.halt)
		stop.at = way


## Metres along the track beside a place on a leg.
func _mark(leg: TramLines.Leg, along: float) -> float:
	var at := leg.point(along, leg.lane)
	var best := INF
	var out := 0.0
	for n in range(leg.first - 24, leg.last + 26):
		var i := posmod(n - 1, track.points.size() - 1) + 1
		var p := Geometry3D.get_closest_point_to_segment(at, track.points[i - 1], track.points[i])
		if p.distance_squared_to(at) < best:
			best = p.distance_squared_to(at)
			out = track.marks[i - 1] + track.points[i - 1].distance_to(p)
	return out


## The way over a junction: from and to are where it leaves one leg and joins the next.
func _corner(a: TramLines.Leg, b: TramLines.Leg, how: Array) -> Dictionary:
	var angle := a.heading(a.length - a.trim_out).signed_angle_to(b.heading(b.trim_in), Vector3.DOWN)
	var level := _map.graph.junctions[a.junction].y
	var points := PackedVector3Array()
	if how.is_empty():
		var from := a.length - a.trim_out + 1.0
		var to := b.trim_in - 1.0
		var p := a.point(from, a.lane)
		var q := b.point(to, b.lane)
		var gap := p.distance_to(q)
		var c := p + a.heading(from) * gap * 0.36
		var d := q - b.heading(to) * gap * 0.36
		var steps := ceili(gap / 1.2)
		for i in range(1, steps):
			points.append(p.bezier_interpolate(c, d, q, float(i) / steps))
		return {"from": from, "to": to, "before": 0.0, "after": 0.0, "points": points, "angle": angle}
	var side := signf(angle)
	var radius: float = how[0]
	# The middle of the turn is as far from the one lane as from the other.
	var best := {}
	var least := INF
	var back := 1.0
	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	while back < 34.0:
		ring_a.append(a.point(a.length - back, a.lane + float(how[1]) + side * radius))
		ring_b.append(b.point(back, b.lane + float(how[2]) + side * radius))
		back += 0.5
	for i in range(1, ring_a.size()):
		for k in range(1, ring_b.size()):
			var near := Geometry2D.get_closest_points_between_segments(_flat(ring_a[i - 1]), _flat(ring_a[i]), _flat(ring_b[k - 1]), _flat(ring_b[k]))
			var gap := near[0].distance_to(near[1])
			if gap < least:
				least = gap
				best = {"middle": (near[0] + near[1]) * 0.5, "from": a.length - (1.0 + (i - 1 + _flat(ring_a[i - 1]).distance_to(near[0]) / maxf(_flat(ring_a[i - 1]).distance_to(_flat(ring_a[i])), 0.01)) * 0.5),
					"to": 1.0 + (k - 1 + _flat(ring_b[k - 1]).distance_to(near[1]) / maxf(_flat(ring_b[k - 1]).distance_to(_flat(ring_b[k])), 0.01)) * 0.5}
	var start := _flat(a.point(best.from, a.lane + float(how[1])))
	var end := _flat(b.point(best.to, b.lane + float(how[2])))
	var middle: Vector2 = best.middle
	var bend := (start - middle).angle_to(end - middle)
	var steps := maxi(ceili(absf(bend) * radius / 0.8), 2)
	for i in range(1, steps):
		var p := middle + (start - middle).rotated(bend * i / steps)
		var at := Vector3(p.x, level, p.y)
		at.y = TramLines._road_level(at, a, b, level)
		points.append(at)
	return {"from": best.from, "to": best.to, "before": how[1], "after": how[2], "points": points, "angle": angle, "gap": least}


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## Where the bus is with its middle so many metres along: the rear axle is on the track, and it points the way the track goes there.
func pose(along: float) -> Transform3D:
	var axle := track.place(along - REAR)
	var way := (track.place(along - REAR + 0.6) - track.place(along - REAR - 0.6)).normalized()
	return Transform3D(Basis.looking_at(way, Vector3.UP), axle + way * REAR)


## The way it points as it comes out of a leg, as TrafficSignals wants to know it.
func gate_heading(leg: int) -> Vector3:
	return legs[leg].heading(legs[leg].length)


## The leg a place lies on: up to where the tail is off the junction behind it.
func leg_at(along: float) -> int:
	along = fposmod(along, track.length)
	for i in legs.size():
		if fposmod(along - starts[i], track.length) < fposmod(starts[(i + 1) % legs.size()] - starts[i], track.length):
			return i
	return 0


## Its outline on the ground there, wider by `more`.
func outline(along: float, more := 0.0) -> PackedVector2Array:
	return TramLines._outline(pose(along), HALF_WIDE + more, -NOSE - more, NOSE + more)


# --- Other traffic -----------------------------------------------------------------------------------------------

## How much further back a car has to wait where the bus swings through its place. Like TramLines._hold_back.
func _hold_back() -> void:
	const CAR := Vector3(1.25, -4.3, 5.2)  # as wide as a lorry
	const MOST := 16.0
	for i in legs.size():
		var gate := gates[i]
		if absf(gate.turn) < 0.45:
			continue
		var swept: Array[PackedVector2Array] = []
		var length := fposmod(gate.leave - gate.enter, track.length) + 9.0
		var at := 0.0
		while at < length:
			swept.append(outline(gate.enter + at, 0.4))  # it does not keep to its track to the inch
			at += 0.5
		for road in _map.graph.links[gate.junction]:
			var facts := _map.graph.roads[road]
			var forward := facts.b == gate.junction
			for lane in facts.lanes:
				if road == legs[i].road and lane == facts.lanes - 1:
					continue  # its own lane
				var back := 0.0
				while back < MOST:
					# Along the lane, which may bend.
					var spot := _map.graph.lane_transform(road, forward, lane, facts.length - TrafficDriver.INSET - 2.5 - back)
					var car := TramLines._outline(spot, CAR.x, CAR.y, CAR.z)
					if not swept.any(func(body: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(body, car).is_empty()):
						break
					back += 0.5
				if back > 0.0:
					setbacks[Vector3i(road, int(forward), lane)] = back


# --- Time --------------------------------------------------------------------------------------------------------

func _time() -> void:
	var count := track.points.size()
	pace.resize(count)
	var most := PackedFloat32Array()
	most.resize(count)
	# The pace belongs to where the rear axle is, which is REAR behind the middle.
	for n in count:
		var before := track.place(track.marks[n] - 2.5)
		var after := track.place(track.marks[n] + 2.5)
		var bend := (track.points[n] - before).slide(Vector3.UP).angle_to((after - track.points[n]).slide(Vector3.UP)) / 2.5
		pace[n] = minf(FASTEST, sqrt(SIDEWAYS / maxf(bend, 0.0001)))
	for i in legs.size():
		var limit := _map.graph.roads[legs[i].road].speed_limit * 0.94
		for n in range(legs[i].first, legs[i].last + 1):
			pace[n] = minf(pace[n], limit)
	for turn in 2:
		for n in range(count - 2, -1, -1):
			pace[n] = minf(pace[n], sqrt(pace[n + 1] * pace[n + 1] + 2.0 * PULL * (track.marks[n + 1] - track.marks[n])))
		pace[count - 1] = minf(pace[count - 1], pace[0])
	most = pace.duplicate()
	var rest := {}
	for stop in stops:
		rest[_point_at(stop.halt)] = DWELL + 3.0
	for at: int in rest:
		most[at] = 0.4
	for gate in gates:
		if _map.graph.signalled[gate.junction]:
			var at := _point_at(gate.enter - gate.line)
			rest[at] = rest.get(at, 0.0) + WAIT_AT_LIGHTS
	for n in range(count - 2, -1, -1):
		most[n] = minf(most[n], sqrt(most[n + 1] * most[n + 1] + 2.0 * PULL * (track.marks[n + 1] - track.marks[n])))
	for n in range(1, count):
		most[n] = minf(most[n], sqrt(most[n - 1] * most[n - 1] + 2.0 * PULL * (track.marks[n] - track.marks[n - 1])))
	var clock := 0.0
	for n in count:
		if n > 0:
			clock += (track.marks[n] - track.marks[n - 1]) / maxf((most[n] + most[n - 1]) * 0.5, 0.3)
		arrive.append(clock)
		clock += rest.get(n, 0.0)
		depart.append(clock)
	round = clock


## The point of the track under the rear axle.
func _point_at(along: float) -> int:
	return clampi(track.marks.bsearch(fposmod(along - REAR, track.length)), 1, track.marks.size() - 2)


## The fastest it may go with its middle there.
func pace_at(along: float) -> float:
	var i := clampi(track.marks.bsearch(fposmod(along - REAR, track.length)), 1, pace.size() - 1)
	return minf(pace[i - 1], pace[i])


## Where the timetable has the middle of a bus so many seconds into its round.
func along(seconds: float) -> float:
	seconds = fposmod(seconds, round)
	var i := clampi(arrive.bsearch(seconds), 1, arrive.size() - 1)
	var at := track.marks[i - 1]
	if seconds > depart[i - 1]:
		at = lerpf(at, track.marks[i], clampf((seconds - depart[i - 1]) / maxf(arrive[i] - depart[i - 1], 0.001), 0.0, 1.0))
	return fposmod(at + REAR, track.length)


func seconds_at(where: float) -> float:
	where = fposmod(where - REAR, track.length)
	var i := clampi(track.marks.bsearch(where), 1, track.marks.size() - 1)
	return lerpf(depart[i - 1], arrive[i], (where - track.marks[i - 1]) / maxf(track.marks[i] - track.marks[i - 1], 0.001))


## The next stop with its halt still ahead, at least `room` metres on.
func next_stop(along: float, room := 0.0) -> Stop:
	var best: Stop
	var least := INF
	for stop in stops:
		var left := fposmod(stop.halt - along - room, track.length)
		if left < least:
			least = left
			best = stop
	return best


## How many buses are out at an hour.
static func service(hour: float) -> int:
	var out := 0
	for row in SERVICE:
		if hour >= row.x:
			out = row.y
	return out


## Whether a place on the pavement belongs to a stop.
func near_stop(at: Vector3) -> bool:
	for stop in stops:
		if stop.at.origin.distance_squared_to(at) < 400.0:
			var p := stop.at.affine_inverse() * at
			if absf(p.z) < HALF_STOP and p.x > 0.0 and p.x < stop.leg.kerb + stop.leg.pavement - stop.leg.lane + 0.6 and absf(p.y) < 2.5:
				return true
	return false
