class_name CraneKit
extends RefCounted
## What the cranes of Tarrowmouth look like: long-legged, like the waders they are named after. Two bent legs on each side meet in a crown, and a boom
## hangs from it that folds up against the sky. Everything is in the space of one crane: x along the quay, y up from the ground, z inland from the
## edge, so the sea lies towards -z. Filled on a worker thread.

const WATER_RAIL := 4.0
const LAND_RAIL := 34.0
const LEG_OUT := 9.6  # from the middle to a leg, at the ground
const HIP_OUT := 7.6  # and where the girder hangs between them
const GIRDER_OUT := 3.6
const GIRDER_LOW := 48.0
const GIRDER_HIGH := 50.4
const GIRDER_END := 47.0
const HINGE := Vector3(0, 49.2, 1.0)
const BOOM := 48.0  # its length
const CROWN := Vector3(0, 80.0, 9.5)
const CROWN_OUT := 3.3
const ANCHORS: Array[float] = [21.0, 42.5]  # along the boom, where its stays hold it
const JOINTS: Array[float] = [0.62, 0.41]  # share of a stay above its joint, so that it folds into the gap between neck and boom
const ANCHOR_HIGH := 2.3  # over its middle line
const TROLLEY_LOW := 47.9  # where the ropes leave it
const CAB := Vector3(1.5, 46.0, 5.2)  # the driver's place under the trolley: its floor, and how far inland of the ropes
const HOUSE := AABB(Vector3(-5.3, 50.7, 30.0), Vector3(10.6, 6.6, 14.0))
const STAIR_FOOT := Vector3(11.9, 0.0, 13.0)
const BOX := Vector3(12.19, 2.59, 2.44)  # a forty-foot container, lying along the quay
const SPREADER_HIGH := 1.9  # from the top of a container to the ropes

const RED := Color(0.66, 0.115, 0.065)
const CREAM := Color(0.93, 0.90, 0.82)
const IRON := Color(0.17, 0.19, 0.20)
const STEEL := Color(0.50, 0.53, 0.54)
const YELLOW := Color(0.90, 0.66, 0.12)
const WARM := Color(1.0, 0.84, 0.60)
const WHITE := Color(1.0, 0.96, 0.88)
const ALARM := Color(1.0, 0.08, 0.04)
const BOX_COLOURS: Array[Color] = [Color(0.62, 0.17, 0.11), Color(0.13, 0.29, 0.40), Color(0.78, 0.50, 0.14), Color(0.20, 0.40, 0.32), Color(0.72, 0.71, 0.66),
	Color(0.35, 0.18, 0.28), Color(0.16, 0.20, 0.24), Color(0.70, 0.33, 0.14)]


## One thing to draw: what is seen from everywhere near, what only from close by, and what shines.
class Part:
	var main := MeshBatch.new()
	var fine := MeshBatch.new()
	var glow := MeshBatch.new()


static func paint(colour: Color) -> Color:
	return MeshBatch.tint(colour, 11)


## A bent beam of rectangular section through these points. wide is half its width along x, deep half of the other side.
static func beam(into: MeshBatch, points: PackedVector3Array, wide: PackedFloat32Array, deep: PackedFloat32Array, colour: Color, caps := true) -> void:
	var rings: Array[PackedVector3Array] = []
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var x := (Vector3.RIGHT - along * along.x).normalized()
		var z := x.cross(along)
		var w := wide[mini(i, wide.size() - 1)]
		var d := deep[mini(i, deep.size() - 1)]
		var p := points[i]
		rings.append(PackedVector3Array([p + x * w + z * d, p - x * w + z * d, p - x * w - z * d, p + x * w - z * d]))
	for i in rings.size() - 1:
		var a := rings[i]
		var b := rings[i + 1]
		var ua := Vector2(points[i].y, 1)
		var ub := Vector2(points[i + 1].y, 1)
		for k in 4:
			var l := (k + 1) % 4
			into.quad(a[l], a[k], b[k], b[l], colour, ua, ua, ub, ub)
	if caps:
		var u := Vector2(5, 1)
		var top := rings[-1]
		var foot := rings[0]
		into.quad(top[1], top[0], top[3], top[2], colour, u, u, u, u)
		into.quad(foot[2], foot[3], foot[0], foot[1], colour, u, u, u, u)


