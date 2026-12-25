class_name MerceryCross
extends MerceryKit
## The square before Meridian House: the Noon Mark in its pool, trees, kiosks and tables, and the way down to the car park.
## Behind it a glass-roofed passage of shops, Lantern Row, runs through the block to the next street.

const MIDDLE := Vector3(0, 0, 26)
const HALF := 50.0
const WEST := -64.2  # the square goes on in gardens as far as the pavements of the side streets
const EAST := 66.4
const DEEP := 62.0
const ROW_END := 121.0  # where Lantern Row meets the street behind
const LANE := 5.5  # half its width between the shop fronts
const OUTER := 12.5
const ROW := &"mercery_arcade"
const SHOPS: Array[Array] = [["TALLOW & WICK", Color(0.42, 0.20, 0.16)], ["HESKETH GLOVES", Color(0.16, 0.30, 0.26)], ["THE PAPER BOAT", Color(0.20, 0.30, 0.44)], ["MARROWLEAF TEA", Color(0.50, 0.36, 0.16)],
	["SOLLY FENN, WATCHES", Color(0.16, 0.18, 0.22)], ["CLOTH & COMPASS", Color(0.38, 0.22, 0.34)], ["BRINDLE CAKES", Color(0.62, 0.34, 0.30)], ["MAREN MAPS", Color(0.20, 0.38, 0.40)],
	["PIP & MARROW", Color(0.36, 0.40, 0.20)], ["THE SPOON DRAWER", Color(0.52, 0.42, 0.28)], ["LOWTIDE RECORDS", Color(0.22, 0.20, 0.34)], ["ANSELM SHOES", Color(0.34, 0.22, 0.14)],
	["FERN & FROND", Color(0.18, 0.34, 0.20)], ["QUIET HOUR BOOKS", Color(0.30, 0.16, 0.16)], ["SALT CARAMEL", Color(0.62, 0.46, 0.26)], ["VELLUM", Color(0.44, 0.42, 0.38)]]


static func lay_out(map: SkelmarMap, site: WorldMap.Site, lots: SkelmarLots) -> void:
	var reserve := func(x0: float, x1: float, z0: float, z1: float) -> void:
		var at := site.front * Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5)
		lots._reserve(Vector2(at.x, at.z), Vector2(site.front.basis.x.x, site.front.basis.x.z), Vector2(x1 - x0, z1 - z0) * 0.5)
	reserve.call(WEST, -HALF, 0.0, DEEP)
	reserve.call(HALF, EAST, 0.0, DEEP)
	reserve.call(-OUTER - 0.4, OUTER + 0.4, DEEP, ROW_END)
	for side: float in [-1.0, 1.0]:  # two houses with colonnades look on to the square
		lots._add(site.road, site.front * Transform3D(Basis.IDENTITY, Vector3(side * 31.5, 0, DEEP + 0.4)), 36.0, 17.0, 5 if side < 0.0 else 6, &"arcade", &"")
		map.lots[-1].design = 1  # shops look on to the square, whatever the dice say
	var path := func(points: Array[Vector3]) -> void:
		var line := PackedVector3Array()
		for at in points:
			line.append(site.front * at)
		map.footpaths.append(line)
	path.call([Vector3(0, 0.05, -1.5), Vector3(-11, 0.05, 14), Vector3(-13, 0.05, 27), Vector3(-8, 0.05, 42), Vector3(-1.5, 0.05, 60), Vector3(-1.5, 0.05, 90), Vector3(-1.5, 0.05, ROW_END + 1.3)] as Array[Vector3])
	path.call([Vector3(0, 0.05, -1.5), Vector3(11, 0.05, 14), Vector3(13, 0.05, 27), Vector3(5, 0.05, 40), Vector3(1.5, 0.05, 60), Vector3(1.5, 0.05, 90), Vector3(1.5, 0.05, ROW_END + 1.3)] as Array[Vector3])
	path.call([Vector3(WEST - 1.0, 0.05, 30), Vector3(-28, 0.05, 30), Vector3(-15, 0.05, 27)] as Array[Vector3])
	path.call([Vector3(EAST + 1.0, 0.05, 30), Vector3(28, 0.05, 30), Vector3(15, 0.05, 27)] as Array[Vector3])


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {ROW: SiteKit.describe(site, Vector3(-LANE, 0.0, DEEP), Vector3(LANE, 9.0, ROW_END), Vector3(0, 0, DEEP), Vector3(LANE, 0, 90), 90.0, Vector3(LANE, 0, 90), 90.0)}


func draw() -> void:
	_ground()
	_noon_mark()
	_trees()
	_gardens()
	_kiosk(Vector3(-23, 0.04, 8), 0.0, "FIRST LIGHT COFFEE", GREEN)
	_kiosk(Vector3(23, 0.04, 8), 0.0, "NEWS & SWEETS", Color(0.44, 0.18, 0.14))
	_terrace()
	_lantern_row()
	_people()


