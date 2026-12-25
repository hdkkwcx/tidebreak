class_name SchoolDay
extends RefCounted
## Who is where at Hollin Road High School, and when. Working days only; from the evening on there is a caretaker, and at night nobody.
## Everything is a DailyLife.Spot in the space of the site. No more than about fifty are open at once: Population holds sixty people.

const ARRIVAL := Vector2(7.7, 8.33)
const LESSONS: Array[Vector2] = [Vector2(8.33, 10.33), Vector2(10.67, 12.0), Vector2(13.0, 15.25)]
const BREAK := Vector2(10.33, 10.67)
const LUNCH := Vector2(12.0, 13.0)
const HOME := Vector2(15.25, 15.8)
const CLUBS := Vector2(15.25, 16.5)
const EVENING := Vector2(16.5, 20.5)
const OUT := SchoolSite.PAVED + 0.005
const IN := SchoolSite.FLOOR


static func fill(kit: SiteKit) -> void:
	_come_and_go(kit)
	_lessons(kit)
	_breaks(kit)
	_lunch(kit)
	_sport(kit)
	_staff(kit)


static func _stand(kit: SiteKit, at: Vector3, degrees: float, clip: StringName, role: StringName, hours: Vector2, share := 1.0, dry := true) -> void:
	kit.spot(at, degrees, clip, role, hours, share, 1, dry)
	_own_ticket(kit, hours, clip)


## Several people may have the same place at different hours, so their hours are part of what tells them apart.
static func _own_ticket(kit: SiteKit, hours: Vector2, clip: StringName) -> void:
	var spot := kit.parts.spots[-1]
	spot.ticket = absi(hash([spot.at.origin.snappedf(0.1), hours, clip]))


static func _walk(kit: SiteKit, points: Array[Vector3], role: StringName, hours: Vector2, pace: float, goes: StringName, share := 1.0, dry := false) -> void:
	kit.spot(points[0], 180.0, &"", role, hours, share, 1, dry)
	_own_ticket(kit, hours, goes)
	var spot := kit.parts.spots[-1]
	spot.pace = pace
	spot.goes = goes
	for p in points:
		spot.way.append(kit.site.front * p)


## Two or three who stand and talk, looking at each other.
static func _group(kit: SiteKit, at: Vector2, count: int, turn: float, hours: Vector2, share := 0.9, y := OUT, dry := true) -> void:
	for i in count:
		var a := deg_to_rad(turn + 360.0 * i / count)
		_stand(kit, Vector3(at.x + sin(a) * 0.55, y, at.y + cos(a) * 0.55), turn + 360.0 * i / count,
			[&"Idle_Talking", &"Idle", &"Idle_FoldArms", &"Idle_Talking"][(i + int(absf(at.x))) % 4], &"pupil", hours, share, dry)


static func _come_and_go(kit: SiteKit) -> void:
	for i in 14:
		var side := -1.0 if i % 3 == 0 else 1.0
		var x := (i % 5 - 2) * 0.7
		var street := Vector3(side * (30.0 + i * 4.6), OUT, 1.2 + (i % 3) * 0.6)
		var way: Array[Vector3] = [street, Vector3(side * 5.0, OUT, 1.6), Vector3(x, OUT, 5.0), Vector3(x, OUT, 29.0), Vector3(x * 0.6, OUT, 35.0), Vector3(x * 0.6, IN, 44.0),
			Vector3(side * 2.4, IN, 47.8), Vector3(side * (5.0 + i), IN, 47.9)]
		_walk(kit, way, &"pupil", ARRIVAL, 1.35 + 0.05 * (i % 4), &"once", 0.95)
		var back := way.duplicate()
		back.reverse()
		_walk(kit, back, &"pupil", HOME, 1.35 + 0.05 * (i % 4), &"once", 0.9)
	for i in 4:  # brought by car
		_walk(kit, [Vector3(22.0 + i * 7.0, OUT, 17.2), Vector3(13.0, OUT, 17.4), Vector3(2.0, OUT, 22.0), Vector3(1.0, OUT, 35.0), Vector3(1.0, IN, 44.0), Vector3(3.0, IN, 47.9), Vector3(12.0 + i, IN, 47.9)],
			&"pupil", ARRIVAL, 1.4, &"once", 0.8)
	_group(kit, Vector2(-4.8, 22.4), 3, 20.0, ARRIVAL)
	_group(kit, Vector2(5.2, 13.6), 2, 70.0, ARRIVAL)
	_group(kit, Vector2(-5.2, 25.8), 2, 110.0, HOME)
	_group(kit, Vector2(5.0, 9.0), 3, 45.0, HOME)
	for i in 3:
		_stand(kit, Vector3(-38.0 + i * 6.1, OUT, 8.8), 180.0 + 20.0 * i, [&"Idle", &"Fixing_Kneeling", &"Idle_TalkingPhone"][i], &"pupil", [ARRIVAL, HOME, HOME][i], 0.9)
	_stand(kit, Vector3(-3.4, OUT, 6.4), 20.0, &"Idle_Talking", &"teacher", ARRIVAL, 1.0, false)
	_stand(kit, Vector3(-3.4, OUT, 6.4), 340.0, &"Idle_FoldArms", &"teacher", HOME, 1.0, false)
	_stand(kit, Vector3(-26.0, OUT, 2.35), 0.0, &"Sitting_Idle", &"pupil", HOME, 0.8, false)  # waiting by the road
	_stand(kit, Vector3(-24.4, OUT, 1.8), 30.0, &"Idle_TalkingPhone", &"pupil", CLUBS, 0.6, false)
	for hours: Vector2 in [ARRIVAL, BREAK, HOME]:
		for i in 4:  # at the lockers
			_stand(kit, Vector3([-17.0, -10.6, 5.2, 11.8][i], IN, 46.75), 0.0, &"Interact" if i % 2 else &"Idle", &"pupil", hours, 0.8, false)


