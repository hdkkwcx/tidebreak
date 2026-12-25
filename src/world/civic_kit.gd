class_name CivicKit
extends SiteKit
## What the public buildings are made of besides boxes: walls of window bays, arcades, columns, domes, slate roofs, stairs,
## paths that follow the ground, hedges, statues. Same space as SiteKit.

const PALE_STONE := Color(0.93, 0.84, 0.69)
const TRIM_STONE := Color(0.94, 0.88, 0.77)
const SLATE := Color(0.62, 0.70, 0.78)  # on layer 7
const LEAD := Color(0.42, 0.50, 0.50)
const BRONZE := Color(0.25, 0.30, 0.24)
const GOLD := Color(0.80, 0.62, 0.26)
const GRAVEL := Color(1.25, 1.18, 1.04)  # on layer 12
const FLAGS := Color(1.5, 1.42, 1.3)  # on layer 13
const PLAIN := Vector2(20, 1)  # height and shade for faces that rain does not streak

## Colours of the walls that facade() raises: wall, trim, frames, metal.
var paints: Array[Color] = [paint(PALE_STONE), paint(TRIM_STONE), paint(Color(0.16, 0.22, 0.24)), paint(DARK)]
var lining: MeshBatch  # set while something is built indoors


func _init(from: SiteKit) -> void:
	super(from.parts, from.site)


func wall_paint(wall_colour: Color, layer := 11, trim := TRIM_STONE, frames := Color(0.16, 0.22, 0.24), metal := DARK) -> void:
	paints = [paint(wall_colour, layer), paint(trim), paint(frames), paint(metal)]


# --- Indoors or out: the same calls, another batch ----------------------------------------------------------------

func indoors() -> void:
	if lining == null:
		lining = MeshBatch.new()
	_inside = true


func outdoors() -> void:
	_inside = false


var _inside := false


func _batch() -> MeshBatch:
	return lining if _inside else parts.solid


func _space() -> Transform3D:
	return Transform3D.IDENTITY if _inside else xf


func box(low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	_batch().box(_space(), low, high, paint(colour, layer), faces, 3.0)


func rod(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 5) -> void:
	_batch().rod(_space() * from, _space() * to, radius, paint(colour), sides)


func column(at: Vector3, low_radius: float, high_radius: float, tall: float, colour: Color, sides := 10, layer := 11, solid := true) -> void:
	_batch().column(_space() * Transform3D(Basis.IDENTITY, at), low_radius, high_radius, 0.0, tall, sides, paint(colour, layer), true, 3.0)
	if solid:
		var r := maxf(low_radius, high_radius) * 0.9
		wall(at - Vector3(r, 0, r), at + Vector3(r, tall, r))


## Corners run anticlockwise as seen from the front.
func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, layer := 11) -> void:
	var s := _space()
	_batch().quad(s * a, s * b, s * c, s * d, paint(colour, layer), PLAIN, PLAIN, PLAIN, PLAIN)


## A box in a space of its own.
func tilted(at: Transform3D, low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	_batch().box(_space() * at, low, high, paint(colour, layer), faces, 3.0)


## The space of something on a wall: x to the right as one looks at it, y up, z out of the wall.
static func on_wall(at: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), at)


static func turned(at: Vector3, degrees: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)


# --- Walls --------------------------------------------------------------------------------------------------------

## Window bays from the left to the right as one looks at the wall from outside. Names are those of FacadeKit; they repeat.
func facade(from: Vector3, to: Vector3, floors: int, rise: float, bay: float, choices: Array, use := 0.33) -> void:
	var right := (to - from).normalized()
	var length := from.distance_to(to)
	var count := maxi(roundi(length / bay), 1)
	var wide := length / count
	var turn := xf.basis * Basis(right, Vector3.UP, right.cross(Vector3.UP))
	var scaled := Basis(turn.x * (wide / 3.0), turn.y * (rise / FacadeKit.H), turn.z)
	for level in floors:
		for i in count:
			var at := Transform3D(scaled, xf * (from + right * wide * (i + 0.5) + Vector3.UP * rise * level))
			var slots: Array = Building.kit.bays[choices[i % choices.size()]]
			for slot in 4:
				parts.solid.stamp(slots[slot], at, turn, paints[slot], Vector2(3.0 if from.y > 1.0 else 0.0, 0))
			if not (slots[FacadeKit.Slot.GLASS] as MeshBatch).is_empty():
				parts.glass.stamp(slots[FacadeKit.Slot.GLASS], at, turn, Color(random.randf(), random.randf(), random.randf(), use), Vector2.ZERO)


## A window set on a wall that is already there: facade() would sink its glass behind such a wall. at is the middle of the sill.
func window_on(at: Vector3, out: Vector3, wide: float, high: float, use := 0.33) -> void:
	pane(at + Vector3.UP * high * 0.5 + out * 0.025, wide, high, out, use)
	var here := on_wall(at, out)
	for x: float in [-wide * 0.5 - 0.16, wide * 0.5]:
		tilted(here, Vector3(x, 0, 0), Vector3(x + 0.16, high, 0.12), TRIM_STONE)
	tilted(here, Vector3(-wide * 0.5 - 0.2, high, 0), Vector3(wide * 0.5 + 0.2, high + 0.2, 0.16), TRIM_STONE)
	tilted(here, Vector3(-wide * 0.5 - 0.24, -0.14, 0), Vector3(wide * 0.5 + 0.24, 0, 0.2), TRIM_STONE)
	var bars := maxi(roundi(wide / 0.7), 2)
	for i in bars + 1:
		var x := -wide * 0.5 + wide * i / bars
		tilted(here, Vector3(x - 0.03, 0, 0.02), Vector3(x + 0.03, high, 0.07), DARK)
	var rows := maxi(roundi(high / 0.9), 2)
	for i in rows + 1:
		var y := high * i / rows
		tilted(here, Vector3(-wide * 0.5, y - 0.03, 0.02), Vector3(wide * 0.5, y + 0.03, 0.065), DARK)