# --- The square --------------------------------------------------------------------------------------------------

## Everything flat. The stair to the car park leaves a hole in it.
func _ground() -> void:
	var hole := MerceryGarage.STAIR
	for part: Array in [[WEST, 0.0, EAST, hole.position.y], [WEST, hole.position.y, hole.position.x, hole.end.y], [hole.end.x, hole.position.y, EAST, hole.end.y], [WEST, hole.end.y, EAST, DEEP + 0.45]]:
		kit.paving(part[0], part[1], part[2], part[3], Color(0.50, 0.48, 0.44), 11, 0.03, 0.5)
	var u := Vector2(20, 1)
	# Slabs two metres wide, laid in a running pattern of three greys.
	for i in 50:
		for j in 31:
			var x := -HALF + i * 2.0
			var z := j * 2.0
			var middle := Vector2(x + 1.0, z + 1.0)
			if hole.grow(0.1).intersects(Rect2(x, z, 2, 2)) or middle.distance_to(Vector2(0, MIDDLE.z)) < 14.2:
				continue
			var tone: Color = [Color(0.60, 0.55, 0.47), Color(0.53, 0.49, 0.43), Color(0.57, 0.52, 0.45)][(i + j * 2) % 3] if (i % 8 > 0) else Color(0.34, 0.35, 0.36)
			_parts.solid.quad(_xf * Vector3(x + 0.015, 0.04, z + 1.985), _xf * Vector3(x + 1.985, 0.04, z + 1.985), _xf * Vector3(x + 1.985, 0.04, z + 0.015), _xf * Vector3(x + 0.015, 0.04, z + 0.015),
				paint(tone * _random.randf_range(0.95, 1.05)), u, u, u, u)
	# Rings round the Noon Mark, light and dark by turns, with the hours let into them in brass.
	var radii := [16.0, 15.0, 14.6, 12.4, 12.1, 10.2, 9.9, 8.4]
	for k in radii.size() - 1:
		var tone: Color = [Color(0.34, 0.35, 0.36), Color(0.68, 0.61, 0.50)][k % 2]
		for i in 64:
			var a := TAU * i / 64.0
			var b := TAU * (i + 1) / 64.0
			var p := func(angle: float, r: float) -> Vector3: return _xf * (MIDDLE + Vector3(cos(angle) * r, 0.046, sin(angle) * r))
			_parts.solid.quad(p.call(a, radii[k + 1]), p.call(a, radii[k]), p.call(b, radii[k]), p.call(b, radii[k + 1]), paint(tone * (1.0 if (i / 2) % 2 else 0.94)), u, u, u, u)
			_parts.solid.quad(p.call(b, radii[k + 1]), p.call(b, radii[k]), p.call(a, radii[k]), p.call(a, radii[k + 1]), paint(tone * (1.0 if (i / 2) % 2 else 0.94)), u, u, u, u)
	var brass := Color(0.86, 0.64, 0.28)
	for i in 9:  # eight in the morning to four in the afternoon; noon points at Meridian House
		var a := deg_to_rad((i - 4) * 21.0)
		var out := Vector3(sin(a), 0, -cos(a))
		var side := Vector3(cos(a), 0, sin(a)) * (0.14 if i == 4 else 0.05)
		var from := MIDDLE + out * 8.4 + Vector3.UP * 0.052
		var to := MIDDLE + out * (MIDDLE.z if i == 4 else 16.0) + Vector3.UP * 0.052
		_parts.solid.quad(_xf * (from - side), _xf * (from + side), _xf * (to + side), _xf * (to - side), paint(brass), u, u, u, u)
		var flat := Basis(Vector3(-side.x, 0, -side.z).normalized(), -out, Vector3.UP)
		_parts.words.append([["VIII", "IX", "X", "XI", "XII", "I", "II", "III", "IV"][i], _xf * Transform3D(flat, MIDDLE + out * 13.5 + Vector3.UP * 0.07 + side.normalized() * (1.5 if i == 4 else 1.0)), 0.95, Color(0.70, 0.48, 0.18), 0.0, &"title"])
	kit.stripe(-0.14, MIDDLE.z + 8.4, 0.14, DEEP + 0.4, brass, 0.052)


