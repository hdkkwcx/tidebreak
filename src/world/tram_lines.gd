class_name TramLines
extends RefCounted
## Where the trams of Skelmar run: the tracks of both lines, their stops, the junctions they cross, how fast they may go and
## when they are where. Made once with the island's plan; everything after that only reads it.
## Trams keep to the lane beside the kerb and swing into the inner lane before they turn right, or their middle would cut the
## corner. Both lines are rings, because the trams have doors on the right only and cannot turn back.

## Junctions along each line; the last leads back to the first.
const WAYS := {
	1: ["T2", "T1", "S1", "S2", "T2", "T3", "W2", "E2", "G01", "G11", "G21", "G31", "M1", "M2", "M3", "C4", "U1", "A1", "M3", "M2", "M1", "G31", "G21", "G11", "G01", "E2", "W2", "T3"],
	2: ["G11", "G21", "G31", "M1", "H2:180", "H1:180", "H1:240", "H1:300", "H1:0", "H1:60", "H1:120", "H1:180", "H2:180", "M1", "G31", "G21", "G20", "G10"],
}
## [name, from, to, metres along, lines, half the platform's length]
const STOPS: Array[Array] = [
	["Bridgefoot", "T2", "T1", 120.0, [1], 8.0],
	["Haulage Row", "S1", "S2", 112.0, [1], 8.0],
	["Portlight Road", "T2", "T3", 120.0, [1], 8.0],
	["Kiln Street", "T3", "W2", 165.0, [1], 8.0],
	["Weighbridge Quay", "E2", "G01", 85.0, [1], 8.0],
	["Mercery Plaza", "G11", "G21", 76.0, [1, 2], 18.0],
	["Lantern Rise", "G31", "M1", 135.0, [1, 2], 8.0],
	["Southgate", "M1", "M2", 205.0, [1], 8.0],
	["Hollin Road", "M2", "M3", 190.0, [1], 8.0],
	["Playing Fields", "M3", "C4", 160.0, [1], 8.0],
	["Hollin Green", "C4", "U1", 125.0, [1], 8.0],
	["Orchard Lane", "U1", "A1", 92.0, [1], 8.0],
	["High School", "A1", "M3", 160.0, [1], 8.0],
	["Hollin Road", "M3", "M2", 120.0, [1], 8.0],
	["Southgate", "M2", "M1", 125.0, [1], 8.0],
	["Lantern Rise", "M1", "G31", 135.0, [1, 2], 8.0],
	["Assay Street", "G31", "G21", 52.0, [2], 8.0],
	["Mercery Plaza", "G21", "G11", 75.0, [1], 8.0],
	["Weighbridge Quay", "G01", "E2", 85.0, [1], 8.0],
	["Kiln Street", "W2", "T3", 165.0, [1], 8.0],
	["Portlight Road", "T3", "T2", 100.0, [1], 8.0],
	["Drapers' Row", "G20", "G10", 75.0, [2], 8.0],
	["Hill Foot", "M1", "H2:180", 44.0, [2], 8.0],
	["Library", "H1:180", "H1:240", 132.0, [2], 8.0],
	["Court Gardens", "H1:240", "H1:300", 132.0, [2], 8.0],
	["Northgate", "H1:300", "H1:0", 140.0, [2], 8.0],
	["Town Hall", "H1:0", "H1:60", 112.0, [2], 8.0],
	["Market Hall", "H1:60", "H1:120", 128.0, [2], 8.0],
	["Bell Steps", "H1:120", "H1:180", 130.0, [2], 8.0],
	["Hill Foot", "H2:180", "M1", 43.0, [2], 8.0],
]
## The way to the depot, which nobody rides: [junctions, where its rails begin on the first road, where they end on the last].
const YARD_FROM := 3.0  # metres into the depot's plot, where its own rails begin
const YARD := [["E2", "G01", "G02", "G03", "D0"], ["D0", "G03", "G02", "G01", "G11"]]
const HOME_LINE := 1  # the line whose trams come from the depot and go back to it before her eyes
const YARD_PACE := 2.6  # m/s inside its gates
const COLOURS := {1: Color(0.92, 0.56, 0.16), 2: Color(0.16, 0.62, 0.62)}
const TOWARDS := {1: ["LANDFALL", "HOLLIN GREEN"], 2: ["COURT HILL", "MERCERY PLAZA"]}
## Between these stops, by their number on the line, the second name of TOWARDS is on the boards.
const SECOND := {1: [1, 10], 2: [5, 12]}

const PLAZA := "Mercery Plaza"
const EDGE := 1.28  # from the middle of the track to the platform
const DOOR := 3.1  # the doors' distance from the middle of a tram
const NOSE := TramModel.LENGTH * 0.5
const HALF_WIDE := 1.2
const BERTH := 8.6  # half the distance between two trams standing at the same platform
const SHIFT := 30.0  # metres over which a tram changes lane
const TIGHT := 11.0  # radius of a turn where there is room for it
const FASTEST := 11.1  # m/s
const SIDEWAYS := 0.95  # m/s2 that passengers put up with in a bend
const PULL := 1.0  # m/s2 when setting off and when stopping
const DWELL := 12.0
const WAIT_AT_LIGHTS := 5.0  # what the timetable allows for each of them
const POLE_EVERY := 30.0

