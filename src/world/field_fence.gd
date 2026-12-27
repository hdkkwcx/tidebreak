class_name FieldFence
extends RefCounted
## The fence round the air base. It keeps a fixed distance from the shore, stops for the roads and the harbour, and has two
## places where somebody has been at it with a pair of cutters.

const INLAND := 20.0
const PIECE := 6.0
const HIGH := 2.5
## Directions from the middle of the island in which the wire is cut.
const HOLES: Array[Vector2] = [Vector2(-300, -1090), Vector2(430, 760)]


## [from, to, whether the wire is cut there], on the ground, in the world.
static func plan(map: SollenMap) -> Array[Array]:
	var line := PackedVector2Array()
	var half := SollenMap.HALF_SIZE
	var core := half - Vector2.ONE * SollenMap.CORNER
	var round_corners := TAU * SollenMap.CORNER
	var length := 4.0 * (core.x + core.y) + round_corners
	var count := int(length / PIECE)
	for i in count:
		var at := _on_outline(i * length / count, core)
		var out := at[1]
		var near := 260.0
		var far := -110.0
		for k in 12:  # where along this line it is INLAND metres to the sea
			var middle := (near + far) * 0.5
			if map._outer(at[0] - out * middle) > INLAND:
				near = middle
			else:
				far = middle
		line.append(at[0] - out * near)
	var pieces: Array[Array] = []
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var middle := (a + b) * 0.5
		if a.distance_to(b) < 0.4 or a.distance_to(b) > 26.0 or middle.distance_to(SollenMap.HARBOUR) < 140.0:
			continue
		var in_world := SollenMap.at(middle)
		if map.road_clearance(in_world.x, in_world.y) < 1.5:
			continue
		var wa := SollenMap.at(a)
		var wb := SollenMap.at(b)
		pieces.append([Vector3(wa.x, map.height(wa.x, wa.y), wa.y), Vector3(wb.x, map.height(wb.x, wb.y), wb.y), false])
	for hole in HOLES:
		var best := 0
		for i in pieces.size():
			if _flat(pieces[i][0]).distance_squared_to(SollenMap.at(hole)) < _flat(pieces[best][0]).distance_squared_to(SollenMap.at(hole)):
				best = i
		pieces[best][2] = true
	return pieces


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


## A point of the box with round corners, and which way is out there.
static func _on_outline(along: float, core: Vector2) -> PackedVector2Array:
	var r := SollenMap.CORNER
	var quarter := PI * 0.5 * r
	for side in 4:
		var straight := (core.y if side % 2 == 0 else core.x) * 2.0
		var turn := side * PI * 0.5
		var out := Vector2.RIGHT.rotated(turn)
		var way := out.orthogonal() * -1.0
		var wide := core.x if side % 2 == 0 else core.y
		if along < straight:
			return [out * (wide + r) + way * (along - straight * 0.5), out]
		along -= straight
		if along < quarter:
			var bent := out.rotated(along / r)
			return [out * wide + way * straight * 0.5 + bent * r, bent]
		along -= quarter
	return [Vector2(core.x + r, -core.y), Vector2.RIGHT]


static func draw(parts: CityParts, map: SollenMap, origin: Vector3) -> void:
	var steel := SiteKit.paint(Color(0.50, 0.53, 0.52))
	for piece in map.fence:
		var a: Vector3 = piece[0]
		if a.x < origin.x or a.z < origin.z or a.x >= origin.x + City.CHUNK or a.z >= origin.z + City.CHUNK:
			continue
		a -= origin
		var b: Vector3 = piece[1] - origin
		var cut: bool = piece[2]
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var out := flat.normalized().cross(Vector3.UP)
		parts.solid.rod(a - Vector3.UP * 0.4, a + Vector3.UP * HIGH, 0.045, steel, 5)
		parts.solid.rod(a + Vector3.UP * HIGH, a + Vector3.UP * (HIGH + 0.4) + out * 0.35, 0.03, steel, 4)
		for i in 3:
			var lift := Vector3.UP * (HIGH + 0.13 * i) + out * 0.12 * i
			parts.solid.rod(a + lift, b + lift, 0.012, steel, 3)
		if cut:
			for i in 7:  # what is left hangs to one side
				var y := 0.25 + i * 0.33
				parts.solid.rod(a + Vector3.UP * y, a.lerp(b, 0.22) + Vector3.UP * (y * 0.8) + out * 0.3, 0.009, steel, 3)
				parts.solid.rod(b + Vector3.UP * y, b.lerp(a, 0.2) + Vector3.UP * (y * 0.75) - out * 0.35, 0.009, steel, 3)
			continue
		for i in 7:
			var y := Vector3.UP * (0.2 + i * 0.36)
			parts.solid.rod(a + y, b + y, 0.009, steel, 3)
		var strands := maxi(int(a.distance_to(b) / 0.75), 1)
		for i in strands:
			var p := a.lerp(b, (i + 0.5) / strands)
			parts.solid.rod(p, p + Vector3.UP * HIGH, 0.008, steel, 3)
		var turn := Basis.looking_at(flat.normalized(), Vector3.UP)
		parts.boxes.append([Transform3D(turn, (a + b) * 0.5 + Vector3.UP * HIGH * 0.5), Vector3(0.1, HIGH + absf(a.y - b.y), flat.length() + 0.05), &"metal"])
