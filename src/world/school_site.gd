class_name SchoolSite
extends RefCounted
## Hollin Road High School and its campus: brick with pale bands, pine green doors and a touch of saffron.
## From the road: railings and gate, drop-off lane, forecourt, main building with its clock tower, and behind it a courtyard between
## science wing, library and canteen. The gym and the car park lie to the left of someone who walks in, the track at the back.
## SchoolRooms draws the rooms inside, SchoolDay says who is where at what hour, SchoolRule what is not done here.

const BRICK := Color(0.82, 0.74, 0.71)  # over the red of the texture
const LAWN := Color(0.50, 0.74, 0.40)
const CAST := Color(0.83, 0.81, 0.75)
const GREEN := Color(0.12, 0.29, 0.24)
const SAFFRON := Color(0.84, 0.58, 0.17)
const FRAME := Color(0.86, 0.86, 0.82)
const RENDER := Color(0.88, 0.85, 0.77)
const ROOF := Color(0.40, 0.41, 0.42)
const TARMAC := Color(0.62, 0.62, 0.64)
const SLABS := Color(0.95, 0.93, 0.90)
const RUBBER := Color(0.64, 0.25, 0.17)
const WHITE := Color(0.93, 0.93, 0.90)
const TIMBER := Color(0.50, 0.37, 0.24)

const PAVED := 0.04
const FLOOR := 0.055  # of the rooms
const STOREY := 3.8
const FENCE := SchoolRule.GATES

## Hard ground: [x and z from, to, layer]. Everything else is lawn.
const HARD: Array[Array] = [
	[Vector2(-100, 0), Vector2(12, 3.4), 13], [Vector2(18, 0), Vector2(48, 3.4), 13], [Vector2(54, 0), Vector2(84, 3.4), 13], [Vector2(91, 0), Vector2(100, 3.4), 13],
	[Vector2(12, 0), Vector2(18, 9), 17], [Vector2(48, 0), Vector2(54, 9), 17], [Vector2(12, 9), Vector2(54, 16), 17],  # drop-off lane
	[Vector2(84, 0), Vector2(91, 98), 17], [Vector2(58, 8), Vector2(84, 57), 17], [Vector2(24, 91), Vector2(84, 98), 17], [Vector2(24, 82), Vector2(44, 91), 17],  # car park, yard
	[Vector2(-12, 3.4), Vector2(12, 36), 13], [Vector2(12, 16), Vector2(54, 18.6), 13], [Vector2(-44, 32.5), Vector2(-12, 36), 13], [Vector2(12, 32.5), Vector2(44, 36), 13],
	[Vector2(-44, 7), Vector2(-12, 14.5), 13],  # bicycles
	[Vector2(41, 36), Vector2(45.6, 82), 13], [Vector2(51.4, 18.6), Vector2(54, 36), 13], [Vector2(44, 33.4), Vector2(54, 36), 13],
	[Vector2(-40, 36), Vector2(24, 104), 13], [Vector2(24, 36), Vector2(41, 82), 13], [Vector2(24, 98), Vector2(41, 104), 13],  # under the buildings and the courtyard
	[Vector2(45.6, 60), Vector2(78.4, 86), 11], [Vector2(-76, 96.5), Vector2(-40, 104), 13],
	[Vector2(63, 106), Vector2(93, 142.5), 17],  # ball courts
]
const TRACK := Vector2(-28, 141)  # its middle
const STRAIGHT := 31.0  # half a straight
const INNER := 27.7
const LANE := 1.2
const LANES := 6


# --- Planning ----------------------------------------------------------------------------------------------------

## Before any house is placed: car parks, extra buildings, footpaths. The plot is level and reserved.
static func plan(map: SkelmarMap, site: WorldMap.Site, _lots: SkelmarLots) -> void:
	site.bare.append([Vector2(0, site.depth * 0.5), Vector2.RIGHT, Vector2(site.width, site.depth) * 0.5 + Vector2.ONE])
	draw_far(site.far, Transform3D.IDENTITY)
	for bay in BAYS.size():
		if bay % 3 == 1:  # the rest stand empty
			continue
		var at := BAYS[bay]
		map.parking.append(site.front * Transform3D(Basis(Vector3.UP, 0.0 if at.z > 0.5 else PI), Vector3(at.x, 0.05, at.y)))
		map.parking_mix[map.parking.size() - 1] = &"city"
	# The road has no pavement of its own, so the one along the railings leads on to the corner in town.
	var walk := PackedVector3Array()
	for p: Vector2 in [Vector2(-96, 1.6), Vector2(-60, 1.7), Vector2(-30, 1.7), Vector2(0, 1.7), Vector2(30, 1.7), Vector2(60, 1.7), Vector2(98, 1.7), Vector2(110, 4.0), Vector2(121, 5.6)]:
		walk.append(site.front * Vector3(p.x, PAVED, p.y))
	map.footpaths.append(walk)


## Where staff leave their cars: x, z, and 1 with the nose to the road.
const BAYS: Array[Vector3] = [
	Vector3(60.2, 11.0, 1), Vector3(63.0, 11.0, 1), Vector3(65.8, 11.0, 1), Vector3(68.6, 11.0, 1), Vector3(71.4, 11.0, 1), Vector3(74.2, 11.0, 1), Vector3(77.0, 11.0, 1), Vector3(79.8, 11.0, 1),
	Vector3(60.2, 24.5, 0), Vector3(63.0, 24.5, 0), Vector3(65.8, 24.5, 0), Vector3(68.6, 24.5, 0), Vector3(71.4, 24.5, 0), Vector3(74.2, 24.5, 0), Vector3(77.0, 24.5, 0),
	Vector3(60.2, 30.5, 1), Vector3(65.8, 30.5, 1), Vector3(71.4, 30.5, 1), Vector3(60.2, 44.0, 0), Vector3(71.4, 44.0, 0),
]


## What the ground on the campus is like, for SkelmarMap.cover(): paving where it is hard, and lawn on which nothing grows wild.
## Alpha is below 0 outside it.
static func cover(site: WorldMap.Site, at: Vector3) -> Color:
	var q := at - site.front.origin
	var p := Vector2(q.dot(site.front.basis.x), q.dot(site.front.basis.z))
	if absf(p.x) > site.width * 0.5 + 3.0 or p.y < -1.0 or p.y > site.depth + 3.0:
		return Color(0, 0, 0, -1)
	for area in HARD:
		if p.x > area[0].x and p.y > area[0].y and p.x < area[1].x and p.y < area[1].y:
			return Color(1, 0, 0.7, 0)
	return Color(0.43, 0, 0.9, 0)


