class_name ShipParts
extends RefCounted
## What one ship is drawn from and stands on, in her own space: the bow at -Z, the sea at y = 0. Filled by the designs on a worker thread.

const WARM := Color(1.0, 0.80, 0.55)
const COOL := Color(0.92, 0.96, 1.0)
const WHITE := Color(0.82, 0.81, 0.77)
const K := ShipMesh.Kind

var lite := false  ## For the version seen from afar: no gear, no rails.
var big := ShipMesh.new()
var small := ShipMesh.new()
var rails := ShipMesh.new()
var hulls: Array[PackedVector3Array] = []
var boxes: Array[Array] = []  # [transform, size]
var names: Array[Array] = []  # [text, which side (-1, 1, or 0 for the stern), middle z, height of its foot, how high the letters are, colour]
var spots: Dictionary[StringName, Transform3D] = {}  # places on deck that are of use to a job
var hull: ShipHull


static func paint(colour: Color, kind := ShipMesh.Kind.PAINT) -> Color:
	return ShipMesh.look(colour, kind)


## The right-hand edge, bow to stern, of a house with a rounded front and, if `aft` is not 0, a rounded back.
static func plan(front: float, back: float, half: float, round := 10.0, aft := 0.0, steps := 9) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / steps
		t = t * t
		out.append(Vector2(half * (1.0 - (1.0 - t) ** 2.3) ** 0.62, front + t * round))
	if aft > 0.0:
		for i in range(steps, -1, -1):
			var t := float(i) / steps
			t = t * t
			out.append(Vector2(half * (1.0 - (1.0 - t) ** 2.3) ** 0.62, back - t * aft))
	else:
		out.append(Vector2(half, back))
	return out


static func square(front: float, back: float, half: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(half, front), Vector2(half, back)])


## The whole outline of such an edge, anticlockwise from above and closed.
static func around(edge: PackedVector2Array, close := true) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(edge.size() - 1, -1, -1):
		out.append(edge[i])
	for p in edge:
		out.append(Vector2(-p.x, p.y))
	if close:
		out.append(edge[-1])
	return out


## Walls and roof.
func house(edge: PackedVector2Array, low: float, high: float, wall: Color, roof: Color, up := 0.0, along := 0.0, lean := 0.0) -> void:
	big.wall(around(edge), low, high, wall, up, along, lean)
	big.floor_of(edge, high, roof)


## A deck that sticks out: its edge, top and underside.
func slab(edge: PackedVector2Array, low: float, high: float, side: Color, top: Color, under: Color) -> void:
	big.wall(around(edge), low, high, side)
	big.floor_of(edge, high, top)
	big.floor_of(edge, low, under, true)


func block(low: Vector3, high: Vector3, colour: Color, faces := 63) -> void:
	big.box(Transform3D.IDENTITY, low, high, colour, faces)


func bit(low: Vector3, high: Vector3, colour: Color, faces := 63) -> void:
	if not lite:
		small.box(Transform3D.IDENTITY, low, high, colour, faces)


func solid(low: Vector3, high: Vector3) -> void:
	boxes.append([Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low])


## The body of a house as one piece, which has to be convex.
func solid_house(edge: PackedVector2Array, low: float, high: float) -> void:
	var points := PackedVector3Array()
	for p in edge:
		for y: float in [low, high]:
			points.append(Vector3(p.x, y, p.y))
			points.append(Vector3(-p.x, y, p.y))
	hulls.append(points)


## A railing along a line of (x, z) at a height, and what keeps people behind it.
func fence(line: PackedVector2Array, y: float, colour: Color, firm := false, high := 1.1) -> void:
	var run := PackedVector3Array()
	for p in line:
		run.append(Vector3(p.x, y, p.y))
	if not lite:
		rails.rail(run, colour, high)
	if firm:
		keep_in(line, y)


func keep_in(line: PackedVector2Array, y: float) -> void:
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var long := a.distance_to(b)
		if long < 0.05:
			continue
		var way := (b - a) / long
		boxes.append([Transform3D(Basis(Vector3(way.x, 0, way.y), Vector3.UP, Vector3(-way.y, 0, way.x)), Vector3((a.x + b.x) * 0.5, y + 0.62, (a.y + b.y) * 0.5)), Vector3(long + 0.1, 1.24, 0.14)])


func lamp(at: Vector3, colour := WARM, size := 0.12, dark := 9.0) -> void:
	(big if lite else small).lamp(at, Vector3.ONE * size * (2.2 if lite else 1.0), colour, 0.35, dark)