## When how many trams of each line are out: [from this hour, line 1, line 2]. Between half past one and five they sleep.
const SERVICE: Array[Array] = [[0.0, 4, 3], [1.5, 0, 0], [5.0, 5, 4], [6.5, 12, 8], [9.5, 7, 5], [11.5, 9, 6], [14.0, 7, 5], [15.5, 12, 8], [18.75, 8, 6], [21.0, 5, 4]]


## One road as a tram travels it.
class Leg:
	var road: int
	var forward: bool
	var length: float
	var centre := PackedVector3Array()
	var right := PackedVector3Array()
	var at := PackedFloat32Array()
	var trim_in: float  # where the junctions end
	var trim_out: float
	var kerb: float
	var pavement: float
	var lane: float  # the usual distance of the track from the middle of the road
	var inner: float  # the same before and after turning right
	var junction: int  # at its end
	var first := 0  # its points in the track
	var last := 0

	func point(along: float, out: float) -> Vector3:
		var i := clampi(at.bsearch(along), 1, at.size() - 1)
		var t := (along - at[i - 1]) / maxf(at[i] - at[i - 1], 0.001)
		return centre[i - 1].lerp(centre[i], t) + right[i - 1].lerp(right[i], t) * out

	func heading(along: float) -> Vector3:
		var way := point(minf(along + 0.5, length), 0.0) - point(maxf(along - 0.5, 0.0), 0.0)
		way.y = 0.0
		return way.normalized()


## Where the rails lie.
class Track:
	var points := PackedVector3Array()
	var marks := PackedFloat32Array()  # metres from its start
	var hidden := PackedByteArray()  # 1 for the stretches that another track has drawn already
	var closed := true
	var length := 0.0
	var _cells := {}  # 12 m squares -> the segments near them, by their last point

	## The segments near a place.
	func near(at: Vector3) -> PackedInt32Array:
		if _cells.is_empty():
			for i in range(1, points.size()):
				var cell := Vector2i(floori(points[i].x / 12.0), floori(points[i].z / 12.0))
				for x in 3:
					for z in 3:
						var key := cell + Vector2i(x - 1, z - 1)
						if not _cells.has(key):
							_cells[key] = PackedInt32Array()
						_cells[key].append(i)
		return _cells.get(Vector2i(floori(at.x / 12.0), floori(at.z / 12.0)), PackedInt32Array())

	func place(along: float) -> Vector3:
		along = fposmod(along, length) if closed else clampf(along, 0.0, length)
		var i := clampi(marks.bsearch(along), 1, marks.size() - 1)
		return points[i - 1].lerp(points[i], (along - marks[i - 1]) / maxf(marks[i] - marks[i - 1], 0.0001))

	## Where a tram stands whose middle is here: both bogies are on the rails.
	func pose(along: float) -> Transform3D:
		var nose := place(along + TramModel.BOGIES[1])
		var tail := place(along + TramModel.BOGIES[0])
		return Transform3D(Basis.looking_at(nose - tail, Vector3.UP), (nose + tail) * 0.5)


class Stop:
	var name: String
	var lines: Array = []
	var leg: Leg
	var along: float  # on the leg
	var half: float
	var at: Transform3D  # on the track beside the middle of the platform; -Z is the way the trams go, so +X is the platform
	var berths := {}  # line -> metres before or behind the middle
	var number := 0

	func plaza() -> bool:
		return name == PLAZA

	## A place on the platform or behind it: metres along from its middle, and from the middle of the track. y is the platform's top.
	func spot(ahead: float, out: float) -> Vector3:
		var p := leg.point(along + ahead, leg.lane + out)
		p.y += TramLines.surface(self, ahead, out)
		return p


## A junction on a line.
class Gate:
	var junction: int
	var road: int  # the one it is reached by
	var halt: float  # where the nose has to stop, metres along the track
	var enter: float
	var leave: float
	var heading: Vector3


class Line:
	var number: int
	var track: Track
	var legs: Array[Leg] = []
	var gates: Array[Gate] = []
	var stops: Array[Stop] = []
	var halts := PackedFloat32Array()  # where a tram's middle comes to rest, in the order of `stops`
	var pace := PackedFloat32Array()  # m/s allowed at each point of the track
	var arrive := PackedFloat32Array()  # seconds into the round at which a tram reaches each point
	var depart := PackedFloat32Array()  # and leaves it
	var round := 0.0  # seconds for all of it
	# Only for the ways to the depot and out of it, which have two ends and no stops:
	var board := ""
	var joins := 0.0  # metres along where it leaves the line, or comes on to it
	var offset := 0.0  # what to add to a place on the stretch they share to have the same place on the line
	var berth := 0.0  # where a tram stands in the hall

	## Where the timetable has a tram that set out so many seconds ago.
	func along(seconds: float) -> float:
		seconds = fposmod(seconds, round)
		var i := clampi(arrive.bsearch(seconds), 1, arrive.size() - 1)
		if seconds <= depart[i - 1]:
			return track.marks[i - 1]
		return lerpf(track.marks[i - 1], track.marks[i], clampf((seconds - depart[i - 1]) / maxf(arrive[i] - depart[i - 1], 0.001), 0.0, 1.0))

	func seconds_at(where: float) -> float:
		where = fposmod(where, track.length)
		var i := clampi(track.marks.bsearch(where), 1, track.marks.size() - 1)
		return lerpf(depart[i - 1], arrive[i], (where - track.marks[i - 1]) / maxf(track.marks[i] - track.marks[i - 1], 0.001))

	func pace_at(where: float) -> float:
		var i := clampi(track.marks.bsearch(fposmod(where, track.length)), 1, pace.size() - 1)
		return minf(pace[i - 1], pace[i])


