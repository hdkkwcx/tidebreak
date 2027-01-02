class_name TarrowBar
extends PortKit
## The Eighth Bell, where the watch ends: a low house of basalt between warehouses, older than all of them, with warm windows and a bell over the door.

const PLACE := &"tarrow_bar"
const F := 0.24
const ROOM := Rect2(-9.6, 4.0, 19.2, 11.0)
const TALL := 3.5
const BAR_Z := 11.4
const STOOLS: Array[float] = [-3.6, -2.2, 0.2, 1.6, 3.0]  # the third is hers
const HER_STOOL := Vector3(0.2, F + 0.33, BAR_Z - 0.62)
const TIMBER := Color(0.24, 0.14, 0.08)
const BACK := 15.0


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {PLACE: SiteKit.describe(site, Vector3(ROOM.position.x, F, ROOM.position.y), Vector3(ROOM.end.x, F + TALL, ROOM.end.y), Vector3(0, F, 3.4), Vector3(-1.0, F, BAR_Z - 0.75), 180.0, Vector3(-1.0, F, BAR_Z + 1.35), 0.0)}


static func outline(_map: WorldMap, site: WorldMap.Site) -> void:
	CivicKit.far_mass(site, Vector3(-10.4, 0, 3.4), Vector3(10.4, 4.2, 15.8), Color(0.30, 0.30, 0.31), 4.0, 3.2, 0.8)
	CivicKit.far_hip(site, -10.4, 10.4, 3.4, 15.8, 4.2, 0.75, Color(0.22, 0.25, 0.27))


func draw() -> void:
	_outside()
	into_room()
	_inside()
	leave_room(PLACE, Vector3(ROOM.position.x, F, ROOM.position.y), Vector3(ROOM.end.x, F + TALL, ROOM.end.y))
	_parts.rooms[-1].merge({"dim": 0.62, "fill": 0.7, "tint": Color(1.0, 0.70, 0.42)})
	_guests()


