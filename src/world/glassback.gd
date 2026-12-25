class_name Glassback
extends RefCounted
## The black mountains behind the capital: the lake, the dam that holds it, and the works at its foot.

const WATER := 69.0
const CREST := 72.0
const A := Vector2(540, -927)  # where the dam meets the rock, in Skelmar's metres
const B := Vector2(850, -893)
const BULGE := 26.0  # how far it leans into the lake
const HALF := 3.2  # of the crest
const BATTER := 0.42  # metres out for every metre down
const LAKE := Rect2(545, -1075, 300, 205)
const STEPS := 40
const FLOOR := 36.0  # of the gorge

static var _face := MeshBatch.tint(Color(0.47, 0.47, 0.44), 11)
static var _trim := MeshBatch.tint(Color(0.40, 0.41, 0.40), 11)


## A point of the arch in plan, t from 0 to 1, and out: metres downstream.
static func arch(t: float, out := 0.0) -> Vector2:
	var run := B - A
	var up := Vector2(run.y, -run.x).normalized()  # into the lake
	var along := A + run * t + up * BULGE * 4.0 * t * (1.0 - t)
	var slope := run + up * BULGE * 4.0 * (1.0 - 2.0 * t)
	return along + Vector2(-slope.y, slope.x).normalized() * out


## Whether p, in Skelmar's metres, lies on the lake's side of the dam.
static func _behind(p: Vector2) -> bool:
	var run := B - A
	var t := clampf((p - A).dot(run) / run.length_squared(), 0.0, 1.0)
	return (p - arch(t)).dot(Vector2(run.y, -run.x)) > 0.0


## The ground below the dam: a gorge that opens towards the road.
static func gorge(p: Vector2, land: float) -> float:
	if p.x < 480.0 or p.x > 900.0 or p.y < -970.0 or p.y > -780.0:
		return land
	var run := B - A
	var t := clampf((p - A).dot(run) / run.length_squared(), 0.0, 1.0)
	var out := (p - arch(t)).dot(Vector2(-run.y, run.x).normalized())
	var side := absf(t - 0.5) * 2.0
	land = lerpf(land, minf(land, FLOOR + 40.0 * pow(side, 2.4)), smoothstep(-2.0, 7.0, out))
	# A level landing where the road reaches the crest.
	var on := Geometry2D.get_closest_point_to_segment(p, B + Vector2(9, 1), B + Vector2(40, -6))
	land = lerpf(land, CREST - 0.5, smoothstep(30.0, 14.0, p.distance_to(on)))
	# And a shoulder of rock at the other end.
	on = Geometry2D.get_closest_point_to_segment(p, A + Vector2(-8, 4), A + Vector2(-8, -45))
	land = maxf(land, lerpf(FLOOR, CREST + 4.0, smoothstep(42.0, 14.0, p.distance_to(on))))
	if absf(out) < HALF + 4.0 and p.x < B.x + 1.0:
		land = minf(land, CREST - 0.9)  # no hillside on the crest
	return land


## The road to the dam is carried up to the crest where the land lies lower.
static func road_level(p: Vector2) -> float:
	return CREST if p.distance_to(B + Vector2(8, 1)) < 26.0 else -1.0


## The surface of the lake at a place in the world, or NAN where there is none. The ground has to be asked for separately.
static func water_at(x: float, z: float) -> float:
	if x < 4500.0 or z > -900.0:
		return NAN
	var p := SkelmarMap.local(x, z)
	return WATER if LAKE.has_point(p) and _behind(p) else NAN


static func reserve(map: SkelmarMap) -> void:
	for i in STEPS:
		var a := SkelmarMap.at(arch(float(i) / STEPS, 6.0))
		var b := SkelmarMap.at(arch((i + 1.0) / STEPS, 6.0))
		map.reserve(a, b, 14.0)
	map.reserve(SkelmarMap.at(arch(0.5, 14.0)), SkelmarMap.at(arch(0.5, 58.0)), 42.0)