## What carries the wire at one place along a road.
class Span:
	var at: Vector3  # the middle of the road, for finding its chunk
	var poles: Array[Transform3D] = []  # on the ground, -Z towards the road
	var wires := PackedVector3Array()  # the tracks below, at rail height


var lines: Dictionary[int, Line] = {}
var stops: Array[Stop] = []
var yard: Array[Track] = []  # to the depot and back
var ways_home: Array[Line] = []  # from the last stop before it to a place in the hall
var ways_out: Array[Line] = []  # from the hall to where line 1 goes on
var spans: Array[Span] = []
var setbacks: Dictionary[Vector3i, float] = {}  # where cars have to wait further back, see RoadGraph
var by_chunk: Dictionary[Vector2i, Array] = {}  # chunk -> [[track, first point, last], ...]

var _map: WorldMap
var _home: WorldMap.Site  # the depot


func _init(map: WorldMap) -> void:
	_map = map
	_home = _depot()
	for number: int in WAYS:
		_lay(number)
	for i in YARD.size():
		yard.append(_yard(YARD[i], i == 1))
	_hide_doubles()
	for number: int in lines:
		_time(lines[number])
		_hold_back(lines[number])
	if _home:
		for i in TramDepot.TRACKS.size():
			_join_depot(i)
	_hang()
	_clear_parking()
	_bend_paths()
	var tracks: Array[Track] = [lines[1].track, lines[2].track]
	for track in tracks + yard:
		for i in range(1, track.points.size()):
			if track.hidden[i] == 0:
				_index(track, i)
	_map = null


func _index(track: Track, i: int) -> void:
	var list: Array = by_chunk.get_or_add(_map.chunk_of((track.points[i - 1] + track.points[i]) * 0.5), [])
	if not list.is_empty() and list[-1][0] == track and list[-1][2] == i - 1:
		list[-1][2] = i
	else:
		list.append([track, i - 1, i])


# --- Laying the track --------------------------------------------------------------------------------------------

func _leg(from: String, to: String) -> Leg:
	var leg := Leg.new()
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
	leg.inner = road.lane_width * 0.5 - 0.3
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


static func _turn(a: Leg, b: Leg) -> float:
	var from := a.heading(a.length - a.trim_out)
	var to := b.heading(b.trim_in)
	return from.signed_angle_to(to, Vector3.DOWN)  # positive to the right


func _lay(number: int) -> void:
	var way: Array = WAYS[number]
	var line := Line.new()
	line.number = number
	for i in way.size():
		line.legs.append(_leg(way[i], way[(i + 1) % way.size()]))
	line.track = _run(line.legs, true)
	lines[number] = line
	for row in STOPS:
		if not number in (row[4] as Array):
			continue
		for i in way.size():
			if way[i] == row[1] and way[(i + 1) % way.size()] == row[2]:
				_add_stop(line, line.legs[i], row)
	_sort_stops(line)
	for i in line.legs.size():
		_add_gate(line, line.legs[i], line.legs[(i + 1) % line.legs.size()])


## Turns the legs into one line of points, with a curve through every junction.
func _run(legs: Array[Leg], closed: bool) -> Track:
	var track := Track.new()
	track.closed = closed
	var curves: Array[Dictionary] = []
	for i in legs.size():
		curves.append(_curve(legs[i], legs[(i + 1) % legs.size()]) if closed or i + 1 < legs.size() else {"from": legs[i].length, "out_a": legs[i].lane, "points": PackedVector3Array()})
	for i in legs.size():
		var leg := legs[i]
		var before: Dictionary = curves[i - 1] if closed or i > 0 else {"to": 0.0, "out_b": leg.lane}
		var after := curves[i]
		var from: float = before.to
		var to: float = after.from
		leg.first = track.points.size()
		var stations := PackedFloat32Array([from])
		for at in leg.at:
			if at > from + 0.3 and at < to - 0.3:
				if at - stations[-1] > 2.6:
					stations.append((at + stations[-1]) * 0.5)
				stations.append(at)
		stations.append(to)
		var shift := minf(SHIFT, (to - from) * 0.4)
		for at in stations:
			var out: float = leg.lane + (float(before.out_b) - leg.lane) * (1.0 - smoothstep(from, from + shift, at)) + (float(after.out_a) - leg.lane) * smoothstep(to - shift, to, at)
			_append(track, leg.point(at, out))
		leg.last = track.points.size() - 1
		for p: Vector3 in after.points:
			_append(track, p)
	if closed:
		_append(track, track.points[0])
	track.length = track.marks[-1]
	track.hidden.resize(track.points.size())
	return track


static func _append(track: Track, p: Vector3) -> void:
	if track.points.is_empty():
		track.points.append(p)
		track.marks.append(0.0)
		return
	var step := p.distance_to(track.points[-1])
	if step > 0.02:
		track.points.append(p)
		track.marks.append(track.marks[-1] + step)