## From a to b, leaving a towards the point `pull`.
static func bow(a: Vector3, pull: Vector3, b: Vector3, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / steps
		out.append(a.lerp(pull, t).lerp(pull.lerp(b, t), t))
	return out


static func box(into: MeshBatch, low: Vector3, high: Vector3, colour: Color, faces := 63) -> void:
	into.box(Transform3D.IDENTITY, low, high, colour, faces, 4.0)


static func lamp(glow: MeshBatch, at: Vector3, half: Vector3, colour: Color, day: float, night: float) -> void:
	var from := glow.points.size()
	glow.box(Transform3D(Basis.IDENTITY, at), -half, half, colour)
	for i in range(from, glow.points.size()):
		glow.uvs[i] = Vector2(day, night)


## Two rails on posts beside a walkway.
static func railing(into: MeshBatch, from: Vector3, to: Vector3, colour: Color) -> void:
	for y: float in [0.55, 1.1]:
		into.rod(from + Vector3.UP * y, to + Vector3.UP * y, 0.025, colour, 3)
	var count := maxi(roundi(from.distance_to(to) / 2.0), 1)
	for i in count + 1:
		var at := from.lerp(to, float(i) / count)
		into.rod(at, at + Vector3.UP * 1.1, 0.03, colour, 3)


static func leg(side: float, water: bool) -> PackedVector3Array:
	var rail := WATER_RAIL if water else LAND_RAIL
	return PackedVector3Array([Vector3(side * LEG_OUT, 3.0, rail), Vector3(side * HIP_OUT, 50.0, 4.0 if water else 25.0)])


static func neck(side: float, water: bool, steps := 8) -> PackedVector3Array:
	var hip := leg(side, water)[1]
	return bow(hip, Vector3(side * 5.9, 69.0, 0.6) if water else Vector3(side * 6.0, 68.0, 19.6), CROWN + Vector3(side * CROWN_OUT, 0, -0.9 if water else 0.9), steps)


# --- Standing ------------------------------------------------------------------------------------------------------

## All that only moves when the whole crane does.
static func frame() -> Part:
	var part := Part.new()
	var main := part.main
	var fine := part.fine
	var glow := part.glow
	var red := paint(RED)
	var iron := paint(IRON)
	var steel := paint(STEEL)
	var cream := paint(CREAM)
	_bogies(part)
	for side: float in [-1.0, 1.0]:
		for water: bool in [true, false]:
			beam(main, leg(side, water), [0.95, 0.8], [1.0, 0.95], red)
			var foot := leg(side, water)
			for share: float in [0.12, 0.24, 0.36, 0.5, 0.64, 0.78, 0.9]:  # where its lengths are bolted together
				var wide := lerpf(0.95, 0.8, share) + 0.09
				beam(main, [foot[0].lerp(foot[1], share), foot[0].lerp(foot[1], share + 0.006)], [wide], [wide + 0.12], iron)
			beam(main, neck(side, water), [0.72, 0.62, 0.5], [0.95, 0.9, 0.8, 0.7, 0.6, 0.5, 0.42, 0.36], red)
		# The tie between the legs, and the brace that carries the back of the crane forward.
		var tie_x := side * lerpf(LEG_OUT, HIP_OUT, 13.5 / 47.0)
		main.box(Transform3D(Basis.IDENTITY, Vector3(tie_x, 16.6, 0)), Vector3(-0.55, -0.9, 4.6), Vector3(0.55, 0.9, 31.0), red, 63, 16.0)
		beam(main, [Vector3(side * 8.0, 17.4, 30.6), Vector3(side * 7.7, 48.6, 5.4)], [0.42], [0.5], red, false)
		var girder := side * GIRDER_OUT
		box(main, Vector3(girder - 0.55, GIRDER_LOW, HINGE.z), Vector3(girder + 0.55, GIRDER_HIGH, GIRDER_END), red)
		box(main, Vector3(girder - side * 0.55 - 0.16, 48.35, HINGE.z), Vector3(girder - side * 0.55 + 0.16, 48.6, GIRDER_END), iron)
		# Backstays, and the walkway with its rails.
		main.rod(CROWN + Vector3(side * CROWN_OUT, -0.2, 0.6), Vector3(girder, GIRDER_HIGH, 45.6), 0.17, steel, 5)
		main.rod(CROWN + Vector3(side * CROWN_OUT, -0.9, 0.6), Vector3(girder, GIRDER_HIGH, 45.0), 0.17, steel, 5)
		box(main, Vector3(side * 5.25 - 0.55, 50.28, HINGE.z), Vector3(side * 5.25 + 0.55, 50.38, GIRDER_END), iron)
		railing(fine, Vector3(side * 5.8, 50.38, HINGE.z), Vector3(side * 5.8, 50.38, 29.5), steel)
		for i in 7:
			lamp(glow, Vector3(side * 5.82, 51.4, 3.0 + i * 4.2), Vector3(0.07, 0.07, 0.35), WARM, 0.1, 5.0)
	for z: float in [WATER_RAIL, 25.0]:
		box(main, Vector3(-HIP_OUT - 0.3, GIRDER_HIGH, z - 0.85), Vector3(HIP_OUT + 0.3, GIRDER_HIGH + 2.1, z + 0.85), red)
	box(main, Vector3(-9.2, 15.6, 3.5), Vector3(9.2, 17.9, 4.9), red)
	box(main, Vector3(-9.2, 15.8, 30.2), Vector3(9.2, 17.6, 31.4), red)
	for z: float in [12.0, 19.0, GIRDER_END]:
		box(main, Vector3(-4.1, GIRDER_HIGH - 0.35, z - 0.4), Vector3(4.1, GIRDER_HIGH + 0.25, z + 0.4), red)
	# The crown, where all lines meet.
	box(main, CROWN + Vector3(-CROWN_OUT - 0.75, -0.8, -1.5), CROWN + Vector3(CROWN_OUT + 0.75, 0.9, 1.5), red)
	box(main, CROWN + Vector3(-CROWN_OUT - 1.0, 0.9, -1.8), CROWN + Vector3(CROWN_OUT + 1.0, 1.05, 1.8), cream)
	var low_tie := neck(1.0, true)[4]
	box(main, Vector3(-low_tie.x, low_tie.y - 0.55, low_tie.z - 0.5), Vector3(low_tie.x, low_tie.y + 0.55, low_tie.z + 0.5), red)
	var back_tie := neck(1.0, false)[4]
	box(main, Vector3(-back_tie.x, back_tie.y - 0.45, back_tie.z - 0.4), Vector3(back_tie.x, back_tie.y + 0.45, back_tie.z + 0.4), red)
	for side: float in [-1.0, 1.0]:
		main.column(Transform3D(Basis(Vector3.BACK, PI * 0.5), CROWN + Vector3(side * CROWN_OUT + 0.3, 1.5, 0)), 0.85, 0.85, 0.0, 0.6, 14, iron, true)  # the sheaves of the boom
		main.column(Transform3D(Basis(Vector3.BACK, -PI * 0.5), CROWN + Vector3(side * CROWN_OUT - 0.3, 1.5, 0)), 0.85, 0.85, 0.0, 0.6, 14, iron, true)
		main.rod(CROWN + Vector3(side * 2.2, 1.0, 1.3), CROWN + Vector3(side * 2.2, 4.6, 1.3), 0.08, cream, 5)
		lamp(glow, CROWN + Vector3(side * 2.2, 4.8, 1.3), Vector3(0.3, 0.36, 0.3), ALARM, -2.5, 11.0)
		railing(fine, CROWN + Vector3(-4.2, 1.05, side * 1.7), CROWN + Vector3(4.2, 1.05, side * 1.7), steel)
	_house(part)
	_stairs(part)
	_reel(part)
	# Floodlights under the girder and along the ties.
	for x: float in [-6.5, 6.5]:
		for z: float in [3.3, 5.1]:
			lamp(glow, Vector3(x, 15.45, z), Vector3(0.55, 0.12, 0.3), WHITE, 0.25, 9.0)
		lamp(glow, Vector3(x, 15.65, 30.8), Vector3(0.55, 0.12, 0.4), WHITE, 0.25, 9.0)
	return part


static func _bogies(part: Part) -> void:
	var main := part.main
	var red := paint(RED)
	var iron := paint(IRON)
	var yellow := paint(YELLOW)
	for z: float in [WATER_RAIL, LAND_RAIL]:
		box(main, Vector3(-LEG_OUT - 1.0, 2.5, z - 0.85), Vector3(LEG_OUT + 1.0, 4.3, z + 0.85), red)
		for side: float in [-1.0, 1.0]:
			var x := side * 9.4
			beam(main, [Vector3(x, 2.6, z), Vector3(x, 1.75, z)], [0.7, 1.9], [0.5], red)
			for way: float in [-1.0, 1.0]:
				var truck := x + way * 1.55
				box(main, Vector3(truck - 1.45, 0.75, z - 0.42), Vector3(truck + 1.45, 1.75, z + 0.42), iron)
				for k: float in [-1.0, -0.33, 0.33, 1.0]:
					for face: float in [0.0, PI]:
						main.column(Transform3D(Basis(Vector3.UP, face) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(truck + k, 0.5, z)), 0.32, 0.32, 0.0, 0.5, 10, iron, true)
			var end := x + side * 3.05
			main.column(Transform3D(Basis(Vector3.BACK, -side * PI * 0.5), Vector3(end, 1.15, z)), 0.28, 0.24, 0.0, 0.4, 12, yellow, true)
			for stripe in 4:
				box(main, Vector3(x - 2.9 + stripe * 1.55, 1.76, z - 0.5), Vector3(x - 2.15 + stripe * 1.55, 1.84, z + 0.5), yellow)
			lamp(part.glow, Vector3(x + side * 1.6, 4.42, z), Vector3(0.1, 0.13, 0.1), Color(1.0, 0.55, 0.06), -1.2, 3.2)


static func _house(part: Part) -> void:
	var main := part.main
	var low := HOUSE.position
	var high := HOUSE.end
	var cream := paint(CREAM)
	var red := paint(RED)
	var iron := paint(IRON)
	box(main, low - Vector3(0.3, 0.3, 0.6), Vector3(high.x + 0.3, low.y, high.z + 0.6), iron)
	box(main, low, Vector3(high.x, high.y - 0.7, high.z), cream)
	beam(main, [Vector3(0, high.y - 0.7, low.z + 7.0), Vector3(0, high.y, low.z + 7.0)], [5.45, 4.7], [7.15, 6.5], red)
	box(main, low + Vector3(-0.03, 0.0, -0.03), Vector3(high.x + 0.03, low.y + 0.9, high.z + 0.03), red, 63 - 12)
	for z: float in [33.0, 37.0, 41.0]:
		main.column(Transform3D(Basis.IDENTITY, Vector3(-2.4, high.y, z)), 0.75, 0.6, 0.0, 0.9, 10, iron, true)
		box(main, Vector3(1.2, high.y, z - 0.9), Vector3(3.2, high.y + 0.7, z + 0.9), paint(STEEL))
	for i in 5:  # a row of high windows round it
		for side: float in [-1.0, 1.0]:
			lamp(part.glow, Vector3(side * 5.3, 55.6, 32.0 + i * 2.5), Vector3(0.03, 0.28, 0.85), WARM, 0.16, 2.6)
	for x: float in [-3.3, -1.1, 1.1, 3.3]:
		lamp(part.glow, Vector3(x, 55.6, high.z), Vector3(0.75, 0.28, 0.03), WARM, 0.16, 2.6)
		lamp(part.glow, Vector3(x, 55.6, low.z), Vector3(0.75, 0.28, 0.03), WARM, 0.16, 2.6)
	railing(part.fine, Vector3(-5.5, low.y, high.z + 0.5), Vector3(5.5, low.y, high.z + 0.5), paint(STEEL))


## Flights to and fro up the seaward leg, on posts that are seen from further off than the steps.
static func _stairs(part: Part) -> void:
	var steel := paint(STEEL)
	var iron := paint(IRON)
	var x0 := 11.2
	var x1 := 12.6
	for z: float in [6.2, 12.2]:
		for x: float in [x0, x1]:
			part.main.rod(Vector3(x, 0, z), Vector3(x, 50.3, z), 0.09, steel, 4)
	var flights := 12
	var rise := 50.3 / flights
	for i in flights:
		var up := i % 2 == 0  # from the foot towards the sea
		var a := Vector3(0, i * rise, 12.0 if up else 6.4)
		var b := Vector3(0, (i + 1) * rise, 6.4 if up else 12.0)
		for x: float in [x0, x1]:
			part.main.rod(Vector3(x, a.y, a.z), Vector3(x, b.y, b.z), 0.1, steel, 4)
			part.fine.rod(Vector3(x, a.y + 1.05, a.z), Vector3(x, b.y + 1.05, b.z), 0.03, steel, 3)
		var steps := 16
		for k in steps:
			var at := a.lerp(b, (k + 0.5) / steps)
			part.fine.box(Transform3D.IDENTITY, Vector3(x0, at.y - 0.02, at.z - 0.15), Vector3(x1, at.y + 0.03, at.z + 0.15), iron, 63 - 3, 4.0)
		part.main.box(Transform3D.IDENTITY, Vector3(x0 - 0.1, b.y - 0.06, minf(b.z, b.z + (-1.0 if up else 1.0))), Vector3(x1 + 0.1, b.y, maxf(b.z, b.z + (-1.0 if up else 1.0))), iron, 63, 4.0)
		part.fine.rod(Vector3(x0 - 1.9, b.y - 0.1, 5.0), Vector3(x0, b.y - 0.1, 6.2), 0.07, steel, 4)
		lamp(part.glow, Vector3(x1 + 0.12, b.y + 2.0, b.z), Vector3(0.06, 0.12, 0.25), WARM, 0.1, 4.5)
	part.main.box(Transform3D.IDENTITY, Vector3(HIP_OUT - 1.0, 50.24, 5.3), Vector3(x1, 50.34, 7.4), iron, 63, 4.0)


## The drum for its cable, on the landward sill.
static func _reel(part: Part) -> void:
	var at := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-3.0, 6.3, LAND_RAIL + 0.9))
	part.main.column(at, 2.3, 2.3, 0.0, 0.12, 20, paint(YELLOW), true)
	part.main.column(at, 1.7, 1.7, 0.1, 0.5, 18, paint(IRON), true)
	part.main.column(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-3.0, 6.3, LAND_RAIL + 1.5)), 2.3, 2.3, 0.0, 0.12, 20, paint(YELLOW), true)
	part.main.column(at, 2.3, 2.3, 0.48, 0.6, 20, paint(YELLOW), true)
	box(part.main, Vector3(-3.4, 4.2, LAND_RAIL - 0.5), Vector3(-2.6, 6.8, LAND_RAIL + 0.9), paint(RED))
	box(part.main, Vector3(2.0, 4.3, LAND_RAIL - 0.9), Vector3(6.4, 6.9, LAND_RAIL + 1.0), paint(CREAM))  # the switch room
	lamp(part.glow, Vector3(4.2, 5.9, LAND_RAIL + 1.0), Vector3(1.2, 0.3, 0.03), WARM, 0.12, 2.0)


