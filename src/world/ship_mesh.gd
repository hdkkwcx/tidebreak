class_name ShipMesh
extends MeshBatch
## Collects what a big ship is made of for shaders/ship.gdshader: every face has a kind, its place in metres and its share of the lamplight.
## Safe on worker threads.

enum Kind { PAINT, SHELL, DECK, CONTAINER, DOORS, PORTHOLES, WINDOWS, BALCONY, LOUNGE, TEAK, GLASS, GRAIN, SOOT, LAMP, POOL, METAL, COURT }

var flood := 0.12  ## How strongly the ship's own lamps light what is added from here on.
var extra := 0.0  ## Wear of a shell, brightness of a lounge, number of a container.


static func look(colour: Color, kind: Kind) -> Color:
	return MeshBatch.tint(colour, kind)


## Metres along and up for a face that looks this way.
static func metres(p: Vector3, normal: Vector3) -> Vector2:
	if absf(normal.y) > 0.75:
		return Vector2(p.x, p.z)
	return Vector2(p.z, p.y) if absf(normal.x) > absf(normal.z) else Vector2(p.x, p.y)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, _ua := Vector2.ZERO, _ub := Vector2.ZERO, _uc := Vector2.ZERO, _ud := Vector2.ZERO) -> void:
	var normal := (c - a).cross(d - b).normalized()
	super(a, b, c, d, colour, metres(a, normal), metres(b, normal), metres(c, normal), metres(d, normal))
	var more := Vector2(flood, extra)
	uv2s.append_array([more, more, more, more])


## As in MeshBatch, but round to the eye.
func column(xf: Transform3D, radius_low: float, radius_high: float, low: float, high: float, sides: int, colour: Color, cap := true, _base := 0.0) -> void:
	var lean := (radius_low - radius_high) / maxf(high - low, 0.001)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var da := Vector3(cos(a), 0, -sin(a))
		var db := Vector3(cos(b), 0, -sin(b))
		var na := (xf.basis * (da + Vector3.UP * lean)).normalized()
		var nb := (xf.basis * (db + Vector3.UP * lean)).normalized()
		patch([xf * (da * radius_low + Vector3.UP * low), xf * (db * radius_low + Vector3.UP * low), xf * (db * radius_high + Vector3.UP * high), xf * (da * radius_high + Vector3.UP * high)],
				[na, nb, nb, na], [Vector2(a, low), Vector2(b, low), Vector2(b, high), Vector2(a, high)], colour)
		if cap and i % 2 == 0 and radius_high > 0.01:
			var c := TAU * (i + 2) / sides
			quad(xf * Vector3(0, high, 0), xf * (da * radius_high + Vector3.UP * high), xf * (db * radius_high + Vector3.UP * high), xf * (Vector3(cos(c), 0, -sin(c)) * radius_high + Vector3.UP * high), colour)


## A face with its own normals and metres.
func patch(at: Array[Vector3], out: Array[Vector3], uv: Array[Vector2], colour: Color) -> void:
	points.append_array(at)
	normals.append_array(out)
	uvs.append_array(uv)
	colours.append_array([colour, colour, colour, colour])
	var more := Vector2(flood, extra)
	uv2s.append_array([more, more, more, more])


