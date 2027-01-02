class_name TarrowQuays
extends RefCounted
## The edges of Tarrowmouth: quay walls with their aprons, fenders, rungs and bollards, and the boulders against the open sea.
## Drawn chunk by chunk on a worker thread, in pieces of PIECE metres, each by the chunk its middle lies in.

const PIECE := 16.0
const SLAB := 8.0
const TOP := 0.06  # of the paving, over Tarrow.LEVEL
const DEEP := 9.0  # metres the wall goes down
## How far the concrete reaches back from each edge; what is not listed has NARROW.
const APRONS := {&"containers": 50.0, &"fuel": 30.0, &"grain": 19.0, &"repairs": 19.0, &"fish": 26.0, &"first_head": 40.0, &"liners": 26.0, &"prospect": 34.0}
const NARROW := 5.0
const YELLOW := Color(0.84, 0.64, 0.14)
const CONCRETE := Color(0.37, 0.37, 0.355)
const BASALT := Color(0.26, 0.26, 0.27)


static func draw(parts: CityParts, map: SkelmarMap, chunk: City.Chunk) -> void:
	var low := SkelmarMap.local(chunk.origin.x, chunk.origin.z)
	if low.x > -600.0 or low.y + City.CHUNK < 780.0:
		return
	for name: StringName in Tarrow.QUAYS:
		_quay(parts, map, chunk, name)
	for i in Tarrow.SEAWALLS.size():
		_rocks(parts, map, chunk, i)


static func _quay(parts: CityParts, map: SkelmarMap, chunk: City.Chunk, name: StringName) -> void:
	var length := Tarrow.quay_length(name)
	var deep: float = APRONS.get(name, NARROW)
	var wall := SiteKit.paint(Color(0.47, 0.47, 0.45), 16)
	var coping := SiteKit.paint(Color(0.70, 0.69, 0.65))
	var iron := SiteKit.paint(SiteKit.DARK)
	var rubber := SiteKit.paint(Color(0.05, 0.05, 0.05))
	var count := roundi(length / PIECE)
	var piece := length / count
	for i in count:
		var at := Tarrow.quay(name, (i + 0.5) * piece)
		if map.chunk_of(at.origin) != chunk.key:
			continue
		var xf := Transform3D(at.basis, at.origin - parts.origin)
		# The last piece at either end reaches round the corner, as far as the wall stands out.
		var a := -piece * 0.5 - (Tarrow.FACE if i == 0 or i == count - 1 else 0.0)
		var b := piece * 0.5 + (Tarrow.FACE if i == 0 or i == count - 1 else 0.0)
		parts.solid.box(xf, Vector3(a, -DEEP, -Tarrow.FACE), Vector3(b, 0.0, 0.0), wall, 32 + 1 + 2, 9.0)
		parts.solid.box(xf, Vector3(a, -0.35, -Tarrow.FACE - 0.08), Vector3(b, 0.2, -Tarrow.FACE + 0.75), coping)
		parts.solid.box(xf, Vector3(a, TOP, -0.9), Vector3(b, TOP + 0.012, -0.72), SiteKit.paint(YELLOW), 4)
		_slabs(parts, xf, a, b, deep, hash([name, i]))
		parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, TOP - DEEP * 0.5, (deep - Tarrow.FACE) * 0.5)), Vector3(b - a, DEEP, deep + Tarrow.FACE), &"stone"])
		parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, 0.1, -Tarrow.FACE + 0.33)), Vector3(b - a, 0.2, 0.83), &"stone"])
		for x: float in [-piece * 0.25, piece * 0.25]:
			parts.solid.box(xf, Vector3(x - 0.55, -4.6, -Tarrow.FACE - 0.5), Vector3(x + 0.55, -0.7, -Tarrow.FACE), rubber)
			parts.solid.box(xf, Vector3(x - 0.75, -3.9, -Tarrow.FACE - 0.62), Vector3(x + 0.75, -1.2, -Tarrow.FACE - 0.5), iron)
		_bollard(parts, xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.2, -Tarrow.FACE + 0.35)), iron)
		if i % 3 == 1:
			_rungs(parts, xf, piece * 0.5, iron)