# --- Moving --------------------------------------------------------------------------------------------------------

## The boom, from its hinge at zero out along -z.
static func boom() -> Part:
	var part := Part.new()
	var red := paint(RED)
	var cream := paint(CREAM)
	var iron := paint(IRON)
	var steel := paint(STEEL)
	for side: float in [-1.0, 1.0]:
		var x := side * GIRDER_OUT
		var rows := [[0.0, 1.2, red], [38.0, 0.95, cream], [41.3, 0.92, red], [44.6, 0.9, cream], [BOOM, 0.85, red]]
		for i in rows.size() - 1:  # banded towards the tip, for whoever flies there
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			beam(part.main, [Vector3(x, 1.2 - a[1], -a[0]), Vector3(x, 1.2 - b[1], -b[0])], [0.55], [a[1], b[1]], a[2], i == rows.size() - 2)
		box(part.main, Vector3(x - side * 0.55 - 0.16, -0.85, -BOOM + 1.0), Vector3(x - side * 0.55 + 0.16, -0.6, 0.0), iron)
		box(part.main, Vector3(side * 4.8 - 0.55, 1.08, -BOOM), Vector3(side * 4.8 + 0.55, 1.18, -0.6), iron)
		railing(part.fine, Vector3(side * 5.3, 1.18, -BOOM), Vector3(side * 5.3, 1.18, -0.8), steel)
		for out in ANCHORS:
			beam(part.main, [Vector3(x, 1.0, -out - 1.6), Vector3(x, ANCHOR_HIGH + 0.2, -out), Vector3(x, 1.0, -out + 1.6)], [0.22], [0.3], red, false)
		for i in 11:
			lamp(part.glow, Vector3(side * 5.34, 2.25, -2.4 - i * 4.2), Vector3(0.07, 0.07, 0.35), WARM, 0.1, 5.0)
		for out: float in [15.0, 27.0, 39.0]:
			lamp(part.glow, Vector3(side * 4.9, 0.9, -out), Vector3(0.3, 0.12, 0.6), WHITE, 0.25, 9.0)
		lamp(part.glow, Vector3(side * 3.6, 2.1, -BOOM + 0.5), Vector3(0.28, 0.34, 0.28), ALARM, -2.5, 11.0)
	for i in 7:
		box(part.main, Vector3(-4.0, 0.95, -4.5 - i * 6.8 - 0.3), Vector3(4.0, 1.5, -4.5 - i * 6.8 + 0.3), red if i < 5 else cream)
	box(part.main, Vector3(-4.3, -0.5, -BOOM - 0.6), Vector3(4.3, 1.35, -BOOM), red)
	return part