## A smooth skin over rows of points; the rows run anticlockwise seen from outside, from the lowest up. `looks` gives the colour between row i and i + 1.
func skin(rows: Array[PackedVector3Array], looks: Array[Color], closed := false, flip := false) -> void:
	var high := rows.size()
	var wide := rows[0].size()
	var out: Array[PackedVector3Array] = []
	for i in high:
		var line := PackedVector3Array()
		for k in wide:
			var left := rows[i][k - 1] if k > 0 else rows[i][wide - 2] if closed else rows[i][k]
			var right := rows[i][k + 1] if k < wide - 1 else rows[i][1] if closed else rows[i][k]
			var n := (right - left).cross(rows[mini(i + 1, high - 1)][k] - rows[maxi(i - 1, 0)][k])
			line.append((-n if flip else n).normalized())
		out.append(line)
	for i in high - 1:
		for k in wide - 1:
			var at: Array[Vector3] = [rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]
			var n: Array[Vector3] = [out[i][k], out[i][k + 1], out[i + 1][k + 1], out[i + 1][k]]
			if flip:
				at.reverse()
				n.reverse()
			var flat := (at[2] - at[0]).cross(at[3] - at[1]).normalized()
			if flat == Vector3.ZERO:
				continue
			var uv: Array[Vector2] = []
			for p in at:
				uv.append(metres(p, flat))
			patch(at, n, uv, looks[i])


## A wall along a line of points (x, z), anticlockwise seen from above, between two heights. Corners sharper than about 35 degrees stay sharp.
## `up` adds to the heights in the pattern, `along` is where its metres begin. Returns where they end.
func wall(line: PackedVector2Array, low: float, high: float, colour: Color, up := 0.0, along := 0.0, lean := 0.0) -> float:
	var flat: Array[Vector3] = []
	for i in line.size() - 1:
		var run := (line[i + 1] - line[i]).normalized()
		flat.append(Vector3(-run.y, 0, run.x))
	var at := along
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		if long < 0.001:
			continue
		var n0 := (flat[i] + flat[i - 1]).normalized() if i > 0 and flat[i].dot(flat[i - 1]) > 0.8 else flat[i]
		var n1 := (flat[i] + flat[i + 1]).normalized() if i < flat.size() - 1 and flat[i].dot(flat[i + 1]) > 0.8 else flat[i]
		var a := Vector3(line[i].x, low, line[i].y)
		var b := Vector3(line[i + 1].x, low, line[i + 1].y)
		var rise := Vector3.UP * (high - low)
		patch([a, b, b + rise - n1 * lean, a + rise - n0 * lean], [n0, n1, n1, n0],
				[Vector2(at, low + up), Vector2(at + long, low + up), Vector2(at + long, high + up), Vector2(at, high + up)], colour)
		at += long
	return at


## The top of a shape that is the same on both sides, from its right-hand line, bow to stern. `down` draws it from below.
func floor_of(half: PackedVector2Array, y: float, colour: Color, down := false) -> void:
	for i in half.size() - 1:
		var a := half[i]
		var b := half[i + 1]
		if absf(b.y - a.y) < 0.001:
			continue
		if down:
			quad(Vector3(-a.x, y, a.y), Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(-b.x, y, b.y), colour)
		else:
			quad(Vector3(-b.x, y, b.y), Vector3(b.x, y, b.y), Vector3(a.x, y, a.y), Vector3(-a.x, y, a.y), colour)


func lamp(at: Vector3, half: Vector3, colour: Color, day: float, dark: float) -> void:
	var was := Vector2(flood, extra)
	flood = day
	extra = dark
	box(Transform3D(Basis.IDENTITY, at), -half, half, look(colour, Kind.LAMP))
	flood = was.x
	extra = was.y


## A pipe or wire through several points.
func pipe(line: PackedVector3Array, radius: float, colour: Color, sides := 6) -> void:
	for i in line.size() - 1:
		rod(line[i], line[i + 1], radius, colour, sides)


## A railing along a line, for shaders/ship_rail.gdshader.
func rail(line: PackedVector3Array, colour: Color, high := 1.1) -> void:
	var along := 0.0
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		if long < 0.01:
			continue
		var a := line[i]
		var b := line[i + 1]
		var n := (b - a).cross(Vector3.UP).normalized()
		patch([a, b, b + Vector3.UP * high, a + Vector3.UP * high], [n, n, n, n], [Vector2(along, 0), Vector2(along + long, 0), Vector2(along + long, 1.1), Vector2(along, 1.1)], colour)
		along += long

