class_name SchoolRooms
extends RefCounted
## The rooms of Hollin Road High School one can walk into: entrance hall, corridor with lockers, classroom, gym and canteen.
## SchoolSite builds the walls round them with the openings given here; this lines and furnishes them. All in the space of the site.

const FLOOR := SchoolSite.FLOOR
const TALL := 3.5  # clear height in the main building

## Walls as lines on their outer face, with holes [from, to, sill, head] along them. A sill of 0 is a doorway.
const FRONT: Array[Vector3] = [Vector3(-7.3, 0, 36), Vector3(17.6, 0, 36)]
const FRONT_HOLES: Array[Array] = [[0.9, 4.3, 0.9, 2.95], [5.5, 9.1, 0.0, 2.7], [10.3, 13.7, 0.9, 2.95], [15.4, 19.4, 0.95, 2.95], [20.1, 24.1, 0.95, 2.95]]
const MIDDLE: Array[Vector3] = [Vector3(-7.3, 0, 45.5), Vector3(17.6, 0, 45.5)]
const MIDDLE_HOLES: Array[Array] = [[5.1, 9.5, 0.0, 2.7], [22.1, 23.6, 0.0, 2.3]]
const BACK: Array[Vector3] = [Vector3(-20.3, 0, 50), Vector3(22.3, 0, 50)]
const BACK_HOLES: Array[Array] = [[0.8, 4.0, 1.0, 2.95], [4.7, 7.9, 1.0, 2.95], [8.6, 11.8, 1.0, 2.95], [12.5, 15.7, 1.0, 2.95], [18.6, 22.0, 0.0, 2.6],
	[24.6, 27.8, 1.0, 2.95], [28.5, 31.7, 1.0, 2.95], [32.4, 35.6, 1.0, 2.95], [38.2, 41.4, 1.0, 2.95]]
## [from, to, way into the room, holes]
const CANTEEN_WALLS: Array[Array] = [
	[Vector3(-18, 0, 82), Vector3(10, 0, 82), Vector3.BACK, [[1.0, 5.4, 0.5, 2.95], [6.2, 10.6, 0.5, 2.95], [12.3, 15.3, 0.0, 2.6], [17.0, 21.4, 0.5, 2.95], [22.2, 26.6, 0.5, 2.95]]],
	[Vector3(-18, 0, 97), Vector3(10, 0, 97), Vector3.FORWARD, [[1.4, 5.6, 0.95, 3.0], [6.8, 11.0, 0.95, 3.0], [12.2, 16.4, 0.95, 3.0], [17.6, 21.8, 0.95, 3.0]]],
	[Vector3(-18, 0, 82.4), Vector3(-18, 0, 96.6), Vector3.RIGHT, [[1.4, 6.2, 0.95, 3.0], [7.8, 12.6, 0.95, 3.0]]],
]
const GYM_WALLS: Array[Array] = [
	[Vector3(45.6, 0, 65.6), Vector3(78.4, 0, 65.6), Vector3.BACK, [[1.5, 7.3, 5.0, 7.2], [9.5, 15.3, 5.0, 7.2], [17.5, 23.3, 5.0, 7.2], [25.5, 31.3, 5.0, 7.2]]],
	[Vector3(45.6, 0, 86), Vector3(78.4, 0, 86), Vector3.FORWARD, [[1.5, 7.3, 5.0, 7.2], [9.5, 15.3, 5.0, 7.2], [17.5, 23.3, 5.0, 7.2], [25.5, 31.3, 5.0, 7.2]]],
	[Vector3(45.6, 0, 66), Vector3(45.6, 0, 85.6), Vector3.RIGHT, [[1.2, 7.2, 5.0, 7.2], [8.6, 11.4, 0.0, 2.6], [12.6, 18.4, 5.0, 7.2]]],
	[Vector3(78.4, 0, 66), Vector3(78.4, 0, 85.6), Vector3.LEFT, [[1.2, 7.2, 5.0, 7.2], [12.6, 18.4, 5.0, 7.2]]],
]

## place -> corners of the inside, the middle of its doorway, where a visitor stands, and where somebody waits for them.
const ROOMS := {
	&"school_hall": [Vector3(-7.3, FLOOR, 36.3), Vector3(7.0, TALL, 45.5), Vector3(0, FLOOR, 36), Vector3(-2.6, FLOOR, 41.0), Vector3(-5.5, FLOOR, 41.0)],
	&"school_corridor": [Vector3(-20.3, FLOOR, 45.8), Vector3(22.3, TALL, 49.7), Vector3(0, FLOOR, 50), Vector3(0, FLOOR, 47.8), Vector3(-8.0, FLOOR, 47.8)],
	&"school_classroom": [Vector3(7.3, FLOOR, 36.3), Vector3(17.6, TALL, 45.5), Vector3(15.55, FLOOR, 45.65), Vector3(15.3, FLOOR, 43.6), Vector3(16.5, FLOOR, 41.6)],
	&"school_gym": [Vector3(46.0, FLOOR, 66.0), Vector3(78.0, 8.0, 85.6), Vector3(45.6, FLOOR, 76.0), Vector3(50.0, FLOOR, 76.0), Vector3(62.0, FLOOR, 67.0)],
	&"school_canteen": [Vector3(-17.6, FLOOR, 82.4), Vector3(10.0, 4.2, 96.6), Vector3(-4.2, FLOOR, 82), Vector3(5.7, FLOOR, 90.0), Vector3(8.8, FLOOR, 90.0)],
}

