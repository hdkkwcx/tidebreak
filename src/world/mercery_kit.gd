class_name MerceryKit
extends PublicRooms
## What the buildings of the business district share: furniture and linings of rooms, drawn in the space of a site.
## Rooms are begun with into_room() and closed with leave_room(); between the two everything drawn with the underscored
## helpers of Interiors lands inside, and vanishes at a distance.

const STONE := Color(0.90, 0.86, 0.78)
const BRONZE := Color(0.52, 0.39, 0.22)
const SLATE := Color(0.20, 0.23, 0.25)
const BASALT := Color(1.44, 1.66, 2.07)  # on layer 16, which is dark itself
const GREEN := Color(0.16, 0.30, 0.26)
const WARM := Color(1.0, 0.80, 0.55)

var kit: SiteKit


func _init(with: SiteKit) -> void:
	kit = with
	_parts = with.parts
	_xf = with.xf
	_solid = with.parts.solid
	_random.seed = hash([with.site.id, "fittings"])


func into_room() -> void:
	_solid = MeshBatch.new()
	_lamps = []


## sunk: under the ground, so that its light must not reach what stands above it.
func leave_room(place: StringName, low: Vector3, high: Vector3, sunk := false) -> void:
	var foot := Vector3((low.x + high.x) * 0.5, low.y, low.z)
	var hung: Array[Vector3] = []
	for at in _lamps:
		hung.append(at - foot)
	_parts.rooms.append({"place": place, "mesh": _solid, "lamps": hung, "xf": kit.xf * Transform3D(Basis.IDENTITY, foot), "size": high - low, "sunk": sunk})
	_solid = _parts.solid


## A floor of large slabs in two tones.
func tiles(x0: float, z0: float, x1: float, z1: float, y: float, size: float, one: Color, two: Color, layer := 11) -> void:
	var wide := maxi(roundi((x1 - x0) / size), 1)
	var long := maxi(roundi((z1 - z0) / size), 1)
	var u := Vector2(5, 1)
	for i in wide:
		for j in long:
			var a := Vector3(lerpf(x0, x1, float(i) / wide), y, lerpf(z0, z1, float(j) / long))
			var b := Vector3(lerpf(x0, x1, (i + 1.0) / wide), y, lerpf(z0, z1, (j + 1.0) / long))
			_solid.quad(_xf * Vector3(a.x, y, b.z), _xf * b, _xf * Vector3(b.x, y, a.z), _xf * a, paint((one if (i + j) % 2 else two) * _random.randf_range(0.96, 1.04), layer), u, u, u, u)


## A lit strip let into something. Seen by day as well.
func strip(low: Vector3, high: Vector3, strength := 1.6, colour := WARM) -> void:
	_parts.light(_xf, low, high, colour, strength, strength)


## A sofa for `seats`, its back towards +z before turning.
func sofa(at: Vector3, degrees: float, seats: int, colour: Color) -> void:
	_turned(at, degrees, func() -> void:
		var w := seats * 0.36 + 0.12
		_box(Vector3(-w, 0.12, -0.42), Vector3(w, 0.32, 0.42), colour.darkened(0.25))
		for i in seats:
			var x := -seats * 0.36 + i * 0.72
			_box(Vector3(x + 0.01, 0.32, -0.42), Vector3(x + 0.71, 0.44, 0.22), colour)
		_box(Vector3(-w, 0.32, 0.22), Vector3(w, 0.80, 0.42), colour)
		for side: float in [-1.0, 1.0]:
			_box(Vector3(minf(side * w, side * (w - 0.12)), 0.12, -0.42), Vector3(maxf(side * w, side * (w - 0.12)), 0.58, 0.42), colour.darkened(0.12))
			for z: float in [-0.34, 0.34]:
				_rod(Vector3(side * (w - 0.1), 0, z), Vector3(side * (w - 0.1), 0.12, z), 0.02, IRON, 4)
		_wall(Vector3(-w, 0, -0.35), Vector3(w, 0.75, 0.42)))


func low_table(at: Vector3, radius := 0.45) -> void:
	_drum(at, 0.2, 0.03, BRONZE, 12)
	_rod(at, at + Vector3.UP * 0.38, 0.035, BRONZE, 6)
	_drum(at + Vector3.UP * 0.38, radius, 0.035, SLATE, 16)
	_box(at + Vector3(-0.15, 0.415, -0.1), at + Vector3(0.08, 0.43, 0.2), CREAM)
	_wall(at + Vector3(-radius * 0.7, 0, -radius * 0.7), at + Vector3(radius * 0.7, 0.42, radius * 0.7))