## The way through a junction: from and to are where it leaves one leg and joins the next.
func _curve(a: Leg, b: Leg) -> Dictionary:
	var angle := _turn(a, b)
	var out_a := a.lane
	var out_b := b.lane
	var points := PackedVector3Array()
	var level := _map.graph.junctions[a.junction].y
	if absf(angle) < 0.45:
		var from := a.length - a.trim_out
		var to := b.trim_in
		var p := a.point(from, out_a)
		var q := b.point(to, out_b)
		var gap := p.distance_to(q)
		var c := p + a.heading(from) * gap * 0.36
		var d := q - b.heading(to) * gap * 0.36
		for i in range(1, ceili(gap / 1.5)):
			points.append(p.bezier_interpolate(c, d, q, i / float(ceili(gap / 1.5))))
		return {"from": from, "to": to, "out_a": out_a, "out_b": out_b, "points": points}
	if angle > 0.0:
		out_a = a.inner
		out_b = b.inner
	var best := {}
	for more in 13:
		var from := a.length - a.trim_out - more * 0.75
		var to := b.trim_in + more * 0.75
		var p := a.point(from, out_a)
		var q := b.point(to, out_b)
		var ha := a.heading(from)
		var hb := b.heading(to)
		var meet: Variant = Geometry2D.line_intersects_line(Vector2(p.x, p.z), Vector2(ha.x, ha.z), Vector2(q.x, q.z), Vector2(hb.x, hb.z))
		if meet == null:
			continue
		var x := Vector3(meet.x, level, meet.y)
		var room := minf((x - p).dot(ha), (q - x).dot(hb))
		var bend := absf(ha.signed_angle_to(hb, Vector3.DOWN))
		var radius := room / tan(bend * 0.5)
		if room <= 0.5:
			continue
		best = {"from": from, "to": to, "x": x, "ha": ha, "hb": hb, "bend": bend, "radius": minf(radius, TIGHT)}
		if radius >= TIGHT:
			break
	if best.is_empty():
		push_error("No tram can turn at junction %d" % a.junction)
		return {"from": a.length - a.trim_out, "to": b.trim_in, "out_a": out_a, "out_b": out_b, "points": points}
	var radius: float = best.radius
	var reach := radius * tan(float(best.bend) * 0.5)
	var start: Vector3 = best.x - best.ha * reach
	var side: Vector3 = (best.ha as Vector3).cross(Vector3.UP) * signf(angle)
	var middle := start + side * radius
	var steps := ceili(radius * float(best.bend) / 0.9)
	for i in steps + 1:
		var turned := (start - middle).rotated(Vector3.DOWN * signf(angle), float(best.bend) * i / steps)
		points.append(middle + turned)
	for i in points.size():
		points[i].y = _road_level(points[i], a, b, level)
	return {"from": best.from, "to": best.to, "out_a": out_a, "out_b": out_b, "points": points}


## The surface at a point of a curve: a road's where it is still on that road, else the junction's, which is flat.
static func _road_level(at: Vector3, a: Leg, b: Leg, level: float) -> float:
	var mouth_a := a.centre[-1]
	var back := (at - mouth_a).dot(-a.heading(a.length - a.trim_out))
	if back > a.trim_out:
		return a.point(a.length - back, 0.0).y
	var on := (at - b.centre[0]).dot(b.heading(b.trim_in))
	if on > b.trim_in:
		return b.point(on, 0.0).y
	return level


## Rails for trams on their way to the depot or out of it. They end where the depot's own begin.
func _yard(way: Array, out: bool) -> Track:
	var legs: Array[Leg] = []
	for i in way.size() - 1:
		legs.append(_leg(way[i], way[i + 1]))
	var track := _run(legs, false)
	var site := _home
	if site == null:
		return track
	# The gate lies along the front: 8 m either side of its middle.
	var gate := site.front * Vector3(-7.0 if out else 7.0, 0.0, 0.0)
	var cut := Track.new()
	cut.closed = false
	var near := 0
	for i in track.points.size():
		if track.points[i].distance_to(gate) < track.points[near].distance_to(gate):
			near = i
	var inward := site.front.basis.z
	var ahead := track.points[near + 1] - track.points[near - 1]
	ahead.y = 0.0
	ahead = ahead.normalized()
	var radius := 9.0
	var x := track.points[near]
	x += ahead * (gate - x).dot(ahead)
	var turn := PackedVector3Array()
	for i in 13:
		var a := PI * 0.5 * i / 12.0
		if out:  # from the gate into the street
			turn.append(x + inward * radius * (1.0 - sin(a)) + ahead * radius * (1.0 - cos(a)))
		else:
			turn.append(x - ahead * radius * (1.0 - sin(a)) + inward * radius * (1.0 - cos(a)))
	var tip := gate + inward * YARD_FROM
	if out:
		turn.insert(0, tip)
	else:
		turn.append(tip)
	for i in turn.size():
		var here := turn[i]
		var road := _map.graph.nearest_road(here)
		var street := _map.graph.lane_transform(road.road, true, 0, road.along).origin.y
		here.y = site.front.origin.y + TramDepot.crossing_height((site.front.affine_inverse() * here).z, street - site.front.origin.y)
		turn[i] = here
	var lay := func(p: Vector3) -> void: _append(cut, p)
	if out:
		for p in turn:
			lay.call(p)
	for i in track.points.size():
		var along := (track.points[i] - x).dot(ahead)
		var close := track.points[i].distance_to(x) < 60.0
		if (not out and (not close and i < near or close and along < -radius)) or (out and (not close and i > near or close and along > radius)):
			lay.call(track.points[i])
	if not out:
		for p in turn:
			lay.call(p)
	# Leave the main line where the switch is, not a whole street before it.
	var trimmed := Track.new()
	trimmed.closed = false
	for p in cut.points:
		if _away_from_lines(p) > 0.05 or not trimmed.points.is_empty() and out:
			_append(trimmed, p)
		elif not out and not trimmed.points.is_empty():
			_append(trimmed, p)
	trimmed.length = trimmed.marks[-1]
	trimmed.hidden.resize(trimmed.points.size())
	return trimmed


