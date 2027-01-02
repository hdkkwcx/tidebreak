class_name TarrowYards
extends RefCounted
## The working ground of Tarrowmouth: container stacks, tank farm, lorry park, sheds, grain silos, the floating dock and the light on the mole.
## Everything is given in the island's metres, with y from Tarrow.LEVEL, and drawn chunk by chunk, since most of it is longer than a chunk.

const KINDS: Array[StringName] = [&"port_yard", &"port_tanks", &"port_lorries", &"port_sheds", &"port_silos", &"port_light"]
const BOX := Vector3(2.44, 2.6, 12.2)  # a container
const PITCH := Vector2(2.62, 12.75)  # from one to the next, across and along
const YARD := Rect2(-1785, 1204, 274, 642)
const BLOCK := 28.0  # from one block of stacks to the next
const ROWS := 6
const SECTOR := 163.0  # a block's run with the cross lane behind it
const BAYS := 12
const COLOURS: Array[Color] = [Color(0.50, 0.17, 0.11), Color(0.12, 0.25, 0.42), Color(0.16, 0.36, 0.27), Color(0.74, 0.47, 0.13), Color(0.52, 0.53, 0.52),
	Color(0.80, 0.79, 0.74), Color(0.10, 0.40, 0.44), Color(0.66, 0.28, 0.10), Color(0.33, 0.12, 0.17), Color(0.24, 0.27, 0.30)]
const TARMAC := Color(0.62, 0.64, 0.66)
const SLAB := Color(0.40, 0.40, 0.385)
const OCHRE := Color(0.83, 0.55, 0.14)
const TEAL := Color(0.10, 0.34, 0.37)
const CREAM := Color(0.86, 0.84, 0.77)
const WARM := Color(1.0, 0.86, 0.62)
const RED_LAMP := Color(1.0, 0.16, 0.10)
## Paved ground besides the quays' aprons: [area, colour, texture]
const PAVED: Array[Array] = [[Rect2(-1789, 1196, 280, 654), TARMAC, 17], [Rect2(-1826, 836, 300, 330), SLAB, 11], [Rect2(-1470, 970, 130, 100), TARMAC, 17],
	[Rect2(-1430, 1194, 220, 84), SLAB, 11], [Rect2(-1161, 1206, 62, 190), SLAB, 11], [Rect2(-1161, 1420, 62, 356), SLAB, 11]]
## [middle, radius, height, colour of its band]
const TANKS: Array[Array] = [[Vector2(-1788, 884), 22.0, 15.0, TEAL], [Vector2(-1728, 884), 22.0, 15.0, TEAL], [Vector2(-1668, 884), 22.0, 15.0, TEAL],
	[Vector2(-1788, 946), 22.0, 15.0, OCHRE], [Vector2(-1728, 946), 22.0, 15.0, OCHRE], [Vector2(-1668, 946), 22.0, 15.0, OCHRE],
	[Vector2(-1792, 1008), 15.0, 19.0, TEAL], [Vector2(-1750, 1008), 15.0, 19.0, TEAL], [Vector2(-1708, 1008), 15.0, 19.0, OCHRE], [Vector2(-1666, 1008), 15.0, 19.0, OCHRE],
	[Vector2(-1794, 1056), 11.0, 13.0, OCHRE], [Vector2(-1762, 1056), 11.0, 13.0, OCHRE], [Vector2(-1730, 1056), 11.0, 13.0, TEAL]]
const SPHERES: Array[Vector2] = [Vector2(-1588, 884), Vector2(-1588, 922), Vector2(-1588, 960), Vector2(-1588, 998)]
const FLARE := Vector2(-1548, 850)
const FLARE_HIGH := 64.0
## [x0, z0, x1, z1, roof edge, colour, how many saw teeth]
const SHEDS: Array[Array] = [[-1424.0, 1206.0, -1358.0, 1270.0, 10.0, Color(0.46, 0.20, 0.14), 6], [-1352.0, 1206.0, -1288.0, 1270.0, 10.0, TEAL, 6],
	[-1282.0, 1206.0, -1216.0, 1270.0, 10.0, Color(0.58, 0.56, 0.50), 6],
	[-1154.0, 1428.0, -1106.0, 1490.0, 9.0, Color(0.46, 0.20, 0.14), 6], [-1154.0, 1502.0, -1106.0, 1564.0, 9.0, Color(0.46, 0.20, 0.14), 6],
	[-1154.0, 1576.0, -1106.0, 1638.0, 9.0, TEAL, 6], [-1154.0, 1650.0, -1106.0, 1712.0, 9.0, TEAL, 6]]
const SILO := 8.6  # radius
const SILO_HIGH := 46.0
const DOCK := Rect2(-1054, 1505, 50, 190)  # the floating dock
const SEA := -Tarrow.LEVEL
const LIGHT := Vector2(-1171, 2052)
const LIGHT_HIGH := 34.0


## Draws the same shapes finely for a loaded chunk, and as plain colour for the outline from afar.
class Pen:
	var batch: MeshBatch
	var parts: CityParts  # null from afar
	var here: Rect2
	var own: Transform3D

	func _init(into: MeshBatch, origin: Vector3, with: CityParts = null) -> void:
		batch = into
		parts = with
		here = Rect2(SkelmarMap.local(origin.x, origin.z), Vector2.ONE * City.CHUNK)
		own = Transform3D(Basis.IDENTITY, Vector3(-here.position.x, Tarrow.LEVEL - origin.y, -here.position.y))

	func has(x: float, z: float) -> bool:
		return here.has_point(Vector2(x, z))

	func paint(colour: Color, layer := 11) -> Color:
		if parts:
			return MeshBatch.tint(colour, layer)
		return (colour * (Building.LAYER_COLOUR[layer] if layer < Building.LAYER_COLOUR.size() else Color(0.5, 0.5, 0.5))).srgb_to_linear()

	func box(low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 55) -> void:
		batch.box(own, low, high, paint(colour, layer), faces, 3.0)

	func block(low: Vector3, high: Vector3, colour: Color, layer := 11, made_of := &"stone") -> void:
		box(low, high, colour, layer)
		wall(low, high, made_of)

	func wall(low: Vector3, high: Vector3, made_of := &"stone") -> void:
		if parts:
			parts.boxes.append([own * Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low, made_of])

	func column(at: Vector3, low: float, high: float, tall: float, colour: Color, sides := 10, layer := 11) -> void:
		batch.column(own * Transform3D(Basis.IDENTITY, at), low, high, 0.0, tall, sides, paint(colour, layer), true, 3.0)

	func rod(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 5) -> void:
		batch.rod(own * from, own * to, radius, paint(colour), sides)

	func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, layer := 11) -> void:
		var u := Vector2(3.0, 1.0)
		batch.quad(own * a, own * b, own * c, own * d, paint(colour, layer), u, u, u, u)

	func light(low: Vector3, high: Vector3, colour: Color, day := 0.1, night := 6.0) -> void:
		if parts:
			parts.light(own, low, high, colour, day, night)

	func lamp(at: Vector3) -> void:
		if parts:
			var p := SkelmarMap.at(Vector2(at.x, at.z))
			parts.lamps.append(Transform3D(Basis.IDENTITY, Vector3(p.x, Tarrow.LEVEL + at.y, p.y)))

	func ball(at: Vector3, radius: float, colour: Color, sides := 14) -> void:
		var rings := sides / 2
		var point := func(i: int, k: int) -> Vector3:
			var up := PI * k / rings - PI * 0.5
			var round_ := TAU * i / sides
			return at + Vector3(cos(round_) * cos(up), sin(up), -sin(round_) * cos(up)) * radius
		for k in rings:
			for i in sides:
				face(point.call(i, k), point.call(i + 1, k), point.call(i + 1, k + 1), point.call(i, k + 1), colour)