static func draw(parts: CityParts, map: SkelmarMap, chunk: City.Chunk) -> void:
	var works := SkelmarMap.at(arch(0.5, 40.0))
	if map.chunk_of(Vector3(works.x, 0, works.y)) == chunk.key:
		_works(parts, map)
	for i in STEPS:
		var t := (i + 0.5) / STEPS
		var middle := SkelmarMap.at(arch(t))
		if map.chunk_of(Vector3(middle.x, 0, middle.y)) == chunk.key:
			_slice(parts, map, i)


## At the foot of the dam: the pool that takes the spill, and the turbine hall beside it.
static func _works(parts: CityParts, map: SkelmarMap) -> void:
	var middle := SkelmarMap.at(arch(0.5, 40.0))
	var run := B - A
	var xf := Transform3D(Basis(Vector3.UP, -atan2(run.y, run.x)), Vector3(middle.x, map.height(middle.x, middle.y), middle.y) - parts.origin)  # +Z downstream
	var put := func(low: Vector3, high: Vector3, colour: Color, sides := 63) -> void:
		parts.solid.box(xf, low, high, colour, sides, 3.0)
		parts.boxes.append([xf * Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low, &"stone"])
	var lit := Vector2(3, 1)
	put.call(Vector3(-18, -5, -24), Vector3(-17, 2.2, 14), _face)
	put.call(Vector3(17, -5, -24), Vector3(18, 2.2, 14), _face)
	put.call(Vector3(-18, -5, 13), Vector3(18, 1.2, 14), _face)
	parts.solid.box(xf, Vector3(-17, 0.2, -24), Vector3(17, 0.7, 13), MeshBatch.tint(Color(0.42, 0.62, 0.62), 11), 63, 3.0)
	for i in 9:  # where the water comes down it is white
		var x := -14.0 + i * 3.4
		parts.solid.box(xf, Vector3(x, 0.6, -24), Vector3(x + 2.6, 0.78, -13.0 + 3.0 * sin(i * 2.3)), MeshBatch.tint(Color(0.88, 0.93, 0.94), 11), 63, 3.0)
	put.call(Vector3(22, -5, -14), Vector3(38, 8.5, 12), _face)
	put.call(Vector3(21.6, 8.5, -14.4), Vector3(38.4, 9.2, 12.4), _trim)
	for i in 6:
		var z := -11.6 + i * 4.0
		parts.light(xf, Vector3(21.9, 3.2, z), Vector3(22.02, 7.2, z + 2.2), Color(1.0, 0.86, 0.60), 0.2, 1.7)
	var facing := xf * Transform3D(Basis.IDENTITY, Vector3(30, 7.0, 12.08))
	parts.words.append(["GLASSBACK POWER", facing, 0.8, Color(0.14, 0.20, 0.22), 0.8, &"strong"])
	parts.solid.box(xf, Vector3(28.2, 0, 12.0), Vector3(31.8, 4.0, 12.06), MeshBatch.tint(Color(0.16, 0.30, 0.32), 8), 63, 3.0)
	for k in 2:  # pipes from the foot of the dam
		var x := 26.0 + k * 7.0
		parts.solid.rod(xf * Vector3(x, 9.0, -34), xf * Vector3(x, 2.4, -13.5), 1.1, MeshBatch.tint(Color(0.34, 0.44, 0.42), 8), 12)