## One link of a stay, a metre long towards -z, to be stretched to its length. Both sides in one.
static func link() -> MeshBatch:
	var into := MeshBatch.new()
	for side: float in [-1.0, 1.0]:
		beam(into, [Vector3(side * CROWN_OUT, 0, 0), Vector3(side * CROWN_OUT, 0, -1)], [0.13], [0.24], paint(CREAM))
	return into


## The trolley with the driver's cab under it. Zero lies between the girders, where the ropes come down.
static func trolley() -> Part:
	var part := Part.new()
	var main := part.main
	var yellow := paint(YELLOW)
	var iron := paint(IRON)
	var cream := paint(CREAM)
	for z: float in [-2.8, 2.8]:
		box(main, Vector3(-2.95, 48.65, z - 0.35), Vector3(2.95, 49.9, z + 0.35), yellow)
	for x: float in [-2.6, 2.6]:
		box(main, Vector3(x - 0.35, 48.75, -3.3), Vector3(x + 0.35, 49.8, 6.6), yellow)
		for z: float in [-2.5, 2.5]:
			main.column(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, TROLLEY_LOW + 0.95, z * 0.44)), 0.55, 0.55, -0.2, 0.2, 12, iron, true)
			main.column(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x, TROLLEY_LOW + 0.95, z * 0.44)), 0.55, 0.55, -0.2, 0.2, 12, iron, true)
	box(main, Vector3(-1.9, 48.9, -1.9), Vector3(1.9, 49.7, 1.9), iron)
	# The cab hangs out to one side of the load, glazed down to the driver's feet.
	var c := CAB
	box(main, Vector3(c.x - 1.15, c.y - 0.12, c.z + 0.25), Vector3(c.x + 1.15, c.y, c.z + 1.3), iron)  # before the seat the floor is glass
	box(main, Vector3(c.x - 1.15, c.y - 0.1, c.z - 1.55), Vector3(c.x + 1.15, c.y - 0.04, c.z - 1.5), iron)
	box(main, Vector3(c.x - 1.15, c.y + 2.3, c.z - 1.6), Vector3(c.x + 1.15, c.y + 2.65, c.z + 1.3), cream)
	box(main, Vector3(c.x - 1.15, c.y, c.z + 0.6), Vector3(c.x + 1.15, c.y + 2.3, c.z + 1.3), cream)
	for x: float in [-1.1, 1.1]:
		for z: float in [-1.45, 0.55]:
			box(main, Vector3(c.x + x - 0.045, c.y, c.z + z - 0.045), Vector3(c.x + x + 0.045, c.y + 2.3, c.z + z + 0.045), iron)
		box(main, Vector3(c.x + x - 0.04, c.y, c.z - 1.45), Vector3(c.x + x + 0.04, c.y + 0.12, c.z + 0.6), iron)
	for x: float in [-0.9, 0.9]:
		box(main, Vector3(c.x + x - 0.1, c.y + 2.6, c.z - 0.1), Vector3(c.x + x + 0.1, 48.9, c.z + 0.1), iron)
	lamp(part.glow, Vector3(c.x, c.y + 2.26, c.z - 0.4), Vector3(0.5, 0.03, 0.5), WARM, 0.15, 2.2)
	for x: float in [-2.4, 2.4]:
		lamp(part.glow, Vector3(x, 48.55, -2.8), Vector3(0.4, 0.1, 0.3), WHITE, 0.25, 9.0)
	return part