const PLASTER := 1  # layer of the furniture shader without wood grain, for walls and hard floors
const WALLS := Color(0.86, 0.83, 0.74)
const DADO := Color(0.30, 0.47, 0.41)
const CEILING := Color(0.90, 0.89, 0.85)
const LINO := Color(0.42, 0.47, 0.44)
const TILE := Color(0.58, 0.56, 0.50)
const BIRCH := Color(0.76, 0.62, 0.42)
const OAK := Color(0.50, 0.36, 0.22)
const STEEL := Color(0.62, 0.64, 0.65)
const DARK := Color(0.14, 0.15, 0.16)
const SLATE := Color(0.10, 0.17, 0.15)
const GREEN := SchoolSite.GREEN
const SAFFRON := SchoolSite.SAFFRON
const WHITE := SchoolSite.WHITE
const DAYLIGHT := Color(1.0, 0.95, 0.87)

## Where pupils sit in class, looking at the board on the +x side, and the ends of the canteen's tables.
const DESK_ROWS: Array[float] = [8.7, 10.3, 11.9, 13.5]
const DESK_COLUMNS: Array[float] = [37.5, 39.2, 40.9, 42.6, 44.3]
const TABLE_ROWS: Array[float] = [85.2, 88.2, 91.2, 94.2]
const TABLES: Array[Vector2] = [Vector2(-16.4, -11.6), Vector2(-9.8, -5.0), Vector2(-2.6, 2.2)]  # from x to x
const LOCKERS: Array[Vector2] = [Vector2(-19.6, -7.6), Vector2(3.0, 14.2), Vector2(17.4, 21.8)]