## The rooms Ines can walk into: place -> what Interiors.plan() describes. The builder draws them with SiteKit.room().
static func rooms(_map: WorldMap, site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return SchoolRooms.plan(site)


## Runs on a worker thread.
static func draw(kit: SiteKit) -> void:
	_ground(kit)
	_railings(kit)
	_front(kit)
	_car_park(kit)
	_main_building(kit)
	_science(kit)
	_library(kit)
	_canteen(kit)
	_gym(kit)
	_courtyard(kit)
	_yard(kit)
	_field(kit)
	_courts(kit)
	_gardens(kit)
	SchoolRooms.draw(kit)
	SchoolDay.fill(kit)


## The outline of the buildings, for whoever is too far away for the rest.
static func draw_far(far: MeshBatch, xf: Transform3D) -> void:
	var brick := Color(0.36, 0.22, 0.17)
	var plaster := Color(0.72, 0.70, 0.64)
	# low, high, wall, share of the wall that is window, storeys
	for mass: Array in [[Vector3(-40, 0, 36), Vector3(40, 12, 50), brick, 0.82, 3], [Vector3(-14.6, 0, 33.6), Vector3(-8.6, 18, 39.6), brick, -1.0, 1],
			[Vector3(-40, 0, 50), Vector3(-26, 8.2, 96), plaster, 0.82, 2], [Vector3(26, 0, 50), Vector3(40, 6.7, 78), plaster, 0.82, 2],
			[Vector3(-18, 0, 82), Vector3(22, 4.5, 97), plaster, 0.82, 1], [Vector3(45.6, 0, 65.6), Vector3(78.4, 8.5, 86), Color(0.42, 0.50, 0.50), -1.0, 1],
			[Vector3(45.6, 0, 60), Vector3(78.4, 3.8, 65.6), brick, -1.0, 1]]:
		var low: Vector3 = mass[0]
		var high: Vector3 = mass[1]
		var wall := (mass[2] as Color).srgb_to_linear()
		wall.a = 0.1  # which windows are lit
		var up := Vector3.UP * (high.y - low.y)
		var corners: Array[Vector3] = [Vector3(high.x, low.y, low.z), low, Vector3(low.x, low.y, high.z), Vector3(high.x, low.y, high.z)]
		for i in 4:
			var a := corners[i]
			var b := corners[(i + 1) % 4]
			var bays := maxf(roundf(a.distance_to(b) / 4.0), 1.0)
			far.quad(xf * a, xf * b, xf * (b + up), xf * (a + up), wall, Vector2(0, 0), Vector2(bays, 0), Vector2(bays, mass[4]), Vector2(0, mass[4]))
			var kind := Vector2(mass[3], 0.33)
			far.uv2s.append_array([kind, kind, kind, kind])
		far.quad(xf * (corners[2] + up), xf * (corners[3] + up), xf * (corners[0] + up), xf * (corners[1] + up), ROOF.srgb_to_linear())
		var plain := Vector2(-1, 0)
		far.uv2s.append_array([plain, plain, plain, plain])


# --- Building with openings --------------------------------------------------------------------------------------

## Cuts a wall `long` and `high` into rectangles that leave holes free. Holes run from left to right: [from, to, sill, head].
static func pieces(long: float, high: float, holes: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var at := 0.0
	for hole: Array in holes:
		if hole[0] > at:
			out.append(Rect2(at, 0, hole[0] - at, high))
		if hole[2] > 0.0:
			out.append(Rect2(hole[0], 0, hole[1] - hole[0], hole[2]))
		if hole[3] < high:
			out.append(Rect2(hole[0], hole[3], hole[1] - hole[0], high - hole[3]))
		at = hole[1]
	if at < long:
		out.append(Rect2(at, 0, long - at, high))
	return out


## A wall from a to b, `thick` towards `into`, painted in bands of [from height, to height, colour, layer].
static func wall(kit: SiteKit, a: Vector3, b: Vector3, into: Vector3, thick: float, high: float, holes: Array, bands: Array) -> void:
	var along := (b - a).normalized()
	for piece in pieces(a.distance_to(b), high, holes):
		var from := a + along * piece.position.x + Vector3.UP * piece.position.y
		var to := a + along * piece.end.x + into * thick + Vector3.UP * piece.end.y
		kit.wall(from.min(to), from.max(to))
		for band: Array in bands:
			var low := maxf(band[0], piece.position.y)
			var top := minf(band[1], piece.end.y)
			if top - low > 0.01:
				var p := Vector3(from.x, a.y + low, from.z)
				var q := Vector3(to.x, a.y + top, to.z)
				kit.box(p.min(q), p.max(q), band[2], band[3])


## Clear panes in the holes of a wall that have a sill, with frames. They stop whoever tries to climb in.
static func glaze(kit: SiteKit, a: Vector3, b: Vector3, into: Vector3, holes: Array, part := 1.4) -> void:
	var along := (b - a).normalized()
	for hole: Array in holes:
		if hole[2] <= 0.0:
			continue
		var low := a + along * float(hole[0]) + into * 0.12 + Vector3.UP * float(hole[2])
		var top := a + along * float(hole[1]) + into * 0.18 + Vector3.UP * float(hole[3])
		kit.wall(low.min(top), low.max(top), &"metal")
		var p := low + into * 0.03
		var q := Vector3(top.x, low.y, top.z) - into * 0.03
		var up := Vector3.UP * (float(hole[3]) - float(hole[2]))
		kit.parts.clear.quad(kit.xf * p, kit.xf * q, kit.xf * (q + up), kit.xf * (p + up), Color.WHITE)
		var count := maxi(roundi((float(hole[1]) - float(hole[0])) / part), 1)
		for i in count + 1:
			var x := lerpf(hole[0], hole[1], float(i) / count)
			x = clampf(x, hole[0] + 0.035, hole[1] - 0.035)
			var m := a + along * (x - 0.035) + into * 0.1 + Vector3.UP * float(hole[2])
			var n := a + along * (x + 0.035) + into * 0.2 + Vector3.UP * float(hole[3])
			kit.box(m.min(n), m.max(n), FRAME)
		for y: float in [hole[2], lerpf(hole[2], hole[3], 0.72), hole[3] - 0.07]:
			var m := a + along * float(hole[0]) + into * 0.1 + Vector3.UP * y
			var n := a + along * float(hole[1]) + into * 0.2 + Vector3.UP * (y + 0.07)
			kit.box(m.min(n), m.max(n), FRAME)


## A band of windows on a solid wall, one in each bay, between a pale sill and a pale lintel. a and b lie on the wall at floor level.
static func windows(kit: SiteKit, a: Vector3, b: Vector3, out: Vector3, sill: float, head: float, bay := 4.0, wide := 3.3, use := 0.33, lit := 0.1) -> void:
	var along := (b - a).normalized()
	var long := a.distance_to(b)
	for y: Vector2 in [Vector2(sill - 0.16, sill), Vector2(head, head + 0.2)]:
		var p := a + Vector3.UP * y.x
		var q := b + out * 0.13 + Vector3.UP * y.y
		kit.box(p.min(q), p.max(q), CAST)
	var count := maxi(roundi(long / bay), 1)
	for i in count:
		var middle := a + along * long * (i + 0.5) / count
		_pane(kit, middle + out * 0.03 + Vector3.UP * (sill + head) * 0.5, wide, head - sill, out, use, lit)
		for k in 4:
			var x := (k / 3.0 - 0.5) * (wide - 0.07)
			var p := middle + along * (x - 0.035) + Vector3.UP * sill
			var q := middle + along * (x + 0.035) + out * 0.08 + Vector3.UP * head
			kit.box(p.min(q), p.max(q), FRAME, 11, 63 - 12)
		var m := middle - along * wide * 0.5 + Vector3.UP * (lerpf(sill, head, 0.7) - 0.03)
		var n := middle + along * wide * 0.5 + out * 0.07 + Vector3.UP * (lerpf(sill, head, 0.7) + 0.03)
		kit.box(m.min(n), m.max(n), FRAME)


## Like SiteKit.pane(), but most rooms of a school stay dark at night.
static func _pane(kit: SiteKit, middle: Vector3, wide: float, high: float, out: Vector3, use: float, lit: float) -> void:
	var x := Vector3.UP.cross(out)
	var a := middle - x * wide * 0.5 - Vector3.UP * high * 0.5
	var b := a + x * wide
	var up := Vector3.UP * high
	var h := kit.random.randf()
	var asleep := 0.2 if kit.random.randf() < lit else 0.95
	var top := minf(high, 3.2)
	kit.parts.glass.quad(kit.xf * a, kit.xf * b, kit.xf * (b + up), kit.xf * (a + up), Color(h, fposmod(h * 7.7, 1.0), asleep, use), Vector2(0, 0), Vector2(3, 0), Vector2(3, top), Vector2(0, top))


## A double door that stays shut, painted on a wall that looks along `out`.
static func shut_door(kit: SiteKit, foot: Vector3, wide: float, high: float, out: Vector3, colour := GREEN) -> void:
	var x := Vector3.UP.cross(out)
	var put := func(from: float, to: float, y0: float, y1: float, deep: float, tint: Color) -> void:
		var p := foot + x * from + Vector3.UP * y0
		var q := foot + x * to + Vector3.UP * y1 + out * deep
		kit.box(p.min(q), p.max(q), tint)
	put.call(-wide * 0.5 - 0.1, wide * 0.5 + 0.1, 0.0, high + 0.1, 0.05, FRAME)
	for side: float in ([-1.0, 1.0] if wide > 1.4 else [0.0]):
		var half := wide * (0.25 if side != 0.0 else 0.5) - 0.02
		var middle := side * wide * 0.25
		put.call(middle - half, middle + half, 0.02, high, 0.08, colour)
		put.call(middle - half * 0.4, middle + half * 0.4, high * 0.55, high * 0.86, 0.09, Color(0.10, 0.13, 0.14))
		put.call(middle - half * 0.9, middle + half * 0.9, 0.05, 0.28, 0.09, SiteKit.STEEL)


## Low wall round a flat roof, and its gravel.
static func _roof(kit: SiteKit, low: Vector3, high: Vector3, rise := 0.6) -> void:
	kit.box(Vector3(low.x, high.y, low.z), high + Vector3.UP * 0.05, ROOF, 12, 4)
	for edge: Array in [[Vector3(low.x, 0, low.z), Vector3(high.x, 0, low.z + 0.3)], [Vector3(low.x, 0, high.z - 0.3), Vector3(high.x, 0, high.z)],
			[Vector3(low.x, 0, low.z), Vector3(low.x + 0.3, 0, high.z)], [Vector3(high.x - 0.3, 0, low.z), Vector3(high.x, 0, high.z)]]:
		kit.box(edge[0] + Vector3.UP * high.y, edge[1] + Vector3.UP * (high.y + rise), CAST)


# --- Grounds -----------------------------------------------------------------------------------------------------

static func _ground(kit: SiteKit) -> void:
	kit.box(Vector3(-100, -1.2, FENCE - 0.4), Vector3(100, 0.0, 180), LAWN, 23, 63 - 8)
	kit.wall(Vector3(-100, -1.2, 0), Vector3(100, 0.0, 180), &"dirt")
	for i in HARD.size():
		var area := HARD[i]
		var layer: int = area[2]
		# A hair's breadth between neighbours that overlap, so that they do not flicker.
		kit.paving(area[0].x, area[0].y, area[1].x, area[1].y, TARMAC if layer == 17 else SLABS, layer, PAVED + 0.001 * (i % 5), 1.0)
	# The walk on to the corner, over the verge.
	for leg: Array in [[Vector2(100, 1.7), Vector2(110, 4.0)], [Vector2(110, 4.0), Vector2(122, 5.8)]]:
		var from: Vector2 = leg[0]
		var to: Vector2 = leg[1]
		var side := (to - from).normalized().orthogonal() * 1.25
		var u := Vector2(3, 1)
		var flat := func(p: Vector2) -> Vector3: return kit.xf * Vector3(p.x, PAVED - 0.01, p.y)
		kit.parts.solid.quad(flat.call(from + side), flat.call(to + side), flat.call(to - side), flat.call(from - side), SiteKit.paint(SLABS, 13), u, u, u, u)
	for x: float in [12.0, 18.0, 48.0, 54.0]:  # kerbs along the lanes
		kit.box(Vector3(x - 0.08, 0, FENCE), Vector3(x + 0.08, 0.13, 9.0), CAST)


## Bars between posts on a low wall along the road, with gaps for the gates.
static func _railings(kit: SiteKit) -> void:
	for run: Vector2 in [Vector2(-100, -14.6), Vector2(5.5, 11.6), Vector2(18.4, 47.6), Vector2(54.4, 83.6), Vector2(91.4, 100)]:
		kit.block(Vector3(run.x, 0, FENCE - 0.18), Vector3(run.y, 0.55, FENCE + 0.18), BRICK, 4)
		kit.box(Vector3(run.x, 0.55, FENCE - 0.22), Vector3(run.y, 0.64, FENCE + 0.22), CAST)
		var long := run.y - run.x
		for y: float in [0.78, 1.85]:
			kit.box(Vector3(run.x, y, FENCE - 0.02), Vector3(run.y, y + 0.05, FENCE + 0.02), GREEN)
		var bars := int(long / 0.2)
		for i in bars:
			var x := run.x + (i + 0.5) * long / bars
			kit.rod(Vector3(x, 0.64, FENCE), Vector3(x, 1.98, FENCE), 0.012, GREEN, 3)
		var posts := maxi(roundi(long / 4.0), 1)
		for i in posts + 1:
			var x := clampf(run.x + i * long / posts, run.x + 0.05, run.y - 0.05)
			kit.box(Vector3(x - 0.045, 0.6, FENCE - 0.045), Vector3(x + 0.045, 2.08, FENCE + 0.045), GREEN)
		kit.wall(Vector3(run.x, 0.55, FENCE - 0.05), Vector3(run.y, 2.1, FENCE + 0.05), &"metal")
	for x: float in [-5.0, 5.0, 12.0, 18.0, 48.0, 54.0, 84.0, 91.0]:  # piers
		kit.block(Vector3(x - 0.4, 0, FENCE - 0.4), Vector3(x + 0.4, 2.5, FENCE + 0.4), BRICK, 4)
		kit.box(Vector3(x - 0.48, 2.5, FENCE - 0.48), Vector3(x + 0.48, 2.66, FENCE + 0.48), CAST)
	for gate: Array in [[-4.6, 1.0, 4.2], [4.6, -1.0, 4.2], [12.4, 1.0, 2.7], [17.6, -1.0, 2.7], [48.4, 1.0, 2.7], [53.6, -1.0, 2.7], [84.4, 1.0, 3.1], [90.6, -1.0, 3.1]]:
		_leaf(kit, gate[0], gate[2])
	# The name of the school on its own piece of wall, lit from below after dark.
	kit.block(Vector3(-14.4, 0, FENCE - 0.25), Vector3(-5.4, 2.3, FENCE + 0.25), BRICK, 4)
	kit.box(Vector3(-14.5, 2.3, FENCE - 0.33), Vector3(-5.4, 2.44, FENCE + 0.33), CAST)
	kit.box(Vector3(-13.9, 0.55, FENCE - 0.29), Vector3(-5.9, 1.95, FENCE - 0.25), GREEN)
	kit.words("HOLLIN ROAD", Vector3(-9.9, 1.55, FENCE - 0.31), 0.44, Color(0.95, 0.90, 0.76), 0.6, 0.0, &"title")
	kit.words("HIGH SCHOOL", Vector3(-9.9, 0.98, FENCE - 0.31), 0.44, Color(0.93, 0.70, 0.30), 0.6, 0.0, &"title")
	for x: float in [-12.4, -7.4]:
		kit.light(Vector3(x - 0.2, 0.06, FENCE - 1.0), Vector3(x + 0.2, 0.14, FENCE - 0.85), Color(1.0, 0.86, 0.62), 0.1, 3.0)
	for sign: Array in [[20.4, "DROP-OFF OUT"], [10.0, "DROP-OFF IN"], [82.0, "STAFF & DELIVERIES"]]:
		kit.box(Vector3(sign[0] - 1.25, 1.1, FENCE - 0.10), Vector3(sign[0] + 1.25, 1.6, FENCE - 0.05), GREEN)
		if sign[0] != 20.4:
			kit.words(sign[1], Vector3(sign[0], 1.35, FENCE - 0.115), 0.21, WHITE)
	kit.words("ONE WAY", Vector3(20.4, 1.35, FENCE - 0.115), 0.21, WHITE)
	# Wire along the other three sides, and a hedge behind the front.
	for line: Array in [[Vector3(-99.8, 0, FENCE), Vector3(-99.8, 0, 179.8)], [Vector3(99.8, 0, FENCE), Vector3(99.8, 0, 179.8)], [Vector3(-99.8, 0, 179.8), Vector3(99.8, 0, 179.8)]]:
		_wire(kit, line[0], line[1])
	for i in 38:
		var x := -98.0 + i * 5.2
		if x > -16.0 and x < 20.0 or x > 46.0 and x < 56.0 or x > 82.0 and x < 93.0 or x > -46.0 and x < -10.0:
			continue
		kit.prop(&"shrub", Vector3(x, 0, FENCE + 1.4 + kit.random.randf() * 0.4), kit.random.randf() * 360.0, kit.random.randf_range(0.7, 1.0))


## One leaf of a gate, standing open into the grounds.
static func _leaf(kit: SiteKit, x: float, wide: float) -> void:
	var z := FENCE + 0.4
	for y: float in [0.2, 1.1, 1.95]:
		kit.box(Vector3(x - 0.03, y, z), Vector3(x + 0.03, y + 0.07, z + wide), GREEN)
	for i in int(wide / 0.3) + 1:
		kit.rod(Vector3(x, 0.14, z + 0.03 + i * 0.3), Vector3(x, 2.12, z + 0.03 + i * 0.3), 0.014, GREEN, 3)
	kit.wall(Vector3(x - 0.05, 0, z), Vector3(x + 0.05, 2.1, z + wide), &"metal")


static func _wire(kit: SiteKit, from: Vector3, to: Vector3, high := 2.1) -> void:
	var run := to - from
	var posts := roundi(run.length() / 3.0)
	for i in posts + 1:
		kit.rod(from + run * i / posts, from + run * i / posts + Vector3.UP * high, 0.035, GREEN, 4)
	for i in 5:
		kit.rod(from + Vector3.UP * high * (i + 0.6) / 4.7, to + Vector3.UP * high * (i + 0.6) / 4.7, 0.010, GREEN, 3)
	var bars := roundi(run.length() / 0.75)
	for i in bars:
		kit.rod(from + run * (i + 0.5) / bars, from + run * (i + 0.5) / bars + Vector3.UP * high, 0.006, GREEN, 3)
	kit.wall(from.min(to) - Vector3(0.05, 0, 0.05), from.max(to) + Vector3(0.05, high, 0.05), &"metal")


static func _front(kit: SiteKit) -> void:
	# A place to wait beside the road: a glazed shelter, a bench, a bin and a board for the times.
	kit.paving(-34, -1.4, -18, 0.0, SLABS, 13, PAVED + 0.002)
	kit.box(Vector3(-34, -0.1, -1.55), Vector3(-18, PAVED + 0.02, -1.4), CAST)
	for x: float in [-29.0, -26.0, -23.0]:
		kit.box(Vector3(x - 0.04, 0, 2.72), Vector3(x + 0.04, 2.5, 2.8), GREEN)
	kit.box(Vector3(-29.3, 2.5, 1.0), Vector3(-22.7, 2.6, 2.95), GREEN)
	kit.wall(Vector3(-29.0, 0, 2.7), Vector3(-23.0, 2.4, 2.8), &"metal")
	for x: float in [-29.0, -26.0]:
		kit.parts.clear.quad(kit.xf * Vector3(x + 3.0, 0.35, 2.76), kit.xf * Vector3(x, 0.35, 2.76), kit.xf * Vector3(x, 2.4, 2.76), kit.xf * Vector3(x + 3.0, 2.4, 2.76), Color.WHITE)
	kit.light(Vector3(-28.0, 2.47, 1.9), Vector3(-24.0, 2.5, 2.05), Color(1.0, 0.93, 0.8), 0.1, 3.0)
	kit.prop(&"bench", Vector3(-26.0, PAVED, 2.35))
	kit.prop(&"bin", Vector3(-22.2, PAVED, 2.6))
	kit.box(Vector3(-30.2, 0.0, 2.6), Vector3(-30.1, 2.3, 2.7), GREEN)
	kit.box(Vector3(-30.55, 1.25, 2.55), Vector3(-29.75, 2.2, 2.6), WHITE)
	# Zebra over the drop-off lane, its arrows and its lay-by.
	for i in 6:
		kit.stripe(14.0 + i * 5.6, 12.4, 16.6 + i * 5.6, 12.5, WHITE, PAVED + 0.02)
	for x: float in [24.0, 40.0]:
		kit.stripe(x, 10.6, x + 1.6, 10.75, WHITE, PAVED + 0.02)
		for k in 4:
			kit.stripe(x + 1.6 + k * 0.2, 10.32 + k * 0.09, x + 1.8 + k * 0.2, 11.03 - k * 0.09, WHITE, PAVED + 0.02)
	kit.box(Vector3(12.0, 0, 16.0), Vector3(54.0, 0.13, 16.2), CAST)
	for i in 5:
		kit.prop(&"bollard", Vector3(12.6 + i * 1.3, PAVED, 17.0))
	kit.prop(&"bin", Vector3(20.0, PAVED, 18.0))
	# Forecourt: a pale walk to the door, flag, notices and seats.
	for i in 13:
		kit.stripe(-2.6, 5.0 + i * 2.1, 2.6, 6.7 + i * 2.1, Color(0.80, 0.77, 0.68), PAVED + 0.012)
	kit.column(Vector3(8.2, 0, 24.0), 0.09, 0.05, 10.0, WHITE, 8)
	kit.column(Vector3(8.2, 0, 24.0), 0.5, 0.45, 0.35, CAST, 10)
	kit.box(Vector3(6.0, 8.3, 23.985), Vector3(8.15, 9.7, 24.015), GREEN)
	kit.box(Vector3(6.0, 8.78, 23.98), Vector3(8.15, 9.22, 24.02), SAFFRON)
	for x: float in [-9.6, -7.0]:
		kit.box(Vector3(x - 0.05, 0, 16.95), Vector3(x + 0.05, 2.3, 17.05), GREEN)
	kit.block(Vector3(-9.75, 0.85, 16.9), Vector3(-6.85, 2.25, 17.1), GREEN)
	kit.box(Vector3(-9.6, 0.95, 16.87), Vector3(-7.0, 1.95, 16.9), Color(0.70, 0.60, 0.44))
	kit.words("THIS WEEK", Vector3(-8.3, 2.09, 16.88), 0.17, Color(0.95, 0.90, 0.76))
	for i in 9:
		var at := Vector2(-9.4 + (i % 5) * 0.5, 1.5 if i < 5 else 1.02)
		kit.box(Vector3(at.x, at.y, 16.85), Vector3(at.x + 0.32 + 0.08 * (i % 3), at.y + 0.38, 16.87), [WHITE, Color(0.93, 0.82, 0.52), Color(0.66, 0.80, 0.78), WHITE][i % 4], 11, 32)
	for side: float in [-1.0, 1.0]:
		for z: float in [11.0, 28.4]:
			kit.block(Vector3(side * 8.4 - 2.2, 0, z - 1.1), Vector3(side * 8.4 + 2.2, 0.48, z + 1.1), CAST)
			kit.box(Vector3(side * 8.4 - 2.0, 0.44, z - 0.9), Vector3(side * 8.4 + 2.0, 0.5, z + 0.9), Color(0.42, 0.33, 0.25))
			kit.prop(&"shrub", Vector3(side * 8.4 - 1.0, 0.45, z), 40.0 * z, 0.8)
			kit.prop(&"shrub", Vector3(side * 8.4 + 1.0, 0.45, z), 70.0 * z, 0.75)
	kit.prop(&"bench", Vector3(-8.4, PAVED, 21.6), 180.0)
	kit.prop(&"bench", Vector3(9.6, PAVED, 20.0), 90.0)
	kit.prop(&"bin", Vector3(5.0, PAVED, 30.5))
	kit.lamp(Vector3(-5.6, PAVED, 6.2), 90.0)
	kit.lamp(Vector3(6.4, PAVED, 25.8), 200.0)
	# Bicycles under a roof.
	for x: float in [-41.0, -33.5, -26.0, -18.5]:
		kit.box(Vector3(x - 0.06, 0, 12.6), Vector3(x + 0.06, 2.55, 12.72), GREEN)
		kit.box(Vector3(x - 0.05, 2.45, 9.0), Vector3(x + 0.05, 2.6, 12.72), GREEN)
	kit.block(Vector3(-41.6, 2.6, 8.8), Vector3(-17.9, 2.68, 13.0), Color(0.42, 0.52, 0.50), 8, &"metal")
	kit.box(Vector3(-41.6, 0.0, 12.75), Vector3(-17.9, 1.5, 12.8), Color(0.42, 0.52, 0.50), 8)
	kit.wall(Vector3(-41.6, 0.0, 12.7), Vector3(-17.9, 2.4, 12.8), &"metal")
	for i in 22:
		var x := -40.4 + i * 1.02
		for end: float in [10.2, 11.0]:
			kit.rod(Vector3(x + 0.3, 0, end), Vector3(x + 0.3, 0.75, end), 0.02, SiteKit.STEEL, 4)
		kit.rod(Vector3(x + 0.3, 0.75, 10.2), Vector3(x + 0.3, 0.75, 11.0), 0.02, SiteKit.STEEL, 4)
		if kit.random.randf() < 0.75:
			kit.prop(&"bike", Vector3(x, PAVED, 10.8 + kit.random.randf() * 0.2), 90.0 if kit.random.randf() < 0.7 else 270.0, 0.95)
	kit.words("BICYCLES", Vector3(-29.8, 2.35, 8.95), 0.24, WHITE)
	kit.box(Vector3(-31.4, 2.2, 8.97), Vector3(-28.2, 2.55, 9.02), GREEN)


static func _car_park(kit: SiteKit) -> void:
	for row: Vector2 in [Vector2(8.4, 13.4), Vector2(22.0, 27.4), Vector2(27.6, 33.0), Vector2(41.6, 46.6)]:
		for i in 9:
			kit.stripe(58.8 + i * 2.8 - 0.05, row.x, 58.8 + i * 2.8 + 0.05, row.y, WHITE, PAVED + 0.02)
	kit.stripe(58.8, 27.45, 81.2, 27.55, WHITE, PAVED + 0.02)
	for z: float in [17.6, 37.2]:
		kit.block(Vector3(60.0, 0, z + 14.6), Vector3(62.4, 0.16, z + 16.8), CAST)
	kit.block(Vector3(58.0, 0, 57.0), Vector3(84.0, 0.4, 57.4), CAST)
	for i in 7:
		kit.prop(&"shrub", Vector3(60.0 + i * 3.6, 0, 58.6), i * 51.0, 0.9)
	kit.lamp(Vector3(56.8, 0.0, 27.5), 270.0)
	kit.box(Vector3(58.6, 0.0, 34.0), Vector3(58.7, 2.2, 34.1), GREEN)
	kit.box(Vector3(58.55, 1.5, 33.6), Vector3(58.6, 2.2, 34.5), GREEN)
	kit.words("STAFF", Vector3(58.62, 1.9, 34.05), 0.22, WHITE, 0.0, 270.0)


# --- Buildings ---------------------------------------------------------------------------------------------------

static func _main_building(kit: SiteKit) -> void:
	var top := STOREY * 3.0
	# The ground floor is solid but for the entrance hall, the corridor and one classroom.
	kit.block(Vector3(-40, -0.6, 36), Vector3(-20.3, STOREY, 50), BRICK, 4)
	kit.block(Vector3(-20.3, -0.6, 36), Vector3(-7.3, STOREY, 45.8), BRICK, 4)
	kit.block(Vector3(17.6, -0.6, 36), Vector3(40, STOREY, 45.8), BRICK, 4)
	kit.block(Vector3(22.3, -0.6, 45.8), Vector3(40, STOREY, 50), BRICK, 4)
	var bands := [[-0.6, STOREY, BRICK, 4]]
	wall(kit, SchoolRooms.FRONT[0], SchoolRooms.FRONT[1], Vector3.BACK, 0.3, STOREY, SchoolRooms.FRONT_HOLES, bands)
	glaze(kit, SchoolRooms.FRONT[0], SchoolRooms.FRONT[1], Vector3.BACK, SchoolRooms.FRONT_HOLES)
	wall(kit, SchoolRooms.MIDDLE[0], SchoolRooms.MIDDLE[1], Vector3.BACK, 0.3, STOREY, SchoolRooms.MIDDLE_HOLES, bands)
	wall(kit, SchoolRooms.BACK[0], SchoolRooms.BACK[1], Vector3.FORWARD, 0.3, STOREY, SchoolRooms.BACK_HOLES, bands)
	glaze(kit, SchoolRooms.BACK[0], SchoolRooms.BACK[1], Vector3.FORWARD, SchoolRooms.BACK_HOLES)
	kit.block(Vector3(7.0, -0.6, 36.3), Vector3(7.3, STOREY, 45.5), BRICK, 4)
	for hole: Array in SchoolRooms.FRONT_HOLES + SchoolRooms.BACK_HOLES:  # sills and lintels
		var from: float = hole[0]
		var to: float = hole[1]
		var front: bool = SchoolRooms.FRONT_HOLES.has(hole)
		var x0: float = SchoolRooms.FRONT[0].x + from if front else SchoolRooms.BACK[0].x + from
		var x1: float = SchoolRooms.FRONT[0].x + to if front else SchoolRooms.BACK[0].x + to
		var z := Vector2(35.88, 36.06) if front else Vector2(49.94, 50.12)
		if hole[2] > 0.0:
			kit.box(Vector3(x0 - 0.1, hole[2] - 0.14, z.x), Vector3(x1 + 0.1, hole[2], z.y), CAST)
		kit.box(Vector3(x0 - 0.1, hole[3], z.x), Vector3(x1 + 0.1, hole[3] + 0.2, z.y), CAST)
	kit.block(Vector3(-40, STOREY, 36), Vector3(40, top, 50), BRICK, 4)
	for y: float in [STOREY - 0.14, STOREY * 2.0 - 0.14, top - 0.2]:
		kit.box(Vector3(-40.07, y, 35.93), Vector3(40.07, y + 0.28, 50.07), CAST)
	_roof(kit, Vector3(-40, 0, 36), Vector3(40, top, 50))
	windows(kit, Vector3(-39.2, 0, 36), Vector3(-15.2, 0, 36), Vector3.FORWARD, 1.0, 2.95)
	windows(kit, Vector3(19.2, 0, 36), Vector3(39.2, 0, 36), Vector3.FORWARD, 1.0, 2.95)
	windows(kit, Vector3(39.2, 0, 50), Vector3(27.2, 0, 50), Vector3.BACK, 1.0, 2.95)
	for floor: int in [1, 2]:
		var y := STOREY * floor
		windows(kit, Vector3(-39.2, y, 36), Vector3(-15.2, y, 36), Vector3.FORWARD, 0.95, 2.95)
		windows(kit, Vector3(-8.0, y, 36), Vector3(39.4, y, 36), Vector3.FORWARD, 0.95, 2.95)
		windows(kit, Vector3(39.2, y, 50), Vector3(-39.2, y, 50), Vector3.BACK, 0.95, 2.95)
		for side: float in [-1.0, 1.0]:
			windows(kit, Vector3(40.0 * side, y, 41.0), Vector3(40.0 * side, y, 45.0), Vector3.RIGHT * side, 0.95, 2.95)
	for x: float in [-28.0, -4.0, 22.0]:  # plant and lift heads on the roof
		kit.box(Vector3(x, top, 41.0), Vector3(x + 4.6, top + 1.7, 45.4), Color(0.60, 0.62, 0.62), 8)
	for x: float in [-34.0, -14.0, 10.0, 33.0]:
		kit.column(Vector3(x, top, 47.6), 0.16, 0.16, 1.5, SiteKit.STEEL, 7, 11, false)
	shut_door(kit, Vector3(-40, 0, 47.4), 1.8, 2.3, Vector3.LEFT)
	shut_door(kit, Vector3(40, 0, 47.4), 1.8, 2.3, Vector3.RIGHT)
	# The clock tower, a stair behind a tall strip of glass.
	kit.block(Vector3(-14.6, -0.6, 33.6), Vector3(-8.6, 17.4, 39.6), BRICK, 4)
	kit.box(Vector3(-14.75, 17.4, 33.45), Vector3(-8.45, 17.85, 39.75), CAST)
	kit.box(Vector3(-13.8, 17.85, 34.4), Vector3(-9.4, 18.5, 38.8), Color(0.36, 0.48, 0.45), 8)
	for i in 5:
		_pane(kit, Vector3(-11.6, 2.4 + i * 2.35, 33.57), 1.7, 2.2, Vector3.FORWARD, 0.33, 0.9)
	for x: float in [-12.5, -10.78]:
		kit.box(Vector3(x, 1.2, 33.46), Vector3(x + 0.08, 13.1, 33.6), CAST)
	for i in 6:
		kit.box(Vector3(-12.45, 1.2 + i * 2.35, 33.49), Vector3(-10.75, 1.32 + i * 2.35, 33.6), CAST)
	for face: Array in [[Vector3(-11.6, 15.1, 33.6), 0.0], [Vector3(-14.6, 15.1, 36.6), 90.0], [Vector3(-8.6, 15.1, 36.6), 270.0]]:
		_clock(kit, face[0], face[1])
	# Canopy and name over the door.
	kit.box(Vector3(-6.4, 3.05, 31.6), Vector3(6.4, 3.4, 36), CAST)
	kit.box(Vector3(-6.4, 3.12, 31.55), Vector3(6.4, 3.33, 31.6), GREEN)
	kit.wall(Vector3(-6.4, 3.05, 31.6), Vector3(6.4, 3.4, 36))
	for x: float in [-5.7, 5.7]:
		kit.column(Vector3(x, 0, 32.3), 0.17, 0.17, 3.05, CAST, 10)
	kit.light(Vector3(-3.0, 3.03, 33.4), Vector3(3.0, 3.05, 33.6), Color(1.0, 0.92, 0.78), 0.3, 3.0)
	kit.words("HOLLIN ROAD HIGH SCHOOL", Vector3(0, 3.72, 35.9), 0.40, Color(0.95, 0.92, 0.82), 0.5, 0.0, &"title")


## A clock face on a wall that looks the way words turned by `degrees` do.
static func _clock(kit: SiteKit, at: Vector3, degrees: float) -> void:
	var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	var put := func(low: Vector3, high: Vector3, colour: Color) -> void:
		kit.parts.solid.box(kit.xf * turn, low, high, SiteKit.paint(colour), 63 - 16, 3.0)
	put.call(Vector3(-1.4, -1.4, -0.10), Vector3(1.4, 1.4, 0.0), CAST)
	put.call(Vector3(-1.2, -1.2, -0.13), Vector3(1.2, 1.2, -0.1), GREEN)
	for i in 12:
		var a := TAU * i / 12.0
		var p := Vector3(sin(a), cos(a), 0) * 0.98
		var r := 0.09 if i % 3 == 0 else 0.05
		put.call(p + Vector3(-r, -r, -0.15), p + Vector3(r, r, -0.13), Color(0.95, 0.90, 0.76))
	for hand: Array in [[-52.0, 0.62, 0.055], [118.0, 0.88, 0.035]]:
		var arm := turn * Transform3D(Basis(Vector3.BACK, deg_to_rad(hand[0])), Vector3(0, 0, -0.16))
		kit.parts.solid.box(kit.xf * arm, Vector3(-hand[2], -0.12, -0.02), Vector3(hand[2], hand[1], 0.0), SiteKit.paint(Color(0.95, 0.90, 0.76)), 63 - 16, 3.0)


static func _science(kit: SiteKit) -> void:
	var high := STOREY * 2.0
	kit.block(Vector3(-40, -0.6, 50), Vector3(-26, 1.0, 96), BRICK, 4)
	kit.block(Vector3(-39.95, 1.0, 50.2), Vector3(-26.05, high, 95.95), RENDER)
	kit.box(Vector3(-40.07, STOREY - 0.14, 50.2), Vector3(-25.93, STOREY + 0.14, 96.07), CAST)
	_roof(kit, Vector3(-40, 0, 50.2), Vector3(-26, high, 96))
	for floor in 2:
		var y := STOREY * floor
		windows(kit, Vector3(-39.95, y, 95.4), Vector3(-39.95, y, 51.4), Vector3.LEFT, 1.05, 3.0)
		windows(kit, Vector3(-26.05, y, 55.4 if floor == 0 else 51.4), Vector3(-26.05, y, 91.4 if floor == 0 else 95.4), Vector3.RIGHT, 1.05, 3.0)
	shut_door(kit, Vector3(-26.0, 0, 53.0), 1.9, 2.3, Vector3.RIGHT)
	shut_door(kit, Vector3(-26.0, 0, 93.6), 1.3, 2.3, Vector3.RIGHT)
	shut_door(kit, Vector3(-33.0, 0, 96.0), 1.9, 2.3, Vector3.BACK)
	kit.words("SCIENCE", Vector3(-25.88, 3.42, 53.0), 0.4, GREEN, 0.0, 270.0, &"title")
	# Fume cupboards need vents: a row of stacks over the laboratories, tied to a duct.
	kit.box(Vector3(-34.4, high + 0.5, 56.0), Vector3(-33.6, high + 1.1, 90.0), Color(0.66, 0.68, 0.68), 8)
	for i in 7:
		var z := 57.5 + i * 5.2
		kit.column(Vector3(-34.0, high, z), 0.24, 0.24, 3.0, Color(0.66, 0.68, 0.68), 9, 8, false)
		kit.column(Vector3(-34.0, high + 3.0, z), 0.36, 0.12, 0.35, SiteKit.STEEL, 9, 11, false)
	for z: float in [62.0, 78.0]:
		kit.box(Vector3(-30.6, high, z), Vector3(-28.4, high + 1.3, z + 3.2), Color(0.60, 0.62, 0.62), 8)


static func _library(kit: SiteKit) -> void:
	var high := 6.2
	kit.block(Vector3(26, -0.6, 50), Vector3(40, high, 78), CAST)
	_roof(kit, Vector3(26, 0, 50.2), Vector3(40, high, 78), 0.45)
	for side: Array in [[Vector3(26, 0, 51.0), Vector3(26, 0, 77.4), Vector3.LEFT], [Vector3(40, 0, 77.4), Vector3(40, 0, 51.0), Vector3.RIGHT], [Vector3(39.4, 0, 78), Vector3(26.6, 0, 78), Vector3.BACK]]:
		windows(kit, side[0], side[1], side[2], 0.6, 3.2, 3.3, 3.0, 0.66, 0.05)
		windows(kit, side[0], side[1], side[2], 3.6, 5.4, 3.3, 3.0, 0.6, 0.05)
	for i in 5:  # lights to the north over the reading room
		var z := 53.0 + i * 4.8
		var u := Vector2(6, 1)
		var p := func(x: float, y: float, at: float) -> Vector3: return kit.xf * Vector3(x, high + y, at)
		kit.parts.solid.quad(p.call(27.5, 0.0, z + 3.4), p.call(38.5, 0.0, z + 3.4), p.call(38.5, 1.7, z), p.call(27.5, 1.7, z), SiteKit.paint(Color(0.42, 0.52, 0.50), 8), u, u, u, u)
		_pane(kit, Vector3(33.0, high + 0.85, z), 11.0, 1.7, Vector3.FORWARD, 0.33, 0.0)
		for x: float in [27.5, 38.5]:
			var out := x > 33.0
			var a: Vector3 = p.call(x, 0.0, z)
			var b: Vector3 = p.call(x, 0.0, z + 3.4)
			var c: Vector3 = p.call(x, 1.7, z)
			if out:
				kit.parts.solid.quad(b, a, c, c, SiteKit.paint(CAST), u, u, u, u)
			else:
				kit.parts.solid.quad(a, b, c, c, SiteKit.paint(CAST), u, u, u, u)
	kit.words("LIBRARY", Vector3(25.8, 3.5, 64.0), 0.42, GREEN, 0.0, 90.0, &"title")
	shut_door(kit, Vector3(26, 0, 79.0 - 2.4), 1.0, 2.3, Vector3.LEFT)


static func _canteen(kit: SiteKit) -> void:
	kit.block(Vector3(10, -0.6, 82), Vector3(22, 4.2, 97), BRICK, 4)
	var bands := [[-0.6, 0.45, BRICK, 4], [0.45, 4.2, RENDER, 11]]
	for side in SchoolRooms.CANTEEN_WALLS:
		wall(kit, side[0], side[1], side[2], 0.4, 4.2, side[3], bands)
		glaze(kit, side[0], side[1], side[2], side[3], 1.5)
	kit.block(Vector3(-18.4, 4.2, 81.6), Vector3(22.2, 4.5, 97.4), CAST)
	kit.box(Vector3(-18.0, 4.5, 82.0), Vector3(21.8, 4.56, 97.0), ROOF, 12, 4)
	kit.box(Vector3(-18.4, 3.1, 79.0), Vector3(22.2, 3.3, 82.0), CAST)
	kit.wall(Vector3(-18.4, 3.1, 79.0), Vector3(22.2, 3.3, 82.0))
	kit.box(Vector3(-18.4, 3.12, 78.96), Vector3(22.2, 3.28, 79.0), SAFFRON)
	for i in 8:
		kit.column(Vector3(-17.6 + i * 5.6, 0, 79.4), 0.08, 0.08, 3.1, GREEN, 8)
	for x: float in [12.0, 16.0]:  # the kitchen breathes
		kit.box(Vector3(x, 4.5, 88.0), Vector3(x + 2.4, 5.7, 91.0), Color(0.66, 0.68, 0.68), 8)
		kit.column(Vector3(x + 1.2, 5.7, 89.5), 0.3, 0.3, 0.7, SiteKit.STEEL, 9, 11, false)
	windows(kit, Vector3(11.0, 0, 82), Vector3(21.0, 0, 82), Vector3.FORWARD, 1.2, 2.8, 5.0, 3.6, 1.0, 0.3)
	shut_door(kit, Vector3(22, 0, 88.0), 2.2, 2.4, Vector3.RIGHT, SiteKit.STEEL)
	kit.words("CANTEEN", Vector3(-4.2, 3.62, 81.9), 0.45, GREEN, 0.0, 0.0, &"title")


static func _gym(kit: SiteKit) -> void:
	var cladding := Color(0.60, 0.72, 0.68)
	var bands := [[-0.6, 4.2, BRICK, 4], [4.2, 4.4, CAST, 11], [4.4, 8.0, cladding, 8]]
	for side in SchoolRooms.GYM_WALLS:
		wall(kit, side[0], side[1], side[2], 0.4, 8.0, side[3], bands)
		glaze(kit, side[0], side[1], side[2], side[3], 1.25)
	kit.block(Vector3(45.3, 8.0, 65.3), Vector3(78.7, 8.5, 86.3), Color(0.46, 0.55, 0.53), 8)
	for x: float in [50.0, 60.0, 70.0]:
		kit.box(Vector3(x, 8.5, 70.0), Vector3(x + 4.0, 9.4, 81.6), Color(0.46, 0.55, 0.53), 8)
		kit.pane(Vector3(x - 0.02, 9.0, 75.8), 10.8, 0.6, Vector3.LEFT, 1.0)
	# Changing rooms along the side towards the car park.
	kit.block(Vector3(45.6, -0.6, 60), Vector3(78.4, 3.5, 65.6), BRICK, 4)
	_roof(kit, Vector3(45.6, 0, 60), Vector3(78.4, 3.5, 65.6), 0.35)
	windows(kit, Vector3(47.0, 0, 60), Vector3(75.0, 0, 60), Vector3.FORWARD, 2.1, 2.9, 4.0, 3.0, 1.0, 0.0)
	shut_door(kit, Vector3(45.6, 0, 62.8), 1.1, 2.3, Vector3.LEFT)
	shut_door(kit, Vector3(76.8, 0, 60), 1.1, 2.3, Vector3.FORWARD)
	shut_door(kit, Vector3(78.4, 0, 72.0), 2.2, 2.4, Vector3.RIGHT)
	kit.words("GYM", Vector3(45.5, 3.3, 76.0), 0.85, Color(0.95, 0.92, 0.82), 0.4, 90.0, &"title")
	kit.box(Vector3(44.0, 2.75, 73.8), Vector3(45.6, 2.95, 78.2), CAST)


static func _courtyard(kit: SiteKit) -> void:
	# Covered walks down both sides join the wings to the canteen.
	for side: float in [-1.0, 1.0]:
		var x0 := minf(side * 22.6, side * 25.8)
		kit.box(Vector3(x0, 2.75, 50.1), Vector3(x0 + 3.2, 2.95, 79.0), CAST)
		kit.wall(Vector3(x0, 2.75, 50.1), Vector3(x0 + 3.2, 2.95, 79.0))
		kit.box(Vector3(side * 22.6 - 0.05, 2.72, 50.1), Vector3(side * 22.6 + 0.05, 2.98, 79.0), SAFFRON)
		for i in 8:
			kit.column(Vector3(side * 22.8, 0, 51.4 + i * 3.8), 0.07, 0.07, 2.75, GREEN, 7)
	# A raised bed in the middle with a wide edge to sit on, trees in the corners.
	kit.block(Vector3(-4.6, 0, 61.4), Vector3(4.6, 0.46, 70.6), CAST)
	kit.box(Vector3(-4.75, 0.46, 61.25), Vector3(4.75, 0.53, 70.75), TIMBER)
	kit.box(Vector3(-4.0, 0.5, 62.0), Vector3(4.0, 0.56, 70.0), LAWN, 23, 4)
	kit.prop(&"fig", Vector3(0.0, 0.4, 66.0), 30.0, 1.05)
	for at: Vector2 in [Vector2(-3.0, 63.0), Vector2(3.1, 69.0), Vector2(2.8, 63.2), Vector2(-3.0, 68.9)]:
		kit.prop(&"shrub", Vector3(at.x, 0.5, at.y), at.x * 80.0, 0.6)
	for at: Vector2 in [Vector2(-15, 56.6), Vector2(15, 56.6), Vector2(-15, 74.6), Vector2(15, 74.6)]:
		kit.box(Vector3(at.x - 1.1, PAVED, at.y - 1.1), Vector3(at.x + 1.1, PAVED + 0.02, at.y + 1.1), Color(0.40, 0.31, 0.23), 11, 4)
		kit.prop(&"fig", Vector3(at.x, 0, at.y), at.y * 9.0, 0.72)
	for bench in BENCHES:
		kit.prop(&"bench", Vector3(bench.x, PAVED, bench.y), bench.z)
	for at: Vector2 in [Vector2(-20.6, 51.6), Vector2(7.0, 77.6), Vector2(20.8, 66.0)]:
		kit.prop(&"bin", Vector3(at.x, PAVED, at.y))
	for x: float in [-9.0, 9.0]:  # lines for hopping games, long out of fashion with this age
		for i in 5:
			kit.stripe(x - 1.0, 60.0 + i * 1.6, x + 1.0, 60.06 + i * 1.6, SAFFRON, PAVED + 0.02)
	kit.lamp(Vector3(-7.4, PAVED, 77.4), 60.0)


## x, z and turn of the courtyard's benches.
const BENCHES: Array[Vector3] = [Vector3(-15, 60.0, 0), Vector3(15, 60.0, 0), Vector3(-15, 71.4, 180), Vector3(15, 71.4, 180), Vector3(-20.4, 57.6, 270), Vector3(20.4, 74.0, 90), Vector3(-20.4, 74.0, 270), Vector3(20.4, 57.6, 90)]


## Where the lorry for the kitchen stops, and the bins stand.
static func _yard(kit: SiteKit) -> void:
	for i in 5:
		kit.block(Vector3(30.0 + i * 1.5, 0.1, 82.6), Vector3(31.2 + i * 1.5, 1.25, 83.7), [GREEN, SiteKit.STEEL, GREEN, SAFFRON.darkened(0.2), SiteKit.STEEL][i], 11, &"metal")
		kit.box(Vector3(29.95 + i * 1.5, 1.25, 82.5), Vector3(31.25 + i * 1.5, 1.34, 83.75), SiteKit.DARK)
	kit.block(Vector3(29.0, 0, 82.0), Vector3(38.4, 1.7, 82.3), BRICK, 4)
	kit.block(Vector3(38.1, 0, 82.3), Vector3(38.4, 1.7, 84.6), BRICK, 4)
	kit.prop(&"skip", Vector3(41.6, PAVED, 86.0), 90.0)
	kit.prop(&"pallets", Vector3(23.4, PAVED, 84.6), 6.0)
	kit.prop(&"gas", Vector3(24.0, PAVED, 95.6), 90.0)
	kit.block(Vector3(22, 0, 86.6), Vector3(24.0, 0.18, 89.4), CAST)
	kit.box(Vector3(22.0, 2.9, 86.4), Vector3(24.4, 3.05, 89.6), SiteKit.STEEL)
	kit.words("DELIVERIES", Vector3(22.1, 3.4, 88.0), 0.3, WHITE, 0.0, 270.0)
	for i in 6:
		kit.stripe(26.0 + i * 1.6, 90.6, 26.8 + i * 1.6, 90.7, SAFFRON, PAVED + 0.02)


# --- Sport -------------------------------------------------------------------------------------------------------

## A point of the oval `away` from the edge of the inner lane, `share` of the way round. The first straight is the one near the stand.
static func oval(away: float, share: float) -> Vector2:
	var r := INNER + away
	var long := STRAIGHT * 4.0 + TAU * r
	var at := fposmod(share, 1.0) * long
	if at < STRAIGHT * 2.0:
		return TRACK + Vector2(-STRAIGHT + at, -r)
	at -= STRAIGHT * 2.0
	if at < PI * r:
		var a := at / r
		return TRACK + Vector2(STRAIGHT + sin(a) * r, -cos(a) * r)
	at -= PI * r
	if at < STRAIGHT * 2.0:
		return TRACK + Vector2(STRAIGHT - at, r)
	var b := (at - STRAIGHT * 2.0) / r
	return TRACK + Vector2(-STRAIGHT - sin(b) * r, cos(b) * r)


## A ring of ground between two distances from the inner edge.
static func _ring(kit: SiteKit, from: float, to: float, y: float, colour: Color, layer := 11, bends := 22) -> void:
	var u := Vector2(5, 1)
	var tint := SiteKit.paint(colour, layer)
	for side: float in [-1.0, 1.0]:
		var last: Array = []
		for i in bends + 1:
			var a := PI * i / bends
			var way := Vector2(sin(a), -cos(a))
			var p := TRACK + Vector2(side * STRAIGHT, 0) + Vector2(side * way.x, way.y) * (INNER + from)
			var q := TRACK + Vector2(side * STRAIGHT, 0) + Vector2(side * way.x, way.y) * (INNER + to)
			var now := [kit.xf * Vector3(p.x, y, p.y), kit.xf * Vector3(q.x, y, q.y)]
			if not last.is_empty():
				if side > 0.0:
					kit.parts.solid.quad(last[0], now[0], now[1], last[1], tint, u, u, u, u)
				else:
					kit.parts.solid.quad(now[0], last[0], last[1], now[1], tint, u, u, u, u)
			last = now
		kit.box(Vector3(TRACK.x - STRAIGHT, y - 0.01, minf(TRACK.y + side * (INNER + from), TRACK.y + side * (INNER + to))),
			Vector3(TRACK.x + STRAIGHT, y, maxf(TRACK.y + side * (INNER + from), TRACK.y + side * (INNER + to))), colour, layer, 4)


static func _field(kit: SiteKit) -> void:
	_ring(kit, 0.0, LANES * LANE, 0.02, RUBBER, 11, 30)
	for i in LANES + 1:
		_ring(kit, i * LANE - 0.03, i * LANE + 0.03, 0.032, WHITE)
	var line := func(x0: float, z0: float, x1: float, z1: float) -> void:
		kit.stripe(TRACK.x + x0, TRACK.y + z0, TRACK.x + x1, TRACK.y + z1, WHITE, 0.034)
	line.call(-26.12, -INNER - LANES * LANE, -26.0, -INNER)  # finish: they run with the infield on their left
	for i in LANES:  # staggered starts
		line.call(-28.0 + i * 2.2, INNER + i * LANE, -27.9 + i * 2.2, INNER + (i + 1) * LANE)
	# The pitch, mown in stripes.
	const HALF := Vector2(40, 23)
	for i in 10:
		var x := TRACK.x - HALF.x + i * 8.0
		kit.box(Vector3(x, 0.0, TRACK.y - HALF.y), Vector3(x + 8.0, 0.012, TRACK.y + HALF.y), LAWN.darkened(0.12) if i % 2 else LAWN.lightened(0.10), 23, 4)
	for z: float in [-HALF.y, HALF.y]:
		line.call(-HALF.x, z - 0.05, HALF.x, z + 0.05)
	for x: float in [-HALF.x, 0.0, HALF.x]:
		line.call(x - 0.05, -HALF.y, x + 0.05, HALF.y)
	for side: float in [-1.0, 1.0]:
		for area: Vector2 in [Vector2(11.0, 13.5), Vector2(4.0, 6.0)]:
			var inner := side * (HALF.x - area.x)
			line.call(inner - 0.05, -area.y, inner + 0.05, area.y)
			for z: float in [-area.y, area.y]:
				line.call(minf(inner, side * HALF.x), z - 0.05, maxf(inner, side * HALF.x), z + 0.05)
		_goal(kit, Vector3(TRACK.x + side * HALF.x, 0, TRACK.y), side)
	var circle := 24
	for i in circle:
		var a := TAU * i / circle
		var b := TAU * (i + 1) / circle
		var u := Vector2(5, 1)
		var p := func(at: float, r: float) -> Vector3: return kit.xf * Vector3(TRACK.x + cos(at) * r, 0.034, TRACK.y + sin(at) * r)
		kit.parts.solid.quad(p.call(b, 6.95), p.call(b, 7.05), p.call(a, 7.05), p.call(a, 6.95), SiteKit.paint(WHITE), u, u, u, u)
	# The stand: four rows of planks on steps, under a light roof.
	for i in 4:
		var z := 103.0 - i * 1.25
		kit.block(Vector3(-75, 0, 97.4), Vector3(-45, 0.42 * (i + 1), z), CAST)
		kit.box(Vector3(-74.8, 0.42 * (i + 1), z - 0.5), Vector3(-45.2, 0.42 * (i + 1) + 0.06, z - 0.08), TIMBER)
	for i in 6:
		kit.rod(Vector3(-74.6 + i * 5.84, 0, 97.6), Vector3(-74.6 + i * 5.84, 4.7, 97.6), 0.07, GREEN)
		kit.rod(Vector3(-74.6 + i * 5.84, 3.0, 97.6), Vector3(-74.6 + i * 5.84, 4.75, 101.6), 0.05, GREEN)
	kit.block(Vector3(-75.6, 4.7, 97.0), Vector3(-44.4, 4.82, 102.6), Color(0.42, 0.52, 0.50), 8, &"metal")
	kit.block(Vector3(-75.0, 0, 97.2), Vector3(-45.0, 2.9, 97.4), GREEN, 8, &"metal")
	for at: Vector2 in [Vector2(-78, 104.6), Vector2(20, 104.6), Vector2(-78, 178), Vector2(20, 178)]:
		_floodlight(kit, Vector3(at.x, 0, at.y), at.y < 141.0)
	# Long jump.
	kit.box(Vector3(48.4, 0.0, 108.0), Vector3(49.6, 0.02, 138.0), RUBBER, 11, 4)
	kit.box(Vector3(47.5, 0.0, 138.6), Vector3(50.5, 0.03, 147.0), Color(0.86, 0.76, 0.58), 20, 4)
	for x: float in [47.4, 50.5]:
		kit.box(Vector3(x, 0, 138.5), Vector3(x + 0.1, 0.08, 147.1), WHITE)
	kit.stripe(48.4, 137.0, 49.6, 137.2, WHITE, 0.034)


static func _goal(kit: SiteKit, at: Vector3, side: float) -> void:
	for z: float in [-3.0, 3.0]:
		kit.rod(at + Vector3(0, 0, z), at + Vector3(0, 2.3, z), 0.05, WHITE, 6)
		kit.rod(at + Vector3(0, 2.3, z), at + Vector3(side * 1.6, 0, z), 0.02, WHITE, 4)
		kit.wall(at + Vector3(-0.05, 0, z - 0.05), at + Vector3(0.05, 2.3, z + 0.05), &"metal")
	kit.rod(at + Vector3(0, 2.3, -3.0), at + Vector3(0, 2.3, 3.0), 0.05, WHITE, 6)
	for i in 16:  # the net
		var z := -3.0 + i * 0.4
		kit.rod(at + Vector3(0, 2.3, z), at + Vector3(side * 1.6, 0.02, z), 0.006, WHITE, 3)
	for i in 6:
		var t := (i + 1) / 6.0
		kit.rod(at + Vector3(side * 1.6 * t, 2.3 * (1.0 - t) + 0.02, -3.0), at + Vector3(side * 1.6 * t, 2.3 * (1.0 - t) + 0.02, 3.0), 0.006, WHITE, 3)


## Off at night, as nobody plays then: only the masts and their dark lamps are drawn.
static func _floodlight(kit: SiteKit, at: Vector3, faces_back: bool) -> void:
	kit.column(at, 0.22, 0.11, 14.0, SiteKit.STEEL, 8)
	kit.box(at + Vector3(-1.5, 13.9, -0.08), at + Vector3(1.5, 14.05, 0.08), SiteKit.STEEL)
	var z := 0.3 if faces_back else -0.3
	for i in 4:
		var x := -1.2 + i * 0.8
		kit.box(at + Vector3(x - 0.3, 13.4, minf(z, 0.0)), at + Vector3(x + 0.3, 13.95, maxf(z, 0.0)), SiteKit.DARK)
		kit.box(at + Vector3(x - 0.25, 13.45, z - 0.01), at + Vector3(x + 0.25, 13.9, z + 0.01), Color(0.80, 0.84, 0.84))


static func _courts(kit: SiteKit) -> void:
	court(kit, null, Vector2(64, 108), 0.0, WHITE)
	for x: float in [64.0, 92.0]:
		hoop(kit, null, Vector3(x, PAVED, 115.5), 1.0 if x < 70.0 else -1.0)
	# A second court for volleyball.
	var line := func(x0: float, z0: float, x1: float, z1: float) -> void: kit.stripe(x0, z0, x1, z1, SAFFRON, PAVED + 0.02)
	for z: float in [128.5, 137.5]:
		line.call(69.0, z - 0.04, 87.0, z + 0.04)
	for x: float in [69.0, 75.0, 78.0, 81.0, 87.0]:
		line.call(x - 0.04, 128.5, x + 0.04, 137.5)
	for z: float in [127.8, 138.2]:
		kit.column(Vector3(78, 0, z), 0.05, 0.05, 2.5, SiteKit.STEEL, 6)
	for i in 8:
		kit.rod(Vector3(78, 1.45 + i * 0.13, 127.8), Vector3(78, 1.45 + i * 0.13, 138.2), 0.008 if i < 7 else 0.025, WHITE, 3)
	for i in 34:
		kit.rod(Vector3(78, 1.45, 128.0 + i * 0.3), Vector3(78, 2.36, 128.0 + i * 0.3), 0.005, WHITE, 3)
	_wire(kit, Vector3(63, 0, 106), Vector3(93, 0, 106), 3.0)
	_wire(kit, Vector3(63, 0, 142.5), Vector3(93, 0, 142.5), 3.0)
	_wire(kit, Vector3(93, 0, 106), Vector3(93, 0, 142.5), 3.0)
	for z: float in [118.0, 124.8, 131.0]:
		kit.prop(&"bench", Vector3(61.6, 0.0, z), 270.0)
	# The groundsman's store.
	kit.block(Vector3(86, 0, 152), Vector3(95, 2.9, 158), TIMBER, 11, &"wood")
	kit.box(Vector3(85.6, 2.9, 151.6), Vector3(95.4, 3.1, 158.4), Color(0.40, 0.44, 0.42), 8)
	shut_door(kit, Vector3(86.0, 0, 155.0), 2.4, 2.3, Vector3.LEFT)


## Lines of a basketball court, 28 by 15, drawn into `mesh` or, without one, on the ground.
static func court(kit: SiteKit, mesh: MeshBatch, corner: Vector2, y: float, colour: Color) -> void:
	var line := func(x0: float, z0: float, x1: float, z1: float) -> void:
		var low := Vector3(corner.x + x0, y, corner.y + z0)
		var high := Vector3(corner.x + x1, y + 0.006, corner.y + z1)
		if mesh:
			mesh.box(Transform3D.IDENTITY, low, high, SiteKit.paint(colour), 4, 3.0)
		else:
			kit.stripe(low.x, low.z, high.x, high.z, colour, PAVED + 0.02)
	for z: float in [0.0, 15.0]:
		line.call(0.0, z - 0.03, 28.0, z + 0.03)
	for x: float in [0.0, 14.0, 28.0]:
		line.call(x - 0.03, 0.0, x + 0.03, 15.0)
	for x: float in [0.0, 22.2]:
		line.call(x, 5.05, x + 5.8, 5.11)
		line.call(x, 9.89, x + 5.8, 9.95)
	for x: float in [5.8, 22.2]:
		line.call(x - 0.03, 5.05, x + 0.03, 9.95)
	var arc := func(middle: Vector2, r: float, from: float, to: float, steps: int) -> void:
		var target := mesh if mesh else kit.parts.solid
		var xf := Transform3D.IDENTITY if mesh else kit.xf
		var high := y + 0.006 if mesh else PAVED + 0.02
		var u := Vector2(3, 1)
		for i in steps:
			var a := lerpf(from, to, float(i) / steps)
			var b := lerpf(from, to, (i + 1.0) / steps)
			var p := func(at: float, reach: float) -> Vector3: return xf * Vector3(corner.x + middle.x + cos(at) * reach, high, corner.y + middle.y + sin(at) * reach)
			target.quad(p.call(b, r - 0.03), p.call(b, r + 0.03), p.call(a, r + 0.03), p.call(a, r - 0.03), SiteKit.paint(colour), u, u, u, u)
	arc.call(Vector2(14.0, 7.5), 1.8, 0.0, TAU, 20)
	arc.call(Vector2(1.6, 7.5), 6.6, -PI * 0.5, PI * 0.5, 18)
	arc.call(Vector2(26.4, 7.5), 6.6, PI * 0.5, PI * 1.5, 18)
	for x: float in [5.8, 22.2]:
		arc.call(Vector2(x, 7.5), 1.8, 0.0, TAU, 16)


## A hoop whose post stands at the end line; `side` is the way into the court along x.
static func hoop(kit: SiteKit, mesh: MeshBatch, foot: Vector3, side: float) -> void:
	var box := func(low: Vector3, high: Vector3, colour: Color) -> void:
		if mesh:
			mesh.box(Transform3D.IDENTITY, low.min(high), low.max(high), SiteKit.paint(colour), 63, 3.0)
		else:
			kit.box(low.min(high), low.max(high), colour)
	var bar := func(a: Vector3, b: Vector3, r: float, colour: Color) -> void:
		if mesh:
			mesh.rod(a, b, r, SiteKit.paint(colour), 5)
		else:
			kit.rod(a, b, r, colour)
	if mesh == null:  # indoors it hangs from the wall
		box.call(foot + Vector3(-side * 0.6 - 0.08, 0, -0.08), foot + Vector3(-side * 0.6 + 0.08, 3.3, 0.08), GREEN)
		kit.wall(foot + Vector3(-side * 0.6 - 0.1, 0, -0.1), foot + Vector3(-side * 0.6 + 0.1, 3.3, 0.1), &"metal")
	for y: float in [2.95, 3.4]:
		bar.call(foot + Vector3(-side * (0.6 if mesh == null else 1.95), y, 0.0), foot + Vector3(side * 1.2, y, 0.0), 0.035, GREEN)
	box.call(foot + Vector3(side * 1.2, 2.9, -0.9), foot + Vector3(side * 1.24, 3.95, 0.9), WHITE)
	box.call(foot + Vector3(side * 1.24, 3.05, -0.3), foot + Vector3(side * 1.25, 3.5, 0.3), SAFFRON)
	box.call(foot + Vector3(side * 1.25, 3.08, -0.26), foot + Vector3(side * 1.255, 3.47, 0.26), WHITE)
	var middle := foot + Vector3(side * 1.6, 3.05, 0)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		bar.call(middle + Vector3(cos(a), 0, sin(a)) * 0.23, middle + Vector3(cos(b), 0, sin(b)) * 0.23, 0.012, Color(0.85, 0.36, 0.12))
		bar.call(middle + Vector3(cos(a), 0, sin(a)) * 0.23, middle + Vector3(cos(b) * 0.14, -0.42, sin(b) * 0.14), 0.004, WHITE)


# --- Planting ----------------------------------------------------------------------------------------------------

static func _gardens(kit: SiteKit) -> void:
	for tree: Array in [[-52, 26, 1.0], [-66, 16, 0.9], [-80, 28, 1.05], [-92, 14, 0.85], [-90, 44, 1.0], [-72, 46, 0.8], [-56, 78, 0.9], [-90, 72, 1.1], [-70, 86, 0.85], [-94, 92, 0.9],
			[-26, 22, 0.8], [30, 25.5, 0.8], [-34, 26, 0.7], [44, 26, 0.75], [32, 6.0, 0.55], [60, 152, 1.0], [70, 166, 1.1], [54, 170, 0.85], [82, 172, 0.95], [94, 148, 0.8], [46, 156, 0.9], [96, 120, 0.7]]:
		kit.prop(&"fig" if int(tree[0]) % 3 else &"parasol", Vector3(tree[0], -0.05, tree[1]), tree[0] * 37.0, tree[2])
	# An outdoor classroom under the trees, and the biology beds with their glasshouse.
	for i in 3:
		var r := 3.0 + i * 1.6
		for k in 5:
			var a := deg_to_rad(-60.0 + k * 30.0)
			var at := Vector3(-74 + sin(a) * r, 0, 32 - cos(a) * r)
			var turn := Transform3D(Basis(Vector3.UP, -a), at)
			kit.parts.solid.box(kit.xf * turn, Vector3(-0.62 - i * 0.2, 0, -0.2), Vector3(0.62 + i * 0.2, 0.44, 0.2), SiteKit.paint(TIMBER), 63 - 8, 3.0)
			kit.parts.boxes.append([kit.xf * turn * Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0)), Vector3(1.24 + i * 0.4, 0.44, 0.4), &"wood"])
	kit.block(Vector3(-54, 0, 58), Vector3(-46, 0.6, 64), BRICK, 4)
	kit.box(Vector3(-53.8, 0.6, 58.2), Vector3(-46.2, 0.63, 63.8), Color(0.24, 0.18, 0.13), 11, 4)
	for i in 8:
		kit.prop(&"shrub", Vector3(-53.0 + (i % 4) * 2.0, 0.6, 59.6 if i < 4 else 62.4), i * 77.0, 0.45)
	for x: float in [-54.0, -52.0, -50.0, -48.0, -46.0]:
		for z: float in [58.0, 64.0]:
			kit.rod(Vector3(x, 0.6, z), Vector3(x, 2.1, z), 0.03, WHITE, 4)
			kit.rod(Vector3(x, 2.1, z), Vector3(x, 3.2, 61.0), 0.03, WHITE, 4)
	for z: float in [58.0, 61.0, 64.0]:
		kit.rod(Vector3(-54, 2.1 if z != 61.0 else 3.2, z), Vector3(-46, 2.1 if z != 61.0 else 3.2, z), 0.035, WHITE, 4)
	var pane := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: kit.parts.clear.quad(kit.xf * a, kit.xf * b, kit.xf * c, kit.xf * d, Color.WHITE)
	for z: float in [58.0, 64.0]:
		pane.call(Vector3(-54, 0.6, z), Vector3(-46, 0.6, z), Vector3(-46, 2.1, z), Vector3(-54, 2.1, z))
		pane.call(Vector3(-54, 2.1, z), Vector3(-46, 2.1, z), Vector3(-46, 3.2, 61), Vector3(-54, 3.2, 61))
	for x: float in [-54.0, -46.0]:
		pane.call(Vector3(x, 0.6, 58), Vector3(x, 0.6, 64), Vector3(x, 2.1, 64), Vector3(x, 2.1, 58))
	kit.wall(Vector3(-54, 0.6, 58), Vector3(-46, 2.6, 64), &"metal")
	for i in 4:
		var z := 67.0 + i * 3.0
		kit.block(Vector3(-54, 0, z), Vector3(-46, 0.32, z + 1.4), TIMBER, 11, &"wood")
		kit.box(Vector3(-53.9, 0.3, z + 0.1), Vector3(-46.1, 0.34, z + 1.3), Color(0.24, 0.18, 0.13), 11, 4)
		for k in 3:
			kit.prop(&"shrub", Vector3(-52.6 + k * 2.5, 0.3, z + 0.7), k * 100.0 + z, 0.38)