## Eight metres of dam, from rock to crest.
static func _slice(parts: CityParts, map: SkelmarMap, i: int) -> void:
	var made := MeshBatch.new()
	var at := func(t: float, out: float, y: float) -> Vector3:
		var p := SkelmarMap.at(arch(t, out))
		return Vector3(p.x, y, p.y) - parts.origin
	var ta := float(i) / STEPS
	var tb := (i + 1.0) / STEPS
	var foot := func(t: float) -> float:  # where the sloping face meets the ground
		var y := CREST
		while y > 20.0:
			var p := SkelmarMap.at(arch(t, HALF + (CREST - y) * BATTER))
			if map.height(p.x, p.y) > y:
				break
			y -= 1.0
		return y - 3.0
	var low_a: float = foot.call(ta)
	var low_b: float = foot.call(tb)
	var lit := Vector2(3, 1)
	var spill := i >= 18 and i <= 21
	var top := CREST if not spill else WATER + 0.5
	var levels := 5
	for k in levels:  # downstream, in bands so that the rain can streak it
		var ya0 := lerpf(low_a, top, float(k) / levels)
		var ya1 := lerpf(low_a, top, (k + 1.0) / levels)
		var yb0 := lerpf(low_b, top, float(k) / levels)
		var yb1 := lerpf(low_b, top, (k + 1.0) / levels)
		made.quad(at.call(ta, HALF + (CREST - ya0) * BATTER, ya0), at.call(tb, HALF + (CREST - yb0) * BATTER, yb0), at.call(tb, HALF + (CREST - yb1) * BATTER, yb1), at.call(ta, HALF + (CREST - ya1) * BATTER, ya1), _face, lit, lit, lit, lit)
	made.quad(at.call(tb, -HALF, 55.0), at.call(ta, -HALF, 55.0), at.call(ta, -HALF, top), at.call(tb, -HALF, top), _face, lit, lit, lit, lit)
	made.quad(at.call(ta, HALF, top), at.call(tb, HALF, top), at.call(tb, -HALF, top), at.call(ta, -HALF, top), _trim, lit, lit, lit, lit)
	if spill:
		_spill(parts, made, at, i, ta, tb)
	for side: float in [-1.0, 1.0]:  # parapets
		var outer := side * HALF
		var inner := side * (HALF - 0.35)
		var y0 := CREST - (0.9 if spill else 0.0)
		var p: Array[Vector3] = [at.call(ta, outer, y0), at.call(tb, outer, y0), at.call(tb, outer, CREST + 1.05), at.call(ta, outer, CREST + 1.05)]
		var q: Array[Vector3] = [at.call(tb, inner, y0), at.call(ta, inner, y0), at.call(ta, inner, CREST + 1.05), at.call(tb, inner, CREST + 1.05)]
		var cap: Array[Vector3] = [p[3], p[2], q[3], q[2]]
		if side < 0.0:
			p.reverse()
			q.reverse()
			cap.reverse()
		for face: Array[Vector3] in [p, q, cap]:
			made.quad(face[0], face[1], face[2], face[3], _trim, lit, lit, lit, lit)
	if i % 5 == 2:
		var lamp := SkelmarMap.at(arch((ta + tb) * 0.5, HALF - 0.7))
		var look := SkelmarMap.at(arch((ta + tb) * 0.5, 0.0)) - lamp
		var post := Transform3D(Basis.looking_at(Vector3(look.x, 0, look.y)), Vector3(lamp.x, CREST, lamp.y))
		parts.lamps.append(post)
		parts.place(&"lamp", post)
	if i == 0:  # the far end is closed: behind it is only rock
		var end: Array[Vector3] = [at.call(0.004, HALF, CREST), at.call(0.004, -HALF, CREST), at.call(0.004, -HALF, CREST + 1.05), at.call(0.004, HALF, CREST + 1.05)]
		made.quad(end[0], end[1], end[2], end[3], _trim, lit, lit, lit, lit)
		made.quad(end[1], end[0], end[3], end[2], _trim, lit, lit, lit, lit)
	if i == STEPS - 1:  # and the near one runs on to the road
		var from: Vector3 = at.call(1.0, 0.0, CREST)
		var on: Vector3 = at.call(1.0 + 1.0 / STEPS, 0.0, CREST)
		var xf := Transform3D(Basis.looking_at(on - from), from)
		parts.solid.box(xf, Vector3(-HALF, -2.0, -9.5), Vector3(HALF, 0.02, 0.3), _trim, 63, 3.0)
		parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(0, -0.99, -4.6)), Vector3(HALF * 2.0, 2.02, 9.8), &"stone"])
	if i == 12 or i == 27:
		_tower(parts, made, at, (ta + tb) * 0.5)
	parts.solid.merge(made)
	parts.faces.append_array(made.faces())