static func plan(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for place: StringName in ROOMS:
		var r: Array = ROOMS[place]
		var turn := 270.0 if place == &"school_canteen" else 180.0 if place != &"school_hall" else 90.0
		out[place] = SiteKit.describe(site, r[0], r[1], r[2], r[3], turn, r[4], turn + 180.0)
		out[place].boards = place == &"school_gym"  # how it sounds underfoot
	return out


static func draw(kit: SiteKit) -> void:
	_hall(kit)
	_corridor(kit)
	_classroom(kit)
	_gym(kit)
	_canteen(kit)


# --- Helpers -----------------------------------------------------------------------------------------------------

static func _box(mesh: MeshBatch, low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	mesh.box(Transform3D.IDENTITY, low, high, SiteKit.paint(colour, layer), faces, 3.0)


static func _block(kit: SiteKit, mesh: MeshBatch, low: Vector3, high: Vector3, colour: Color, made_of := &"wood") -> void:
	_box(mesh, low, high, colour)
	kit.wall(low, high, made_of)


## Paint on the inner face of a wall that lies on the line from a to b: a dado below, a pale wall above, nothing over the holes.
static func _face(mesh: MeshBatch, a: Vector3, b: Vector3, into: Vector3, high: float, holes: Array, dado := 1.2, low := DADO, top := WALLS) -> void:
	var along := (b - a).normalized()
	for piece in SchoolSite.pieces(a.distance_to(b), high, holes):
		for band: Array in [[FLOOR, dado, low], [dado, high, top]]:
			var from := maxf(band[0], piece.position.y)
			var to := minf(band[1], piece.end.y)
			if to - from > 0.01:
				var p := a + along * piece.position.x + Vector3.UP * from
				var q := a + along * piece.end.x + into * 0.015 + Vector3.UP * to
				_box(mesh, p.min(q), p.max(q), band[2], PLASTER)
	for hole: Array in holes:  # a frame round each door
		if hole[2] <= 0.0:
			for edge: Array in [[hole[0], hole[0] + 0.07, 0.0, hole[3]], [hole[1] - 0.07, hole[1], 0.0, hole[3]], [hole[0], hole[1], hole[3] - 0.07, hole[3]]]:
				var p := a + along * float(edge[0]) + Vector3.UP * float(edge[2]) - into * 0.02
				var q := a + along * float(edge[1]) + into * 0.05 + Vector3.UP * float(edge[3])
				_box(mesh, p.min(q), p.max(q), GREEN)


## Holes measured from another point of the same line, cut to a stretch of it.
static func _shift(holes: Array, by: float, long: float) -> Array:
	var out := []
	for hole: Array in holes:
		if hole[1] - by > 0.0 and hole[0] - by < long:
			out.append([maxf(hole[0] - by, 0.0), minf(hole[1] - by, long), hole[2], hole[3]])
	return out


static func _floor(kit: SiteKit, mesh: MeshBatch, low: Vector3, high: Vector3, colour: Color, layer := PLASTER, made_of := &"stone") -> void:
	_box(mesh, Vector3(low.x, -0.05, low.z), Vector3(high.x, FLOOR, high.z), colour, layer, 4)
	kit.wall(Vector3(low.x, -0.6, low.z), Vector3(high.x, FLOOR, high.z), made_of)


static func _lid(mesh: MeshBatch, low: Vector3, high: Vector3) -> void:
	_box(mesh, Vector3(low.x, high.y - 0.03, low.z), Vector3(high.x, high.y + 0.02, high.z), CEILING, PLASTER, 8)


## A long lamp under the ceiling.
static func _tube(kit: SiteKit, at: Vector3, along_x := true, long := 1.4) -> void:
	var half := Vector3(long * 0.5, 0.03, 0.09) if along_x else Vector3(0.09, 0.03, long * 0.5)
	kit.light(at - half, at + half, DAYLIGHT, 1.6, 2.0)


static func _done(kit: SiteKit, place: StringName, mesh: MeshBatch, lamps: Array[Vector3], fill: float, reach: float, dim := 0.8) -> void:
	var r: Array = ROOMS[place]
	kit.room(place, mesh, r[0], r[1], lamps)
	kit.parts.rooms[-1].merge({"tint": DAYLIGHT, "dim": dim, "fill": fill, "reach": reach})


static func _chair(mesh: MeshBatch, seat: Vector3, looks_x: float, colour := GREEN) -> void:
	for leg: Vector2 in [Vector2(-0.17, -0.17), Vector2(0.17, -0.17), Vector2(-0.17, 0.17), Vector2(0.17, 0.17)]:
		mesh.rod(seat + Vector3(leg.x, 0, leg.y), seat + Vector3(leg.x, 0.45, leg.y), 0.012, SiteKit.paint(STEEL), 3)
	_box(mesh, seat + Vector3(-0.2, 0.44, -0.2), seat + Vector3(0.2, 0.47, 0.2), colour)
	var x := -looks_x * 0.21
	_box(mesh, seat + Vector3(minf(x, x - looks_x * 0.03), 0.6, -0.19), seat + Vector3(maxf(x, x - looks_x * 0.03), 0.86, 0.19), colour)
	for z: float in [-0.15, 0.15]:
		mesh.rod(seat + Vector3(x, 0.45, z), seat + Vector3(x - looks_x * 0.02, 0.8, z), 0.012, SiteKit.paint(STEEL), 3)


static func _papers(mesh: MeshBatch, kit: SiteKit, from: Vector3, along: Vector3, out: Vector3, count: int) -> void:
	for i in count:
		var p := from + along * (i * 0.42) + Vector3.UP * kit.random.randf_range(-0.08, 0.08)
		var q := p + along * 0.28 + Vector3.UP * 0.38 + out * 0.012
		_box(mesh, p.min(q), p.max(q), [WHITE, Color(0.92, 0.80, 0.50), Color(0.64, 0.78, 0.78), Color(0.88, 0.62, 0.50)][kit.random.randi() % 4])


# --- Rooms -------------------------------------------------------------------------------------------------------

static func _hall(kit: SiteKit) -> void:
	var mesh := MeshBatch.new()
	var low: Vector3 = ROOMS[&"school_hall"][0]
	var high: Vector3 = ROOMS[&"school_hall"][1]
	_floor(kit, mesh, low - Vector3(0, 0, 0.3), high, TILE)
	for i in 6:  # darker tiles lead inside
		for k in 5:
			if (i + k) % 2 == 0:
				_box(mesh, Vector3(-2.0 + k * 0.8, 0, 37.6 + i * 1.2), Vector3(-1.2 + k * 0.8, FLOOR + 0.003, 38.8 + i * 1.2), DADO, PLASTER, 4)
	_box(mesh, Vector3(-1.7, 0, 36.4), Vector3(1.7, FLOOR + 0.012, 37.4), DARK, 11, 4)
	_lid(mesh, low, high)
	_face(mesh, Vector3(low.x, 0, 36.3), Vector3(high.x, 0, 36.3), Vector3.BACK, TALL, _shift(FRONT_HOLES, 0.0, 14.3))
	_face(mesh, Vector3(low.x, 0, 45.5), Vector3(high.x, 0, 45.5), Vector3.FORWARD, TALL, _shift(MIDDLE_HOLES, 0.0, 14.3))
	_face(mesh, Vector3(low.x, 0, 36.3), Vector3(low.x, 0, 45.5), Vector3.RIGHT, TALL, [])
	_face(mesh, Vector3(high.x, 0, 36.3), Vector3(high.x, 0, 45.5), Vector3.LEFT, TALL, [])
	# Entrance doors stand open against the wall.
	for side: float in [-1.0, 1.0]:
		var x := side * 1.84
		_box(mesh, Vector3(minf(x, x + side * 0.05), FLOOR, 36.4), Vector3(maxf(x, x + side * 0.05), 2.6, 38.1), GREEN)
		for f: float in [-0.012, 0.062]:
			var u := x + side * f
			_box(mesh, Vector3(minf(u, u + 0.01), 1.1, 36.7), Vector3(maxf(u, u + 0.01), 2.3, 37.8), Color(0.45, 0.55, 0.56))
		kit.wall(Vector3(minf(x, x + side * 0.05), FLOOR, 36.4), Vector3(maxf(x, x + side * 0.05), 2.6, 38.1), &"wood")
	# Reception on the left of someone who leaves, with pigeonholes behind.
	_block(kit, mesh, Vector3(-4.3, FLOOR, 38.8), Vector3(-3.7, 1.05, 43.6), OAK)
	_box(mesh, Vector3(-4.45, 1.05, 38.7), Vector3(-3.55, 1.11, 43.7), BIRCH)
	_box(mesh, Vector3(-3.7, 0.2, 38.8), Vector3(-3.68, 0.95, 43.6), GREEN)
	_block(kit, mesh, Vector3(-7.25, FLOOR, 43.0), Vector3(-3.7, 1.05, 43.6), OAK)
	_box(mesh, Vector3(-7.28, 1.0, 39.2), Vector3(-6.95, 2.5, 42.6), BIRCH)
	for i in 8:
		for k in 5:
			_box(mesh, Vector3(-6.95, 1.05 + k * 0.29, 39.26 + i * 0.415), Vector3(-6.94, 1.28 + k * 0.29, 39.6 + i * 0.415), [DARK, DARK, WHITE, DARK, SAFFRON][(i * 3 + k * 7) % 5], 11, 1)
	_box(mesh, Vector3(-4.35, 1.11, 40.2), Vector3(-4.3, 1.45, 40.75), DARK)  # a screen
	_box(mesh, Vector3(-4.4, 1.11, 40.35), Vector3(-4.2, 1.13, 40.6), DARK)
	_box(mesh, Vector3(-4.0, 1.11, 42.2), Vector3(-3.75, 1.18, 42.5), WHITE)
	kit.words("RECEPTION", Vector3(-7.26, 2.95, 40.9), 0.32, GREEN, 0.0, 270.0, &"title")
	# Trophies behind glass.
	kit.wall(Vector3(6.45, FLOOR, 38.6), Vector3(7.0, 2.35, 43.2), &"wood")
	_box(mesh, Vector3(6.45, FLOOR, 38.6), Vector3(7.0, 0.75, 43.2), OAK)
	_box(mesh, Vector3(6.94, 0.75, 38.6), Vector3(6.99, 2.35, 43.2), Color(0.20, 0.32, 0.28))
	_box(mesh, Vector3(6.45, 2.25, 38.6), Vector3(7.0, 2.35, 43.2), OAK)
	for z: float in [38.6, 40.9, 43.14]:
		_box(mesh, Vector3(6.45, 0.75, z), Vector3(7.0, 2.25, z + 0.06), OAK)
	for y: float in [1.25, 1.75]:
		_box(mesh, Vector3(6.5, y, 38.66), Vector3(6.95, y + 0.02, 43.14), Color(0.70, 0.78, 0.76))
	for i in 15:
		var foot := Vector3(6.72, [0.75, 1.27, 1.77][i % 3], 39.0 + (i / 3) * 0.95 + (i % 3) * 0.1)
		var size := 0.75 + 0.35 * kit.random.randf()
		var metal := SiteKit.paint([Color(0.86, 0.66, 0.28), Color(0.78, 0.80, 0.80), Color(0.68, 0.44, 0.26)][i * 7 % 3], 11)
		var cup := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), foot)
		mesh.box(cup, Vector3(-0.06, 0, -0.06), Vector3(0.06, 0.06, 0.06), SiteKit.paint(DARK), 63, 3.0)
		mesh.column(cup, 0.02, 0.015, 0.06, 0.16, 6, metal, false, 3.0)
		mesh.column(cup, 0.03, 0.085, 0.16, 0.30, 8, metal, true, 3.0)
	for z: float in [38.66, 40.96]:
		kit.parts.clear.quad(kit.xf * Vector3(6.46, 0.75, z), kit.xf * Vector3(6.46, 0.75, z + 2.2), kit.xf * Vector3(6.46, 2.25, z + 2.2), kit.xf * Vector3(6.46, 2.25, z), Color.WHITE)
	kit.words("OUR TEAMS", Vector3(6.96, 2.62, 40.9), 0.24, GREEN, 0.0, 90.0, &"title")
	# Seats for visitors, and what is on.
	for z: float in [44.2, 44.8]:
		_chair(mesh, Vector3(6.5, FLOOR, z), -1.0, SAFFRON)
	_box(mesh, Vector3(2.9, 1.25, 45.44), Vector3(5.6, 2.35, 45.485), OAK)
	_papers(mesh, kit, Vector3(3.1, 1.45, 45.43), Vector3.RIGHT, Vector3.FORWARD, 6)
	kit.words("NOTICES", Vector3(4.25, 2.55, 45.46), 0.22, GREEN)
	for x: float in [-3.4, 0.0, 3.4]:
		for z: float in [38.6, 42.6]:
			_tube(kit, Vector3(x, TALL - 0.04, z))
	_done(kit, &"school_hall", mesh, [Vector3(0, 3.3, 41.0), Vector3(-4.6, 3.3, 41.0), Vector3(4.6, 3.3, 41.0)], 0.7, 10.0)