## One way between the depot and the line: a stretch of the line itself, the rails in the streets, and those of one track in the hall.
func _join_depot(which: int) -> void:
	var out := which >= 2
	var main := lines[HOME_LINE]
	var names: Array = YARD[1 if out else 0]
	var way := Line.new()
	way.number = HOME_LINE
	for i in names.size() - 1:
		way.legs.append(_leg(names[i], names[i + 1]))
	var hall := TramDepot.tracks(_home)[which].points
	var street := yard[1 if out else 0].points
	var shared: Leg
	for leg in main.legs:
		if leg.road == way.legs[-1 if out else 0].road and leg.forward == way.legs[-1 if out else 0].forward:
			shared = leg
	var track := Track.new()
	track.closed = false
	if out:
		hall.reverse()
		var last := street.size() - 1  # the first place from which on it is the line
		while last > 0 and _away(main.track, street[last - 1]) < 0.05:
			last -= 1
		var from := main.track.marks.bsearch(_nearest_on(main.track, shared, street[last]) + 0.05)
		for p in hall + street.slice(0, last + 1):
			_append(track, p)
		_append(track, main.track.points[from])
		way.joins = track.marks[-1]
		way.offset = main.track.marks[from] - way.joins
		for i in range(from + 1, shared.last + 1):
			_append(track, main.track.points[i])
		way.board = "%d  %s" % [HOME_LINE, towards(HOME_LINE, way.offset + way.joins)]
	else:
		var halt := 0.0
		for i in main.stops.size():
			if main.stops[i].leg == shared or main.stops[i].leg.road == shared.road and main.stops[i].leg.forward == shared.forward:
				halt = main.halts[i]
		var from := main.track.marks.bsearch(halt - 20.0)
		var until := main.track.marks.bsearch(_nearest_on(main.track, shared, street[0]) - 0.05)
		for i in range(from, until):
			_append(track, main.track.points[i])
		way.offset = main.track.marks[from]
		way.joins = track.marks[-1]
		for p in street + hall:
			_append(track, p)
		way.board = "DEPOT"
	# A little further than the buffers, for looking ahead only.
	_append(track, track.points[-1] + (track.points[-1] - track.points[-2]).normalized() * 20.0)
	track.length = track.marks[-1]
	track.hidden.resize(track.points.size())
	way.track = track
	for leg in way.legs:
		leg.first = 0
		leg.last = track.points.size()
	way.berth = _nearest_on(track, way.legs[0], _home.front * Vector3(TramDepot.TRACKS[which], 0.04, TramDepot.FRONT_BERTH))
	way.halts.append(track.length if out else way.berth)
	for i in way.legs.size() - 1:
		_add_gate(way, way.legs[i], way.legs[i + 1])
	_time(way)
	for i in track.points.size():
		if paves(track.points[i].x, track.points[i].z):
			way.pace[i] = minf(way.pace[i], YARD_PACE)
	for i in range(track.points.size() - 2, -1, -1):
		way.pace[i] = minf(way.pace[i], sqrt(way.pace[i + 1] * way.pace[i + 1] + 2.0 * PULL * 0.9 * (track.marks[i + 1] - track.marks[i])))
	_hold_back(way)
	(ways_out if out else ways_home).append(way)


## Whether a place is in the yard of the depot, where no grass grows.
func paves(x: float, z: float) -> bool:
	if _home == null or absf(x - _home.front.origin.x) > 110.0 or absf(z - _home.front.origin.z) > 110.0:
		return false
	var p := _home.front.affine_inverse() * Vector3(x, _home.front.origin.y, z)
	return absf(p.x) < _home.width * 0.5 + 1.0 and p.z > -1.0 and p.z < _home.depth + 1.0


func _depot() -> WorldMap.Site:
	for site in _map.sites:
		if site.kind == &"tram_depot":
			return site
	return null


func _away_from_lines(at: Vector3) -> float:
	var best := INF
	for number: int in lines:
		best = minf(best, _away(lines[number].track, at))
	return best


static func _away(track: Track, at: Vector3) -> float:
	var best := INF
	for i in track.near(at):
		if absf(track.points[i].x - at.x) < 6.0 and absf(track.points[i].z - at.z) < 6.0:
			best = minf(best, Geometry3D.get_closest_point_to_segment(at, track.points[i - 1], track.points[i]).distance_to(at))
	return best


## Where two tracks are one, only the first is drawn.
func _hide_doubles() -> void:
	var before: Array[Track] = [lines[1].track]
	for track: Track in [lines[2].track] + yard:
		for i in range(1, track.points.size()):
			var middle := (track.points[i - 1] + track.points[i]) * 0.5
			for other in before:
				if _away(other, middle) < 0.03:
					track.hidden[i] = 1
		before.append(track)
	# A line that crosses its own way, or runs a road twice in the same direction, has only one pair of rails there.
	for number: int in lines:
		var track := lines[number].track
		for i in range(1, track.points.size()):
			var middle := (track.points[i - 1] + track.points[i]) * 0.5
			for k in track.near(middle):
				if k < i - 40 and absf(track.points[k].x - middle.x) < 5.0 and absf(track.points[k].z - middle.z) < 5.0 \
						and Geometry3D.get_closest_point_to_segment(middle, track.points[k - 1], track.points[k]).distance_to(middle) < 0.03:
					track.hidden[i] = 1
					break