## Four falls of rope, a metre long, stretched as the load goes down.
static func ropes() -> MeshBatch:
	var into := MeshBatch.new()
	for x: float in [-2.4, 2.4]:
		for z: float in [-1.0, 1.0]:
			for side: float in [-0.06, 0.06]:
				into.rod(Vector3(x * 0.75 + side, -1, z * 0.8), Vector3(x + side, 0, z), 0.032, paint(IRON), 4)
	return into


## The frame that locks on to a container. Zero lies in the middle of the container's top.
static func spreader() -> Part:
	var part := Part.new()
	var yellow := paint(YELLOW)
	var iron := paint(IRON)
	var half := BOX * 0.5
	for z: float in [-0.95, 0.95]:
		box(part.main, Vector3(-half.x + 0.3, 0.12, z - 0.16), Vector3(half.x - 0.3, 0.5, z + 0.16), yellow)
	for x: float in [-half.x + 0.2, half.x - 0.2]:
		box(part.main, Vector3(x - 0.22, 0.05, -half.z), Vector3(x + 0.22, 0.55, half.z), yellow)
		for z: float in [-half.z + 0.1, half.z - 0.1]:
			box(part.main, Vector3(x - 0.14, -0.12, z - 0.1), Vector3(x + 0.14, 0.1, z + 0.1), iron)
			lamp(part.glow, Vector3(x, 0.62, z), Vector3(0.1, 0.06, 0.1), Color(0.4, 1.0, 0.5), 0.5, 3.0)
	box(part.main, Vector3(-2.3, 0.5, -1.05), Vector3(2.3, 0.95, 1.05), iron)
	for x: float in [-1.8, 1.8]:
		for z: float in [-0.8, 0.8]:
			part.main.column(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x + 0.12, 1.35, z)), 0.42, 0.42, 0.0, 0.24, 10, yellow, true)
			part.main.column(Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x - 0.12, 1.35, z)), 0.42, 0.42, 0.0, 0.24, 10, yellow, true)
	return part