## No parking places: they would shift the numbers of the island's others. The lorries here belong to TrailerYard.
static func plan(_map: SkelmarMap, _site: WorldMap.Site) -> void:
	pass


static func rooms(_site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {}


## Nothing by the plot: see draw_chunk().
static func draw(_kit: SiteKit) -> void:
	pass


static func draw_chunk(parts: CityParts, chunk: City.Chunk) -> void:
	var pen := Pen.new(parts.solid, chunk.origin, parts)
	if _is_port(pen.here):
		_all(pen)


static func draw_far(far: MeshBatch, origin: Vector3) -> void:
	var pen := Pen.new(far, origin)
	if not _is_port(pen.here):
		return
	_all(pen)
	while far.uv2s.size() < far.points.size():
		far.uv2s.append(Vector2(-1, 0))


static func _is_port(here: Rect2) -> bool:
	return here.intersects(Rect2(-1840, 820, 1152, 1244))


static func _all(pen: Pen) -> void:
	_ground(pen)
	_stacks(pen)
	_gantries(pen)
	_masts(pen)
	_tanks(pen)
	_lorries(pen)
	for shed in SHEDS:
		_shed(pen, shed)
	_silos(pen)
	_dock(pen)
	_ship_in_dock(pen)
	_jetty(pen)
	_light(pen)
	if pen.parts:
		_people(pen)


static func chance(a: int, b: int, c: int) -> float:
	return float(absi(hash(Vector3i(a, b, c))) % 10007) / 10007.0


static func _ground(pen: Pen) -> void:
	for area: Array in PAVED:
		var part := (area[0] as Rect2).intersection(pen.here)
		if not part.has_area():
			continue
		if not pen.parts:
			pen.box(Vector3(part.position.x, -0.5, part.position.y), Vector3(part.end.x, 0.03, part.end.y), area[1], area[2], 4)
			continue
		for ix in range(floori(part.position.x / 16.0), ceili(part.end.x / 16.0)):
			for iz in range(floori(part.position.y / 16.0), ceili(part.end.y / 16.0)):
				var slab := Rect2(ix * 16.0, iz * 16.0, 16.0, 16.0).intersection(part)
				if slab.has_area():
					pen.box(Vector3(slab.position.x + 0.02, -0.4, slab.position.y + 0.02), Vector3(slab.end.x - 0.02, 0.05, slab.end.y - 0.02), area[1] * (0.93 + 0.12 * chance(ix, iz, 5)), area[2], 4)


# --- People --------------------------------------------------------------------------------------------------------

## The three shifts: most by day, fewer in the evening, a handful through the night. They go on in the rain.
const SHIFTS: Array[Array] = [[Vector2(6.0, 14.0), 0.85], [Vector2(14.0, 22.0), 0.7], [Vector2(22.0, 6.0), 0.4]]
## [x, z, degrees turned from looking north, what they do]
const POSTS: Array[Array] = [[-1455.0, 1420.0, 90.0, &"Idle_TalkingPhone"], [-1456.0, 1560.0, -90.0, &"Idle_FoldArms"], [-1470.0, 1660.0, 60.0, &"Idle_Talking"], [-1471.3, 1659.4, -120.0, &"Idle_Talking"],
	[-1462.0, 1760.0, -90.0, &"Stand"], [-1500.0, 1880.0, 180.0, &"Idle_FoldArms"], [-1435.0, 1202.0, 0.0, &"Idle_TalkingPhone"], [-1355.0, 1204.0, 30.0, &"Idle_Talking"], [-1354.2, 1202.7, -150.0, &"Idle_Talking"],
	[-1285.0, 1275.0, 180.0, &"Stand"], [-1164.0, 1446.0, 90.0, &"Idle_FoldArms"], [-1102.0, 1520.0, -90.0, &"Idle_Talking"], [-1100.8, 1520.3, 90.0, &"Idle_Talking"], [-1164.0, 1600.0, 90.0, &"Fixing_Kneeling"],
	[-1102.0, 1680.0, -90.0, &"Stand"], [-1066.0, 1538.0, -90.0, &"Idle_TalkingPhone"], [-1068.0, 1620.0, -90.0, &"Idle_FoldArms"], [-1066.0, 1700.0, -90.0, &"Fixing_Kneeling"], [-1565.0, 2049.0, 180.0, &"Fixing_Kneeling"],
	[-1552.0, 2046.0, 180.0, &"Idle_FoldArms"], [-1755.0, 1138.0, 0.0, &"Idle_Talking"], [-1754.0, 1136.8, 180.0, &"Idle_Talking"], [-1636.0, 1010.0, 90.0, &"Fixing_Kneeling"], [-1390.0, 1020.0, 0.0, &"Idle_TalkingPhone"],
	[-1196.0, 1400.0, 90.0, &"Stand"], [-1194.0, 1520.0, 90.0, &"Idle_TalkingPhone"]]
## Rounds on foot, in the island's metres.
const ROUNDS: Array[Array] = [[Vector2(-1452, 1400), Vector2(-1452, 1500), Vector2(-1464, 1500), Vector2(-1464, 1400)], [Vector2(-1452, 1600), Vector2(-1452, 1695), Vector2(-1464, 1695), Vector2(-1464, 1600)],
	[Vector2(-1066, 1480), Vector2(-1066, 1580)], [Vector2(-1066, 1620), Vector2(-1066, 1730)], [Vector2(-1192, 1440), Vector2(-1192, 1560)], [Vector2(-1420, 1332), Vector2(-1300, 1332)],
	[Vector2(-1640, 1040), Vector2(-1640, 950)], [Vector2(-1420, 1274), Vector2(-1230, 1274)], [Vector2(-1760, 2046), Vector2(-1600, 2046)]]


static func _people(pen: Pen) -> void:
	for i in POSTS.size():
		var post := POSTS[i]
		if pen.has(post[0], post[1]):
			for shift in SHIFTS:
				pen.parts.spots.append(DailyLife.spot(_foot(Vector2(post[0], post[1]), post[2]), post[3], &"dockworker", shift[0], shift[1], 0, false))
	for way in ROUNDS:
		if not pen.has(way[0].x, way[0].y):
			continue
		for shift in SHIFTS:
			var spot := DailyLife.spot(_foot(way[0], 0.0), &"Stand", &"dockworker", shift[0], shift[1], 0, false)
			for p: Vector2 in way:
				spot.way.append(_foot(p, 0.0).origin)
			spot.rest = 0.5
			pen.parts.spots.append(spot)


static func _foot(p: Vector2, degrees: float) -> Transform3D:
	var at := SkelmarMap.at(p)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), Vector3(at.x, Tarrow.LEVEL + 0.1, at.y))