static func _lessons(kit: SiteKit) -> void:
	for hours in LESSONS:
		for r in SchoolRooms.DESK_ROWS.size():
			for c in SchoolRooms.DESK_COLUMNS.size():
				if (r * 5 + c * 3) % 7 == 6:  # nobody has this desk
					continue
				_stand(kit, Vector3(SchoolRooms.DESK_ROWS[r], IN, SchoolRooms.DESK_COLUMNS[c]), 270.0, &"Sitting_Idle", &"pupil", hours, 0.95, false)
		_stand(kit, Vector3(16.7, IN, 40.4), 90.0, &"Idle_Talking", &"teacher", hours, 1.0, false)
	for i in 4:  # a quiet club after hours
		_stand(kit, Vector3(SchoolRooms.DESK_ROWS[1 + i / 2], IN, SchoolRooms.DESK_COLUMNS[1 + i % 2]), 270.0, &"Sitting_Talking" if i % 2 else &"Sitting_Idle", &"pupil", CLUBS, 0.9, false)
	_stand(kit, Vector3(16.75, IN, 38.0), 90.0, &"Sitting_Idle", &"teacher", CLUBS, 1.0, false)


static func _breaks(kit: SiteKit) -> void:
	for hours: Vector2 in [BREAK, LUNCH]:
		var share := 0.95 if hours == BREAK else 0.55
		for i in SchoolSite.BENCHES.size():
			var bench := SchoolSite.BENCHES[i]
			var along := Vector3(0.42, 0, 0).rotated(Vector3.UP, deg_to_rad(bench.z))
			for side: float in ([-1.0, 1.0] if i % 2 == 0 else [1.0]):
				_stand(kit, Vector3(bench.x, OUT, bench.y) + along * side, bench.z, &"Sitting_Talking" if side > 0.0 else &"Sitting_Idle", &"pupil", hours, share)
		for i in 4:  # on the edge of the raised bed, backs to the tree
			_stand(kit, Vector3([-3.0, 1.2, 3.0, -1.6][i], 0.07, [61.5, 61.5, 70.5, 70.5][i]), 0.0 if i < 2 else 180.0, &"Sitting_Idle" if i % 2 else &"Sitting_Talking", &"pupil", hours, share)
		_group(kit, Vector2(-9.0, 55.0), 3, 10.0, hours, share)
		_group(kit, Vector2(9.6, 73.8), 3, 50.0, hours, share)
		_group(kit, Vector2(9.0, 56.4), 2, 80.0, hours, share)
		_stand(kit, Vector3(-6.6, OUT, 74.0), 30.0, &"Idle_FoldArms", &"teacher", hours, 1.0, false)


static func _lunch(kit: SiteKit) -> void:
	var n := 0
	for z in SchoolRooms.TABLE_ROWS:
		for run in SchoolRooms.TABLES:
			for i in 5:
				for side: float in [-1.0, 1.0]:
					n += 1
					if n * 7 % 23 > 5:
						continue
					_stand(kit, Vector3(run.x + 0.6 + i * 0.9, IN - 0.03, z + side * 0.72), 180.0 if side < 0.0 else 0.0,
						[&"Sitting_Talking", &"Sitting_Idle"][n % 2], &"pupil", LUNCH, 0.95, false)
	for i in 5:  # the queue
		_stand(kit, Vector3(5.95 - 0.08 * (i % 2), IN, 87.0 + i * 0.95), 180.0 if i else 270.0, &"Idle_Talking" if i == 3 else &"Idle", &"pupil", LUNCH, 0.9, false)
	for i in 2:
		_stand(kit, Vector3(8.4, IN, 87.8 + i * 3.6), 90.0, &"Interact" if i else &"Idle", &"shopkeeper", Vector2(11.0, 13.6), 1.0, false)