## A round pool on three steps, and in it a bronze needle that leans to the north and throws its shadow on the hours.
func _noon_mark() -> void:
	var stone := Color(0.74, 0.71, 0.65)
	for i in 3:
		var r := 8.2 - i * 0.42
		_parts.solid.column(_xf * Transform3D(Basis.IDENTITY, MIDDLE), r, r, 0.0, 0.04 + 0.15 * (i + 1), 48, paint(stone * (1.0 - 0.05 * i)), true, 3.0)
		var hull := PackedVector3Array()
		for k in 24:
			var at := MIDDLE + Vector3(cos(TAU * k / 24.0), 0, sin(TAU * k / 24.0)) * r
			hull.append(_xf * (at + Vector3.DOWN * 0.3))
			hull.append(_xf * (at + Vector3.UP * (0.04 + 0.15 * (i + 1))))
		_parts.hulls.append(hull)
	# The rim one can sit on, dark water inside it.
	var up := func(angle: float, r: float, y: float) -> Vector3: return _xf * (MIDDLE + Vector3(cos(angle) * r, y, sin(angle) * r))
	var u := Vector2(20, 1)
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		var c := paint(BASALT, 16)
		_parts.solid.quad(up.call(b, 6.4, 0.49), up.call(a, 6.4, 0.49), up.call(a, 6.4, 0.92), up.call(b, 6.4, 0.92), c, u, u, u, u)
		_parts.solid.quad(up.call(b, 6.4, 0.92), up.call(a, 6.4, 0.92), up.call(a, 5.8, 0.92), up.call(b, 5.8, 0.92), c, u, u, u, u)
		_parts.solid.quad(up.call(a, 5.8, 0.6), up.call(b, 5.8, 0.6), up.call(b, 5.8, 0.92), up.call(a, 5.8, 0.92), c, u, u, u, u)
		_parts.boxes.append([_xf * Transform3D(Basis(Vector3.UP, -(a + b) * 0.5), MIDDLE + Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5)) * 6.1 + Vector3.UP * 0.66), Vector3(0.6, 0.52, 0.85), &"stone"])
		if i % 2 == 0:
			_parts.light(_xf * Transform3D(Basis(Vector3.UP, -a), MIDDLE), Vector3(5.74, 0.84, -0.2), Vector3(5.79, 0.88, 0.2), WARM, 0.3, 4.0)
	_parts.solid.column(_xf * Transform3D(Basis.IDENTITY, MIDDLE), 5.8, 5.8, 0.5, 0.76, 48, paint(Color(0.05, 0.14, 0.16)), true, 3.0)
	for i in range(0, 48, 2):  # its surface shines
		_parts.clear.quad(up.call(0.0, 0.0, 0.79), up.call(TAU * (i + 2) / 48.0, 5.8, 0.79), up.call(TAU * (i + 1) / 48.0, 5.8, 0.79), up.call(TAU * i / 48.0, 5.8, 0.79), Color.WHITE)
	# The needle, and round it the ring of the year.
	var bronze := paint(Color(0.50, 0.37, 0.20))
	var lean := Basis(Vector3.RIGHT, deg_to_rad(-42.0))
	var foot := MIDDLE + Vector3(0, 0.5, 3.4)
	_parts.solid.column(_xf * Transform3D(lean * Basis(Vector3.UP, PI * 0.25), foot), 0.95, 0.10, 0.0, 14.5, 4, bronze, true, 3.0)
	_parts.solid.column(_xf * Transform3D(Basis.IDENTITY, foot + Vector3(0, 0, 0.1)), 1.7, 1.2, 0.0, 0.9, 12, paint(BASALT, 16), true, 3.0)
	var tip := foot + lean * Vector3(0, 14.6, 0)
	for i in 3:
		_parts.solid.column(_xf * Transform3D(Basis.IDENTITY, tip + Vector3.DOWN * 0.1), [0.12, 0.32, 0.30][i], [0.32, 0.34, 0.08][i], [-0.24, 0.0, 0.12][i], [0.0, 0.12, 0.36][i], 12, paint(Color(0.90, 0.68, 0.30)), i == 2, 3.0)
	_parts.light(_xf, tip + Vector3(-0.07, 0.26, -0.07), tip + Vector3(0.07, 0.4, 0.07), WARM, 0.6, 8.0)
	var hub := foot + lean * Vector3(0, 7.4, 0)
	for part: Array in [[3.3, 0.16], [2.85, 0.05]]:
		for i in 40:
			var a := TAU * i / 40.0
			var b := TAU * (i + 1) / 40.0
			var p := hub + lean * (Vector3(cos(a), 0, sin(a)) * float(part[0]))
			var q := hub + lean * (Vector3(cos(b), 0, sin(b)) * float(part[0]))
			_parts.solid.rod(_xf * p, _xf * q, part[1], bronze, 6)
			if i % 5 == 0 and part[0] > 3.0:
				_parts.solid.rod(_xf * p, _xf * hub, 0.035, bronze, 4)
	_parts.boxes.append([_xf * Transform3D(lean, foot + lean * Vector3(0, 5.0, 0)), Vector3(1.1, 10.0, 1.1), &"metal"])


