class_name BusStops
extends RefCounted
## Draws the stops of Port Maren's bus in a chunk: sign, timetable, shelter or bench, and the places where people wait. Runs on a worker
## thread, after everything else on the pavements is in place. It moves nothing: where the rows of BusLine.STOPS put things, there was room.

const TEAL := Color(0.055, 0.21, 0.23)
const CREAM := Color(0.90, 0.87, 0.78)
const INK := Color(0.10, 0.14, 0.15)
const LONG := 2.0  # half a shelter
const TALL := 2.46
const FRONT := 2.42  # out from the kerb: people walk along the middle of the pavement, in front of it
const DEEP := 0.92
const RUSH: Array[Vector2] = [Vector2(6.6, 9.4), Vector2(15.4, 18.6)]
const OPEN := Vector2(5.4, 0.5)


static func draw(parts: CityParts, map: WorldMap, chunk: City.Chunk) -> void:
	for stop: BusLine.Stop in map.buses.stops:
		if map.chunk_of(stop.at.origin) != chunk.key:
			continue
		_flag(parts, stop)
		if not is_nan(stop.shelter):
			_shelter(parts, stop)
			var under: Vector3 = stop.spot(stop.shelter, FRONT + 0.3)
			chunk.lamps.append(Transform3D(stop.frame(0.0, 0.0).basis, under + Vector3.DOWN * 2.2))
		elif not is_nan(stop.bench):
			_bench(parts, stop)
		for one in waiting(stop):
			var at := stop.spot(one[0], one[1])
			var look := -stop.leg.heading(stop.along + float(one[0])).cross(Vector3.UP)
			if not String(one[2]).begins_with("Sitting"):
				look = look.rotated(Vector3.UP, 0.5 * sin(at.x * 3.0 + at.z))
			parts.spots.append(DailyLife.spot(Transform3D(Basis.looking_at(look, Vector3.UP), at), one[2], &"civilian", one[3], one[4], 0, false))


## x away from the road, z back along it, as steep as the street.
static func _frame(parts: CityParts, stop: BusLine.Stop, ahead: float, out: float) -> Transform3D:
	var p := stop.spot(ahead, out)
	var back := (stop.spot(ahead - 1.0, out) - p).normalized()
	return Transform3D(Basis(Vector3.UP.cross(back).normalized(), Vector3.UP, back), p - parts.origin)


## The sign by the front door, to be read from both sides, with the timetable below.
static func _flag(parts: CityParts, stop: BusLine.Stop) -> void:
	var xf := _frame(parts, stop, stop.flag, 0.62)
	parts.solid.column(xf, 0.12, 0.10, -0.2, 0.10, 8, SiteKit.paint(TEAL), true, 3.0)
	parts.solid.column(xf, 0.04, 0.04, 0.0, 3.05, 8, SiteKit.paint(TEAL), true, 3.0)
	TramWay._wall(parts, xf, Vector3(-0.05, 0, -0.05), Vector3(0.05, 3.0, 0.05))
	TramWay._box(parts, xf, Vector3(0.04, 2.30, -0.03), Vector3(0.80, 3.00, 0.03), CREAM)
	TramWay._box(parts, xf, Vector3(0.04, 2.58, -0.035), Vector3(0.80, 3.00, 0.035), BusLine.COLOUR)
	TramWay._box(parts, xf, Vector3(0.04, 2.25, -0.035), Vector3(0.80, 2.30, 0.035), TEAL)
	for way: float in [90.0, -90.0]:
		var z := 0.04 * signf(way)
		TramWay._words(parts, xf, str(BusLine.NUMBER), Vector3(0.42 - 0.22 * signf(way), 2.79, z), 0.28, INK, 0.8, way)
		TramWay._words(parts, xf, "BUS", Vector3(0.42 + 0.14 * signf(way), 2.79, z), 0.15, INK, 0.8, way)
		TramWay._words(parts, xf, stop.name, Vector3(0.42, 2.44, z), minf(0.11, 1.05 / stop.name.length()), INK, 0.0, way)
	# The case with the times.
	TramWay._box(parts, xf, Vector3(0.03, 1.02, -0.03), Vector3(0.42, 1.68, 0.03), TEAL)
	for way: float in [90.0, -90.0]:
		var s := signf(way)
		TramWay._box(parts, xf, Vector3(0.05, 1.05, minf(s * 0.031, s * 0.034)), Vector3(0.40, 1.65, maxf(s * 0.031, s * 0.034)), Color(0.95, 0.94, 0.90))
		TramWay._words(parts, xf, "%d  %s" % [BusLine.NUMBER, BusLine.NAME], Vector3(0.225, 1.60, 0.037 * s), 0.028, INK, 0.0, way)
		TramWay._words(parts, xf, _next_names(stop) + "\n\nDay and night\nMost at 7-10 and 15-19\nFare %d marks" % BusService.FARE, Vector3(0.225, 1.31, 0.037 * s), 0.022, INK, 0.0, way)


## The next stops, one under another.
static func _next_names(stop: BusLine.Stop) -> String:
	var names := PackedStringArray()
	for i in range(1, 6):
		names.append(BusLine.STOPS[(stop.number + i) % BusLine.STOPS.size()][0])
	return "\n".join(names)


