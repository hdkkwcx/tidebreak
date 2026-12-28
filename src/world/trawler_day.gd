class_name TrawlerDay
extends RefCounted
## The working day of the trawler Marthe Elin: her course from the berth out to the fishing grounds and home, and where along it she is by
## the clock. At any hour one number says it all: how many metres of the course she has done.

enum Leg { BERTH, OUT, TOW, HAUL, TURN, HOME }

const LEAVES := 5.0
const HOME_BY := 15.0
const HOURS_PER_SECOND := 1.0 / 120.0  # of DayCycle, which this day is planned for
const STEAMING := 4.2  # metres per second
const TURNING := 2.4
const CREEPING := 1.3  # off the quay and back to it
const HAULING := 0.35  # hours with the net at the gallows
const BERTH_BEARING := -106.0  # on the fishing quay, south of the boatyard and north of the cranes
const OFF_QUAY := 6.0  # metres from the wall to her middle, clear of the slope at its foot
const ROUNDING := 34.0

static var _line: Curve3D
static var _legs: Array[Dictionary] = []  # leg, from and to in metres, hours when it begins and ends


## Where she lies overnight, bow to the north and the quay to port, at sea level.
static func berth() -> Transform3D:
	var at := WorldMap.polar(WorldMap.BAY_RADIUS - OFF_QUAY, BERTH_BEARING)
	var a := deg_to_rad(BERTH_BEARING)
	return Transform3D(Basis.looking_at(Vector3(cos(a), 0, sin(a)), Vector3.UP), Vector3(at.x, 0, at.y))


static func line() -> Curve3D:
	if _line == null:
		_plan()
	return _line


static func legs() -> Array[Dictionary]:
	if _line == null:
		_plan()
	return _legs


static func length() -> float:
	return line().get_baked_length()


## Metres along her course at an hour of the day. The two ends are the same place.
static func due(hour: float) -> float:
	hour = fposmod(hour, 24.0)
	if hour <= LEAVES:
		return 0.0
	for leg in legs():
		if hour < leg.until:
			return lerpf(leg.from, leg.to, (hour - leg.since) / (leg.until - leg.since))
	return length()


## What she is about after so many metres. While she hauls it takes the hour to tell, so `hour` decides there.
static func leg_at(along: float, hour: float) -> Leg:
	if along < 0.5 or along > length() - 0.5:
		return Leg.BERTH
	for leg in legs():
		if leg.leg == Leg.HAUL and absf(along - leg.from) < 5.0 and hour > leg.since - 0.02 and hour < leg.until:
			return Leg.HAUL
	for leg in legs():
		if leg.leg != Leg.HAUL and along <= leg.to:
			return leg.leg
	return Leg.HOME


## The middle of the ship at sea level, bow along the course. `aside` is metres to the right of it.
static func pose(along: float, aside := 0.0) -> Transform3D:
	var curve := line()
	var long := curve.get_baked_length()
	along = clampf(along, 0.0, long)
	if along < 0.01 or along > long - 0.01:
		return berth().translated_local(Vector3(aside, 0, 0))
	var at := curve.sample_baked(along)
	var way := curve.sample_baked(minf(along + 5.0, long)) - curve.sample_baked(maxf(along - 5.0, 0.0))
	return Transform3D(Basis.looking_at(way.normalized(), Vector3.UP), at).translated_local(Vector3(aside, 0, 0))


## How far along the course she passes the last crane: past the first of these she is out of the harbour, past the second back in it.
static func mouth() -> Vector2:
	var all := legs()
	return Vector2(all[1].to, all[-2].from)