## A block with windows on all four sides, solid right through. Sides that are left empty stay blank.
func mass(low: Vector3, high: Vector3, floors: int, bay: float, front: Array, sides: Array, back: Array, use := 0.33) -> void:
	var rise := (high.y - low.y) / floors
	var y := low.y
	for run: Array in [[Vector3(high.x, y, low.z), Vector3(low.x, y, low.z), front], [Vector3(low.x, y, high.z), Vector3(high.x, y, high.z), back],
			[Vector3(high.x, y, high.z), Vector3(high.x, y, low.z), sides], [Vector3(low.x, y, low.z), Vector3(low.x, y, high.z), sides]]:
		if not (run[2] as Array).is_empty():
			facade(run[0], run[1], floors, rise, bay, run[2], use)
	wall(low, high)


## A straight wall along x or z that stands `thick` toward +z or +x. Gaps are [from, to, sill, head], metres along it and up.
func wall_run(from: Vector3, to: Vector3, thick: float, tall: float, gaps: Array, colour: Color, layer := 11, solid := true) -> void:
	var length := from.distance_to(to)
	var way := (to - from) / length
	var side := Vector3(0, 0, thick) if absf(way.x) > 0.5 else Vector3(thick, 0, 0)
	var put := func(a: float, b: float, y0: float, y1: float) -> void:
		if b - a < 0.01 or y1 - y0 < 0.01:
			return
		var p := from + way * a + Vector3.UP * y0
		var q := from + way * b + Vector3.UP * y1 + side
		box(p.min(q), p.max(q), colour, layer)
		if solid:
			wall(p.min(q), p.max(q))
	var at := 0.0
	for gap: Array in gaps:
		put.call(at, gap[0], 0.0, tall)
		put.call(gap[0], gap[1], 0.0, gap[2])
		put.call(gap[0], gap[1], gap[3], tall)
		at = gap[1]
	put.call(at, length, 0.0, tall)


## Clear glass with a real room behind it, in a frame of so many lights.
func glazing(from: Vector3, to: Vector3, tall: float, lights: int, rows: int, frame := Color(0.14, 0.18, 0.19), solid := true) -> void:
	parts.clear.quad(xf * from, xf * to, xf * (to + Vector3.UP * tall), xf * (from + Vector3.UP * tall), Color.WHITE)
	var way := (to - from).normalized() * 0.035
	var side := way.cross(Vector3.UP)
	for i in lights + 1:
		var p := from.lerp(to, float(i) / lights)
		var a := p - way - side
		var b := p + way + side + Vector3.UP * tall
		box(a.min(b), a.max(b), frame)
	for i in rows + 1:
		var y := Vector3.UP * tall * i / rows
		var a := from - side + y - Vector3.UP * 0.035
		var b := to + side + y + Vector3.UP * 0.035
		box(a.min(b), a.max(b), frame)
	if solid:
		var a := from - side
		var b := to + side + Vector3.UP * tall
		wall(a.min(b), a.max(b))


## A flat band round a block, standing out from it: a cornice, or the slab a roof lies on.
func slab(x0: float, x1: float, z0: float, z1: float, y: float, high: float, out: float, colour := TRIM_STONE, layer := 11) -> void:
	box(Vector3(x0 - out, y, z0 - out), Vector3(x1 + out, y + high, z1 + out), colour, layer)


## A classical column with foot and capital.
func pillar(at: Vector3, radius: float, tall: float, colour := TRIM_STONE, sides := 14) -> void:
	box(at + Vector3(-radius * 1.35, 0, -radius * 1.35), at + Vector3(radius * 1.35, 0.18, radius * 1.35), colour)
	column(at + Vector3.UP * 0.18, radius * 1.2, radius * 1.08, 0.16, colour, sides, 11, false)
	column(at + Vector3.UP * 0.34, radius, radius * 0.86, tall - 0.8, colour, sides)
	column(at + Vector3.UP * (tall - 0.46), radius * 0.9, radius * 1.25, 0.24, colour, sides, 11, false)
	box(at + Vector3(-radius * 1.35, tall - 0.22, -radius * 1.35), at + Vector3(radius * 1.35, tall, radius * 1.35), colour)