# --- Containers ----------------------------------------------------------------------------------------------------

## How many stand on each other at a place of the yard, from 0 to 5.
static func height_of(block: int, bay: int, row: int) -> int:
	if block < 0 or row < 0 or row >= ROWS or bay < 0:
		return 0
	var full := 1.2 + 3.6 * chance(block, bay / 4, 1)
	return clampi(roundi(full + 1.9 * (chance(block * 16 + row, bay, 2) - 0.6)), 0, 5)


static func bay_z(bay: int) -> float:
	return YARD.position.y + floorf(float(bay) / BAYS) * SECTOR + (bay % BAYS) * PITCH.y


static func _stacks(pen: Pen) -> void:
	if not pen.here.intersects(YARD):
		return
	for block in int(YARD.size.x / BLOCK):
		var x0 := YARD.position.x + block * BLOCK + 4.0
		if x0 + ROWS * PITCH.x < pen.here.position.x or x0 > pen.here.end.x:
			continue
		for bay in BAYS * 4:
			var z := bay_z(bay)
			if not pen.has(x0 + 8.0, z + 6.0):
				continue
			var from := 0
			for row in ROWS:
				var high := height_of(block, bay, row)
				_stack(pen, block, bay, row, x0 + row * PITCH.x, z, high)
				if row == ROWS - 1 or height_of(block, bay, row + 1) != high:
					if high > 0:
						pen.wall(Vector3(x0 + from * PITCH.x, 0, z), Vector3(x0 + row * PITCH.x + BOX.x, high * BOX.y, z + BOX.z), &"metal")
					from = row + 1


static func _stack(pen: Pen, block: int, bay: int, row: int, x: float, z: float, high: int) -> void:
	var left := height_of(block, bay, row - 1)
	var right := height_of(block, bay, row + 1)
	for level in high:
		var colour := COLOURS[int(chance(block * 64 + row, bay, 10 + level) * COLOURS.size())] * (0.85 + 0.25 * chance(bay, row, level))
		# What a neighbour hides is not drawn: most of the sides, in a full block.
		var faces := 16 + 32 + (1 if right <= level else 0) + (2 if left <= level else 0) + (4 if level == high - 1 else 0)
		if not pen.parts and level < high - 1 and faces == 48 and bay % BAYS not in [0, BAYS - 1]:
			continue
		var low := Vector3(x, level * BOX.y + 0.02, z)
		pen.box(low, low + BOX - Vector3(0, 0.02, 0), colour, 8, faces)
		if pen.parts:
			for lock: float in [0.55, 0.95, 1.45, 1.85]:  # the bars of the doors
				pen.box(low + Vector3(lock, 0.1, -0.05), low + Vector3(lock + 0.05, 2.4, 0.0), colour * 1.25, 11, 32 + 3)


## Cranes on rubber tyres that straddle a block.
static func _gantries(pen: Pen) -> void:
	for i in 9:
		var block := i
		var bay := int(chance(i, 3, 7) * 47.0)
		var x0 := YARD.position.x + block * BLOCK + 1.6
		var x1 := x0 + 23.0
		var z := bay_z(bay) + 2.0
		if not pen.has(x0 + 10.0, z + 4.0):
			continue
		var colour := OCHRE if i % 2 == 0 else Color(0.20, 0.38, 0.52)
		for x: float in [x0, x1]:
			pen.block(Vector3(x - 0.6, 0.9, z - 1.5), Vector3(x + 0.6, 2.1, z + 9.5), colour)
			for zz: float in [z, z + 8.0]:
				pen.box(Vector3(x - 0.45, 2.0, zz - 0.45), Vector3(x + 0.45, 20.0, zz + 0.45), colour)
				pen.wall(Vector3(x - 0.45, 0.0, zz - 1.4), Vector3(x + 0.45, 20.0, zz + 1.4), &"metal")
				if pen.parts:
					for wheel: float in [-0.8, 0.8]:
						pen.box(Vector3(x - 0.4, 0.05, zz + wheel - 0.7), Vector3(x + 0.4, 1.45, zz + wheel + 0.7), SiteKit.DARK)
			pen.rod(Vector3(x, 3.0, z), Vector3(x, 18.5, z + 8.0), 0.16, colour)
		for zz: float in [z, z + 8.0]:
			pen.box(Vector3(x0 - 1.2, 20.0, zz - 0.6), Vector3(x1 + 1.2, 21.7, zz + 0.6), colour, 11, 63)
		var trolley := x0 + 4.0 + 14.0 * chance(i, 4, 7)
		pen.box(Vector3(trolley, 21.7, z - 0.6), Vector3(trolley + 4.5, 23.4, z + 8.6), SiteKit.PALE, 11, 63)
		pen.box(Vector3(trolley + 4.6, 17.6, z + 2.6), Vector3(trolley + 6.6, 20.0, z + 5.2), SiteKit.DARK, 11, 63)
		pen.box(Vector3(trolley + 1.0, 15.2, z - 2.0), Vector3(trolley + 3.4, 15.6, z + 10.0), OCHRE, 11, 63)
		for rope: float in [z + 1.0, z + 7.0]:
			pen.rod(Vector3(trolley + 2.2, 15.5, rope), Vector3(trolley + 2.2, 21.8, rope), 0.04, SiteKit.DARK, 3)
		pen.light(Vector3(x0 + 3.0, 19.85, z + 0.2), Vector3(x1 - 3.0, 19.95, z + 0.6), WARM)