static func _corridor(kit: SiteKit) -> void:
	var mesh := MeshBatch.new()
	var low: Vector3 = ROOMS[&"school_corridor"][0]
	var high: Vector3 = ROOMS[&"school_corridor"][1]
	_floor(kit, mesh, low - Vector3(0, 0, 0.3), high + Vector3(0, 0, 0.3), LINO)
	_box(mesh, Vector3(low.x, 0, 47.55), Vector3(high.x, FLOOR + 0.003, 47.75), SAFFRON.darkened(0.25), PLASTER, 4)
	_lid(mesh, low, high)
	_face(mesh, Vector3(low.x, 0, 49.7), Vector3(high.x, 0, 49.7), Vector3.FORWARD, TALL, BACK_HOLES)
	_face(mesh, Vector3(low.x, 0, 45.8), Vector3(high.x, 0, 45.8), Vector3.BACK, TALL, _shift(MIDDLE_HOLES, -13.0, 42.6))
	_face(mesh, Vector3(low.x, 0, 45.8), Vector3(low.x, 0, 49.7), Vector3.RIGHT, TALL, [])
	_face(mesh, Vector3(high.x, 0, 45.8), Vector3(high.x, 0, 49.7), Vector3.LEFT, TALL, [])
	for end: Array in [[low.x + 0.02, 1.0], [high.x - 0.02, -1.0]]:  # doors that lead on, always shut
		var x: float = end[0]
		var s: float = end[1]
		for z: float in [46.85, 47.755]:
			_box(mesh, Vector3(minf(x, x + s * 0.05), FLOOR, z), Vector3(maxf(x, x + s * 0.05), 2.25, z + 0.9), GREEN)
			_box(mesh, Vector3(minf(x, x + s * 0.06), 1.2, z + 0.25), Vector3(maxf(x, x + s * 0.06), 2.0, z + 0.65), Color(0.25, 0.32, 0.32))
	for run in LOCKERS:
		var count := int((run.y - run.x) / 0.4)
		kit.wall(Vector3(run.x, FLOOR, 45.8), Vector3(run.x + count * 0.4, 1.95, 46.25), &"metal")
		_box(mesh, Vector3(run.x, FLOOR, 45.8), Vector3(run.x + count * 0.4, 1.95, 46.22), Color(0.16, 0.24, 0.22))
		for i in count:
			var x := run.x + i * 0.4
			for k in 2:
				var y := FLOOR + 0.09 + k * 0.92
				var tint := [GREEN.lightened(0.16), GREEN.lightened(0.20), GREEN.lightened(0.16), SAFFRON][(i + k * 5) % 4 if i % 9 == 3 else i % 3] as Color
				_box(mesh, Vector3(x + 0.012, y, 46.22), Vector3(x + 0.388, y + 0.89, 46.245), tint, 11, 63 - 32)
				_box(mesh, Vector3(x + 0.31, y + 0.42, 46.245), Vector3(x + 0.35, y + 0.52, 46.262), STEEL)
				for v in 3:
					_box(mesh, Vector3(x + 0.1, y + 0.72 + v * 0.045, 46.245), Vector3(x + 0.3, y + 0.735 + v * 0.045, 46.249), DARK, 11, 16)
	for x: float in [-10.8, 6.0]:  # low benches under the windows
		_block(kit, mesh, Vector3(x, 0.42, 49.2), Vector3(x + 2.4, 0.48, 49.6), BIRCH)
		for leg: float in [0.1, 2.2]:
			_box(mesh, Vector3(x + leg, FLOOR, 49.25), Vector3(x + leg + 0.08, 0.42, 49.55), DARK)
	_papers(mesh, kit, Vector3(14.6, 1.5, 45.83), Vector3.RIGHT, Vector3.BACK, 1)
	kit.words("ROOM 12", Vector3(15.55, 2.5, 45.83), 0.2, GREEN, 0.0, 180.0)
	kit.words("COURTYARD", Vector3(0.0, 2.8, 49.67), 0.24, GREEN)
	kit.words("ENTRANCE", Vector3(0.0, 2.9, 45.83), 0.24, GREEN, 0.0, 180.0)
	for i in 9:
		_tube(kit, Vector3(-17.9 + i * 4.7, TALL - 0.04, 47.75))
	_done(kit, &"school_corridor", mesh, [Vector3(-15.5, 3.3, 47.75), Vector3(-5.5, 3.3, 47.75), Vector3(6.5, 3.3, 47.75), Vector3(17.0, 3.3, 47.75)], 0.6, 11.0)