func _outside() -> void:
	kit.paving(-12.0, 0.0, 12.0, 18.0, Color(0.95, 0.94, 0.92), 14, 0.06)
	kit.block(Vector3(-10.6, -0.3, 3.3), Vector3(10.6, F, 15.9), BASALT, 16, &"stone")
	kit.box(Vector3(-1.6, 0, 2.5), Vector3(1.6, 0.13, 3.4), TRIM)
	kit.wall(Vector3(-1.6, -0.2, 2.5), Vector3(1.6, 0.13, 3.4), &"stone")
	# Walls a metre thick would not surprise anybody; these are eighty centimetres.
	civic.wall_run(Vector3(-10.4, 0, 3.4), Vector3(10.4, 0, 3.4), 0.6, 4.2, [[1.6, 3.6, 1.25, 3.0], [5.0, 7.0, 1.25, 3.0], [9.55, 11.25, 0.0, F + 2.35], [13.8, 15.8, 1.25, 3.0], [17.2, 19.2, 1.25, 3.0]], BASALT, 16)
	kit.block(Vector3(-10.4, 0, 15.0), Vector3(10.4, 4.2, 15.8), BASALT, 16, &"stone")
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(minf(side * 9.6, side * 10.4), 0, 4.0), Vector3(maxf(side * 9.6, side * 10.4), 4.2, 15.0), BASALT, 16, &"stone")
	for x: float in [-7.8, -4.4, 4.4, 7.8]:
		panes(Vector3(x + 1.0, 1.25, 3.62), Vector3(x - 1.0, 1.25, 3.62), 1.75, 4, 3, 2.2, Color(0.16, 0.10, 0.06))
		kit.box(Vector3(x - 1.25, 1.05, 3.16), Vector3(x + 1.25, 1.25, 3.5), TRIM)
		kit.box(Vector3(x - 1.3, 3.0, 3.24), Vector3(x + 1.3, 3.32, 3.5), TRIM)
		for side: float in [-1.0, 1.0]:  # shutters, painted once
			kit.box(Vector3(x + side * 1.4 - 0.34, 1.25, 3.3), Vector3(x + side * 1.4 + 0.34, 3.0, 3.38), Color(0.12, 0.32, 0.31))
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(minf(side * 0.85, side * 1.15), F, 3.28), Vector3(maxf(side * 0.85, side * 1.15), F + 2.5, 3.5), TRIM)
	kit.box(Vector3(-1.25, F + 2.35, 3.24), Vector3(1.25, F + 2.7, 3.5), TRIM)
	civic.hip(-10.4, 10.4, 3.4, 15.8, 4.2, 0.75, 0.6)
	kit.wall(Vector3(-7.0, 4.2, 6.0), Vector3(7.0, 6.6, 13.2), &"stone")
	kit.block(Vector3(6.2, 4.6, 10.2), Vector3(7.5, 9.8, 11.4), BASALT, 16, &"stone")
	kit.box(Vector3(6.05, 9.8, 10.05), Vector3(7.65, 10.0, 11.55), TRIM)
	# A dormer with one lit window: the landlady never sleeps.
	kit.box(Vector3(-4.9, 5.3, 4.9), Vector3(-3.1, 6.7, 7.4), BASALT, 16)
	kit.light(Vector3(-4.6, 5.55, 4.86), Vector3(-3.4, 6.5, 4.9), Color(1.0, 0.62, 0.30), 0.1, 2.2)
	civic.gable(-5.0, -3.0, 4.9, 8.4, 6.7, 0.8, 0.2)
	# The sign: a brass bell on an iron arm, and the name in lamps over the door.
	kit.box(Vector3(-2.75, 3.0, 2.42), Vector3(2.75, 3.95, 2.54), Color(0.08, 0.20, 0.20))
	for y: float in [3.0, 3.95]:
		_rod(Vector3(-2.8, y, 2.44), Vector3(2.8, y, 2.44), 0.05, GOLD, 5)
	for x: float in [-2.4, 2.4]:
		_rod(Vector3(x, 3.9, 2.5), Vector3(x, 4.3, 3.0), 0.03, IRONWORK, 4)
	kit.words("THE EIGHTH BELL", Vector3(0, 3.48, 2.4), 0.5, Color(1.0, 0.72, 0.36), 2.4, 0.0, &"title")
	_rod(Vector3(4.4, 3.9, 3.4), Vector3(4.4, 3.9, 1.5), 0.05, IRONWORK, 6)
	_rod(Vector3(4.4, 3.35, 3.4), Vector3(4.4, 3.86, 2.1), 0.03, IRONWORK, 5)
	_bell(Vector3(4.4, 3.72, 1.75), 0.44)
	for x: float in [-9.0, -6.1, 6.1, 9.0]:
		civic.wall_lantern(Vector3(x, 2.5, 3.4), Vector3.FORWARD)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(0, 3.6 - 6.1, 3.6)))
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(-6.0, 3.0 - 6.1, 3.4)))
	for side: float in [-1.0, 1.0]:
		kit.table(Vector3(side * 5.8, 0.06, 1.5), 0.0, Vector2(15, 1), 0.6)
		kit.table(Vector3(side * 8.8, 0.06, 1.6), 20.0, Vector2(16, 23), 0.5)
		for i in 2:
			_cask(Vector3(side * 2.9, 0.06, 2.5 - i * 0.02) + Vector3(side * i * 0.72, 0, 0), 0.34, 0.9)
	kit.spot(Vector3(-2.2, 0.06, 1.4), 200.0, &"Idle_TalkingPhone", &"dockworker", Vector2(17, 3), 0.5)
	kit.spot(Vector3(3.3, 0.06, 1.0), 70.0, &"Idle_Talking", &"gang", Vector2(19, 4), 0.6)
	kit.spot(Vector3(4.2, 0.06, 1.3), 250.0, &"Idle_FoldArms", &"dockworker", Vector2(19, 4), 0.6)


func _bell(at: Vector3, size: float) -> void:
	for piece: Array in [[0.0, 0.05, 0.28, 0.5], [0.3, 0.5, 0.75, 0.62], [0.75, 0.62, 1.0, 0.8], [1.0, 0.8, 1.15, 1.05]]:
		_solid.column(Transform3D(_xf.basis, _xf * at), size * piece[3], size * piece[1], -size * piece[2], -size * piece[0], 16, paint(GOLD), false)
	_rod(at + Vector3.UP * 0.08, at, 0.04, IRONWORK, 5)
	_rod(at - Vector3.UP * size * 0.6, at - Vector3.UP * size * 1.25, size * 0.1, IRONWORK, 6)


func _cask(at: Vector3, radius: float, tall: float) -> void:
	var wood := Color(0.40, 0.25, 0.13)
	_drum(at, radius * 0.86, tall * 0.5, wood, 14, radius)
	_drum(at + Vector3.UP * tall * 0.5, radius, tall * 0.5, wood, 14, radius * 0.86)
	for y: float in [0.1, 0.42, 0.55, 0.85]:
		_drum(at + Vector3.UP * tall * y, radius * 1.01, 0.04, IRON, 14)
	_wall(at - Vector3(radius, 0, radius) * 0.8, at + Vector3(radius * 0.8, tall, radius * 0.8))