## A sheet of real glass with a thin frame, seen and lit from both sides, and solid.
func screen(a: Vector3, b: Vector3, high: float, frame := BRONZE, bays := 1, solid := true) -> void:
	_pane(a, b, Vector3.UP * high)
	for i in bays + 1:
		var p := a.lerp(b, float(i) / bays)
		_rod(p, p + Vector3.UP * high, 0.035, frame, 4)
	_rod(a + Vector3.UP * high, b + Vector3.UP * high, 0.035, frame, 4)
	_rod(a + Vector3.UP * 0.03, b + Vector3.UP * 0.03, 0.035, frame, 4)
	if solid:
		var along := (b - a)
		_parts.boxes.append([_xf * Transform3D(Basis.looking_at(along.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * high * 0.5), Vector3(0.1, high, along.length()), &"glass"])


## A column with a lamp-lit head.
func pillar(at: Vector3, radius: float, tall: float, colour := STONE) -> void:
	_solid.column(_xf * Transform3D(Basis.IDENTITY, at), radius, radius, 0.0, tall, 14, paint(colour), false, 3.0)
	_solid.column(_xf * Transform3D(Basis.IDENTITY, at), radius + 0.08, radius + 0.03, 0.0, 0.18, 14, paint(colour.darkened(0.35)), true, 3.0)
	_wall(at - Vector3(radius, 0, radius) * 0.85, at + Vector3(radius * 0.85, tall, radius * 0.85))


## Low beds with shrubs in them, outdoors.
func bed(x0: float, z0: float, x1: float, z1: float, y := 0.0, high := 0.5, plants := &"shrub", every := 1.3) -> void:
	kit.box(Vector3(x0, y - 0.3, z0), Vector3(x1, y + high, z1), BASALT, 16, 63 - 8)
	kit.box(Vector3(x0 + 0.12, y + high, z0 + 0.12), Vector3(x1 - 0.12, y + high + 0.02, z1 - 0.12), Color(0.15, 0.12, 0.08), 11, 4)
	kit.wall(Vector3(x0, y, z0), Vector3(x1, y + high, z1), &"stone")
	var along := x1 - x0 > z1 - z0
	var long := (x1 - x0 if along else z1 - z0) - 0.8
	var count := maxi(int(long / every), 1)
	for i in count:
		var t := (i + 0.5) / count * long + 0.4
		var at := Vector3(x0 + t, y + high - 0.04, (z0 + z1) * 0.5) if along else Vector3((x0 + x1) * 0.5, y + high - 0.04, z0 + t)
		kit.prop(plants, at, i * 97.0, 0.5 + 0.09 * (i % 3))
		if i % 2 == 0:
			kit.prop(&"tuft", at + (Vector3(0.6, 0, 0.1) if along else Vector3(0.1, 0, 0.6)), i * 41.0, 1.2)


## A wall along x (or along z if `across`) with openings in it, seen from both sides. It starts at `from` and is `thick` deep.
## Gaps, in order: [middle along the wall, half its width, sill, head, whether there is glass in it].
func pierced(from: Vector3, long: float, high: float, thick: float, colour: Color, gaps: Array[Array], across := false, frame := BRONZE) -> void:
	var piece := func(a: float, b: float, y0: float, y1: float) -> void:
		if b - a > 0.01 and y1 - y0 > 0.01:
			kit.block(from + (Vector3(0, y0, a) if across else Vector3(a, y0, 0)), from + (Vector3(thick, y1, b) if across else Vector3(b, y1, thick)), colour, 11, &"stone")
	var at := 0.0
	for gap in gaps:
		var a: float = gap[0] - gap[1]
		var b: float = gap[0] + gap[1]
		piece.call(at, a, 0.0, high)
		piece.call(a, b, 0.0, gap[2])
		piece.call(a, b, gap[3], high)
		if gap[4]:
			var p := from + (Vector3(thick * 0.5, gap[2], a) if across else Vector3(a, gap[2], thick * 0.5))
			var q := from + (Vector3(thick * 0.5, gap[2], b) if across else Vector3(b, gap[2], thick * 0.5))
			screen(p, q, gap[3] - gap[2], frame, maxi(roundi(gap[1] * 1.6), 1))
			for k in range(1, int((gap[3] - gap[2]) / 1.3)):
				_rod(p + Vector3.UP * 1.3 * k, q + Vector3.UP * 1.3 * k, 0.025, frame, 4)
		at = b
	piece.call(at, long, 0.0, high)


## A ring of lamps that hangs from the ceiling.
func chandelier(at: Vector3, radius: float, top: float, real := true) -> void:
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		var p := at + Vector3(cos(a), 0, sin(a)) * radius
		_rod(p, at + Vector3(cos(b), 0, sin(b)) * radius, 0.03, BRASS, 5)
		if i % 2 == 0:
			_drum(p + Vector3.UP * 0.02, 0.05, 0.1, CREAM, 6)
			strip(p + Vector3(-0.035, 0.12, -0.035), p + Vector3(0.035, 0.24, 0.035), 3.0)
		if i % 6 == 0:
			_rod(p, Vector3(at.x, at.y + (top - at.y) * 0.5, at.z), 0.012, BRASS, 4)
	_rod(at + Vector3.UP * (top - at.y) * 0.5, Vector3(at.x, top, at.z), 0.02, BRASS, 5)
	if real:
		_lamps.append(at - Vector3.UP * 0.05)