static func _classroom(kit: SiteKit) -> void:
	var mesh := MeshBatch.new()
	var low: Vector3 = ROOMS[&"school_classroom"][0]
	var high: Vector3 = ROOMS[&"school_classroom"][1]
	_floor(kit, mesh, low, high, Color(0.58, 0.52, 0.42))
	_lid(mesh, low, high)
	_face(mesh, Vector3(low.x, 0, 36.3), Vector3(high.x, 0, 36.3), Vector3.BACK, TALL, _shift(FRONT_HOLES, 14.6, 10.3), 0.9)
	_face(mesh, Vector3(low.x, 0, 45.5), Vector3(high.x, 0, 45.5), Vector3.FORWARD, TALL, _shift(MIDDLE_HOLES, 14.6, 10.3), 0.9)
	_face(mesh, Vector3(low.x, 0, 36.3), Vector3(low.x, 0, 45.5), Vector3.RIGHT, TALL, [], 0.9)
	_face(mesh, Vector3(high.x, 0, 36.3), Vector3(high.x, 0, 45.5), Vector3.LEFT, TALL, [], 0.9)
	_box(mesh, Vector3(14.86, FLOOR, 44.05), Vector3(14.91, 2.22, 45.45), GREEN)  # the door, open
	kit.wall(Vector3(14.86, FLOOR, 44.05), Vector3(14.91, 2.22, 45.45), &"wood")
	# Board, clock and map on the wall they all look at.
	_box(mesh, Vector3(17.52, 0.92, 37.9), Vector3(17.585, 2.28, 42.5), OAK)
	_box(mesh, Vector3(17.50, 0.99, 37.97), Vector3(17.53, 2.21, 42.43), SLATE, 11, 2)
	_box(mesh, Vector3(17.40, 0.9, 38.2), Vector3(17.55, 0.93, 42.2), OAK)
	kit.words("TIDES AND THE MOON", Vector3(17.485, 1.95, 40.2), 0.2, Color(0.86, 0.88, 0.84), 0.0, 90.0)
	kit.words("high water comes 50 minutes later each day", Vector3(17.485, 1.6, 40.2), 0.12, Color(0.86, 0.88, 0.84), 0.0, 90.0)
	kit.words("p. 48, questions 1 to 6", Vector3(17.485, 1.25, 41.2), 0.12, Color(0.93, 0.80, 0.50), 0.0, 90.0)
	mesh.column(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(17.585, 2.75, 40.2)), 0.2, 0.2, 0.0, 0.05, 16, SiteKit.paint(WHITE), true, 3.0)
	_box(mesh, Vector3(17.525, 2.75, 40.19), Vector3(17.532, 2.9, 40.21), DARK)
	_box(mesh, Vector3(17.525, 2.74, 40.1), Vector3(17.532, 2.76, 40.21), DARK)
	# The teacher's desk stands on the window side, clear of the door.
	_block(kit, mesh, Vector3(15.5, 0.72, 37.1), Vector3(16.3, 0.77, 38.8), OAK)
	_box(mesh, Vector3(15.52, FLOOR, 37.15), Vector3(15.56, 0.72, 38.75), OAK)
	for z: float in [37.14, 38.72]:
		_box(mesh, Vector3(15.55, FLOOR, z), Vector3(16.25, 0.72, z + 0.04), OAK)
	for i in 3:
		_box(mesh, Vector3(15.7, 0.77 + i * 0.045, 37.3 + i * 0.02), Vector3(16.0, 0.81 + i * 0.045, 37.6), [GREEN, SAFFRON, WHITE][i])
	_chair(mesh, Vector3(16.75, FLOOR, 38.0), -1.0, OAK)
	for x in DESK_ROWS:
		for z in DESK_COLUMNS:
			_chair(mesh, Vector3(x, FLOOR, z), 1.0)
			var d := x + 0.62
			_block(kit, mesh, Vector3(d - 0.24, 0.72, z - 0.34), Vector3(d + 0.24, 0.75, z + 0.34), BIRCH)
			for zz: float in [z - 0.3, z + 0.3]:
				mesh.rod(Vector3(d - 0.2, FLOOR, zz), Vector3(d - 0.2, 0.72, zz), 0.014, SiteKit.paint(STEEL), 3)
				mesh.rod(Vector3(d + 0.2, FLOOR, zz), Vector3(d + 0.2, 0.72, zz), 0.014, SiteKit.paint(STEEL), 3)
			if kit.random.randf() < 0.8:
				_box(mesh, Vector3(d - 0.12, 0.75, z - 0.2), Vector3(d + 0.1, 0.765, z + 0.12), WHITE if kit.random.randf() < 0.7 else SAFFRON)
			if kit.random.randf() < 0.6:  # a bag beside the chair
				_box(mesh, Vector3(x - 0.16, FLOOR, z + 0.32), Vector3(x + 0.18, 0.40, z + 0.50), [GREEN.lightened(0.05), DARK, Color(0.20, 0.26, 0.40), Color(0.45, 0.22, 0.18)][kit.random.randi() % 4])
	# Shelves at the back, work on the walls.
	_block(kit, mesh, Vector3(7.33, FLOOR, 37.0), Vector3(7.7, 1.1, 44.8), BIRCH)
	for i in 34:
		_box(mesh, Vector3(7.7, 0.62, 37.1 + i * 0.22), Vector3(7.715, 0.9 + 0.1 * kit.random.randf(), 37.26 + i * 0.22), [GREEN, SAFFRON, Color(0.35, 0.22, 0.18), Color(0.24, 0.32, 0.46), WHITE][kit.random.randi() % 5], 11, 1)
	mesh.column(Transform3D(Basis.IDENTITY, Vector3(7.55, 1.1, 38.0)), 0.09, 0.02, 0.0, 0.08, 8, SiteKit.paint(DARK), true, 3.0)
	mesh.column(Transform3D(Basis.IDENTITY, Vector3(7.55, 1.18, 38.0)), 0.05, 0.14, 0.0, 0.10, 10, SiteKit.paint(Color(0.30, 0.48, 0.56)), true, 3.0)
	mesh.column(Transform3D(Basis.IDENTITY, Vector3(7.55, 1.28, 38.0)), 0.14, 0.05, 0.0, 0.11, 10, SiteKit.paint(Color(0.38, 0.52, 0.36)), true, 3.0)
	_papers(mesh, kit, Vector3(7.32, 1.6, 39.4), Vector3.BACK, Vector3.RIGHT, 12)
	_papers(mesh, kit, Vector3(7.8, 1.5, 45.47), Vector3.RIGHT, Vector3.FORWARD, 14)
	for x: float in [9.4, 12.4, 15.4]:
		for z: float in [38.8, 42.8]:
			_tube(kit, Vector3(x, TALL - 0.04, z), false)
	_done(kit, &"school_classroom", mesh, [Vector3(12.4, 3.3, 41.0), Vector3(9.4, 3.3, 41.0), Vector3(15.6, 3.3, 41.0)], 0.6, 7.6)