## Round arches on piers, from the left to the right as seen from outside, `deep` metres through. top is the height of the wall over them.
func arcade(from: Vector3, to: Vector3, count: int, pier: float, spring: float, top: float, deep: float, colour := PALE_STONE, layer := 11) -> void:
	var length := from.distance_to(to)
	var way := (to - from) / length
	var back := -way.cross(Vector3.UP) * deep
	var bay := (length - pier) / count
	var r := (bay - pier) * 0.5
	for i in count + 1:
		var a := from + way * bay * i
		var b := a + way * pier + back + Vector3.UP * top
		box(a.min(b), a.max(b), colour, layer)
		wall(a.min(b), a.max(b))
		var c := a - way * 0.06 - back.normalized() * 0.06 + Vector3.UP * (spring - 0.22)
		var d := a + way * (pier + 0.06) + back + back.normalized() * 0.06 + Vector3.UP * spring
		box(c.min(d), c.max(d), TRIM_STONE)
	const PARTS := 8
	for i in count:
		var middle := from + way * (bay * i + pier + r) + Vector3.UP * spring
		for k in PARTS:
			var a := PI - PI * k / PARTS
			var b := PI - PI * (k + 1) / PARTS
			var p := middle + way * cos(a) * r + Vector3.UP * sin(a) * r
			var q := middle + way * cos(b) * r + Vector3.UP * sin(b) * r
			var over := Vector3.UP * (from.y + top)
			var pt := Vector3(p.x, 0, p.z) + over
			var qt := Vector3(q.x, 0, q.z) + over
			face(p, q, qt, pt, colour, layer)
			face(q + back, p + back, pt + back, qt + back, colour, layer)
			face(p + back, q + back, q, p, colour.darkened(0.15), layer)
		var key := middle + Vector3.UP * (r - 0.05)
		var a := key - way * 0.16 - back.normalized() * 0.07
		var b := key + way * 0.16 + Vector3.UP * 0.5 + back.normalized() * 0.02
		box(a.min(b), a.max(b), TRIM_STONE)


func balustrade(from: Vector3, to: Vector3, high := 0.95, colour := TRIM_STONE) -> void:
	var length := from.distance_to(to)
	var way := (to - from) / length
	var side := way.cross(Vector3.UP).abs() * 0.14
	for band: Array in [[0.0, 0.14, 1.0], [high - 0.14, high, 1.1]]:
		var a := from - side * float(band[2]) + Vector3.UP * float(band[0])
		var b := to + side * float(band[2]) + Vector3.UP * float(band[1])
		box(a.min(b), a.max(b), colour)
	var count := int(length / 0.42)
	for i in count:
		var p := from + way * length * (i + 0.5) / count
		box(p + Vector3(-0.07, 0.14, -0.07), p + Vector3(0.07, high - 0.14, 0.07), colour, 11, 63 - 12)
	for i in maxi(roundi(length / 5.0), 1) + 1:
		var p := from.lerp(to, float(i) / maxi(roundi(length / 5.0), 1))
		box(p + Vector3(-0.2, 0, -0.2), p + Vector3(0.2, high + 0.1, 0.2), colour)
	var a := from - side
	var b := to + side + Vector3.UP * high
	wall(a.min(b), a.max(b))


## Iron railings with bars, from post to post.
func railing(from: Vector3, to: Vector3, high := 1.2, colour := DARK, solid := true) -> void:
	var length := from.distance_to(to)
	for y: float in [0.12, high - 0.12]:
		rod(from + Vector3.UP * y, to + Vector3.UP * y, 0.022, colour, 4)
	var count := maxi(int(length / 0.19), 1)
	for i in count + 1:
		var p := from.lerp(to, float(i) / count)
		rod(p, p + Vector3.UP * (high + (0.1 if i % 2 else 0.0)), 0.011, colour, 3)
	for p: Vector3 in [from, to]:
		rod(p, p + Vector3.UP * (high + 0.16), 0.035, colour, 5)
	if solid:
		barrier(from, to, high)


## Only the obstacle, between two points at any angle.
func barrier(from: Vector3, to: Vector3, high: float, thick := 0.1) -> void:
	var flat := Vector3(to.x - from.x, 0, to.z - from.z)
	var turn := Basis.looking_at(flat.normalized(), Vector3.UP)
	var low := minf(from.y, to.y)
	var tall := maxf(from.y, to.y) + high - low
	parts.boxes.append([xf * Transform3D(turn, Vector3((from.x + to.x) * 0.5, low + tall * 0.5, (from.z + to.z) * 0.5)), Vector3(thick, tall, flat.length()), &"metal"])


# --- Roofs --------------------------------------------------------------------------------------------------------

func hip(x0: float, x1: float, z0: float, z1: float, y: float, pitch: float, out := 0.5, colour := SLATE, layer := 7) -> void:
	var run := minf(x1 - x0, z1 - z0) * 0.5
	var ridge := y + run * pitch
	var drop := out * pitch
	var ra := Vector3(x0 + run, ridge, z0 + run)
	var rb := Vector3(x1 - run, ridge, z1 - run)
	var a := Vector3(x0 - out, y - drop, z0 - out)
	var b := Vector3(x1 + out, y - drop, z0 - out)
	var c := Vector3(x1 + out, y - drop, z1 + out)
	var d := Vector3(x0 - out, y - drop, z1 + out)
	if x1 - x0 >= z1 - z0:
		face(b, a, ra, rb, colour, layer)
		face(d, c, rb, ra, colour, layer)
		face(c, b, rb, rb, colour, layer)
		face(a, d, ra, ra, colour, layer)
	else:
		face(b, a, ra, ra, colour, layer)
		face(d, c, rb, rb, colour, layer)
		face(c, b, ra, rb, colour, layer)
		face(a, d, rb, ra, colour, layer)
	face(a, b, c, d, TRIM_STONE)
	for edge: Array in [[a, b], [b, c], [c, d], [d, a]]:
		rod(edge[0], edge[1], 0.07, DARK, 4)
	rod(ra, rb, 0.12, LEAD, 5)
	for edge: Array in [[a, ra], [b, rb if x1 - x0 >= z1 - z0 else ra], [c, rb], [d, ra if x1 - x0 >= z1 - z0 else rb]]:
		rod(edge[0], edge[1], 0.08, LEAD, 4)