# --- Stops and junctions -----------------------------------------------------------------------------------------

func _add_stop(line: Line, leg: Leg, row: Array) -> void:
	var stop: Stop
	for old in stops:
		if old.name == row[0] and old.leg.road == leg.road and old.leg.forward == leg.forward:
			stop = old
	if stop == null:
		stop = Stop.new()
		stop.name = row[0]
		stop.half = row[5]
		stop.leg = leg
		stop.along = _best_place(leg, row[3], stop.half)
		var here := leg.point(stop.along, leg.lane)
		stop.at = Transform3D(Basis.looking_at(leg.heading(stop.along), Vector3.UP), here)
		stop.number = stops.size()
		stops.append(stop)
	stop.lines.append(line.number)
	stop.berths[line.number] = 0.0 if stop.half < 12.0 else (BERTH if line.number == 1 else -BERTH)
	line.stops.append(stop)
	line.halts.append(_nearest_on(line.track, leg, leg.point(stop.along + float(stop.berths[line.number]), leg.lane)))


func _sort_stops(line: Line) -> void:
	var order := range(line.stops.size())
	order.sort_custom(func(a: int, b: int) -> bool: return line.halts[a] < line.halts[b])
	var sorted_stops: Array[Stop] = []
	var sorted_halts := PackedFloat32Array()
	for i: int in order:
		sorted_stops.append(line.stops[i])
		sorted_halts.append(line.halts[i])
	line.stops = sorted_stops
	line.halts = sorted_halts


## Slides a stop to where neither a street lamp, a tree nor somebody's front door is in its way.
func _best_place(leg: Leg, wanted: float, half: float) -> float:
	var road := _map.graph.roads[leg.road]
	var trim_a := _map.info[leg.road].trims[0]
	var things: Array[Vector2] = []  # [along the leg, how far the middle should keep away]
	var side := 1.0 if leg.forward else -1.0
	var first := roundi(-11.0 / RoadBuilder.LAMP_SPACING)
	for k in range(first, int(road.length / RoadBuilder.LAMP_SPACING) + 1):
		if fposmod(k, 2.0) * 2.0 - 1.0 != side:
			continue
		var lamp := trim_a + 11.0 + (k + 0.5) * RoadBuilder.LAMP_SPACING
		things.append(Vector2(lamp if leg.forward else road.length - lamp, half + 1.5))
	for lot in _map.lots:
		if lot.road != leg.road:
			continue
		var door := lot.transform.origin
		var near := _map.graph.lane_transform(leg.road, leg.forward, 0, 0.0)
		if near.origin.distance_to(door) > road.length + 60.0:
			continue
		var along := _along(leg, door)
		if (door - leg.point(along, 0.0)).dot(leg.right[0]) > 0.0 and absf((door - leg.point(along, 0.0)).length() - leg.kerb - leg.pavement) < 2.5:
			things.append(Vector2(along, 3.4))
	var best := wanted
	var least := INF
	for step in 61:
		var along := wanted + (step - 30) * 0.5
		if along < leg.trim_in + half + 9.0 or along > leg.length - leg.trim_out - half - 9.0:
			continue
		var cost := absf(along - wanted) * 0.05
		for thing in things:
			cost += maxf(thing.y - absf(along - thing.x), 0.0)
		if cost < least:
			least = cost
			best = along
	return best


static func _along(leg: Leg, at: Vector3) -> float:
	var best := INF
	var out := 0.0
	for i in range(1, leg.centre.size()):
		var p := Geometry3D.get_closest_point_to_segment(at, leg.centre[i - 1], leg.centre[i])
		if p.distance_squared_to(at) < best:
			best = p.distance_squared_to(at)
			out = leg.at[i - 1] + leg.centre[i - 1].distance_to(p)
	return out


## Metres along the track of the place nearest to a point on one of its legs.
static func _nearest_on(track: Track, leg: Leg, at: Vector3) -> float:
	var best := INF
	var out := 0.0
	for i in range(maxi(leg.first - 14, 1), mini(leg.last + 26, track.points.size())):
		var p := Geometry3D.get_closest_point_to_segment(at, track.points[i - 1], track.points[i])
		if p.distance_squared_to(at) < best:
			best = p.distance_squared_to(at)
			out = track.marks[i - 1] + track.points[i - 1].distance_to(p)
	return out


func _add_gate(line: Line, a: Leg, b: Leg) -> void:
	if _map.graph.links[a.junction].size() < 3:
		return
	var gate := Gate.new()
	gate.junction = a.junction
	gate.road = a.road
	gate.heading = a.heading(a.length - a.trim_out)
	# In front of the stop line where there is one.
	gate.halt = _nearest_on(line.track, a, a.point(a.length - a.trim_out - (6.2 if _map.graph.signalled[a.junction] else 1.2), a.lane))
	gate.enter = _nearest_on(line.track, a, a.point(a.length - a.trim_out, a.lane))
	gate.leave = _nearest_on(line.track, b, b.point(b.trim_in, b.lane))
	line.gates.append(gate)