static func _sport(kit: SiteKit) -> void:
	for hours: Vector2 in [LESSONS[0], LESSONS[2], CLUBS]:
		for i in 5:
			_walk(kit, _lap(0.6 + (i % 4) * SchoolSite.LANE, i * 0.07 + 0.1 * (i % 2)), &"pupil_sport", hours, 3.0 + 0.2 * (i % 3), &"lap", 0.95, true)
		_stand(kit, Vector3(-56.0, 0.03, 107.6), 180.0, &"Idle_FoldArms", &"teacher", hours, 1.0)
	for i in 6:  # on the pitch
		var a := TAU * i / 6.0
		_stand(kit, Vector3(SchoolSite.TRACK.x + sin(a) * 4.0, 0.03, SchoolSite.TRACK.y + cos(a) * 4.0), rad_to_deg(a), &"Idle", &"pupil_sport", LESSONS[1], 0.95)
	_stand(kit, Vector3(SchoolSite.TRACK.x, 0.03, SchoolSite.TRACK.y), 200.0, &"Idle_Talking", &"teacher", LESSONS[1], 1.0)
	for i in 3:
		_stand(kit, Vector3(-66.0 + i * 1.6, 0.47, 102.55), 180.0, &"Sitting_Idle", &"pupil", CLUBS, 0.6)
	for hours: Vector2 in [LUNCH, CLUBS]:
		_group(kit, Vector2(71.0, 114.0), 3, 15.0, hours, 0.8)
		_group(kit, Vector2(84.0, 118.6), 2, 40.0, hours, 0.8)
	for hours: Vector2 in [LESSONS[0], LESSONS[1], LESSONS[2], CLUBS]:
		for i in 4:  # half of them warm up round the hall, the others wait their turn
			_walk(kit, _round(i), &"pupil_sport", hours, 2.9 + 0.15 * i, &"lap", 0.95)
			_stand(kit, Vector3(58.4 + i * 1.5, IN, 75.0), 180.0 + 12.0 * i, [&"Idle", &"Idle_Talking", &"Idle_FoldArms", &"Idle"][i], &"pupil_sport", hours, 0.95, false)
		_stand(kit, Vector3(66.0, IN, 73.4), 60.0, &"Idle_FoldArms", &"teacher", hours, 1.0, false)


## Round the floor of the gym, close to its lines.
static func _round(first: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 28:
		var a := -TAU * (i + first * 3.0) / 28.0
		out.append(Vector3(62.0 + 12.4 * signf(cos(a)) * pow(absf(cos(a)), 0.6), IN, 76.4 + 6.2 * signf(sin(a)) * pow(absf(sin(a)), 0.6)))
	return out


## Once round the track in the middle of a lane, with the infield on the left.
static func _lap(away: float, from: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 40:
		var p := SchoolSite.oval(away, from - i / 40.0)
		out.append(Vector3(p.x, 0.03, p.y))
	return out


static func _staff(kit: SiteKit) -> void:
	_stand(kit, Vector3(-5.5, IN, 41.0), 270.0, &"Idle", &"office", Vector2(7.5, 16.8), 1.0, false)
	_stand(kit, Vector3(-50.0, 0.03, 65.6), 200.0, &"Farm_Watering", &"teacher", CLUBS, 0.9)
	_stand(kit, Vector3(-52.0, 0.03, 65.8), 180.0, &"Farm_Harvest", &"pupil", CLUBS, 0.9)
	# The caretaker goes his round when all have left.
	_walk(kit, [Vector3(-3.0, OUT, 34.0), Vector3(-3.4, OUT, 8.0), Vector3(9.8, OUT, 14.0), Vector3(4.0, OUT, 30.0)] as Array[Vector3], &"dockworker", EVENING, 1.1, &"lap")
	_walk(kit, [Vector3(-16.0, IN, 48.4), Vector3(16.0, IN, 48.4)] as Array[Vector3], &"dockworker", EVENING, 0.9, &"")
	kit.parts.spots[-1].goes = &"back"  # up and down the corridor