static func masts() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in 5:
		for k in 5:
			out.append(Vector2(YARD.position.x + 1.0 + i * 2.0 * BLOCK, YARD.position.y + minf(k * SECTOR, YARD.size.y) - 4.0))
	out.append_array([Vector2(-1832, 1160), Vector2(-1690, 975), Vector2(-1620, 1120), Vector2(-1530, 1020), Vector2(-1405, 974), Vector2(-1405, 1066),
		Vector2(-1210, 1200), Vector2(-1104, 1400), Vector2(-1104, 1570), Vector2(-1104, 1740)])
	return out


const MAST_HIGH := 34.0


static func _masts(pen: Pen) -> void:
	for p in masts():
		if not pen.has(p.x, p.y):
			continue
		var at := Vector3(p.x, 0, p.y)
		pen.block(at + Vector3(-0.8, 0, -0.8), at + Vector3(0.8, 0.9, 0.8), SiteKit.CONCRETE)
		pen.column(at, 0.42, 0.16, MAST_HIGH, SiteKit.STEEL, 8)
		pen.column(at + Vector3.UP * (MAST_HIGH - 0.8), 1.6, 1.6, 0.35, SiteKit.DARK, 8)
		for i in 8:
			var out := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 1.75 + Vector3.UP * (MAST_HIGH - 1.0)
			pen.box(at + out - Vector3(0.3, 0.1, 0.3), at + out + Vector3(0.3, 0.4, 0.3), SiteKit.DARK)
			pen.light(at + out - Vector3(0.27, 0.18, 0.27), at + out + Vector3(0.27, -0.1, 0.27), WARM, 0.1, 9.0)
		pen.lamp(at + Vector3.UP * 5.0)


# --- Tanks ---------------------------------------------------------------------------------------------------------

static func _tanks(pen: Pen) -> void:
	for n in TANKS.size():
		var p: Vector2 = TANKS[n][0]
		if pen.has(p.x, p.y):
			_tank(pen, n, Vector3(p.x, 0, p.y), TANKS[n][1], TANKS[n][2], TANKS[n][3])
	for p in SPHERES:
		if not pen.has(p.x, p.y):
			continue
		pen.ball(Vector3(p.x, 11.0, p.y), 9.0, Color(0.92, 0.92, 0.90), 20 if pen.parts else 12)
		pen.wall(Vector3(p.x - 6.5, 0, p.y - 6.5), Vector3(p.x + 6.5, 18.0, p.y + 6.5), &"metal")
		for i in 10:
			var out := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0)) * 8.7
			pen.rod(Vector3(p.x, 0, p.y) + out, Vector3(p.x, 11.0, p.y) + out, 0.3, SiteKit.STEEL, 6)
		pen.box(Vector3(p.x - 1.5, 19.9, p.y - 1.5), Vector3(p.x + 1.5, 21.0, p.y + 1.5), SiteKit.STEEL)
	# The pipes, in a rack down to the jetties' road.
	for i in 9:
		var z := 848.0 + i * 34.0
		if not pen.has(-1628.0, z + 17.0):
			continue
		for x: float in [-1631.0, -1625.0]:
			pen.block(Vector3(x - 0.2, 0, z - 0.2), Vector3(x + 0.2, 5.6, z + 0.2), SiteKit.STEEL, 11, &"metal")
		pen.box(Vector3(-1631.4, 5.0, z - 0.25), Vector3(-1624.6, 5.4, z + 0.25), SiteKit.STEEL, 11, 63)
		for k in 6:
			pen.rod(Vector3(-1630.4 + k * 1.0, 5.75, z), Vector3(-1630.4 + k * 1.0, 5.75, z + 34.0), 0.18 + 0.1 * (k % 3), [CREAM, SiteKit.STEEL, OCHRE, CREAM, TEAL, SiteKit.STEEL][k], 7)
	if pen.has(FLARE.x, FLARE.y):
		var at := Vector3(FLARE.x, 0, FLARE.y)
		pen.block(at - Vector3(1.6, 0, 1.6), at + Vector3(1.6, 1.0, 1.6), SiteKit.CONCRETE)
		pen.column(at, 0.75, 0.5, FLARE_HIGH, SiteKit.STEEL, 10)
		for i in 3:
			var out := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
			pen.rod(at + out * 24.0, at + Vector3.UP * 44.0, 0.05, SiteKit.DARK, 3)
			pen.block(at + out * 24.0 - Vector3(0.7, 0, 0.7), at + out * 24.0 + Vector3(0.7, 0.8, 0.7), SiteKit.CONCRETE)
			pen.rod(at + out * 0.9 + Vector3.UP * 2.0, at + out * 0.7 + Vector3.UP * FLARE_HIGH, 0.07, SiteKit.DARK, 4)
		pen.column(at + Vector3.UP * FLARE_HIGH, 0.9, 1.3, 2.0, SiteKit.DARK, 10)