## Finds the stop lines at which a waiting car would be brushed by a tram that turns, and how much further back it is safe.
func _hold_back(line: Line) -> void:
	const CAR := Vector3(1.0, -4.3, 5.2)  # half its width, nose and tail from its middle, which comes to rest up to 2 m over the line
	const MOST := 18.0
	for gate in line.gates:
		var waiting: Array[Array] = []
		for road in _map.graph.links[gate.junction]:
			var facts := _map.graph.roads[road]
			for lane in facts.lanes:
				var forward := facts.b == gate.junction
				var spot := _map.graph.lane_transform(road, forward, lane, facts.length - TrafficDriver.INSET - 2.5)
				if road != gate.road or not in_its_lane(line, gate, spot.origin):
					waiting.append([Vector3i(road, int(forward), lane), spot])
		var far := fposmod(gate.leave - gate.enter, line.track.length)
		if line.track.pose(gate.enter).basis.z.dot(line.track.pose(gate.enter + far).basis.z) > 0.9:
			continue
		var at := 0.0
		while at < far + 12.0:
			var body := _outline(line.track.pose(gate.enter + at), HALF_WIDE + 0.25, -NOSE, NOSE)
			for one in waiting:
				var back: float = setbacks.get(one[0], 0.0)
				while back < MOST and not Geometry2D.intersect_polygons(body, _outline((one[1] as Transform3D).translated_local(Vector3(0, 0, back)), CAR.x, CAR.y, CAR.z)).is_empty():
					back += 0.5
					setbacks[one[0]] = back
			at += 1.0


## Whether somebody who waits there is before or behind the tram, not beside it. Whoever is beside it on the same road is in the way
## of a tram that turns across their lane.
static func in_its_lane(line: Line, gate: Gate, spot: Vector3) -> bool:
	return absf((line.track.pose(gate.enter - NOSE).affine_inverse() * spot).x) < 1.6


static func _outline(at: Transform3D, half: float, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-half, from), Vector2(half, from), Vector2(half, to), Vector2(-half, to)]:
		var p := at * Vector3(corner.x, 0, corner.y)
		out.append(Vector2(p.x, p.z))
	return out


## The height of a stop's floor over the road, metres from its middle and from the track: a raised edge by the doors, sloping down to the
## pavement behind it and at both ends.
static func surface(stop: Stop, ahead: float, out: float) -> float:
	const RAISED := 0.30
	var leg := stop.leg
	var low := WorldMap.PAVEMENT_RISE
	var end := clampf((stop.half + 2.4 - absf(ahead)) / 2.4, 0.0, 1.0)
	if leg.pavement <= 0.0:
		return lerpf(low, RAISED, end)
	var flat := flat_until(stop)
	return lerpf(low, RAISED, end * (1.0 - smoothstep(0.0, 1.0, clampf((out - flat) / 1.0, 0.0, 1.0))))


## How far from the track the raised part reaches.
static func flat_until(stop: Stop) -> float:
	var leg := stop.leg
	return clampf(leg.kerb - leg.lane - 1.0, EDGE + 0.95, EDGE + 1.9)


## Nobody may park where a platform stands.
func _clear_parking() -> void:
	var keep: Array[Transform3D] = []
	var mix: Dictionary[int, StringName] = {}
	for i in _map.parking.size():
		if near_stop(_map.parking[i].origin, 3.6, 4.5):
			continue
		if _map.parking_mix.has(i):
			mix[keep.size()] = _map.parking_mix[i]
		keep.append(_map.parking[i])
	_map.parking = keep
	_map.parking_mix = mix


## Walkers pass between the shelter and the edge.
func _bend_paths() -> void:
	const SQUARE := 48.0
	var near := {}
	for stop in stops:
		for x in 3:
			for z in 3:
				near.get_or_add(Vector2i(floori(stop.at.origin.x / SQUARE) + x - 1, floori(stop.at.origin.z / SQUARE) + z - 1), []).append(stop)
	for n in _map.footpaths.size():
		var path := _map.footpaths[n]
		var moved := false
		for i in path.size():
			for stop: Stop in near.get(Vector2i(floori(path[i].x / SQUARE), floori(path[i].z / SQUARE)), []):
				var along := _along(stop.leg, path[i])
				var ahead := along - stop.along
				var out := (path[i] - stop.leg.point(along, 0.0)).dot(stop.leg.right[0]) - stop.leg.lane if absf(ahead) < 40.0 else INF
				if absf(ahead) < stop.half + 1.0 and out > 1.0 and out < TramWay.back_of(stop) + 0.2:
					path[i] = stop.spot(ahead, (EDGE + 0.45 + TramWay.shelter_from(stop)) * 0.5)
					moved = true
		if moved:
			_map.footpaths[n] = path


## Whether a place lies on a stop, on the platform or the pavement behind it, or where the trams turn into their depot.
func near_stop(at: Vector3, beside := 0.6, before := 2.4) -> bool:
	if _home and TramDepot.in_mouth(_home, at):
		return true
	for stop in stops:
		if stop.at.origin.distance_squared_to(at) > 1600.0:
			continue
		var p := stop.at.affine_inverse() * at
		if absf(p.z) < stop.half + before and p.x > 0.0 and p.x < stop.leg.kerb + maxf(stop.leg.pavement, WorldMap.VERGE) - stop.leg.lane + beside and absf(p.y) < 2.5:
			return true
	return false


# --- Time --------------------------------------------------------------------------------------------------------