## A light that is part of her navigation or her mast, seen from afar as well.
func beacon(at: Vector3, colour: Color, size := 0.2) -> void:
	big.lamp(at, Vector3.ONE * size, colour, 0.5, 12.0)


## Lights on a line between two places, hanging a little.
func festoon(from: Vector3, to: Vector3, step := 3.4, sag := 0.04) -> void:
	var long := from.distance_to(to)
	var count := roundi(long / step)
	var before := from
	for i in range(1, count + 1):
		var t := float(i) / count
		var at := from.lerp(to, t) + Vector3.DOWN * long * sag * 4.0 * t * (1.0 - t)
		if not lite:
			small.rod(before, at, 0.025, paint(Color(0.15, 0.15, 0.15), K.SOOT), 3)
		if i < count:
			big.lamp(at, Vector3.ONE * (0.16 if lite else 0.10), WARM, 0.5, 10.0)
		before = at


## A pair of bollards on deck.
func bitts(at: Vector3, colour: Color) -> void:
	if lite:
		return
	for z: float in [-0.5, 0.5]:
		small.column(Transform3D(Basis.IDENTITY, at + Vector3(0, 0, z)), 0.24, 0.24, 0.0, 0.7, 9, colour)
	bit(at + Vector3(-0.4, 0, -0.95), at + Vector3(0.4, 0.1, 0.95), colour)


## A winch with its drum across the deck.
func winch(at: Vector3, colour: Color) -> void:
	if lite:
		return
	bit(at + Vector3(-1.6, 0, -0.7), at + Vector3(1.6, 0.25, 0.7), colour)
	for x: float in [-1.45, 0.1, 1.45]:
		small.column(Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), at + Vector3(x + 0.1, 0.85, 0)), 0.72, 0.72, 0.0, 0.14, 12, colour)
	small.column(Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), at + Vector3(1.4, 0.85, 0)), 0.42, 0.42, 0.0, 2.8, 12, paint(Color(0.55, 0.50, 0.38), K.SOOT), false)


## An anchor in its pocket on both bows.
func anchors(z: float, y: float) -> void:
	for side: float in [-1.0, 1.0]:
		var x := hull.wide(y, z) * side
		var dark := paint(Color(0.05, 0.05, 0.055), K.SOOT)
		big.box(Transform3D(Basis(Vector3.UP, side * -0.25), Vector3(x, y, z)), Vector3(-0.25, -1.1, -1.0), Vector3(0.25, 1.1, 1.0), dark)
		big.box(Transform3D(Basis(Vector3.UP, side * -0.25), Vector3(x + side * 0.35, y, z)), Vector3(-0.14, -0.9, -0.16), Vector3(0.14, 1.3, 0.16), paint(Color(0.16, 0.16, 0.17), K.METAL))
		big.box(Transform3D(Basis(Vector3.UP, side * -0.25), Vector3(x + side * 0.4, y - 0.8, z)), Vector3(-0.16, -0.2, -0.95), Vector3(0.16, 0.3, 0.95), paint(Color(0.16, 0.16, 0.17), K.METAL))


## A radar mast: a raked post with yards, turning bars and the steaming light.
func mast(foot: Vector3, high: float, colour: Color, yards: Array[float]) -> Vector3:
	var tip := foot + Vector3(0, high, high * 0.14)
	big.rod(foot, tip, 0.42, colour, 8)
	big.rod(foot + Vector3(0, 0, high * 0.30), foot.lerp(tip, 0.72), 0.26, colour, 6)
	for i in yards.size():
		var at := foot.lerp(tip, yards[i])
		var wide := 3.4 - i * 0.8
		big.box(Transform3D(Basis.IDENTITY, at), Vector3(-wide, -0.12, -0.22), Vector3(wide, 0.12, 0.22), colour)
		big.box(Transform3D(Basis(Vector3.UP, 0.5 + i), at + Vector3(0, 0.75, -0.6)), Vector3(-1.9 + i * 0.5, -0.14, -0.12), Vector3(1.9 - i * 0.5, 0.14, 0.12), paint(WHITE))
		for side: float in [-1.0, 1.0]:
			lamp(at + Vector3(side * wide, 0.25, 0), COOL, 0.1)
	beacon(tip + Vector3(0, 0.3, 0), COOL, 0.26)
	return tip


## Words on her shell, made on the main thread: see TarrowShips.
func sign(text: String, side: float, z: float, y: float, high: float, colour: Color) -> void:
	names.append([text, side, z, y, high, colour])