static func _slabs(parts: CityParts, xf: Transform3D, a: float, b: float, deep: float, seed: int) -> void:
	var rows := maxi(roundi(deep / SLAB), 1)
	for k in 2:
		for row in rows:
			var tone := 0.93 + 0.13 * fposmod(sin(seed % 9973 + k * 7.3 + row * 3.1) * 437.5, 1.0)
			var x0 := lerpf(a, b, k * 0.5)
			var z0 := lerpf(-Tarrow.FACE + 0.7, deep, float(row) / rows)
			parts.solid.box(xf, Vector3(x0 + 0.025, -0.3, z0 + 0.025), Vector3(lerpf(a, b, (k + 1) * 0.5) - 0.025, TOP, lerpf(-Tarrow.FACE + 0.7, deep, (row + 1.0) / rows) - 0.025),
				SiteKit.paint(CONCRETE * tone), 4, 3.0)


static func _bollard(parts: CityParts, xf: Transform3D, iron: Color) -> void:
	parts.solid.column(xf, 0.34, 0.26, 0.0, 0.45, 10, iron, true)
	parts.solid.column(xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0)), 0.42, 0.34, 0.0, 0.2, 10, iron, true)
	parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), Vector3(0.7, 0.65, 0.7), &"metal"])


## By these whoever swims or stands in a boat gets up: see is_climbable().
static func _rungs(parts: CityParts, xf: Transform3D, x: float, iron: Color) -> void:
	for side: float in [-0.25, 0.25]:
		parts.solid.rod(xf * Vector3(x + side, -5.2, -Tarrow.FACE - 0.18), xf * Vector3(x + side, 0.25, -Tarrow.FACE - 0.18), 0.03, iron, 4)
	for k in 16:
		parts.solid.rod(xf * Vector3(x - 0.25, -0.1 - k * 0.33, -Tarrow.FACE - 0.18), xf * Vector3(x + 0.25, -0.1 - k * 0.33, -Tarrow.FACE - 0.18), 0.02, iron, 3)


## Whether a place on the water lies close before one of the quays.
static func is_climbable(at: Vector3) -> bool:
	var p := SkelmarMap.local(at.x, at.z)
	if not Tarrow.is_near(p):
		return false
	for name: StringName in Tarrow.QUAYS:
		if Geometry2D.get_closest_point_to_segment(p, Tarrow.QUAYS[name][0], Tarrow.QUAYS[name][1]).distance_to(p) < Tarrow.FACE + 3.2:
			return true
	return false


## Boulders down the slope, and a wall on top of it against the spray.
static func _rocks(parts: CityParts, map: SkelmarMap, chunk: City.Chunk, number: int) -> void:
	var from: Vector2 = Tarrow.SEAWALLS[number][0]
	var to: Vector2 = Tarrow.SEAWALLS[number][1]
	var along := (to - from).normalized()
	var out := Vector2(-along.y, along.x)
	if Tarrow.off((from + to) * 0.5 + out * 2.0) < 0.0:
		out = -out
	var count := roundi(from.distance_to(to) / PIECE)
	var random := RandomNumberGenerator.new()
	for i in count:
		var middle := SkelmarMap.at(from.lerp(to, (i + 0.5) / count))
		if map.chunk_of(Vector3(middle.x, 0, middle.y)) != chunk.key:
			continue
		random.seed = hash([number, i, "rocks"])
		var xf := Transform3D(Basis.looking_at(Vector3(out.x, 0, out.y), Vector3.UP), Vector3(middle.x, Tarrow.LEVEL, middle.y) - parts.origin)
		var half := PIECE * 0.5 + 0.02
		parts.solid.box(xf, Vector3(-half, -1.5, 0.3), Vector3(half, 1.15, 1.0), SiteKit.paint(Color(0.60, 0.60, 0.57)), 63 - 8, 3.0)
		parts.solid.box(xf, Vector3(-half, -1.5, 1.0), Vector3(half, 0.3, 1.6), SiteKit.paint(Color(0.60, 0.60, 0.57)), 4 + 16, 3.0)
		parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0.65)), Vector3(half * 2.0, 2.7, 0.7), &"stone"])
		for row in 5:
			for k in 6:
				var size := random.randf_range(0.9, 1.75)
				var z := -1.0 - row * 1.55 - random.randf() * 0.9
				var turn := Basis.from_euler(Vector3(random.randf() * TAU, random.randf() * TAU, random.randf() * TAU))
				var rock := xf * Transform3D(turn, Vector3(-PIECE * 0.5 + (k + random.randf()) * PIECE / 6.0, z * Tarrow.ROCKS + 0.1, z))
				parts.solid.box(rock, -Vector3(size, size * 0.7, size * 0.85), Vector3(size, size * 0.7, size * 0.85), SiteKit.paint(BASALT * random.randf_range(0.75, 1.25)))