func _time(line: Line) -> void:
	var track := line.track
	var count := track.points.size()
	line.pace.resize(count)
	var i := 0
	for n in count:
		while i < line.legs.size() - 1 and n > line.legs[i].last + 1:
			i += 1
		var road := _map.graph.roads[line.legs[i].road]
		# A bend is as tight as the middle of three points a few metres apart says.
		var before := track.place(track.marks[n] - 3.0)
		var after := track.place(track.marks[n] + 3.0)
		var bend := (track.points[n] - before).slide(Vector3.UP).angle_to((after - track.points[n]).slide(Vector3.UP)) / 3.0
		line.pace[n] = minf(minf(FASTEST, road.speed_limit), sqrt(SIDEWAYS / maxf(bend, 0.0001)))
	# The whole tram has to be round before it may speed up again, and it slows down in time.
	var tight := line.pace.duplicate()
	for n in count:
		var k := n
		while k > 0 and track.marks[n] - track.marks[k] < 6.0:
			k -= 1
			line.pace[n] = minf(line.pace[n], tight[k])
	for turn in 2:
		for n in range(count - 2, -1, -1):
			line.pace[n] = minf(line.pace[n], sqrt(line.pace[n + 1] * line.pace[n + 1] + 2.0 * PULL * 0.9 * (track.marks[n + 1] - track.marks[n])))
		line.pace[count - 1] = minf(line.pace[count - 1], line.pace[0])
	# What a tram makes of it when nothing is in its way.
	var most := line.pace.duplicate()
	var rest := {}
	for halt in line.halts:
		rest[clampi(track.marks.bsearch(halt), 1, count - 2)] = DWELL + 3.0
	for at: int in rest:
		most[at] = 0.4
	for gate in line.gates:
		if _map.graph.signalled[gate.junction]:
			var at := clampi(track.marks.bsearch(gate.halt - NOSE), 1, count - 2)
			rest[at] = rest.get(at, 0.0) + WAIT_AT_LIGHTS
	for n in range(count - 2, -1, -1):
		most[n] = minf(most[n], sqrt(most[n + 1] * most[n + 1] + 2.0 * PULL * (track.marks[n + 1] - track.marks[n])))
	for n in range(1, count):
		most[n] = minf(most[n], sqrt(most[n - 1] * most[n - 1] + 2.0 * PULL * (track.marks[n] - track.marks[n - 1])))
	var clock := 0.0
	for n in count:
		if n > 0:
			clock += (track.marks[n] - track.marks[n - 1]) / maxf((most[n] + most[n - 1]) * 0.5, 0.3)
		line.arrive.append(clock)
		clock += rest.get(n, 0.0)
		line.depart.append(clock)
	line.round = clock


## What the boards say somewhere on a line.
func towards(number: int, along: float) -> String:
	var line := lines[number]
	var from := line.halts[SECOND[number][0]]
	var until := line.halts[SECOND[number][1]]
	return TOWARDS[number][1 if along > from and along < until else 0]


## How many trams of a line are out at an hour.
static func service(number: int, hour: float) -> int:
	var out := 0
	for row in SERVICE:
		if hour >= float(row[0]):
			out = row[number]
	return out


## Seconds between two trams of a line at an hour, or INF while none runs.
func headway(number: int, hour: float) -> float:
	var out := service(number, hour)
	return lines[number].round / out if out > 0 else INF


# --- The wire ----------------------------------------------------------------------------------------------------

func _hang() -> void:
	var roads := {}  # road -> its legs, each once
	for number: int in lines:
		for leg in lines[number].legs:
			var list: Array = roads.get_or_add(leg.road, [])
			if not list.any(func(other: Leg) -> bool: return other.forward == leg.forward):
				list.append(leg)
	for road: int in roads:
		var list: Array = roads[road]
		var one: Leg = list[0]
		var trim_a := one.trim_in if one.forward else one.trim_out
		var trim_b := one.trim_out if one.forward else one.trim_in
		var spots: Array[float] = [trim_a + 3.4]
		# Beside a street lamp, where nothing else stands.
		var at := trim_a + 11.0 + RoadBuilder.LAMP_SPACING * 0.5 + 1.5
		while at < one.length - trim_b - 12.0:
			if at > spots[-1] + 12.0:
				spots.append(at)
			at += POLE_EVERY
		spots.append(one.length - trim_b - 3.4)
		for spot in spots:
			_span(road, list, spot)


func _span(road: int, legs: Array, at: float) -> void:
	var span := Span.new()
	for leg: Leg in legs:
		var along := at if leg.forward else leg.length - at
		var way := leg.point(along, 0.0)
		span.at = way
		var side := (leg.point(along, 1.0) - way).normalized()
		var stop := _stop_at(leg, along)
		var out := leg.kerb + (0.55 if leg.pavement > 0.0 else 1.1)
		if stop:  # behind the people who wait
			out = leg.kerb + maxf(leg.pavement, WorldMap.VERGE) - 0.22
		var foot := way + side * out + Vector3.UP * (WorldMap.PAVEMENT_RISE if leg.pavement > 0.0 else -0.1)
		span.poles.append(Transform3D(Basis(Vector3.UP.cross(side), Vector3.UP, side), foot))
		for number: int in lines:
			for other in lines[number].legs:
				if other.road == road and other.forward == leg.forward:
					var track := lines[number].track
					var near := track.place(_nearest_on(track, other, way + side * leg.lane))
					if not Array(span.wires).any(func(p: Vector3) -> bool: return p.distance_to(near) < 0.05):
						span.wires.append(near)
	spans.append(span)


func _stop_at(leg: Leg, along: float) -> Stop:
	for stop in stops:
		if stop.leg.road == leg.road and stop.leg.forward == leg.forward and absf(stop.along - along) < stop.half + 2.6:
			return stop
	return null