static func _tank(pen: Pen, number: int, at: Vector3, radius: float, high: float, band: Color) -> void:
	var sides := 32 if pen.parts else 16
	for k in 5:  # the plates show as rings
		var tone := 0.94 + 0.07 * chance(number, k, 3)
		pen.column(at + Vector3.UP * high * k / 5.0, radius, radius, high / 5.0, band if k == 3 else CREAM * tone, sides)
	pen.column(at + Vector3.UP * high, radius + 0.25, radius + 0.25, 0.35, SiteKit.STEEL, sides)
	pen.column(at + Vector3.UP * (high + 0.35), radius, 1.2, 1.7, CREAM * 0.9, sides)
	# What one bumps into: three boxes make a round thing round enough.
	for turn in 3:
		if pen.parts:
			pen.parts.boxes.append([pen.own * Transform3D(Basis(Vector3.UP, TAU * turn / 12.0), at + Vector3.UP * high * 0.5), Vector3(radius * 1.86, high, radius * 1.02), &"metal"])
			pen.parts.boxes.append([pen.own * Transform3D(Basis(Vector3.UP, TAU * turn / 12.0 + PI * 0.5), at + Vector3.UP * high * 0.5), Vector3(radius * 1.86, high, radius * 1.02), &"metal"])
	var wide := radius + 5.5
	for side: Array in [[Vector3(-wide, 0, -wide), Vector3(wide, 1.3, -wide + 0.3)], [Vector3(-wide, 0, wide - 0.3), Vector3(wide, 1.3, wide)],
			[Vector3(-wide, 0, -wide), Vector3(-wide + 0.3, 1.3, wide)], [Vector3(wide - 0.3, 0, -wide), Vector3(wide, 1.3, wide)]]:
		pen.block(at + side[0], at + side[1], SiteKit.CONCRETE)
	if not pen.parts:
		return
	var count := int(high / 0.28)
	for i in count:  # the stairs wind up its side
		var turn := Basis(Vector3.UP, -float(i) * 0.75 / radius)
		var step := pen.own * Transform3D(turn, at + Vector3.UP * (i + 1) * high / count)
		pen.batch.box(step, Vector3(radius, -0.06, -0.4), Vector3(radius + 1.1, 0.0, 0.4), pen.paint(SiteKit.STEEL))
		if i % 3 == 0 and i + 3 < count:
			var next := pen.own * Transform3D(Basis(Vector3.UP, -float(i + 3) * 0.75 / radius), at + Vector3.UP * (i + 4) * high / count)
			pen.batch.rod(step * Vector3(radius + 1.05, 0, 0), step * Vector3(radius + 1.05, 1.0, 0), 0.03, pen.paint(OCHRE), 3)
			pen.batch.rod(step * Vector3(radius + 1.05, 1.0, 0), next * Vector3(radius + 1.05, 1.0, 0), 0.03, pen.paint(OCHRE), 3)


# --- Lorries, sheds, silos -------------------------------------------------------------------------------------------

static func _lorries(pen: Pen) -> void:
	for i in 14:  # trailers that wait for a tractor
		var at := Vector3(-1400.0 + (i % 7) * 8.0, 0, 980.0 + (i / 7) * 62.0)
		if not pen.has(at.x, at.z):
			continue
		pen.box(at + Vector3(-1.25, 1.1, 0), at + Vector3(1.25, 1.35, 12.6), SiteKit.DARK, 11, 63)
		for z: float in [8.6, 9.9, 11.2]:
			for x: float in [-1.2, 0.8]:
				pen.box(at + Vector3(x, 0.05, z - 0.5), at + Vector3(x + 0.4, 1.05, z + 0.5), Color(0.05, 0.05, 0.05))
		for x: float in [-0.9, 0.8]:
			pen.box(at + Vector3(x, 0.05, 2.4), at + Vector3(x + 0.12, 1.1, 2.55), SiteKit.STEEL)
		var loaded := chance(i, 8, 1) > 0.3
		if loaded:
			pen.box(at + Vector3(-1.22, 1.38, 0.2), at + Vector3(1.22, 3.98, 12.4), COLOURS[int(chance(i, 9, 2) * COLOURS.size())], 8)
		pen.wall(at + Vector3(-1.25, 0, 0), at + Vector3(1.25, 3.98 if loaded else 1.35, 12.6), &"metal")


static func _shed(pen: Pen, shed: Array) -> void:
	var x0: float = shed[0]
	var z0: float = shed[1]
	var x1: float = shed[2]
	var z1: float = shed[3]
	var eave: float = shed[4]
	var colour: Color = shed[5]
	var teeth: int = shed[6]
	if not pen.has((x0 + x1) * 0.5, (z0 + z1) * 0.5):
		return
	pen.block(Vector3(x0, 0, z0), Vector3(x1, 1.2, z1), SiteKit.CONCRETE)
	pen.block(Vector3(x0 + 0.1, 1.2, z0 + 0.1), Vector3(x1 - 0.1, eave, z1 - 0.1), colour, 8, &"metal")
	var deep := (z1 - z0) / teeth
	for i in teeth:  # a saw roof, its glass to the north
		var z := z0 + i * deep
		var top := eave + 4.2
		pen.face(Vector3(x0, top, z + 0.4), Vector3(x0, eave, z + deep), Vector3(x1, eave, z + deep), Vector3(x1, top, z + 0.4), Color(0.50, 0.52, 0.52), 8)
		pen.face(Vector3(x0, eave, z), Vector3(x0, eave, z + deep), Vector3(x0, top, z + 0.4), Vector3(x0, top, z + 0.4), colour * 0.9, 8)
		pen.face(Vector3(x1, eave, z + deep), Vector3(x1, eave, z), Vector3(x1, top, z + 0.4), Vector3(x1, top, z + 0.4), colour * 0.9, 8)
		pen.face(Vector3(x1, eave, z), Vector3(x0, eave, z), Vector3(x0, top, z + 0.4), Vector3(x1, top, z + 0.4), Color(0.30, 0.38, 0.40))
		pen.light(Vector3(x0 + 1.0, eave + 0.6, z - 0.02), Vector3(x1 - 1.0, eave + 1.0, z + 0.05), WARM, 0.0, 0.9)
	var doors := int((z1 - z0) / 15.0)
	for side: float in [-1.0, 1.0]:
		var x := x0 if side < 0.0 else x1
		for i in doors:
			var z := lerpf(z0, z1, (i + 0.5) / doors)
			pen.box(Vector3(x - 0.18, 0.1, z - 3.6), Vector3(x + 0.18, 6.6, z + 3.6), Color(0.55, 0.54, 0.50), 8, 3 + 16 + 32 + 4)
			pen.box(Vector3(minf(x, x + side * 2.6), 7.0, z - 4.2), Vector3(maxf(x, x + side * 2.6), 7.2, z + 4.2), SiteKit.DARK, 11, 63)
			pen.light(Vector3(x + side * 0.5 - 0.25, 6.82, z - 0.6), Vector3(x + side * 0.5 + 0.25, 6.96, z + 0.6), WARM)
			if i % 2 == 0:
				pen.lamp(Vector3(x + side * 3.0, 5.0, z))


const SPOUTS: Array[float] = [1539.25, 1578.25]  # over two holds of the Long Furrow as she lies there; clear of her jibs when she comes alongside