## A forty-foot container along x, standing on y = 0.
static func container(colour: Color) -> MeshBatch:
	var into := MeshBatch.new()
	var skin := paint(colour)
	var edge := paint(colour * 0.82)
	var half := BOX * 0.5
	box(into, Vector3(-half.x + 0.05, 0.14, -half.z + 0.05), Vector3(half.x - 0.05, BOX.y - 0.02, half.z - 0.05), skin, 63 - 48)
	var folds := 44
	for side: float in [-1.0, 1.0]:
		for i in folds:
			var x0 := lerpf(-half.x + 0.16, half.x - 0.16, float(i) / folds)
			var x1 := lerpf(-half.x + 0.16, half.x - 0.16, (i + 1.0) / folds)
			var z := side * (half.z - (0.03 if i % 2 else 0.075))
			box(into, Vector3(x0, 0.16, minf(z, 0.0)), Vector3(x1, BOX.y - 0.12, maxf(z, 0.0)), skin, (16 if side > 0.0 else 32) + 3)
		for y: float in [0.0, BOX.y - 0.14]:
			box(into, Vector3(-half.x, y, side * half.z - 0.08 if side > 0.0 else -half.z), Vector3(half.x, y + 0.16, half.z if side > 0.0 else -half.z + 0.08), edge)
		for x: float in [-half.x, half.x - 0.16]:
			box(into, Vector3(x, 0, side * half.z - 0.14 if side > 0.0 else -half.z), Vector3(x + 0.16, BOX.y, half.z if side > 0.0 else -half.z + 0.14), edge)
	for z: float in [-0.75, -0.3, 0.3, 0.75]:
		into.rod(Vector3(half.x + 0.0, 0.2, z), Vector3(half.x + 0.0, 2.45, z), 0.03, paint(STEEL), 4)
	return into