static func _plan() -> void:
	var bed := berth()
	var spots: Array[Vector2] = []
	# Off the quay, round in the west of the harbour, where the ferry never comes, and out past the cranes.
	for local: Vector3 in [Vector3(0, 0, 0), Vector3(1.0, 0, -22), Vector3(13, 0, -58), Vector3(62, 0, -60)]:
		var at := bed * local
		spots.append(Vector2(at.x, at.z))
	spots.append_array([Vector2(-142, 730), Vector2(-130, 860), Vector2(-128, 1005), Vector2(-160, 1076)])  # wide of the bar off the west arm
	var marks: Array[int] = [spots.size()]  # the first of the outer ring, where the net goes over the side
	spots.append_array(_ring(1101.0, 14.0, 57.0))
	marks.append(spots.size() - 1)
	spots.append_array(_ring(1069.0, 57.0, 15.0))
	marks.append_array([spots.size() - 21, spots.size() - 1])
	spots.append_array([Vector2(-168, 1058), Vector2(-134, 1000), Vector2(-138, 860), Vector2(-160, 752)])
	for local: Vector3 in [Vector3(4.5, 0, 42), Vector3(0.8, 0, 20), Vector3(0, 0, 0)]:
		var at := bed * local
		spots.append(Vector2(at.x, at.z))
	_line = _round_off(spots)
	var metres: Array[float] = []
	for mark in marks:
		metres.append(_line.get_closest_offset(Vector3(spots[mark].x, 0, spots[mark].y)))
	var long := _line.get_baked_length()
	metres[2] = metres[1] + 55.0  # round and steady on the way back before the net goes out again
	var rows: Array[Array] = [[Leg.OUT, 0.0, 34.0, CREEPING], [Leg.OUT, 34.0, metres[0], STEAMING], [Leg.TOW, metres[0], metres[1], 0.0], [Leg.HAUL, metres[1], metres[1], 0.0],
		[Leg.TURN, metres[1], metres[2], TURNING], [Leg.TOW, metres[2], metres[3], 0.0], [Leg.HAUL, metres[3], metres[3], 0.0],
		[Leg.HOME, metres[3], long - 62.0, STEAMING], [Leg.HOME, long - 62.0, long, CREEPING]]
	# Whatever time the rest leaves over goes into towing.
	var left := HOME_BY - LEAVES
	var towed := 0.0
	for row in rows:
		if row[0] == Leg.HAUL:
			left -= HAULING
		elif row[0] == Leg.TOW:
			towed += row[2] - row[1]
		else:
			left -= (row[2] - row[1]) / row[3] * HOURS_PER_SECOND
	var hour := LEAVES
	_legs.clear()
	for row in rows:
		var takes: float = HAULING if row[0] == Leg.HAUL else left * (row[2] - row[1]) / towed if row[0] == Leg.TOW else (row[2] - row[1]) / row[3] * HOURS_PER_SECOND
		_legs.append({"leg": row[0], "from": row[1], "to": row[2], "since": hour, "until": hour + takes})
		hour += takes


## Points off the south-west coast, by degrees from south to west round the middle of the island.
static func _ring(radius: float, from: float, to: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in 12:
		var a := deg_to_rad(lerpf(from, to, i / 11.0))
		out.append(Vector2(-sin(a), cos(a)) * radius)
	return out


static func _round_off(spots: Array[Vector2]) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 2.0
	for i in spots.size():
		var p := spots[i]
		if i == 0 or i == spots.size() - 1:
			curve.add_point(Vector3(p.x, 0, p.y))
			continue
		var back := spots[i - 1] - p
		var on := spots[i + 1] - p
		var turn := absf(angle_difference(back.angle() + PI, on.angle()))
		var r := minf(ROUNDING * tan(minf(turn, 2.6) * 0.5), minf(back.length(), on.length()) * 0.49)
		if r < 0.3:
			curve.add_point(Vector3(p.x, 0, p.y))
			continue
		var bend := r / tan(turn * 0.5) * tan(turn * 0.25) * 4.0 / 3.0  # as near to an arc as a curve of this kind comes
		var a := p + back.normalized() * r
		var b := p + on.normalized() * r
		curve.add_point(Vector3(a.x, 0, a.y), Vector3.ZERO, Vector3(-back.x, 0, -back.y).normalized() * bend)
		curve.add_point(Vector3(b.x, 0, b.y), Vector3(-on.x, 0, -on.y).normalized() * bend, Vector3.ZERO)
	return curve