## A roof with its ridge along z, gables to the road and to the back.
func gable(x0: float, x1: float, z0: float, z1: float, y: float, high: float, out := 0.4, colour := SLATE, layer := 7, wall_colour := PALE_STONE, wall_layer := 11) -> void:
	var middle := (x0 + x1) * 0.5
	var drop := out * high / ((x1 - x0) * 0.5)
	var ridge := y + high
	for side: float in [-1.0, 1.0]:
		var edge := (x0 - out) if side < 0.0 else (x1 + out)
		var p := [Vector3(edge, y - drop, z0 - out), Vector3(edge, y - drop, z1 + out), Vector3(middle, ridge, z1 + out), Vector3(middle, ridge, z0 - out)]
		if side < 0.0:
			face(p[0], p[1], p[2], p[3], colour, layer)
			face(p[1] - Vector3.UP * 0.08, p[0] - Vector3.UP * 0.08, p[3] - Vector3.UP * 0.08, p[2] - Vector3.UP * 0.08, TRIM_STONE)
		else:
			face(p[1], p[0], p[3], p[2], colour, layer)
			face(p[0] - Vector3.UP * 0.08, p[1] - Vector3.UP * 0.08, p[2] - Vector3.UP * 0.08, p[3] - Vector3.UP * 0.08, TRIM_STONE)
		for z: float in [z0 - out, z1 + out]:
			rod(Vector3(edge, y - drop, z), Vector3(middle, ridge, z), 0.09, TRIM_STONE, 4)
		rod(p[0], p[1], 0.07, DARK, 4)
	face(Vector3(x1, y, z0), Vector3(x0, y, z0), Vector3(middle, ridge, z0), Vector3(middle, ridge, z0), wall_colour, wall_layer)
	face(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(middle, ridge, z1), Vector3(middle, ridge, z1), wall_colour, wall_layer)
	rod(Vector3(middle, ridge, z0 - out), Vector3(middle, ridge, z1 + out), 0.12, LEAD, 5)


## Four slopes to a point.
func spire(middle: Vector3, half: float, tall: float, colour := SLATE, layer := 7) -> void:
	var tip := middle + Vector3.UP * tall
	var c: Array[Vector3] = [Vector3(half, 0, -half), Vector3(-half, 0, -half), Vector3(-half, 0, half), Vector3(half, 0, half)]
	for i in 4:
		face(middle + c[i], middle + c[(i + 1) % 4], tip, tip, colour, layer)
		rod(middle + c[i], tip, 0.07, LEAD, 4)
	face(middle + c[1], middle + c[0], middle + c[3], middle + c[2], TRIM_STONE)


## Half an ellipsoid, smooth to the light. Closed below with `whole`, which makes it a ball.
func dome(at: Vector3, radius: float, tall: float, sides: int, rings: int, colour: Color, layer := 11, whole := false) -> void:
	var batch := _batch()
	var s := _space()
	var tint := paint(colour, layer)
	var from := -PI * 0.5 if whole else 0.0
	for ring in rings:
		var u0 := lerpf(from, PI * 0.5, float(ring) / rings)
		var u1 := lerpf(from, PI * 0.5, (ring + 1.0) / rings)
		for i in sides:
			var corners: Array[Vector3] = []
			for c: Vector2 in [Vector2(i, u0), Vector2(i + 1, u0), Vector2(i + 1, u1), Vector2(i, u1)]:
				var a := TAU * c.x / sides
				corners.append(Vector3(cos(a) * cos(c.y), sin(c.y), -sin(a) * cos(c.y)))
			var first := batch.points.size()
			var size := Vector3(radius, tall, radius)
			batch.quad(s * (at + corners[0] * size), s * (at + corners[1] * size), s * (at + corners[2] * size), s * (at + corners[3] * size), tint, PLAIN, PLAIN, PLAIN, PLAIN)
			for k in 4:
				batch.normals[first + k] = (s.basis * (corners[k] / size)).normalized()


func ball(at: Vector3, radius: float, colour: Color, sides := 10) -> void:
	dome(at, radius, radius, sides, 6, colour, 11, true)


# --- Stairs, ground and paths ----------------------------------------------------------------------------------------

## Broad steps up away from the road. One slope lies under them for whoever climbs.
func steps(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, colour := TRIM_STONE, layer := 11) -> void:
	var count := maxi(roundi((y1 - y0) / 0.155), 1)
	for i in count:
		var z := lerpf(z0, z1, float(i) / count)
		var y := lerpf(y0, y1, (i + 1.0) / count)
		box(Vector3(x0, y0 - 0.3, z), Vector3(x1, y, z1), colour, layer, 1 + 2 + 4 + 32)
	slope(x0, x1, z0 - 0.05, z1, y0 - 0.02, y1)