static func _gym(kit: SiteKit) -> void:
	var mesh := MeshBatch.new()
	var low: Vector3 = ROOMS[&"school_gym"][0]
	var high: Vector3 = ROOMS[&"school_gym"][1]
	_floor(kit, mesh, Vector3(45.6, 0, 74.6), Vector3(46.0, 0, 77.4), Color(0.30, 0.32, 0.32))
	_floor(kit, mesh, low, high, Color(0.72, 0.52, 0.32), 11, &"wood")
	for i in 20:  # boards
		_box(mesh, Vector3(46, 0, 66.0 + i * 0.98), Vector3(78, FLOOR + 0.001, 66.02 + i * 0.98), Color(0.58, 0.40, 0.24), 11, 4)
	SchoolSite.court(kit, mesh, Vector2(48, 68.3), FLOOR + 0.003, WHITE)
	for x: float in [57.5, 66.5]:
		_box(mesh, Vector3(x - 0.02, FLOOR, 66.6), Vector3(x + 0.02, FLOOR + 0.006, 85.0), SAFFRON, 11, 4)
	_lid(mesh, low, high)
	for wall in GYM_WALLS:
		var a: Vector3 = wall[0]
		var b: Vector3 = wall[1]
		var into: Vector3 = wall[2]
		_face(mesh, a + into * 0.4, b + into * 0.4, into, 8.0, wall[3], 2.4, BIRCH, Color(0.86, 0.85, 0.80))
	for i in 6:  # steel beams across
		var x := 48.6 + i * 5.36
		_box(mesh, Vector3(x - 0.12, 7.35, 66.0), Vector3(x + 0.12, 7.95, 85.6), DADO)
	for side: Array in [[48.0, 1.0], [76.0, -1.0]]:
		SchoolSite.hoop(kit, mesh, Vector3(side[0], FLOOR, 75.8), side[1])
	# Wall bars along the far side.
	for i in 9:
		var x := 50.0 + i * 2.7
		for e: float in [0.0, 1.1, 2.2]:
			_box(mesh, Vector3(x + e, FLOOR, 85.36), Vector3(x + e + 0.05, 2.7, 85.58), OAK)
		for k in 13:
			mesh.rod(Vector3(x, 0.25 + k * 0.19, 85.42), Vector3(x + 2.25, 0.25 + k * 0.19, 85.42), 0.018, SiteKit.paint(BIRCH), 4)
	kit.wall(Vector3(50.0, FLOOR, 85.36), Vector3(73.9, 2.7, 85.6), &"wood")
	# Benches, a vaulting box, mats and balls.
	for i in 5:
		var x := 50.0 + i * 5.4
		_block(kit, mesh, Vector3(x, 0.32, 66.4), Vector3(x + 3.6, 0.38, 66.7), BIRCH)
		for leg: float in [0.3, 3.2]:
			_box(mesh, Vector3(x + leg, FLOOR, 66.42), Vector3(x + leg + 0.08, 0.32, 66.68), OAK)
	for k in 4:
		var s := k * 0.05
		_box(mesh, Vector3(75.0 + s, FLOOR + k * 0.27, 82.6 + s), Vector3(76.6 - s, FLOOR + 0.25 + k * 0.27, 83.4 - s), BIRCH)
	_box(mesh, Vector3(75.18, 1.13, 82.78), Vector3(76.42, 1.24, 83.22), Color(0.36, 0.24, 0.17))
	kit.wall(Vector3(75.0, FLOOR, 82.6), Vector3(76.6, 1.24, 83.4), &"wood")
	for i in 4:
		_box(mesh, Vector3(74.7, FLOOR + i * 0.08, 67.0 + 0.03 * (i % 2)), Vector3(77.2, FLOOR + 0.075 + i * 0.08, 68.6), GREEN.lightened(0.12))
	kit.wall(Vector3(74.7, FLOOR, 67.0), Vector3(77.2, 0.37, 68.6))
	for i in 5:
		_ball(mesh, Vector3(47.0 + i * 0.32, FLOOR + 0.12, 67.0 + 0.15 * (i % 2)), Color(0.80, 0.40, 0.16) if i % 2 else WHITE)
	kit.words("HOLLIN ROAD", Vector3(62.0, 3.7, 66.04), 0.8, GREEN, 0.0, 180.0, &"title")
	for x: float in [51.3, 56.6, 62.0, 67.4, 72.7]:
		for z: float in [70.5, 81.0]:
			_tube(kit, Vector3(x, 7.6, z), true, 2.4)
	_done(kit, &"school_gym", mesh, [Vector3(62, 7.5, 75.8), Vector3(53, 7.5, 75.8), Vector3(71, 7.5, 75.8)], 0.9, 20.0, 0.55)