## Corners that show where a container is to be taken up or set down.
static func mark() -> MeshBatch:
	var into := MeshBatch.new()
	var half := Vector2(BOX.x, BOX.z) * 0.5 + Vector2(0.28, 0.28)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			lamp(into, Vector3(x * (half.x - 0.6), 0, z * half.y), Vector3(0.6, 0.03, 0.09), Color(0.36, 0.95, 0.85), -1.6, 3.2)
			lamp(into, Vector3(x * half.x, 0, z * (half.y - 0.35)), Vector3(0.09, 0.03, 0.35), Color(0.36, 0.95, 0.85), -1.6, 3.2)
	return into


## The whole crane in a few boxes, for where it is a mark on the horizon.
static func far_frame() -> MeshBatch:
	var into := MeshBatch.new()
	var red := paint(RED)
	for side: float in [-1.0, 1.0]:
		for water: bool in [true, false]:
			var foot := leg(side, water)
			foot[0].y = 0.5
			beam(into, foot, [0.95, 0.8], [1.0, 0.95], red, false)
			beam(into, neck(side, water, 4), [0.72, 0.6, 0.5], [0.95, 0.8, 0.6, 0.45, 0.36], red, false)
		box(into, Vector3(side * GIRDER_OUT - 0.55, GIRDER_LOW, HINGE.z), Vector3(side * GIRDER_OUT + 0.55, GIRDER_HIGH, GIRDER_END), red)
		box(into, Vector3(side * 9.0 - 0.55, 15.7, 4.6), Vector3(side * 9.0 + 0.55, 17.5, 31.0), red)
		into.rod(Vector3(side * 8.0, 17.4, 30.6), Vector3(side * 7.7, 48.6, 5.4), 0.55, red, 4)
		into.rod(CROWN + Vector3(side * CROWN_OUT, -0.5, 0.6), Vector3(side * GIRDER_OUT, GIRDER_HIGH, 45.4), 0.25, paint(STEEL), 3)
	for z: float in [WATER_RAIL, LAND_RAIL]:
		box(into, Vector3(-13.0, 0.6, z - 0.7), Vector3(13.0, 4.2, z + 0.7), red)
	for z: float in [WATER_RAIL, 25.0]:
		box(into, Vector3(-HIP_OUT, GIRDER_HIGH, z - 0.85), Vector3(HIP_OUT, GIRDER_HIGH + 2.1, z + 0.85), red)
	box(into, CROWN + Vector3(-CROWN_OUT - 0.8, -0.8, -1.5), CROWN + Vector3(CROWN_OUT + 0.8, 1.0, 1.5), red)
	box(into, HOUSE.position, HOUSE.end, paint(CREAM))
	return into


static func far_boom() -> MeshBatch:
	var into := MeshBatch.new()
	for side: float in [-1.0, 1.0]:
		box(into, Vector3(side * GIRDER_OUT - 0.6, -0.9, -38.0), Vector3(side * GIRDER_OUT + 0.6, 1.2, 0), paint(RED))
		box(into, Vector3(side * GIRDER_OUT - 0.6, -0.6, -BOOM), Vector3(side * GIRDER_OUT + 0.6, 1.2, -38.0), paint(CREAM))
	return into