static func _silos(pen: Pen) -> void:
	for i in 9:
		for k in 2:
			var at := Vector3(-1142.5 + k * 18.4, 0, 1242.0 + i * 17.3)
			if not pen.has(at.x, at.z):
				continue
			pen.column(at, SILO, SILO, SILO_HIGH, CREAM * (0.80 + 0.06 * chance(i, k, 4)), 24 if pen.parts else 12)
			if pen.parts:
				for ring in 7:
					pen.column(at + Vector3.UP * (4.0 + ring * 6.0), SILO + 0.06, SILO + 0.06, 0.25, CREAM * 0.62, 24)
				pen.wall(at - Vector3(8.0, 0, 8.0), at + Vector3(8.0, SILO_HIGH, 8.0))
			pen.column(at + Vector3.UP * SILO_HIGH, SILO + 0.3, SILO + 0.3, 1.0, SiteKit.CONCRETE, 24 if pen.parts else 12)
		if pen.has(-1133.0, 1242.0 + i * 17.3):  # the gallery over the bins
			var z := 1242.0 + (i - 0.5) * 17.3
			pen.box(Vector3(-1138.0, SILO_HIGH + 1.0, z), Vector3(-1128.4, SILO_HIGH + 7.0, z + 17.3), Color(0.56, 0.60, 0.60), 8, 63)
			for w in 4:
				pen.light(Vector3(-1138.1, SILO_HIGH + 3.4, z + 1.6 + w * 4.2), Vector3(-1128.3, SILO_HIGH + 4.8, z + 3.6 + w * 4.2), WARM, 0.05, 1.3)
	if pen.has(-1133.0, 1220.0):  # the head house with its lifts
		pen.block(Vector3(-1147.0, 0, 1209.0), Vector3(-1119.0, 64.0, 1231.0), CREAM * 0.86)
		pen.box(Vector3(-1148.0, 64.0, 1208.0), Vector3(-1118.0, 65.4, 1232.0), SiteKit.CONCRETE, 11, 63)
		pen.box(Vector3(-1139.0, 65.4, 1214.0), Vector3(-1127.0, 70.0, 1226.0), Color(0.56, 0.60, 0.60), 8)
		for level in 12:
			for x: float in [-1142.0, -1133.0, -1124.0]:
				pen.box(Vector3(x - 1.1, 5.0 + level * 4.9, 1208.9), Vector3(x + 1.1, 7.2 + level * 4.9, 1209.1), SiteKit.DARK, 11, 32)
				if chance(level, int(x), 6) > 0.45:
					pen.light(Vector3(x - 1.0, 5.1 + level * 4.9, 1208.85), Vector3(x + 1.0, 7.1 + level * 4.9, 1208.95), WARM, 0.03, 1.4)
		if pen.parts:
			pen.parts.words.append(["TARROWMOUTH GRAIN", pen.own * Transform3D(Basis(Vector3.UP, PI), Vector3(-1133.0, 60.6, 1208.7)), 2.5, TEAL, 0.5, &"strong"])
	# Two spouts that fill the ships, and the belt that feeds them.
	for i in 12:
		var z := 1345.0 + i * 20.0
		if not pen.has(-1180.0, z):
			continue
		pen.box(Vector3(-1190.5, 24.0, z), Vector3(-1187.0, 27.0, z + 20.0), Color(0.56, 0.60, 0.60), 8, 63)
		if i % 2 == 0 or i == 11:
			for x: float in [-1191.0, -1186.5]:
				pen.block(Vector3(x - 0.35, 0, z + 1.0), Vector3(x + 0.35, 24.0, z + 1.7), TEAL, 11, &"metal")
	for z: float in SPOUTS:
		if pen.has(-1180.0, z):
			pen.rod(Vector3(-1189.0, 25.5, z), Vector3(-1210.5, 21.0, z), 0.75, OCHRE, 8)
			pen.rod(Vector3(-1210.5, 21.0, z), Vector3(-1210.5, 6.2, z), 0.6, SiteKit.DARK, 8)
			pen.rod(Vector3(-1188.5, 36.0, z), Vector3(-1209.0, 21.6, z), 0.07, SiteKit.DARK, 3)
			pen.box(Vector3(-1189.2, 27.0, z - 0.4), Vector3(-1188.4, 36.4, z + 0.4), TEAL)
	if pen.has(-1165.0, 1348.0):
		pen.rod(Vector3(-1138.0, 49.0, 1349.0), Vector3(-1188.0, 26.0, 1349.0), 1.5, Color(0.56, 0.60, 0.60), 8)


# --- The floating dock -------------------------------------------------------------------------------------------------

const PIECES := 20
const KEEL := 3.0  # of the docked ship, metres above the sea
const DEEP := 15.0  # from its keel to its deck
const SHIP_FROM := 1516.0
const SHIP_LONG := 166.0
const SHIP_HALF := 12.5