## Fig trees in two double rows, benches between them that face the middle, and slim lamps.
func _trees() -> void:
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var z := 6.0 + i * 8.6
			for x: float in [33.0, 42.0]:
				if side > 0.0 and x < 35.0 and i == 5 or side < 0.0 and i == 5:
					continue
				kit.prop(&"grate", Vector3(side * x, 0.045, z))
				kit.prop(&"fig", Vector3(side * x, 0.04, z), i * 71.0 + x, 0.92 + 0.08 * (i % 3))
			if i < 5:
				kit.prop(&"bench", Vector3(side * 33.0, 0.04, z + 4.3), side * 90.0)
				kit.prop(&"bench", Vector3(side * 42.0, 0.04, z + 4.3), side * -90.0)
				if i % 2 == 0:
					kit.prop(&"bin", Vector3(side * 33.2, 0.04, z + 6.3))
		for z: float in [5.0, 24.0, 43.0]:
			_mast(Vector3(side * 25.5, 0.04, z), z == 24.0 or z == 5.0)
		bed(minf(side * 9.0, side * 17.0), 2.0, maxf(side * 9.0, side * 17.0), 3.2, 0.04, 0.5)
		bed(minf(side * 45.4, side * 46.6), 4.0, maxf(side * 45.4, side * 46.6), 24.0, 0.04, 0.5)
		bed(minf(side * 45.4, side * 46.6), 34.0, maxf(side * 45.4, side * 46.6), 52.0, 0.04, 0.5)
		for i in 5:
			kit.prop(&"bollard", Vector3(side * (2.4 + i * 1.5), 0.04, 0.8))
	for i in 4:
		kit.prop(&"bike", Vector3(43.0 + i * 0.9, 0.04, 2.2), 90.0)


## A lamp of our own: a square post with four strips of light, the real light only where the pool of lamps is wanted.
func _mast(at: Vector3, real: bool) -> void:
	kit.box(at + Vector3(-0.09, 0, -0.09), at + Vector3(0.09, 6.4, 0.09), SLATE)
	kit.wall(at + Vector3(-0.12, 0, -0.12), at + Vector3(0.12, 6.0, 0.12), &"metal")
	for x: float in [-0.1, 0.1]:
		kit.light(at + Vector3(x - 0.02, 3.4, -0.05), at + Vector3(x + 0.02, 6.2, 0.05), WARM, 0.35, 4.5)
	kit.box(at + Vector3(-0.2, 6.4, -0.2), at + Vector3(0.2, 6.46, 0.2), BRONZE)
	if real:
		_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, at + Vector3(0, 0, 1.6)))


## What lies between the square and the side streets: hedges, more trees, and seats out of the bustle.
func _gardens() -> void:
	for span: Array in [[WEST + 1.2, -HALF - 1.4], [HALF + 1.4, EAST - 1.2]]:
		for part: Array in [[2.0, 26.0], [34.0, 59.0]]:
			var x0: float = span[0]
			var x1: float = span[1]
			bed(x0, part[0], x1, part[0] + 1.1, 0.04, 0.55)
			bed(x0, part[1] - 1.1, x1, part[1], 0.04, 0.55)
			bed(x0, part[0] + 1.1, x0 + 1.1, part[1] - 1.1, 0.04, 0.55)
			for i in 3:
				var z := lerpf(part[0] + 4.5, part[1] - 4.5, i / 2.0)
				kit.prop(&"fig", Vector3((x0 + x1) * 0.5, 0.04, z), i * 130.0, 1.0)
				kit.prop(&"grate", Vector3((x0 + x1) * 0.5, 0.045, z))
				if i < 2:
					kit.prop(&"bench", Vector3((x0 + x1) * 0.5 + 2.6, 0.04, z + 3.4), 90.0)