static func _ball(mesh: MeshBatch, at: Vector3, colour: Color) -> void:
	var tint := SiteKit.paint(colour)
	for band: Array in [[0.05, 0.11, -0.115, -0.05], [0.11, 0.11, -0.05, 0.05], [0.11, 0.05, 0.05, 0.115]]:
		mesh.column(Transform3D(Basis.IDENTITY, at), band[0], band[1], band[2], band[3], 9, tint, true, 3.0)


static func _canteen(kit: SiteKit) -> void:
	var mesh := MeshBatch.new()
	var low: Vector3 = ROOMS[&"school_canteen"][0]
	var high: Vector3 = ROOMS[&"school_canteen"][1]
	_floor(kit, mesh, Vector3(-5.7, 0, 82.0), Vector3(-2.7, 0, 82.4), TILE)
	_floor(kit, mesh, low, high, TILE)
	for i in 14:
		for k in 7:
			if (i + k) % 2 == 0:
				_box(mesh, Vector3(-17.6 + i * 1.97, 0, 82.4 + k * 2.03), Vector3(-15.63 + i * 1.97, FLOOR + 0.002, 84.43 + k * 2.03), TILE.darkened(0.14), PLASTER, 4)
	_lid(mesh, low, high)
	for wall in CANTEEN_WALLS:
		var into: Vector3 = wall[2]
		_face(mesh, (wall[0] as Vector3) + into * 0.4, (wall[1] as Vector3) + into * 0.4, into, 4.2, wall[3], 0.5, SAFFRON.darkened(0.12))
	_face(mesh, Vector3(10, 0, 82.4), Vector3(10, 0, 96.6), Vector3.LEFT, 4.2, [], 1.5, WHITE)
	# The counter, with the hatch to the kitchen behind it.
	_block(kit, mesh, Vector3(6.9, FLOOR, 85.6), Vector3(7.7, 0.92, 94.4), STEEL, &"metal")
	_box(mesh, Vector3(6.88, 0.15, 85.7), Vector3(6.9, 0.85, 94.3), GREEN)
	_box(mesh, Vector3(6.35, 0.84, 85.6), Vector3(6.88, 0.87, 94.4), STEEL)  # for the trays
	kit.wall(Vector3(6.35, 0.7, 85.6), Vector3(6.9, 0.9, 94.4), &"metal")
	for i in 6:
		_box(mesh, Vector3(7.0, 0.92, 86.0 + i * 1.35), Vector3(7.6, 0.96, 87.1 + i * 1.35), DARK)
		_box(mesh, Vector3(7.05, 0.93, 86.05 + i * 1.35), Vector3(7.55, 0.975, 87.05 + i * 1.35), [Color(0.80, 0.52, 0.20), Color(0.42, 0.56, 0.24), Color(0.90, 0.82, 0.60), Color(0.62, 0.30, 0.18), Color(0.86, 0.72, 0.36), Color(0.70, 0.22, 0.16)][i])
	for z: float in [85.8, 90.0, 94.2]:
		mesh.rod(Vector3(7.5, 0.92, z), Vector3(7.4, 1.45, z), 0.015, SiteKit.paint(STEEL), 4)
	_box(mesh, Vector3(7.05, 1.45, 85.7), Vector3(7.65, 1.48, 94.3), Color(0.70, 0.78, 0.78))
	_box(mesh, Vector3(9.93, 1.0, 87.0), Vector3(9.985, 2.3, 93.0), DARK)
	_box(mesh, Vector3(9.90, 1.06, 87.1), Vector3(9.94, 2.24, 92.9), Color(0.58, 0.58, 0.54))
	_block(kit, mesh, Vector3(9.4, FLOOR, 87.0), Vector3(9.9, 0.9, 93.0), STEEL, &"metal")
	for i in 5:
		mesh.column(Transform3D(Basis.IDENTITY, Vector3(9.65, 0.9, 87.6 + i * 1.1)), 0.17, 0.17, 0.0, 0.16 + 0.05 * (i % 3), 10, SiteKit.paint(STEEL.lightened(0.15)), true, 3.0)
	_box(mesh, Vector3(6.95, 2.55, 86.4), Vector3(7.0, 3.25, 93.6), SLATE)
	kit.words("TODAY", Vector3(6.93, 3.03, 90.0), 0.2, SAFFRON.lightened(0.2), 0.3, 90.0, &"title")
	kit.words("bean stew   baked fish   apple cake", Vector3(6.93, 2.73, 90.0), 0.17, WHITE, 0.3, 90.0)
	for z: float in [86.5, 93.5]:
		mesh.rod(Vector3(6.98, 3.25, z), Vector3(6.98, 4.2, z), 0.012, SiteKit.paint(DARK), 3)
	_block(kit, mesh, Vector3(6.5, FLOOR, 83.4), Vector3(7.5, 0.86, 84.4), BIRCH)  # trays
	for i in 9:
		_box(mesh, Vector3(6.6, 0.86 + i * 0.022, 83.55), Vector3(7.1, 0.876 + i * 0.022, 84.0), SAFFRON.darkened(0.06 * (i % 2)))
	# Long tables with benches.
	for z in TABLE_ROWS:
		for run in TABLES:
			_block(kit, mesh, Vector3(run.x, 0.71, z - 0.38), Vector3(run.y, 0.76, z + 0.38), BIRCH)
			for side: float in [-1.0, 1.0]:
				var s := z + side * 0.72
				_box(mesh, Vector3(run.x + 0.1, 0.43, s - 0.15), Vector3(run.y - 0.1, 0.47, s + 0.15), GREEN.lightened(0.1))
				kit.wall(Vector3(run.x + 0.1, 0.0, s - 0.15), Vector3(run.y - 0.1, 0.47, s + 0.15), &"wood")
			for x: float in [run.x + 0.5, run.y - 0.56]:
				_box(mesh, Vector3(x, FLOOR, z - 0.3), Vector3(x + 0.06, 0.71, z + 0.3), DARK)
				for side: float in [-0.72, 0.72]:
					_box(mesh, Vector3(x, FLOOR, z + side - 0.12), Vector3(x + 0.06, 0.43, z + side + 0.12), DARK)
	for x: float in [-15.0, -8.4, -1.6, 4.6]:
		for z: float in [86.6, 92.6]:
			mesh.rod(Vector3(x, 3.3, z), Vector3(x, 4.2, z), 0.01, SiteKit.paint(DARK), 3)
			mesh.column(Transform3D(Basis.IDENTITY, Vector3(x, 3.08, z)), 0.34, 0.08, 0.0, 0.24, 12, SiteKit.paint(GREEN), true, 3.0)
			kit.light(Vector3(x - 0.12, 3.05, z - 0.12), Vector3(x + 0.12, 3.09, z + 0.12), DAYLIGHT, 1.6, 2.2)
	_done(kit, &"school_canteen", mesh, [Vector3(-4.0, 3.9, 89.5), Vector3(-12.5, 3.9, 89.5), Vector3(4.6, 3.9, 89.5)], 0.7, 16.0, 0.7)