## Only the obstacle: a wedge that rises from z0 to z1, which may lie on either side of each other.
func slope(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var hull := PackedVector3Array()
	for x: float in [x0, x1]:
		for p: Vector3 in [Vector3(x, y0, z0), Vector3(x, y1, z1), Vector3(x, y0 - 0.5, z0), Vector3(x, y0 - 0.5, z1)]:
			hull.append(xf * p)
	parts.hulls.append(hull)


## A ramp along x with a kerb on its outer side.
func ramp(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, colour := TRIM_STONE) -> void:
	var a := Vector3(x0, y0, z0)
	var b := Vector3(x1, y1, z0)
	var c := Vector3(x1, y1, z1)
	var d := Vector3(x0, y0, z1)
	var down := Vector3.DOWN * 0.6
	if x1 > x0:
		face(d, c, b, a, colour)
	else:
		face(a, b, c, d, colour)
	for edge: Array in [[a, b], [b, a], [c, d], [d, c]]:
		face(edge[0] + down, edge[1] + down, edge[1], edge[0], colour)
	var hull := PackedVector3Array()
	for p: Vector3 in [a, b, c, d]:
		hull.append(xf * p)
		hull.append(xf * (p + down))
	parts.hulls.append(hull)
	for run: Array in [[a, b]]:
		for y: float in [0.5, 0.92]:
			rod(run[0] + Vector3.UP * y, run[1] + Vector3.UP * y, 0.022, STEEL, 5)
		for i in 4:
			var p := (run[0] as Vector3).lerp(run[1], i / 3.0)
			rod(p, p + Vector3.UP * 0.92, 0.022, STEEL, 5)
		barrier(run[0], run[1], 0.9, 0.06)


## Height of the ground at a place of the site, counted from the site's own level.
func ground(x: float, z: float) -> float:
	var p := site.front * Vector3(x, 0, z)
	return map.height(p.x, p.z) - site.front.origin.y


## Paving that follows the ground, for the strip by the road where a plot meets a sloping street. It ends flush with paving() at z = 9.
func drape(x0: float, z0: float, x1: float, z1: float, colour: Color, layer := 13, over := 0.18) -> void:
	var nx := maxi(ceili((x1 - x0) / 1.0), 1)
	var nz := maxi(ceili((z1 - z0) / 1.0), 1)
	var at := func(i: int, k: int) -> Vector3:
		var x := lerpf(x0, x1, float(i) / nx)
		var z := lerpf(z0, z1, float(k) / nz)
		return Vector3(x, ground(x, z) + over, z)
	for i in nx:
		for k in nz:
			_ground_quad(at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k), at.call(i, k), colour, layer)
	var down := Vector3.DOWN * 0.5
	for i in nx:
		face(at.call(i + 1, 0) + down, at.call(i, 0) + down, at.call(i, 0), at.call(i + 1, 0), colour, layer)
		face(at.call(i, nz) + down, at.call(i + 1, nz) + down, at.call(i + 1, nz), at.call(i, nz), colour, layer)
	for k in nz:
		face(at.call(nx, k + 1) + down, at.call(nx, k) + down, at.call(nx, k), at.call(nx, k + 1), colour, layer)
		face(at.call(0, k) + down, at.call(0, k + 1) + down, at.call(0, k + 1), at.call(0, k), colour, layer)


func _ground_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, layer: int) -> void:
	face(a, b, c, d, colour, layer)
	parts.faces.append_array([xf * a, xf * c, xf * b, xf * a, xf * d, xf * c])


## A path along points in x and z, a little above the grass, with a low kerb down to it.
func path(points: PackedVector2Array, wide: float, colour := GRAVEL, layer := 12, over := 0.1) -> void:
	var line := CivicKit.fine(points)
	var last: Array[Vector3] = []
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var across := Vector2(-way.y, way.x)
		var row: Array[Vector3] = []
		for t: float in [-0.5, 0.0, 0.5]:
			var p := line[i] + across * wide * t
			row.append(Vector3(p.x, ground(p.x, p.y) + over, p.y))
		if not last.is_empty():
			var down := Vector3.DOWN * 0.35
			_ground_quad(last[0], last[1], row[1], row[0], colour, layer)
			_ground_quad(last[1], last[2], row[2], row[1], colour, layer)
			face(row[0] + down, last[0] + down, last[0], row[0], colour, layer)
			face(last[2] + down, row[2] + down, row[2], last[2], colour, layer)
		last = row