static func _dock(pen: Pen) -> void:
	var steel := Color(0.24, 0.30, 0.31)
	var long := DOCK.size.y / PIECES
	for i in PIECES:
		var z := DOCK.position.y + i * long
		if not pen.has(DOCK.get_center().x, z + long * 0.5):
			continue
		pen.block(Vector3(DOCK.position.x, SEA - 4.0, z), Vector3(DOCK.end.x, SEA + 1.4, z + long), steel, 11, &"metal")
		for side in 2:
			var x0 := DOCK.position.x if side == 0 else DOCK.end.x - 5.0
			pen.block(Vector3(x0, SEA + 1.4, z), Vector3(x0 + 5.0, SEA + 19.0, z + long), steel * (0.95 + 0.1 * chance(i, side, 1)), 8, &"metal")
			pen.box(Vector3(x0 - 0.02, SEA + 0.2, z), Vector3(x0 + 5.02, SEA + 2.2, z + long), Color(0.34, 0.15, 0.10), 11, 3)
			for x: float in [x0 + 0.1, x0 + 4.9]:
				pen.rod(Vector3(x, SEA + 20.1, z), Vector3(x, SEA + 20.1, z + long), 0.04, OCHRE, 3)
				pen.rod(Vector3(x, SEA + 19.0, z), Vector3(x, SEA + 20.1, z), 0.04, OCHRE, 3)
			var inner := x0 + 5.0 if side == 0 else x0
			if i % 2 == 0:
				pen.light(Vector3(inner - 0.15, SEA + 17.0, z + 3.0), Vector3(inner + 0.15, SEA + 17.4, z + 6.0), WARM, 0.1, 7.0)
		if z > SHIP_FROM and z < SHIP_FROM + SHIP_LONG - 8.0:
			for x: float in [-9.0, 0.0, 9.0]:  # keel blocks
				pen.box(Vector3(DOCK.get_center().x + x - 1.0, SEA + 1.4, z + 3.0), Vector3(DOCK.get_center().x + x + 1.0, SEA + KEEL, z + 5.0), SiteKit.WOOD)
			if i % 3 == 0:
				_staging(pen, z + 1.0)
	for i in 2:  # its own cranes, one on each wall
		var at := Vector3(DOCK.position.x + 2.5 if i == 0 else DOCK.end.x - 2.5, SEA + 19.0, 1560.0 + i * 76.0)
		if not pen.has(at.x, at.z):
			continue
		pen.box(at + Vector3(-1.8, 0, -1.8), at + Vector3(1.8, 9.0, 1.8), OCHRE)
		pen.box(at + Vector3(-1.7, 9.0, -3.2), at + Vector3(1.7, 12.4, 2.4), SiteKit.PALE)
		var tip := at + Vector3(21.0 if i == 0 else -21.0, 26.0, 6.0)
		for z: float in [-1.0, 1.0]:
			pen.rod(at + Vector3(0, 11.0, z), tip, 0.28, OCHRE, 4)
		pen.rod(at + Vector3(0, 18.0, 0), tip, 0.06, SiteKit.DARK, 3)
		pen.rod(at + Vector3(0, 12.0, -1.5), at + Vector3(0, 18.0, 0), 0.2, OCHRE, 4)
		pen.rod(tip, tip - Vector3.UP * 14.0, 0.05, SiteKit.DARK, 3)
	if pen.has(-1056.0, 1540.0):  # a bridge from the quay to the nearer wall
		var a := Vector3(-1062.0, 0.1, 1540.0)
		var b := Vector3(DOCK.position.x + 0.5, 0.1, 1540.0)
		pen.box(a - Vector3(0, 0.2, 1.0), b + Vector3(0, 0.0, 1.0), SiteKit.STEEL, 8, 63)
		pen.wall(a - Vector3(0, 0.3, 1.0), b + Vector3(0, 0.0, 1.0), &"metal")


static func _staging(pen: Pen, z: float) -> void:
	for side: float in [-1.0, 1.0]:
		var x := DOCK.get_center().x + side * (SHIP_HALF + 1.4)
		for k in 3:
			for zz: float in [z, z + 7.0]:
				pen.rod(Vector3(x, SEA + 1.4, zz), Vector3(x, SEA + 16.0, zz), 0.06, SiteKit.STEEL, 3)
			pen.box(Vector3(x - 0.6, SEA + 5.0 + k * 4.2, z - 0.4), Vector3(x + 0.6, SEA + 5.1 + k * 4.2, z + 7.4), SiteKit.WOOD, 11, 63)


## Half the ship's breadth at a height, t along it from the stern.
static func _half(t: float, high: float) -> float:
	var full := clampf(high / 3.0, 0.0, 1.0)
	full = sqrt(1.0 - (1.0 - full) * (1.0 - full)) * 0.5 + 0.5 if high < 3.0 else 1.0
	var stern := smoothstep(-0.02, 0.24, t) if high < 9.0 else smoothstep(-0.25, 0.10, t)
	stern = lerpf(stern, smoothstep(-0.25, 0.10, t), clampf((high - 4.0) / 5.0, 0.0, 1.0))
	var fine := lerpf(0.66, 0.84, high / DEEP)
	var bow := 1.0 - pow(clampf((t - fine) / (0.97 + 0.03 * high / DEEP - fine), 0.0, 1.0), 1.8)
	return maxf(SHIP_HALF * full * minf(stern, 1.0) * bow, 0.05)


static func _ship_in_dock(pen: Pen) -> void:
	var middle := DOCK.get_center().x
	var steps := 26
	var levels: Array[float] = [0.0, 0.8, 2.0, 3.5, 6.5, 7.2, 11.0, DEEP]
	var base := SEA + KEEL
	for i in steps:
		var t0 := float(i) / steps
		var t1 := (i + 1.0) / steps
		var z0 := SHIP_FROM + t0 * SHIP_LONG
		var z1 := SHIP_FROM + t1 * SHIP_LONG
		if not pen.has(middle, (z0 + z1) * 0.5):
			continue
		for k in levels.size() - 1:
			var low := levels[k]
			var high := levels[k + 1]
			var colour := Color(0.52, 0.15, 0.11) if k < 4 else CREAM if k == 4 else Color(0.11, 0.22, 0.30)
			if k >= 1 and k != 4 and chance(i, k, 21) > 0.72:
				colour = Color(0.60, 0.42, 0.30) if k < 4 else Color(0.48, 0.50, 0.50)  # bare steel and primer: she is being painted
			for side: float in [-1.0, 1.0]:
				var a := Vector3(middle + side * _half(t0, low), base + low, z0)
				var b := Vector3(middle + side * _half(t1, low), base + low, z1)
				var c := Vector3(middle + side * _half(t1, high), base + high, z1)
				var d := Vector3(middle + side * _half(t0, high), base + high, z0)
				if side < 0.0:
					pen.face(a, b, c, d, colour)
				else:
					pen.face(b, a, d, c, colour)
		var da := _half(t0, DEEP)
		var db := _half(t1, DEEP)
		pen.face(Vector3(middle - da, base + DEEP - 0.9, z0), Vector3(middle - db, base + DEEP - 0.9, z1), Vector3(middle + db, base + DEEP - 0.9, z1), Vector3(middle + da, base + DEEP - 0.9, z0), Color(0.34, 0.16, 0.12))
		pen.face(Vector3(middle + _half(t0, 0.0), base, z0), Vector3(middle + _half(t1, 0.0), base, z1), Vector3(middle - _half(t1, 0.0), base, z1), Vector3(middle - _half(t0, 0.0), base, z0), Color(0.45, 0.14, 0.10))
		var wide := minf(da, db)
		pen.wall(Vector3(middle - wide, base, z0), Vector3(middle + wide, base + DEEP - 0.9, z1), &"metal")
		if i == 0:
			pen.face(Vector3(middle + _half(0.0, 7.2), base + 7.2, z0), Vector3(middle - _half(0.0, 7.2), base + 7.2, z0), Vector3(middle - da, base + DEEP, z0), Vector3(middle + da, base + DEEP, z0), Color(0.11, 0.22, 0.30))
		if i >= 8 and i < 20 and i % 3 == 2:
			pen.box(Vector3(middle - 8.0, base + DEEP - 0.9, z0 - 6.0), Vector3(middle + 8.0, base + DEEP + 0.9, z0 + 6.0), Color(0.42, 0.44, 0.42), 8)
	if pen.has(middle, SHIP_FROM + 26.0):
		var deck := base + DEEP - 0.9
		for k in 5:
			var half := 11.0 - k * 0.7
			pen.block(Vector3(middle - half, deck + k * 2.8, SHIP_FROM + 15.0 + k), Vector3(middle + half, deck + (k + 1) * 2.8, SHIP_FROM + 34.0 - k * 0.6), CREAM, 11, &"metal")
			pen.box(Vector3(middle - half + 1.0, deck + k * 2.8 + 1.2, SHIP_FROM + 33.9 - k * 0.6), Vector3(middle + half - 1.0, deck + k * 2.8 + 2.1, SHIP_FROM + 34.05 - k * 0.6), SiteKit.DARK, 11, 16)
		pen.box(Vector3(middle - 3.0, deck + 14.0, SHIP_FROM + 17.0), Vector3(middle + 3.0, deck + 21.0, SHIP_FROM + 24.0), TEAL)
	var hub := Vector3(middle, base + 3.6, SHIP_FROM - 1.0)
	if pen.has(hub.x, hub.z):  # the screw and the rudder
		pen.ball(hub, 0.8, Color(0.66, 0.48, 0.20), 8)
		for i in 5:
			var out := Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0)
			var across := out.cross(Vector3.BACK)
			for turned: float in [1.0, -1.0]:
				pen.face(hub + out * 0.5 - across * 0.3 * turned, hub + out * 0.5 + across * 0.3 * turned, hub + out * 3.1 + across * 0.9 * turned + Vector3.BACK * 0.5 * turned,
					hub + out * 3.1 - across * 0.9 * turned - Vector3.BACK * 0.5 * turned, Color(0.72, 0.52, 0.22))
		pen.box(Vector3(middle - 0.25, base + 0.5, SHIP_FROM - 5.0), Vector3(middle + 0.25, base + 8.0, SHIP_FROM - 2.2), Color(0.50, 0.15, 0.11), 11, 63)