## A small house of iron and glass with a counter on the side towards the road.
func _kiosk(at: Vector3, degrees: float, name: String, colour: Color) -> void:
	_turned(at, degrees, func() -> void:
		_block(Vector3(-2.0, 0, -1.3), Vector3(2.0, 1.05, -1.1), colour)
		for side: float in [-1.0, 1.0]:
			_block(Vector3(minf(side * 2.0, side * 1.85), 0, -1.3), Vector3(maxf(side * 2.0, side * 1.85), 2.7, 1.3), colour)
		_block(Vector3(-2.0, 0, 1.15), Vector3(2.0, 2.7, 1.3), colour)
		_box(Vector3(-2.15, 1.05, -1.62), Vector3(2.15, 1.11, -1.0), OAK)
		_box(Vector3(-2.1, 2.7, -1.4), Vector3(2.1, 3.15, 1.4), colour.darkened(0.2))
		_box(Vector3(-2.6, 3.15, -2.3), Vector3(2.6, 3.27, 1.7), BRONZE)
		_box(Vector3(-2.3, 3.27, -1.6), Vector3(2.3, 3.5, 1.5), Color(0.34, 0.48, 0.44), 8)
		_wall(Vector3(-2.6, 2.7, -2.3), Vector3(2.6, 3.4, 1.7))
		for x: float in [-1.4, 0.0, 1.4]:
			_parts.light(_xf, Vector3(x - 0.3, 3.12, -1.95), Vector3(x + 0.3, 3.15, -1.8), WARM, 0.8, 5.0)
		_parts.light(_xf, Vector3(-1.7, 2.62, -0.6), Vector3(1.7, 2.66, 0.6), WARM, 1.2, 2.6)
		for level in 3:
			_box(Vector3(-1.85, 1.1 + level * 0.48, 0.85), Vector3(1.85, 1.13 + level * 0.48, 1.15), OAK)
			for k in 15:
				var c: Color = [CREAM, RUST, TEAL, BRASS, MINT][(k * 3 + level) % 5]
				_box(Vector3(-1.75 + k * 0.24, 1.13 + level * 0.48, 0.9), Vector3(-1.58 + k * 0.24, 1.30 + level * 0.48 + 0.04 * (k % 3), 1.1), c)
		_box(Vector3(-1.7, 1.11, -1.35), Vector3(-1.1, 1.5, -1.02), Color(0.66, 0.66, 0.64), 8)
		_box(Vector3(0.9, 1.11, -1.35), Vector3(1.3, 1.3, -1.05), SLATE)
		_box(Vector3(-0.2, 1.11, -1.5), Vector3(0.5, 1.16, -1.1), CREAM)
		_parts.words.append([name, _xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.92, -1.42)), 0.27, Color(0.98, 0.88, 0.66), 1.2, &"strong"]))
	kit.spot(at + Vector3(0.2, 0, -0.1), degrees, &"Stand", &"shopkeeper", Vector2(6.5, 19.5), 1.0, 0, false)


## Tables on a low terrace, three steps up, before the western colonnade.
func _terrace() -> void:
	var high := 0.49
	for i in 3:
		var y := 0.04 + 0.15 * (i + 1)
		var in_by := 0.4 * i
		kit.box(Vector3(-46.0, -0.2, 48.0 + in_by), Vector3(-15.0 - in_by, y, 57.6), Color(0.74, 0.71, 0.65) * (1.0 - i * 0.05), 11, 63 - 8)
		kit.wall(Vector3(-46.0, -0.2, 48.0 + in_by), Vector3(-15.0 - in_by, y, 57.6), &"stone")
	for i in 6:
		kit.table(Vector3(-42.0 + i * 4.6, high, 51.4 + 1.1 * (i % 2)), i * 47.0, Vector2(8, 21), 0.5 if i % 2 else 0.35, true)
	for i in 5:
		kit.table(Vector3(-39.6 + i * 4.6, high, 55.2), 30.0 + i * 61.0, Vector2(11, 15), 0.6, false)
	bed(-46.0, 56.8, -16.4, 57.6, high, 0.5, &"shrub", 1.4)
	for i in 4:
		kit.table(Vector3(18.0 + i * 5.0, 0.04, 56.5 + 0.8 * (i % 2)), i * 53.0, Vector2(8, 20), 0.45, true)


# --- Lantern Row -------------------------------------------------------------------------------------------------