func _inside() -> void:
	var x0 := ROOM.position.x
	var x1 := ROOM.end.x
	var z0 := ROOM.position.y
	# Boards, panels, beams black with a hundred years of smoke.
	for i in 24:
		var x := lerpf(x0, x1, i / 24.0)
		_box(Vector3(x, F - 0.05, z0 - 0.6), Vector3(x + (x1 - x0) / 24.0 - 0.012, F + 0.012, BACK), Color(0.36, 0.22, 0.12) * (0.85 + 0.1 * ((i * 7) % 4)), 11, 4)
	_box(Vector3(x0, F + TALL, z0), Vector3(x1, F + TALL + 0.06, BACK), Color(0.52, 0.42, 0.28))
	for i in 6:
		var x := lerpf(x0 + 1.2, x1 - 1.2, i / 5.0)
		_box(Vector3(x - 0.13, F + TALL - 0.3, z0), Vector3(x + 0.13, F + TALL, BACK), TIMBER)
	_box(Vector3(x0, F, BACK - 0.03), Vector3(x1, F + TALL, BACK), Color(0.46, 0.34, 0.21))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(minf(side * 9.6, side * 9.56), F, z0), Vector3(maxf(side * 9.6, side * 9.56), F + TALL, BACK), Color(0.46, 0.34, 0.21))
		_box(Vector3(minf(side * 9.6, side * 9.5), F, z0), Vector3(maxf(side * 9.6, side * 9.5), F + 1.3, BACK), TIMBER)
		_box(Vector3(minf(side * 9.6, side * 9.44), F + 1.3, z0), Vector3(maxf(side * 9.6, side * 9.44), F + 1.37, BACK), OAK)
	for run: Array in [[-9.6, -8.9], [-6.7, -5.5], [-3.3, -0.9], [0.9, 3.3], [5.5, 6.7], [8.9, 9.6]]:
		_box(Vector3(run[0], F, z0), Vector3(run[1], F + TALL, z0 + 0.03), Color(0.46, 0.34, 0.21))
		_box(Vector3(run[0], F, z0), Vector3(run[1], F + 1.0, z0 + 0.07), TIMBER)
	# The counter, rubbed by elbows, with a foot rail and four pumps.
	_block(Vector3(-4.8, F, BAR_Z - 0.25), Vector3(4.2, F + 1.06, BAR_Z + 0.35), TIMBER)
	for i in 9:
		_box(Vector3(-4.7 + i * 0.99, F + 0.2, BAR_Z - 0.28), Vector3(-3.85 + i * 0.99, F + 0.94, BAR_Z - 0.25), OAK.darkened(0.2))
	_box(Vector3(-4.95, F + 1.06, BAR_Z - 0.4), Vector3(4.35, F + 1.13, BAR_Z + 0.42), Color(0.42, 0.22, 0.10))
	_rod(Vector3(-4.8, F + 0.2, BAR_Z - 0.44), Vector3(4.2, F + 0.2, BAR_Z - 0.44), 0.026, GOLD, 8)
	_block(Vector3(3.6, F, BAR_Z + 0.35), Vector3(4.2, F + 1.06, 13.0), TIMBER)
	_box(Vector3(3.5, F + 1.06, BAR_Z + 0.35), Vector3(4.35, F + 1.13, 13.0), Color(0.42, 0.22, 0.10))
	for i in 4:
		var x := -2.9 + i * 0.26
		_rod(Vector3(x, F + 1.13, BAR_Z + 0.1), Vector3(x, F + 1.45, BAR_Z + 0.1), 0.026, GOLD, 8)
		_rod(Vector3(x, F + 1.45, BAR_Z + 0.1), Vector3(x, F + 1.7, BAR_Z + 0.16), 0.02, [RUST, TEAL, CREAM, TIMBER][i], 6)
	for x in STOOLS:
		_high_stool(Vector3(x, F, BAR_Z - 0.62))
	for i in 7:
		_drum(Vector3(2.1 + (i % 4) * 0.13, F + 1.13, BAR_Z + 0.05 + (i / 4) * 0.14), 0.036, 0.11, Color(0.70, 0.78, 0.76), 8, 0.042)
	# Bottles to the ceiling and the eight bells between them, each from a ship that will not need it again.
	_block(Vector3(-4.8, F, BACK - 0.5), Vector3(4.2, F + 0.95, BACK - 0.03), TIMBER)
	_box(Vector3(-4.7, F + 1.05, BACK - 0.06), Vector3(4.1, F + 2.5, BACK - 0.03), Color(0.26, 0.28, 0.26))
	for row in 3:
		var y := F + 0.97 + row * 0.5
		_box(Vector3(-4.8, y - 0.03, BACK - 0.36), Vector3(4.2, y, BACK - 0.03), OAK.darkened(0.25))
		strip(Vector3(-4.7, y - 0.05, BACK - 0.33), Vector3(4.1, y - 0.035, BACK - 0.3), 1.7, Color(1.0, 0.62, 0.28))
		var x := -4.65
		while x < 4.05:
			if _random.randf() < 0.9:
				_bottle(Vector3(x, y, BACK - _random.randf_range(0.14, 0.24)), _random.randf_range(0.22, 0.34), BOTTLE[_random.randi_range(0, BOTTLE.size() - 1)])
			x += _random.randf_range(0.1, 0.17)
	_rod(Vector3(-4.6, F + 3.1, BACK - 0.35), Vector3(4.0, F + 3.1, BACK - 0.35), 0.03, IRONWORK, 6)
	for i in 8:
		_bell(Vector3(-4.1 + i * 1.09, F + 3.02, BACK - 0.35), [0.13, 0.15, 0.14, 0.17, 0.13, 0.16, 0.15, 0.25][i])
	kit.words("ENGAGE  .  PATIENCE  .  MORROW  .  GREY SISTER  .  HALF MOON  .  TERN  .  LAST PENNY  .  EIGHTH BELL", Vector3(-0.3, F + 2.63, BACK - 0.05), 0.085, GOLD, 0.8, 0.0)
	# The stove on the east side with two chairs that nobody gives up.
	_block(Vector3(7.5, F, 12.6), Vector3(9.5, F + 0.16, 14.8), Color(0.25, 0.25, 0.26), 16)
	_drum(Vector3(8.6, F + 0.16, 13.8), 0.42, 1.0, IRON, 16, 0.38)
	_drum(Vector3(8.6, F + 1.16, 13.8), 0.46, 0.08, IRON, 16)
	_rod(Vector3(8.6, F + 1.2, 13.8), Vector3(8.6, F + TALL, 13.8), 0.1, IRON, 8)
	_wall(Vector3(8.15, F, 13.35), Vector3(9.05, F + 1.3, 14.25))
	strip(Vector3(8.42, F + 0.42, 13.37), Vector3(8.78, F + 0.68, 13.42), 3.4, Color(1.0, 0.42, 0.12))
	for i in 7:
		_rod(Vector3(9.15, F + 0.2 + 0.1 * (i / 3), 12.75 + 0.16 * (i % 3)), Vector3(9.5, F + 0.2 + 0.1 * (i / 3), 12.75 + 0.16 * (i % 3)), 0.06, Color(0.42, 0.28, 0.16), 6)
	# Booths along the west wall, round tables in the middle.
	for i in 3:
		_booth(Vector3(x0 + 0.05, F, 5.6 + i * 2.5))
	for i in _tables().size():
		var at: Vector3 = _tables()[i]
		_cask(at, 0.3, 0.68)
		_drum(at + Vector3.UP * 0.68, 0.5, 0.05, OAK, 18)
		_candle(at + Vector3(0.1, 0.73, 0.06))
		_drum(at + Vector3(-0.22, 0.73, 0.1), 0.04, 0.13, Color(0.62, 0.38, 0.12), 8, 0.045)
		_drum(at + Vector3(0.05, 0.73, -0.26), 0.04, 0.13, Color(0.28, 0.14, 0.07), 8, 0.045)
		for k in 3:
			_stool(at + Vector3(cos(k * 2.1 + i) * 0.85, 0, sin(k * 2.1 + i) * 0.85))
	_dartboard(Vector3(6.2, F + 1.72, BACK - 0.04))
	_piano(Vector3(-7.2, F, BACK - 0.05))
	_ring_buoy(Vector3(5.1, F + 2.2, BACK - 0.1))
	_net(Vector3(9.5, F + 3.1, 5.0), 4.4)
	for i in 5:  # ships they sailed in
		var z := 5.0 + i * 1.5
		_box(Vector3(x0 + 0.04, F + 1.9, z), Vector3(x0 + 0.08, F + 2.5, z + 0.9), TIMBER)
		_box(Vector3(x0 + 0.08, F + 1.95, z + 0.05), Vector3(x0 + 0.09, F + 2.45, z + 0.85), [Color(0.50, 0.58, 0.58), Color(0.60, 0.50, 0.34), Color(0.38, 0.46, 0.50)][i % 3])
		_box(Vector3(x0 + 0.09, F + 2.08, z + 0.2), Vector3(x0 + 0.095, F + 2.16, z + 0.7), IRON)
		_box(Vector3(x0 + 0.09, F + 2.16, z + 0.36), Vector3(x0 + 0.095, F + 2.28, z + 0.46), RUST)
	for at: Vector3 in [Vector3(-3.0, 0, 11.0), Vector3(1.4, 0, 11.0), Vector3(-7.9, 0, 5.6), Vector3(-7.9, 0, 8.1), Vector3(-7.9, 0, 10.6), Vector3(-3.4, 0, 7.4), Vector3(2.9, 0, 7.0), Vector3(6.6, 0, 9.4)]:
		var hang := Vector3(at.x, F + 2.25, at.z)
		_rod(hang + Vector3.UP * 0.2, Vector3(at.x, F + TALL, at.z), 0.012, IRON, 4)
		_drum(hang, 0.24, 0.2, Color(0.60, 0.34, 0.12), 14, 0.08)
		strip(hang + Vector3(-0.06, -0.03, -0.06), hang + Vector3(0.06, 0.06, 0.06), 3.2, Color(1.0, 0.66, 0.34))
		if at.x in [-3.0, 1.4, 6.6] or at.z in [8.1]:
			_lamps.append(hang - Vector3.UP * 0.05)