# --- The mole ------------------------------------------------------------------------------------------------------------

## Loading arms for the tankers, and the pipes that feed them.
static func _jetty(pen: Pen) -> void:
	for i in 40:
		var x := -1812.0 + i * 12.0
		if x < -1500.0 and pen.has(x, 2058.6):
			for k in 3:
				pen.rod(Vector3(x, 0.7, 2058.0 + k * 0.7), Vector3(x + 12.0, 0.7, 2058.0 + k * 0.7), 0.22, [CREAM, TEAL, OCHRE][k], 7)
			pen.box(Vector3(x - 0.15, 0, 2057.6), Vector3(x + 0.15, 0.5, 2059.8), SiteKit.CONCRETE)
	for i in 4:
		var at := Vector3(-1584.0 + i * 9.0, 0, 2044.0)
		if not pen.has(at.x, at.z):
			continue
		pen.block(at - Vector3(0.9, 0, 0.9), at + Vector3(0.9, 0.5, 0.9), SiteKit.CONCRETE)
		pen.column(at, 0.45, 0.4, 10.0, OCHRE, 8)
		pen.wall(at - Vector3(0.45, 0, 0.45), at + Vector3(0.45, 10.0, 0.45), &"metal")
		pen.rod(at + Vector3(0, 9.8, 2.2), at + Vector3(0, 15.5, -5.5), 0.26, CREAM, 7)
		pen.rod(at + Vector3(0, 15.5, -5.5), at + Vector3(0, 2.7, -7.9), 0.22, CREAM, 7)
		pen.box(at + Vector3(-0.8, 8.2, 1.8), at + Vector3(0.8, 10.0, 3.4), SiteKit.DARK)


static func _light(pen: Pen) -> void:
	if not pen.has(LIGHT.x, LIGHT.y):
		return
	var at := Vector3(LIGHT.x, 0, LIGHT.y)
	pen.column(at, 6.6, 6.2, 2.4, Color(0.42, 0.42, 0.43), 12)
	pen.wall(at - Vector3(5.6, 0, 5.6), at + Vector3(5.6, 2.4, 5.6))
	for k in 6:
		var low := lerpf(4.1, 2.5, k / 6.0)
		var high := lerpf(4.1, 2.5, (k + 1) / 6.0)
		pen.column(at + Vector3.UP * (2.4 + k * (LIGHT_HIGH - 6.4) / 6.0), low, high, (LIGHT_HIGH - 6.4) / 6.0, Color(0.93, 0.92, 0.88) if k % 2 == 0 else Color(0.70, 0.16, 0.10), 16)
	pen.wall(at - Vector3(3.4, 0, 3.4), at + Vector3(3.4, LIGHT_HIGH, 3.4))
	var top := at + Vector3.UP * (LIGHT_HIGH - 4.0)
	pen.column(top, 3.9, 3.9, 0.35, SiteKit.DARK, 16)
	for i in 16:
		var a := Vector3(cos(TAU * i / 16.0), 0, sin(TAU * i / 16.0)) * 3.7
		var b := Vector3(cos(TAU * (i + 1) / 16.0), 0, sin(TAU * (i + 1) / 16.0)) * 3.7
		pen.rod(top + a, top + a + Vector3.UP * 1.3, 0.04, SiteKit.DARK, 3)
		pen.rod(top + a + Vector3.UP * 1.3, top + b + Vector3.UP * 1.3, 0.04, SiteKit.DARK, 3)
	pen.column(top + Vector3.UP * 0.35, 1.9, 1.9, 0.8, Color(0.93, 0.92, 0.88), 12)
	for i in 8:
		var a := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 1.8
		pen.rod(top + a + Vector3.UP * 1.1, top + a + Vector3.UP * 3.9, 0.07, SiteKit.DARK, 4)
	pen.light(top + Vector3(-0.6, 1.5, -0.6), top + Vector3(0.6, 3.4, 0.6), Color(1.0, 0.92, 0.72), 0.5, 12.0)
	pen.column(top + Vector3.UP * 3.9, 2.3, 0.15, 1.9, Color(0.22, 0.40, 0.36), 16)
	pen.box(at + Vector3(-0.7, 2.4, -4.3), at + Vector3(0.7, 4.8, -3.7), TEAL)