## Two rows of shops with their fronts to a lane under a roof of glass. The shops themselves are only seen into.
func _lantern_row() -> void:
	kit.paving(-OUTER, DEEP + 0.4, OUTER, ROW_END, Color(0.6, 0.58, 0.54), 11, 0.03, 0.5)
	var wall := Color(0.86, 0.80, 0.69)
	var tall := 7.6
	for side: float in [-1.0, 1.0]:
		# The backs of the shops, and their roofs.
		kit.box(Vector3(minf(side * LANE, side * OUTER) + 0.2 * float(side > 0.0), 0.0, DEEP + 0.5), Vector3(maxf(side * LANE, side * OUTER) - 0.2 * float(side < 0.0), tall, ROW_END), wall, 11, 63 - 8 - (2 if side > 0.0 else 1))
		kit.wall(Vector3(minf(side * LANE, side * OUTER), 0.0, DEEP + 0.5), Vector3(maxf(side * LANE, side * OUTER), tall, ROW_END), &"stone")
		kit.box(Vector3(side * OUTER - 0.25, tall, DEEP + 0.4), Vector3(side * OUTER + 0.25, tall + 0.6, ROW_END), wall.darkened(0.15))
		for end: float in [DEEP + 0.4, ROW_END]:
			var out := -1.0 if end < 90.0 else 1.0
			var x0 := minf(side * LANE, side * OUTER)
			var x1 := maxf(side * LANE, side * OUTER)
			kit.box(Vector3(x0, tall, end - 0.2), Vector3(x1, tall + 0.6, end + 0.2), wall.darkened(0.15))
			kit.box(Vector3(x0, 4.3, minf(end, end + out * 0.25)), Vector3(x1, 4.7, maxf(end, end + out * 0.25)), wall.darkened(0.15))
			for x: float in [x0 + 1.95, x1 - 1.95]:
				kit.pane(Vector3(x, 2.1, end + out * 0.06), 2.9, 2.9, Vector3(0, 0, out))
				kit.pane(Vector3(x, 5.9, end + out * 0.06), 1.6, 1.8, Vector3(0, 0, out), 0.33)
				kit.box(Vector3(x - 1.5, 3.55, minf(end, end + out * 0.7)), Vector3(x + 1.5, 3.68, maxf(end, end + out * 0.7)), GREEN)
	into_room()
	tiles(-LANE, DEEP + 0.4, LANE, ROW_END, 0.045, 1.1, Color(0.60, 0.57, 0.50), Color(0.36, 0.36, 0.36))
	_box(Vector3(-0.14, 0.04, DEEP + 0.4), Vector3(0.14, 0.052, ROW_END), Color(0.86, 0.64, 0.28), 11, 4)
	var count := 8
	var bay := (ROW_END - DEEP - 1.4) / count
	for side: float in [-1.0, 1.0]:
		for i in count:
			_front(side, DEEP + 0.9 + bay * (i + 0.5), bay, SHOPS[i * 2 + int(side > 0.0)])
	# The roof: ribs of iron, glass between them, lanterns down the middle.
	var ribs := 20
	for i in ribs + 1:
		var z := lerpf(DEEP + 0.5, ROW_END - 0.1, float(i) / ribs)
		for side: float in [-1.0, 1.0]:
			_rod(Vector3(side * LANE, tall, z), Vector3(side * 3.0, 9.7, z), 0.06, GREEN, 5)
			_rod(Vector3(side * 3.0, 9.7, z), Vector3(0, 10.5, z), 0.06, GREEN, 5)
			if i < ribs:
				var next := lerpf(DEEP + 0.5, ROW_END - 0.1, (i + 1.0) / ribs)
				_pane(Vector3(side * LANE, tall, z), Vector3(side * LANE, tall, next), Vector3(side * (3.0 - LANE), 2.1, 0))
				_pane(Vector3(side * 3.0, 9.7, z), Vector3(side * 3.0, 9.7, next), Vector3(-side * 3.0, 0.8, 0))
		if i % 2 == 0:
			_rod(Vector3(-LANE, tall, z), Vector3(LANE, tall, z), 0.03, IRON, 4)
	for x: float in [-3.0, 0.0, 3.0]:
		_rod(Vector3(x, 10.5 if x == 0.0 else 9.7, DEEP + 0.5), Vector3(x, 10.5 if x == 0.0 else 9.7, ROW_END - 0.1), 0.05, GREEN, 5)
	for i in 10:
		_lantern(Vector3(0, 5.6, DEEP + 3.4 + i * 5.8), i % 2 == 0 and i < 10)
	leave_room(ROW, Vector3(-LANE, 0.0, DEEP), Vector3(LANE, 9.0, ROW_END))
	# The two ends: an arch of iron with the name.
	for end: float in [DEEP + 0.35, ROW_END + 0.05]:
		var degrees := 0.0 if end < 90.0 else 180.0
		var out := -1.0 if end < 90.0 else 1.0
		for side: float in [-1.0, 1.0]:
			kit.block(Vector3(side * 5.2 - 0.35, 0.0, end - 0.25), Vector3(side * 5.2 + 0.35, tall + 0.9, end + 0.25), BASALT, 16)
			kit.box(Vector3(side * 5.2 - 0.45, tall + 0.9, end - 0.35), Vector3(side * 5.2 + 0.45, tall + 1.15, end + 0.35), wall)
			for k in 3:
				kit.rod(Vector3(side * 4.8, tall - 0.1 + k * 0.9 * 0.5, end), Vector3(side * 2.6, 9.3 + k * 0.45, end), 0.05, GREEN)
				kit.rod(Vector3(side * 2.6, 9.3 + k * 0.45, end), Vector3(0, 9.95 + k * 0.45, end), 0.05, GREEN)
		kit.box(Vector3(-4.85, 5.7, end - 0.12), Vector3(4.85, 6.9, end + 0.12), SLATE)
		for y: float in [5.66, 6.88]:
			kit.box(Vector3(-4.85, y, end - 0.16), Vector3(4.85, y + 0.07, end + 0.16), BRONZE)
		for way: float in [1.0, -1.0]:
			kit.words("LANTERN ROW", Vector3(0, 6.28, end + out * way * 0.14), 0.78, Color(1.0, 0.80, 0.46), 1.6, degrees + (0.0 if way > 0.0 else 180.0), &"title")