## Points at most 1.6 m apart along a line.
static func fine(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([points[0]])
	for i in range(1, points.size()):
		var count := maxi(ceili(points[i - 1].distance_to(points[i]) / 1.6), 1)
		for k in count:
			out.append(points[i - 1].lerp(points[i], (k + 1.0) / count))
	return out


## A smooth line through points in x and z.
static func curve(points: PackedVector2Array, closed := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := points.size()
	for i in (n if closed else n - 1):
		var a := points[posmod(i - 1, n)] if closed else points[maxi(i - 1, 0)]
		var b := points[i]
		var c := points[(i + 1) % n]
		var d := points[(i + 2) % n] if closed else points[mini(i + 2, n - 1)]
		for k in 6:
			out.append(b.cubic_interpolate(c, a, d, k / 6.0))
	out.append(points[0] if closed else points[n - 1])
	return out


## Steel wedges in the gutter, and nothing parked there, so that cars roll up onto the plot between two places along the front.
func dropped_kerb(x0: float, x1: float) -> void:
	var facts := map.info[site.road]
	var kerb := -facts.pavement
	var count := maxi(roundi((x1 - x0) / 1.2), 1)
	var level := func(x: float) -> float: return map.pavement_level(site.road, site.front * Vector3(x, 0, kerb)) - site.front.origin.y
	for i in count:
		var p: Array[Vector3] = []
		for x: float in [lerpf(x0, x1, float(i) / count), lerpf(x0, x1, (i + 1.0) / count)]:
			var y: float = level.call(x)
			p.append(Vector3(x, y + 0.008, kerb + 0.12))
			p.append(Vector3(x, y - WorldMap.PAVEMENT_RISE + 0.004, kerb - 0.42))
		_ground_quad(p[0], p[2], p[3], p[1], Color(0.42, 0.43, 0.44), 11)


## Something along the front edge or a side, piece by piece at the height of the ground there: put(from, to) is called for each.
func along(from: Vector2, to: Vector2, piece: float, over: float, put: Callable) -> void:
	var count := maxi(roundi(from.distance_to(to) / piece), 1)
	for i in count:
		var a := from.lerp(to, float(i) / count)
		var b := from.lerp(to, (i + 1.0) / count)
		put.call(Vector3(a.x, ground(a.x, a.y) + over, a.y), Vector3(b.x, ground(b.x, b.y) + over, b.y))


## A garden wall that steps with the ground, under a coping.
func garden_wall(from: Vector2, to: Vector2, high: float, thick := 0.36, colour := PALE_STONE, layer := 11, coping := TRIM_STONE) -> void:
	along(from, to, 3.0, 0.0, func(a: Vector3, b: Vector3) -> void:
		var top := maxf(a.y, b.y) + high
		var side := Vector3(thick, 0, thick) * 0.5
		if absf(a.x - b.x) > absf(a.z - b.z):
			side.x = 0.0
		else:
			side.z = 0.0
		var low := a.min(b) - side
		var peak := a.max(b) + side
		low.y = minf(a.y, b.y) - 0.8
		peak.y = top
		block(low, peak, colour, layer, &"stone")
		var lip := side.normalized() * 0.06
		box(Vector3(low.x, top, low.z) - lip, Vector3(peak.x, top + 0.1, peak.z) + lip, coping))


func hedge(from: Vector3, to: Vector3, high := 1.2, wide := 0.7) -> void:
	var run := Vector3(to.x - from.x, 0, to.z - from.z)
	var count := maxi(roundi(run.length() / 2.0), 1)
	var way := run.normalized()
	var turn := Basis(way * (run.length() / count / 2.0 * 1.02), Vector3.UP * high, way.cross(Vector3.UP) * (wide / 0.7))
	for i in count:
		parts.place(&"hedge", site.front * Transform3D(turn, from.lerp(to, (i + 0.5) / count)))
	var side := way.cross(Vector3.UP).abs() * wide * 0.5
	if absf(way.x) > 0.98 or absf(way.z) > 0.98:
		var a := from - side
		var b := to + side + Vector3.UP * high
		wall(a.min(b), a.max(b), &"dirt")
	else:
		barrier(from, to, high, wide)


## Beds of flowers, each 2 by 1 metre, in a row.
func flowers(from: Vector3, to: Vector3) -> void:
	var run := to - from
	var count := maxi(roundi(run.length() / 2.0), 1)
	var way := run.normalized()
	for i in count:
		parts.place(&"flowerbed", site.front * Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), from.lerp(to, (i + 0.5) / count)))


## Still water: dark ground under a pane.
func pool(at: Vector3, rx: float, rz: float, colour := Color(0.06, 0.13, 0.12)) -> void:
	const SIDES := 24
	for i in SIDES / 2:
		var ring: Array[Vector3] = []
		for k in 3:
			var a := TAU * (i * 2 + k) / SIDES
			ring.append(at + Vector3(cos(a) * rx, 0, -sin(a) * rz))
		face(at, ring[0], ring[1], ring[2], colour)
		var up := Vector3.UP * 0.03
		parts.clear.quad(xf * (at + up), xf * (ring[0] + up), xf * (ring[1] + up), xf * (ring[2] + up), Color.WHITE)


# --- Furniture of the streets and squares ----------------------------------------------------------------------------

## A bench and the two who may sit on it. Turned by 0 degrees they look towards the road.
func bench(at: Vector3, degrees: float, hours := Vector2(8.0, 21.0), share := 0.35, days := 0, role := &"civilian") -> void:
	prop(&"bench", at, degrees)
	for x: float in [-0.45, 0.45]:
		spot(turned(at, degrees) * Vector3(x, 0, 0.05), degrees, &"Sitting_Idle" if random.randf() < 0.6 else &"Sitting_Talking", role, hours, share, days)


func bikes(at: Vector3, degrees: float, stands: int) -> void:
	var turn := turned(at, degrees)
	for i in stands:
		var p := Vector3((i - (stands - 1) * 0.5) * 0.9, 0, 0)
		for z: float in [-0.36, 0.36]:
			rod(turn * (p + Vector3(0, 0, z)), turn * (p + Vector3(0, 0.8, z)), 0.024, STEEL, 5)
		rod(turn * (p + Vector3(0, 0.8, -0.36)), turn * (p + Vector3(0, 0.8, 0.36)), 0.024, STEEL, 5)
		barrier(turn * (p + Vector3(0, 0, -0.36)), turn * (p + Vector3(0, 0, 0.36)), 0.8, 0.06)
		if random.randf() < 0.65:
			prop(&"bike", turn * (p + Vector3(0.14, 0, 0)), degrees + 90.0)


## A board on two posts with a few sheets behind glass, read from the road when turned by 0 degrees.
func notice(at: Vector3, degrees: float, title: String, lines: Array) -> void:
	var turn := turned(at, degrees)
	for x: float in [-0.85, 0.85]:
		rod(turn * Vector3(x, 0, 0), turn * Vector3(x, 2.15, 0), 0.04, DARK, 6)
	tilted(turn, Vector3(-0.85, 0.85, -0.05), Vector3(0.85, 2.1, 0.05), Color(0.13, 0.21, 0.23))
	tilted(turn, Vector3(-0.78, 0.92, -0.06), Vector3(0.78, 1.76, -0.05), Color(0.80, 0.78, 0.70), 11, 32)
	barrier(turn * Vector3(-0.85, 0, 0), turn * Vector3(0.85, 0, 0), 2.1, 0.1)
	words(title, turn * Vector3(0, 1.92, -0.07), minf(0.13, 2.2 / title.length()), Color(0.95, 0.90, 0.76), 0.0, degrees)
	for i in lines.size():
		words(lines[i], turn * Vector3(0, 1.62 - i * 0.17, -0.07), minf(0.085, 2.25 / (lines[i] as String).length()), Color(0.12, 0.14, 0.15), 0.0, degrees)