static func _tables() -> Array[Vector3]:
	return [Vector3(-3.4, F, 7.4), Vector3(2.9, F, 7.0), Vector3(6.6, F, 9.4)]


func _booth(at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var seat := at.z + side * 0.78
		_block(Vector3(at.x, F, seat - 0.24), Vector3(at.x + 1.7, F + 0.46, seat + 0.24), Color(0.36, 0.12, 0.09))
		_block(Vector3(at.x, F, minf(seat + side * 0.24, seat + side * 0.34)), Vector3(at.x + 1.75, F + 1.3, maxf(seat + side * 0.24, seat + side * 0.34)), TIMBER)
	_block(Vector3(at.x, F + 0.70, at.z - 0.34), Vector3(at.x + 1.5, F + 0.75, at.z + 0.34), OAK)
	_rod(Vector3(at.x + 1.1, F, at.z), Vector3(at.x + 1.1, F + 0.7, at.z), 0.035, IRON, 8)
	_candle(Vector3(at.x + 0.35, F + 0.75, at.z))
	_drum(Vector3(at.x + 0.9, F + 0.75, at.z + 0.14), 0.036, 0.13, Color(0.60, 0.36, 0.10), 8, 0.042)


func _guests() -> void:
	var open := Vector2(16.5, 3.8)
	for i in STOOLS.size():
		if i != 2:
			kit.spot(Vector3(STOOLS[i], F + 0.33, BAR_Z - 0.62), 180.0, &"Sitting_Idle", [&"dockworker", &"gang", &"", &"dockworker", &"civilian"][i], open, 0.75, 0, false)
	for i in 3:
		var z := 5.6 + i * 2.5
		kit.spot(Vector3(-8.9 + 0.3 * (i % 2), F, z + 0.78), 0.0, [&"Sitting_Talking", &"Sitting_Idle"][i % 2], [&"dockworker", &"office", &"gang"][i], open, 0.7, 0, false)
		kit.spot(Vector3(-8.6, F, z - 0.78), 180.0, [&"Sitting_Idle", &"Sitting_Talking"][i % 2], &"dockworker", Vector2(18, 2), 0.75, 0, false)
	for i in 3:
		var at: Vector3 = _tables()[i]
		for k in 2:
			var seat := at + Vector3(cos(k * 2.1 + i) * 0.85, 0, sin(k * 2.1 + i) * 0.85)
			kit.spot(seat, rad_to_deg(atan2(seat.x - at.x, seat.z - at.z)), [&"Sitting_Talking", &"Sitting_Idle"][k], [&"dockworker", &"civilian"][(i + k) % 2], open, 0.7, 0, false)
	kit.spot(Vector3(6.2, F, 12.5), 180.0, &"Idle_FoldArms", &"dockworker", Vector2(19, 2), 0.7, 0, false)
	kit.spot(Vector3(5.2, F, 11.9), 120.0, &"Idle_Talking", &"gang", Vector2(19, 2), 0.7, 0, false)