## One shop: a window either side of a door set back, a sign, an awning, and rooms with curtains over it.
func _front(side: float, z: float, bay: float, shop: Array) -> void:
	var x := side * LANE
	var paint_of: Color = shop[1]
	_turned(Vector3(x, 0.04, z), 90.0 * side, func() -> void:  # now -z looks into the lane
		var w := bay * 0.5
		_box(Vector3(-w, 0, -0.02), Vector3(w, 7.6, 0.2), Color(0.80, 0.74, 0.63), 11, 32)
		for edge: float in [-1.0, 1.0]:
			_box(Vector3(edge * w - 0.24, 0, -0.16), Vector3(edge * w + 0.24, 7.6, 0), Color(0.86, 0.80, 0.69))
			_box(Vector3(minf(edge * 0.75, edge * (w - 0.24)), 0, -0.1), Vector3(maxf(edge * 0.75, edge * (w - 0.24)), 0.55, 0), paint_of)
			_box(Vector3(edge * 0.75 - 0.05, 0, -0.12), Vector3(edge * 0.75 + 0.05, 3.3, 0), paint_of.darkened(0.2))
		_box(Vector3(-w + 0.24, 2.95, -0.2), Vector3(w - 0.24, 3.65, 0), paint_of)
		_box(Vector3(-w + 0.2, 3.65, -0.28), Vector3(w - 0.2, 3.75, 0), paint_of.lightened(0.2))
		_box(Vector3(-0.7, 0.02, -0.06), Vector3(0.7, 2.3, -0.02), paint_of.darkened(0.3))
		_box(Vector3(-0.52, 0.9, -0.075), Vector3(0.52, 2.15, -0.06), Color(0.55, 0.62, 0.60))
		_box(Vector3(0.42, 0.95, -0.12), Vector3(0.46, 1.35, -0.07), BRASS)
		_parts.light(_xf, Vector3(-w + 0.4, 2.9, -0.19), Vector3(w - 0.4, 2.93, -0.13), WARM, 1.2, 2.6)
		_box(Vector3(-w + 0.24, 4.3, -0.1), Vector3(w - 0.24, 4.42, 0), Color(0.62, 0.56, 0.46))
		_box(Vector3(-w - 0.0, 7.2, -0.3), Vector3(w, 7.6, 0), Color(0.86, 0.80, 0.69)))
	var out := Vector3(-side, 0, 0)
	var turn := 90.0 * side
	for part: float in [-1.0, 1.0]:
		var middle := z + part * (0.8 + bay * 0.5 - 0.24) * 0.5
		kit.pane(Vector3(x - side * 0.05, 1.77, middle), bay * 0.5 - 1.04, 2.36, out)
		kit.pane(Vector3(x - side * 0.05, 5.75, z + part * bay * 0.22), 1.5, 1.9, out, 0.0)
	kit.words(shop[0], Vector3(x - side * 0.23, 3.32, z), minf(0.36, (bay - 1.0) / maxf(String(shop[0]).length() * 0.62, 1.0)), Color(0.96, 0.88, 0.68), 0.8, turn, &"title")


func _lantern(at: Vector3, real: bool) -> void:
	_rod(at + Vector3.UP * 0.5, Vector3(at.x, 10.5, at.z), 0.015, IRON, 4)
	_drum(at + Vector3.UP * 0.34, 0.34, 0.2, BRONZE, 8, 0.06)
	_drum(at - Vector3.UP * 0.36, 0.22, 0.06, BRONZE, 8, 0.28)
	strip(at + Vector3(-0.2, -0.3, -0.2), at + Vector3(0.2, 0.34, 0.2), 2.4)
	for a in 4:
		var c := Vector3(cos(TAU * a / 4.0 + 0.78), 0, sin(TAU * a / 4.0 + 0.78)) * 0.31
		_rod(at + c + Vector3.DOWN * 0.3, at + c + Vector3.UP * 0.34, 0.02, BRONZE, 4)
	if real:
		_lamps.append(at + Vector3.DOWN * 0.45)


# --- Who is there ------------------------------------------------------------------------------------------------