## A round clock on a wall. The hands stand at the given hour.
func clock(at: Vector3, out: Vector3, radius: float, hour := 10.15) -> void:
	var here := on_wall(at, out)
	var lie := here * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	_batch().column(_space() * lie, radius * 1.12, radius * 1.12, 0.0, 0.10, 24, paint(Color(0.14, 0.18, 0.19)), true, 6.0)
	var from := parts.glow.points.size()
	parts.glow.column(xf * lie, radius, radius, 0.05, 0.13, 24, Color(1.0, 0.94, 0.80), true)
	for i in range(from, parts.glow.points.size()):
		parts.glow.uvs[i] = Vector2(0.55, 1.5)
	for i in 12:
		var mark := here * Transform3D(Basis(Vector3.BACK, TAU * i / 12.0), Vector3(0, 0, 0.13))
		tilted(mark, Vector3(-radius * 0.025, radius * 0.76, 0), Vector3(radius * 0.025, radius * 0.94, 0.015), DARK, 11, 63 - 32)
	for hand: Array in [[hour / 12.0, 0.55, 0.055], [fposmod(hour, 1.0), 0.84, 0.035]]:
		var turn := here * Transform3D(Basis(Vector3.BACK, -TAU * float(hand[0])), Vector3(0, 0, 0.145))
		tilted(turn, Vector3(-radius * float(hand[2]), -radius * 0.14, 0), Vector3(radius * float(hand[2]), radius * float(hand[1]), 0.02), DARK, 11, 63 - 32)


## Skelmar's colours on a pole: slate blue over sand with a pale wave between.
func flag(at: Vector3, high: float, colours := [Color(0.16, 0.28, 0.38), Color(0.90, 0.88, 0.80), Color(0.72, 0.52, 0.28)]) -> void:
	column(at, 0.07, 0.04, high, PALE, 7)
	ball(at + Vector3.UP * (high + 0.08), 0.1, GOLD, 8)
	const PIECES := 7
	var long := 2.4
	var tall := 1.5
	for i in PIECES:
		var row := []
		for k in 2:
			var t := float(i + k) / PIECES
			row.append(Vector3(-0.06 - t * long, high - 0.2 - t * t * 0.45, sin(t * 7.0) * 0.17 * t))
		for band in 3:
			var top: float = tall * [0.0, 0.42, 0.58][band]
			var low: float = tall * [0.42, 0.58, 1.0][band]
			var a: Vector3 = at + row[0] + Vector3.DOWN * top
			var b: Vector3 = at + row[1] + Vector3.DOWN * top
			var c: Vector3 = at + row[1] + Vector3.DOWN * low
			var d: Vector3 = at + row[0] + Vector3.DOWN * low
			face(a, b, c, d, colours[band])
			face(b, a, d, c, colours[band])


## Someone in bronze on a plinth, facing the road when turned by 0 degrees. reach: the raised arm holds something up.
func statue(at: Vector3, degrees: float, name: String, line: String, reach := true) -> void:
	block(at + Vector3(-1.5, 0, -1.5), at + Vector3(1.5, 0.3, 1.5), TRIM_STONE, 11, &"stone")
	block(at + Vector3(-1.1, 0.3, -1.1), at + Vector3(1.1, 0.6, 1.1), TRIM_STONE, 11, &"stone")
	block(at + Vector3(-0.8, 0.6, -0.8), at + Vector3(0.8, 2.3, 0.8), PALE_STONE, 11, &"stone")
	box(at + Vector3(-0.92, 2.3, -0.92), at + Vector3(0.92, 2.46, 0.92), TRIM_STONE)
	var turn := turned(at + Vector3.UP * 2.46, degrees)
	var limb := func(a: Vector3, b: Vector3, r: float) -> void: rod(turn * a, turn * b, r, BRONZE, 8)
	column(at + Vector3.UP * 2.46, 0.55, 0.55, 0.08, BRONZE, 10, 11, false)
	for x: float in [-0.16, 0.16]:
		limb.call(Vector3(x, 0.05, 0), Vector3(x, 1.0, 0.02), 0.13)
		tilted(turn, Vector3(x - 0.1, 0.06, -0.3), Vector3(x + 0.1, 0.2, 0.12), BRONZE)
	column(at + Vector3.UP * 3.06, 0.46, 0.32, 0.75, BRONZE, 12, 11, false)  # the skirts of a long coat
	column(at + Vector3.UP * 3.8, 0.32, 0.38, 0.62, BRONZE, 12, 11, false)
	dome(at + Vector3.UP * 4.42, 0.38, 0.16, 12, 3, BRONZE)
	limb.call(Vector3(0, 1.98, 0), Vector3(0, 2.2, -0.02), 0.1)
	ball(turn * Vector3(0, 2.34, -0.03), 0.18, BRONZE, 10)
	column(turn * Vector3(0, 2.44, 0), 0.19, 0.16, 0.12, BRONZE, 10, 11, false)
	limb.call(Vector3(-0.38, 1.88, 0), Vector3(-0.5, 1.4, -0.05), 0.1)
	limb.call(Vector3(-0.5, 1.4, -0.05), Vector3(-0.36, 1.05, -0.3), 0.08)
	if reach:
		limb.call(Vector3(0.38, 1.88, 0), Vector3(0.62, 2.2, -0.22), 0.1)
		limb.call(Vector3(0.62, 2.2, -0.22), Vector3(0.6, 2.72, -0.32), 0.08)
		tilted(turn, Vector3(0.48, 2.7, -0.44), Vector3(0.72, 3.02, -0.2), GOLD)
	else:
		limb.call(Vector3(0.38, 1.88, 0), Vector3(0.48, 1.45, -0.12), 0.1)
		limb.call(Vector3(0.48, 1.45, -0.12), Vector3(0.18, 1.42, -0.42), 0.08)
		tilted(turn, Vector3(-0.12, 1.32, -0.62), Vector3(0.3, 1.4, -0.34), BRONZE.lightened(0.15))
	words(name, turn * Vector3(0, -0.75, -0.82), 0.17, GOLD, 0.0, degrees, &"title")
	words(line, turn * Vector3(0, -1.05, -0.82), 0.09, GOLD, 0.0, degrees, &"title")