## Openings under the crest, and white water down the face.
static func _spill(parts: CityParts, made: MeshBatch, at: Callable, i: int, ta: float, tb: float) -> void:
	var lit := Vector2(3, 1)
	var y := CREST - 0.9
	made.quad(at.call(ta, HALF, CREST), at.call(tb, HALF, CREST), at.call(tb, -HALF, CREST), at.call(ta, -HALF, CREST), _trim, lit, lit, lit, lit)
	made.quad(at.call(tb, HALF, y), at.call(ta, HALF, y), at.call(ta, -HALF, y), at.call(tb, -HALF, y), _trim, lit, lit, lit, lit)
	var pier := lerpf(ta, tb, 0.08)
	made.quad(at.call(ta, HALF + 0.6, WATER - 2.0), at.call(pier, HALF + 0.6, WATER - 2.0), at.call(pier, HALF + 0.6, CREST), at.call(ta, HALF + 0.6, CREST), _face, lit, lit, lit, lit)
	made.quad(at.call(pier, HALF + 0.6, WATER - 2.0), at.call(pier, -HALF, WATER - 2.0), at.call(pier, -HALF, CREST), at.call(pier, HALF + 0.6, CREST), _face, lit, lit, lit, lit)
	made.quad(at.call(ta, -HALF, WATER - 2.0), at.call(ta, HALF + 0.6, WATER - 2.0), at.call(ta, HALF + 0.6, CREST), at.call(ta, -HALF, CREST), _face, lit, lit, lit, lit)
	if i % 2 == 0:
		return
	var white := MeshBatch.tint(Color(0.90, 0.94, 0.95), 11)
	for k in 9:
		var y0 := WATER + 0.55 - k * 4.4
		var y1 := y0 - 4.4
		var out := 0.12 + k * 0.05
		parts.solid.quad(at.call(pier, HALF + (CREST - y1) * BATTER + out + 0.05, y1), at.call(tb, HALF + (CREST - y1) * BATTER + out + 0.05, y1), at.call(tb, HALF + (CREST - y0) * BATTER + out, y0), at.call(pier, HALF + (CREST - y0) * BATTER + out, y0), white, lit, lit, lit, lit)


## A round house for the valves, half out over the lake.
static func _tower(parts: CityParts, made: MeshBatch, at: Callable, t: float) -> void:
	var foot: Vector3 = at.call(t, -HALF - 1.6, 0.0)
	var xf := Transform3D(Basis.IDENTITY, foot)
	made.column(xf, 3.0, 3.0, 55.0, CREST + 4.2, 16, _face, true)
	made.column(xf, 3.5, 0.4, CREST + 4.2, CREST + 6.4, 16, MeshBatch.tint(Color(0.40, 0.45, 0.46), 7), true)
	for k in 5:
		var a := TAU * k / 5.0
		parts.light(xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO), Vector3(-0.4, CREST + 2.0, 2.92), Vector3(0.4, CREST + 3.2, 3.02), Color(1.0, 0.84, 0.58), 0.25, 1.8)


## The surface of the lake, for one mesh in the world.
static func surface() -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var wide := 24
	var deep := 14
	for z in deep + 1:
		for x in wide + 1:
			var t := float(x) / wide
			var near := arch(t, -HALF + 0.2)
			var far := Vector2(lerpf(LAKE.position.x, LAKE.end.x, t), LAKE.position.y)
			var p := SkelmarMap.at(near.lerp(far, float(z) / deep))
			points.append(Vector3(p.x, WATER, p.y))
			normals.append(Vector3.UP)
	for z in deep:
		for x in wide:
			var i := z * (wide + 1) + x
			indices.append_array([i, i + wide + 1, i + 1, i + 1, i + wide + 1, i + wide + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