## Morning rush, lunch and going home fill the square; at night there is hardly a soul, and before dawn those who sweep.
func _people() -> void:
	const RUSH := Vector2(7.5, 9.5)
	const LUNCH := Vector2(11.75, 14.0)
	const HOME := Vector2(16.75, 18.75)
	var y := 0.05
	# On the benches at lunch, a few of them all day.
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var z := 10.3 + i * 8.6
			var turn := side * 90.0
			kit.spot(Vector3(side * 33.0, y, z - 0.45), turn, &"Sitting_Idle", &"office", LUNCH, 0.8, 1)
			kit.spot(Vector3(side * 33.0, y, z + 0.4), turn, &"Sitting_Talking", &"office" if i % 2 else &"civilian", LUNCH if i % 2 else Vector2(10, 17), 0.75 if i % 2 else 0.4)
	# Round the rim of the pool.
	for i in 8:
		var a := TAU * (i + 0.3) / 8.0
		var at := MIDDLE + Vector3(cos(a) * 6.05, 0.47, sin(a) * 6.05)
		kit.spot(at, rad_to_deg(atan2(-cos(a), -sin(a))), &"Sitting_Idle" if i % 3 else &"Sitting_Talking", &"office" if i % 4 else &"civilian", LUNCH if i % 2 else Vector2(11, 18), 0.8 if i % 2 else 0.35)
	# Queues at the kiosks, and coffee in the hand a few steps on.
	for x: float in [-23.0, 23.0]:
		for i in 3:
			kit.spot(Vector3(x + 0.2 + 0.15 * (i % 2), y, 5.7 - i * 1.0), 180.0, [&"Idle", &"Idle_TalkingPhone", &"Stand"][i], &"office", RUSH if i % 2 else Vector2(7.5, 14), 0.8 - i * 0.15, 1)
		kit.spot(Vector3(x + 3.6, y, 5.0), 150.0, &"Consume", &"office", RUSH, 0.9, 1)
		kit.spot(Vector3(x + 4.3, y, 3.9), -20.0, &"Consume", &"office", LUNCH, 0.8, 1)
		kit.spot(Vector3(x - 3.4, y, 4.6), 230.0, &"Idle_TalkingPhone", &"office", HOME, 0.8, 1)
	# Knots of people who talk standing.
	for knot: Array in [[Vector3(-14.0, y, 8.0), LUNCH], [Vector3(16.0, y, 40.0), LUNCH], [Vector3(-20.0, y, 34.0), HOME], [Vector3(20.0, y, 17.0), RUSH], [Vector3(-4.0, y, 47.0), LUNCH]]:
		var at: Vector3 = knot[0]
		kit.spot(at, 40.0, &"Idle_Talking", &"office", knot[1], 0.85, 1)
		kit.spot(at + Vector3(-0.75, 0, -0.95), 218.0, &"Consume", &"office", knot[1], 0.85, 1)
		kit.spot(at + Vector3(0.55, 0, -1.15), 160.0, &"Idle_FoldArms", &"office", knot[1], 0.6, 1)
	kit.spot(Vector3(4.0, y, 6.0), 100.0, &"Idle_TalkingPhone", &"office", Vector2(8, 18), 0.6, 1)
	kit.spot(Vector3(-17.0, y, 20.0), -80.0, &"Idle_TalkingPhone", &"office", LUNCH, 0.8, 1)
	# Weekends belong to walkers with nothing to do.
	kit.spot(Vector3(10.5, y, 17.5), 145.0, &"Idle", &"civilian", Vector2(10, 18), 0.7, 2)
	kit.spot(Vector3(-10.0, y, 14.8), 215.0, &"Idle_Talking", &"civilian", Vector2(10, 18), 0.6, 2)
	# Those who sweep and those who water, before anybody comes.
	kit.spot(Vector3(-12.0, y, 33.0), 60.0, &"Farm_Harvest", &"dockworker", Vector2(4.5, 6.75), 1.0)
	kit.spot(Vector3(13.0, y, 4.3), 180.0, &"Farm_Watering", &"dockworker", Vector2(5, 7), 1.0)
	kit.spot(Vector3(28.0, y, 30.0), -40.0, &"Farm_Harvest", &"dockworker", Vector2(4.5, 6.5), 1.0)
	# In Lantern Row.
	for who: Array in [[-4.3, 66.0, 90.0, &"Idle", &"civilian", 0.6], [4.3, 74.5, -90.0, &"Idle", &"office", 0.5], [-4.2, 84.0, 90.0, &"Idle_Talking", &"civilian", 0.5], [4.2, 96.0, -90.0, &"Idle_TalkingPhone", &"civilian", 0.4], [-4.3, 109.0, 90.0, &"Idle", &"civilian", 0.4]]:
		kit.spot(Vector3(who[0], y, who[1]), who[2], who[3], who[4], Vector2(9.5, 19), who[5], 0, false)
	kit.spot(Vector3(4.5, y, 88.0), 90.0, &"Idle_FoldArms", &"shopkeeper", Vector2(9, 19), 0.7, 0, false)