## Low lamps that glow without lighting anything, for paths and lawns.
func bollard_light(at: Vector3) -> void:
	column(at, 0.07, 0.07, 0.8, DARK, 7, 11, false)
	light(at + Vector3(-0.08, 0.8, -0.08), at + Vector3(0.08, 0.95, 0.08), Color(1.0, 0.80, 0.52), 0.3, 4.0)
	box(at + Vector3(-0.1, 0.95, -0.1), at + Vector3(0.1, 1.0, 0.1), DARK)


## A lantern on a wall that glows at night.
func wall_lantern(at: Vector3, out: Vector3) -> void:
	var here := on_wall(at, out)
	tilted(here, Vector3(-0.04, -0.04, 0), Vector3(0.04, 0.04, 0.28), DARK)
	tilted(here, Vector3(-0.16, 0.2, 0.12), Vector3(0.16, 0.26, 0.44), DARK)
	parts.light(xf * here, Vector3(-0.12, -0.22, 0.16), Vector3(0.12, 0.2, 0.4), Color(1.0, 0.76, 0.46), 0.4, 4.5)


## A lamp on a cord in a room, for room(): returns where its light is.
func pendant(at: Vector3, ceiling: float, radius := 0.32, colour := Color(0.18, 0.30, 0.30)) -> Vector3:
	rod(at + Vector3.UP * 0.2, Vector3(at.x, ceiling, at.z), 0.014, DARK, 4)
	column(at, radius, 0.06, 0.26, colour, 12, 11, false)
	light(at + Vector3(-radius, 0.0, -radius) * 0.55, at + Vector3(radius * 0.55, 0.03, radius * 0.55), Color(1.0, 0.80, 0.54), 3.0, 2.6)
	return at + Vector3.DOWN * 0.06


# --- Seen from afar --------------------------------------------------------------------------------------------------

## These draw into WorldMap.Site.far while the island is planned: the outline of the plot beyond the detailed chunks.

static func far_mass(on: WorldMap.Site, low: Vector3, high: Vector3, colour: Color, rise := 4.0, bay := 3.4, share := 0.42) -> void:
	var tint := colour.srgb_to_linear()
	tint.a = float(absi(hash(low)) % 200) / 255.0
	for run: Array in [[Vector3(high.x, low.y, low.z), Vector3(low.x, low.y, low.z)], [Vector3(low.x, low.y, high.z), Vector3(high.x, low.y, high.z)],
			[Vector3(high.x, low.y, high.z), Vector3(high.x, low.y, low.z)], [Vector3(low.x, low.y, low.z), Vector3(low.x, low.y, high.z)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		var up := Vector3.UP * (high.y - low.y)
		var count := maxi(roundi(a.distance_to(b) / bay), 1)
		var floors := roundf((high.y - low.y) / rise)
		on.far.quad(a, b, b + up, a + up, tint, Vector2(0, 0), Vector2(count, 0), Vector2(count, floors), Vector2(0, floors))
		for i in 4:
			on.far.uv2s.append(Vector2(share, 0.33))
	far_face(on, Vector3(low.x, high.y, high.z), Vector3(high.x, high.y, high.z), Vector3(high.x, high.y, low.z), Vector3(low.x, high.y, low.z), colour * 0.7)


static func far_face(on: WorldMap.Site, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
	on.far.quad(a, b, c, d, colour.srgb_to_linear())
	for i in 4:
		on.far.uv2s.append(Vector2(-1, 0))


static func far_round(on: WorldMap.Site, at: Vector3, radius_low: float, radius_high: float, tall: float, sides: int, colour: Color) -> void:
	on.far.column(Transform3D(Basis.IDENTITY, at), radius_low, radius_high, 0.0, tall, sides, colour.srgb_to_linear())
	while on.far.uv2s.size() < on.far.points.size():
		on.far.uv2s.append(Vector2(-1, 0))


static func far_hip(on: WorldMap.Site, x0: float, x1: float, z0: float, z1: float, y: float, pitch: float, colour: Color) -> void:
	var run := minf(x1 - x0, z1 - z0) * 0.5
	var along := x1 - x0 >= z1 - z0
	var ra := Vector3(x0 + run, y + run * pitch, z0 + run)
	var rb := Vector3(x1 - run, y + run * pitch, z1 - run)
	far_face(on, Vector3(x1, y, z0), Vector3(x0, y, z0), ra, rb if along else ra, colour)
	far_face(on, Vector3(x0, y, z1), Vector3(x1, y, z1), rb, ra if along else rb, colour)
	far_face(on, Vector3(x1, y, z1), Vector3(x1, y, z0), rb if along else ra, rb, colour)
	far_face(on, Vector3(x0, y, z0), Vector3(x0, y, z1), ra if along else rb, ra, colour)