static func _shelter(parts: CityParts, stop: BusLine.Stop) -> void:
	var xf := _frame(parts, stop, stop.shelter, FRONT)
	for z: float in [-LONG + 0.05, LONG - 0.05]:
		TramWay._box(parts, xf, Vector3(DEEP - 0.07, -0.3, z - 0.035), Vector3(DEEP, TALL, z + 0.035), TEAL)
		TramWay._box(parts, xf, Vector3(0.02, -0.3, z - 0.03), Vector3(0.07, TALL, z + 0.03), TEAL)
	TramWay._box(parts, xf, Vector3(-0.34, TALL, -LONG - 0.12), Vector3(DEEP + 0.03, TALL + 0.06, LONG + 0.12), CREAM)
	TramWay._box(parts, xf, Vector3(-0.40, TALL - 0.05, -LONG - 0.15), Vector3(-0.34, TALL + 0.24, LONG + 0.15), TEAL)
	TramWay._box(parts, xf, Vector3(-0.41, TALL - 0.09, -LONG - 0.15), Vector3(-0.33, TALL - 0.05, LONG + 0.15), BusLine.COLOUR)
	TramWay._wall(parts, xf, Vector3(-0.40, TALL - 0.05, -LONG - 0.15), Vector3(DEEP + 0.03, TALL + 0.24, LONG + 0.15))
	TramWay._words(parts, xf, stop.name, Vector3(-0.41, TALL + 0.095, 0), 0.19, CREAM, 0.7)
	parts.light(xf, Vector3(0.30, TALL - 0.03, -LONG + 0.4), Vector3(0.38, TALL - 0.002, LONG - 0.4), Color(1.0, 0.93, 0.80), 0.5, 3.0)
	TramWay._pane(parts, xf, Vector3(DEEP - 0.035, 0.18, -LONG + 0.1), Vector3(DEEP - 0.035, 0.18, LONG - 0.1), 2.0)
	TramWay._wall(parts, xf, Vector3(DEEP - 0.07, 0, -LONG), Vector3(DEEP, 2.2, LONG))
	TramWay._pane(parts, xf, Vector3(0.09, 0.18, LONG - 0.05), Vector3(DEEP - 0.09, 0.18, LONG - 0.05), 2.0)
	TramWay._wall(parts, xf, Vector3(0.04, 0, LONG - 0.08), Vector3(DEEP, 2.2, LONG - 0.02))
	_seat(parts, xf, Vector3(DEEP - 0.09, 0, 0.35), 1.35)


static func _bench(parts: CityParts, stop: BusLine.Stop) -> void:
	_seat(parts, _frame(parts, stop, stop.bench, 1.94), Vector3.ZERO, 0.8)


## Slats on iron legs, with its back edge at a place in the frame.
static func _seat(parts: CityParts, xf: Transform3D, at: Vector3, half: float) -> void:
	for x: float in [-0.33, -0.20, -0.07]:
		TramWay._box(parts, xf, at + Vector3(x - 0.055, 0.42, -half), at + Vector3(x + 0.055, 0.455, half), SiteKit.WOOD)
	for z: float in [-half + 0.15, half - 0.15]:
		TramWay._box(parts, xf, at + Vector3(-0.32, -0.05, z - 0.025), at + Vector3(-0.08, 0.42, z + 0.025), TEAL)
	TramWay._wall(parts, xf, at + Vector3(-0.39, 0, -half), at + Vector3(0, 0.46, half), &"wood")


## Where people stand or sit, turned to the road: [ahead, out, clip, hours, share]. Nobody waits right before a door.
static func waiting(stop: BusLine.Stop) -> Array[Array]:
	var out: Array[Array] = []
	if is_nan(stop.shelter):
		if not is_nan(stop.bench):
			out.append([stop.bench + 0.35, 1.94 - 0.25, &"Sitting_Idle", OPEN, 0.35])
			out.append([stop.bench - 0.35, 1.94 - 0.25, &"Sitting_Idle", RUSH[0], 0.5])
		for i in 3:
			out.append([[2.5, 1.7, 5.9][i], 0.62, [&"Stand", &"Idle_FoldArms", &"Idle_TalkingPhone"][i], [OPEN, RUSH[0], RUSH[1]][i], [0.35, 0.7, 0.7][i]])
		return out
	for shift: float in [0.45, -0.35, -1.2]:  # along the bench
		out.append([stop.shelter + shift, FRONT + DEEP - 0.09 - 0.25, &"Sitting_Idle", OPEN, 0.35])
	for i in 6:
		out.append([[2.0, -1.6, 1.3, 5.9, -2.6, 2.6][i], [1.15, 0.95, 0.85, 1.2, 1.2, 0.8][i], [&"Stand", &"Idle_FoldArms", &"Idle_TalkingPhone", &"Idle_Talking", &"Stand", &"Idle_FoldArms"][i],
			[OPEN, OPEN, RUSH[0], RUSH[0], RUSH[1], RUSH[1]][i], [0.35, 0.3, 0.7, 0.6, 0.7, 0.6][i]])
	return out
