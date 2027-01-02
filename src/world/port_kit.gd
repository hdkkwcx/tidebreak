class_name PortKit
extends MerceryKit
## What the houses of Tarrowmouth share: basalt, pale stone, green copper, brass, and everything that is round. Same space as SiteKit.
## Angles run anticlockwise as seen from above, from 0 at +x; -90 degrees looks away from the front.

const ASHLAR := Color(1.0, 0.98, 0.92)  # blocks of pale stone, on layer 13
const PALE := Color(0.84, 0.73, 0.56)
const TRIM := Color(0.97, 0.89, 0.74)
const COPPER := Color(0.34, 0.66, 0.50)  # long out in the salt air
const COPPER_DARK := Color(0.19, 0.38, 0.33)
const GOLD := Color(0.93, 0.68, 0.28)
const IRONWORK := Color(0.10, 0.17, 0.17)
const SHEET := 8  # the layer of copper laid in seamed sheets
const LIGHT := Color(1.0, 0.60, 0.25)  # of all that is lit from within

var civic: CivicKit  # the same plot, for what the public buildings are made of


func _init(with: SiteKit) -> void:
	civic = with if with is CivicKit else CivicKit.new(with)
	super(civic)


## The look of the great panes, for WarmUp.
static func pane_look() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/lantern.gdshader")
	return look


# --- Round things -------------------------------------------------------------------------------------------------

static func polar(at: Vector3, angle: float, radius: float, y := 0.0) -> Vector3:
	return at + Vector3(cos(angle) * radius, y, -sin(angle) * radius)


## A strip round `at` from one radius and height to another, smooth to the light. It is seen from outside, or from within with `inside`.
## radii and heights count from `at`.
func band(at: Vector3, r0: float, y0: float, r1: float, y1: float, sides: int, colour: Color, layer := 11, inside := false, from := 0.0, to := TAU, into: MeshBatch = null) -> void:
	var batch := into if into else _solid
	var tint := paint(colour, layer)
	var slope := Vector2(y1 - y0, r0 - r1).normalized()  # of the normal: outward, up
	var side := -1.0 if inside else 1.0
	for i in sides:
		var a := lerpf(from, to, float(i) / sides)
		var b := lerpf(from, to, (i + 1.0) / sides)
		var p: Array[Vector3] = [polar(at, a, r0, y0), polar(at, b, r0, y0), polar(at, b, r1, y1), polar(at, a, r1, y1)]
		var n: Array[Vector3] = []
		for angle: float in [a, b, b, a]:
			n.append(_xf.basis * (Vector3(cos(angle) * slope.x, slope.y, -sin(angle) * slope.x) * side))
		if inside:
			p = [p[1], p[0], p[3], p[2]]
			n = [n[1], n[0], n[3], n[2]]
		var first := batch.points.size()
		var u := CivicKit.PLAIN
		batch.quad(_xf * p[0], _xf * p[1], _xf * p[2], _xf * p[3], tint, u, u, u, u)
		for k in 4:
			batch.normals[first + k] = n[k]


## A flat ring. It faces up, or down.
func ring(at: Vector3, inner: float, outer: float, y: float, sides: int, colour: Color, layer := 11, down := false, from := 0.0, to := TAU) -> void:
	for i in sides:
		var a := lerpf(from, to, float(i) / sides)
		var b := lerpf(from, to, (i + 1.0) / sides)
		if down:
			_four(polar(at, a, inner, y), polar(at, b, inner, y), polar(at, b, outer, y), polar(at, a, outer, y), colour, layer)
		else:
			_four(polar(at, b, inner, y), polar(at, a, inner, y), polar(at, a, outer, y), polar(at, b, outer, y), colour, layer)


## A hoop of stone or metal with a square section, seen from everywhere.
func hoop(at: Vector3, inner: float, outer: float, y0: float, y1: float, sides: int, colour: Color, layer := 11) -> void:
	band(at, outer, y0, outer, y1, sides, colour, layer)
	band(at, inner, y0, inner, y1, sides, colour, layer, true)
	ring(at, inner, outer, y1, sides, colour, layer)
	ring(at, inner, outer, y0, sides, colour, layer, true)


## Between a circle and the box of half the size `half` round it, in x and z: a ceiling, a roof. Its corners are cut a little.
func spandrel(at: Vector3, radius: float, half: Vector2, y: float, colour: Color, layer := 11, down := false) -> void:
	const SIDES := 64
	for i in SIDES:
		var a := TAU * i / SIDES
		var b := TAU * (i + 1) / SIDES
		var far := func(angle: float) -> float: return minf(half.x / maxf(absf(cos(angle)), 0.0001), half.y / maxf(absf(sin(angle)), 0.0001))
		if down:
			_four(polar(at, a, radius, y), polar(at, b, radius, y), polar(at, b, far.call(b), y), polar(at, a, far.call(a), y), colour, layer)
		else:
			_four(polar(at, b, radius, y), polar(at, a, radius, y), polar(at, a, far.call(a), y), polar(at, b, far.call(b), y), colour, layer)


## Corners run anticlockwise as seen from the front.
func _four(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color, layer := 11) -> void:
	var u := CivicKit.PLAIN
	_solid.quad(_xf * a, _xf * b, _xf * c, _xf * d, paint(colour, layer), u, u, u, u)


## Great glass that glows by night, seen from the front only. strength is how brightly.
func lantern(a: Vector3, b: Vector3, c: Vector3, d: Vector3, strength := 1.5, colour := LIGHT, low := 0.0, high := 1.0) -> void:
	var tint := Color(colour.r, colour.g, colour.b, strength * 0.25)
	var apart := _random.randf()
	_parts.lantern.quad(_xf * a, _xf * b, _xf * c, _xf * d, tint, Vector2(apart, low), Vector2(apart, low), Vector2(apart, high), Vector2(apart, high))


## The space at an angle on a circle: x along it, y up, z out.
static func on_ring(at: Vector3, angle: float, radius: float, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle + PI * 0.5), polar(at, angle, radius, y))


func _tilted(at: Transform3D, low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	_solid.box(_xf * at, low, high, paint(colour, layer), faces, 20.0)


## Only the obstacle, in a space of its own.
func _stop(at: Transform3D, low: Vector3, high: Vector3, made_of := &"stone") -> void:
	_parts.boxes.append([_xf * at * Transform3D(Basis.IDENTITY, (low + high) * 0.5), high - low, made_of])


## Solid ground in the shape of a disc of 16 sides, for floors that SiteKit.column would leave without an edge.
func slab(at: Vector3, radius: float, y0: float, y1: float) -> void:
	var half := radius * tan(PI / 16.0)
	for i in 8:
		_stop(on_ring(at, TAU * i / 16.0, 0.0), Vector3(-half, y0, -radius), Vector3(half, y1, radius))


## A small dome of copper under a ball and a spike of brass.
func cupola(at: Vector3, radius: float, tall: float, sides := 20, spike := 2.4) -> void:
	hoop(at, radius * 0.8, radius * 1.12, -0.25, 0.0, sides, TRIM)
	var last := Vector2(radius, 0.0)
	for i in range(1, 8):
		var u := PI * 0.5 * i / 7.0
		var next := Vector2(maxf(radius * cos(u), 0.12), tall * sin(u))
		band(at, last.x, last.y, next.x, next.y, sides, COPPER, SHEET)
		last = next
	for i in 8:
		var a := TAU * i / 8.0
		for k in 5:
			var u := PI * 0.5 * k / 5.0
			var v := PI * 0.5 * (k + 1) / 5.0
			_rod(polar(at, a, radius * cos(u) + 0.03, tall * sin(u)), polar(at, a, radius * cos(v) + 0.03, tall * sin(v)), 0.06, COPPER_DARK, 4)
	_finial(at + Vector3.UP * tall, radius * 0.11, spike)


func _finial(at: Vector3, size: float, spike: float) -> void:
	_rod(at - Vector3.UP * 0.2, at + Vector3.UP * spike, maxf(size * 0.3, 0.035), GOLD, 5)
	civic.ball(at + Vector3.UP * spike * 0.35, size * 1.25, GOLD, 10)
	civic.ball(at + Vector3.UP * spike * 0.72, size * 0.7, GOLD, 8)


# --- Steps and arches ---------------------------------------------------------------------------------------------

## Steps up along x or z between two heights. from and to are the lower and the upper edge, wide the other way.
func flight(from: Vector3, to: Vector3, wide: float, colour := BASALT, layer := 16) -> void:
	var way := Vector3(to.x - from.x, 0, to.z - from.z)
	var along := absf(way.x) > absf(way.z)
	var side := (Vector3(0, 0, 1) if along else Vector3(1, 0, 0)) * wide * 0.5
	var count := maxi(roundi((to.y - from.y) / 0.15), 1)
	for i in count:
		var a := from + way * (float(i) / count)
		var b := from + way
		var low := (a - side).min(b + side).min(b - side).min(a + side)
		var high := (a - side).max(b + side).max(b - side).max(a + side)
		low.y = from.y - 0.3
		high.y = lerpf(from.y, to.y, (i + 1.0) / count)
		kit.box(low, high, colour, layer, 63 - 8)
		if i < count:  # a pale nosing, so that one sees where the next step begins
			var lip := way.normalized() * 0.05
			var p := (a - side).min(a + side + lip).min(a - side + lip)
			var q := (a + side).max(a - side + lip).max(a + side + lip)
			p.y = high.y - 0.03
			q.y = high.y + 0.006
			kit.box(p, q, TRIM, 11, 63 - 8)
	var hull := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		for p: Vector3 in [from - way.normalized() * 0.08, Vector3(to.x, to.y, to.z), from - Vector3.UP * 0.6, Vector3(to.x, from.y - 0.6, to.z)]:
			hull.append(_xf * (p + side * s))
	_parts.hulls.append(hull)


## Light bars in a round-headed opening, and glass between them: the half-moon over its springing, seen from `out`. tall: of an oval one.
func fan(middle: Vector3, out: Vector3, radius: float, strength := 1.6, rays := 6, colour := IRONWORK, tall := 0.0) -> void:
	var x := Vector3.UP.cross(out)
	var rise := (tall if tall > 0.0 else radius) / radius
	var at := func(angle: float, r: float) -> Vector3: return middle + x * cos(angle) * r + Vector3.UP * sin(angle) * r * rise
	const STEPS := 12
	for i in STEPS / 2:
		var a := PI * i * 2.0 / STEPS
		lantern(middle, at.call(a, radius), at.call(a + PI / STEPS, radius), at.call(a + PI * 2.0 / STEPS, radius), strength, LIGHT, 0.0, 0.8)
	for i in STEPS:
		for r: float in [radius - 0.05, radius * 0.5]:
			_rod(at.call(PI * i / STEPS, r), at.call(PI * (i + 1) / STEPS, r), 0.06, colour, 4)
	for i in range(1, rays):
		_rod(at.call(PI * i / rays, radius * 0.12), at.call(PI * i / rays, radius), 0.045, colour, 4)
	_rod(middle - x * radius, middle + x * radius, 0.1, colour, 4)


## Upright panes below such a half-moon or anywhere else, with bars. a and b as one looks at it from outside, left to right.
func panes(a: Vector3, b: Vector3, high: float, lights: int, rows: int, strength := 1.6, colour := IRONWORK, solid := true) -> void:
	for i in lights:
		var p := a.lerp(b, float(i) / lights)
		var q := a.lerp(b, (i + 1.0) / lights)
		for k in rows:
			var low := Vector3.UP * high * k / rows
			var top := Vector3.UP * high * (k + 1) / rows
			lantern(p + low, q + low, q + top, p + top, strength, LIGHT, float(k) / rows, (k + 1.0) / rows)
	for i in lights + 1:
		var p := a.lerp(b, float(i) / lights)
		_rod(p, p + Vector3.UP * high, 0.05, colour, 4)
	for k in rows + 1:
		_rod(a + Vector3.UP * high * k / rows, b + Vector3.UP * high * k / rows, 0.04, colour, 4)
	if solid:
		var along := b - a
		_parts.boxes.append([_xf * Transform3D(Basis.looking_at(along.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * high * 0.5), Vector3(0.14, high, along.length()), &"glass"])


## A light on the ground that throws its beam up at something: real when near, like all street lamps.
func uplight(at: Vector3, toward: Vector3) -> void:
	var beam := (toward - at).normalized()
	var x := beam.cross(Vector3.UP if absf(beam.y) < 0.95 else Vector3.RIGHT).normalized()
	var turn := Basis(x, -beam, x.cross(-beam))
	# City hangs the light of a lamp at (0, 6.1, -1.6) in the lamp's own space.
	_parts.lamps.append(kit.site.front * Transform3D(turn, at - turn * Vector3(0, 6.1, -1.6)))
	kit.column(at, 0.16, 0.2, 0.22, IRONWORK, 8, 11, false)
	kit.light(at + Vector3(-0.1, 0.22, -0.1), at + Vector3(0.1, 0.25, 0.1), LIGHT, 0.3, 6.0)


## A lamp on a tall post of iron with three globes, really lit when near.
func standard(at: Vector3, tall := 4.6) -> void:
	kit.column(at, 0.28, 0.2, 0.5, IRONWORK, 8, 11, false)
	kit.column(at + Vector3.UP * 0.5, 0.09, 0.06, tall - 0.5, IRONWORK, 8, 11, false)
	kit.wall(at - Vector3(0.18, 0, 0.18), at + Vector3(0.18, 2.4, 0.18), &"metal")
	for side: float in [-1.0, 0.0, 1.0]:
		var globe := at + Vector3(side * 0.62, tall + (0.35 if side == 0.0 else -0.05), 0)
		if side != 0.0:
			kit.rod(at + Vector3.UP * (tall - 0.45), globe - Vector3.UP * 0.22, 0.035, IRONWORK, 5)
		kit.column(globe - Vector3.UP * 0.24, 0.07, 0.14, 0.06, GOLD, 8, 11, false)
		_globe(globe, 0.2)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, at + Vector3(0, tall - 6.1, 1.6)))


## A ball of light.
func _globe(at: Vector3, radius: float, day := 0.9, night := 3.0, colour := Color(1.0, 0.76, 0.48), rows := 4) -> void:
	var from := _parts.glow.points.size()
	for k in rows:
		var u0 := -PI * 0.5 + PI * k / rows
		var u1 := -PI * 0.5 + PI * (k + 1) / rows
		_parts.glow.column(Transform3D(_xf.basis, _xf * at), maxf(cos(u0), 0.001) * radius, maxf(cos(u1), 0.001) * radius, sin(u0) * radius, sin(u1) * radius, rows * 2, colour, false)
	for i in range(from, _parts.glow.points.size()):
		_parts.glow.uvs[i] = Vector2(day, night)


## A ring of light round something, as thin or as tall as one likes.
func halo(at: Vector3, radius: float, y0: float, y1: float, sides: int, colour := LIGHT, day := 0.5, night := 3.0) -> void:
	var from := _parts.glow.points.size()
	_parts.glow.column(Transform3D(_xf.basis, _xf * at), radius, radius, y0, y1, sides, colour, false)
	for i in range(from, _parts.glow.points.size()):
		_parts.glow.uvs[i] = Vector2(day, night)


## Somebody who goes to and fro along points of the plot, stopping here and there. wet: also in the rain, as indoors.
func _walker(points: Array[Vector3], hours: Vector2, share: float, days := 0, role := &"civilian", wet := true) -> void:
	kit.spot(points[0], 0.0, &"Stand", role, hours, share, days, not wet)
	var one: DailyLife.Spot = _parts.spots[-1]
	for p in points:
		one.way.append(kit.site.front * (p + Vector3.UP * 0.1))
	one.at.origin = one.way[0]
	one.goes = &"lap"
	one.pace = 1.3
	one.rest = 0.25


# --- Things that lie about in a port ------------------------------------------------------------------------------

## A trunk or a case, of five kinds.
func _case(at: Vector3, kind: int, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		var size: Vector3 = [Vector3(0.9, 0.52, 0.5), Vector3(0.66, 0.44, 0.26), Vector3(0.8, 0.36, 0.5), Vector3(0.5, 0.6, 0.42), Vector3(0.95, 0.62, 0.55)][kind % 5]
		var colour: Color = [Color(0.42, 0.25, 0.14), Color(0.16, 0.30, 0.30), Color(0.58, 0.42, 0.24), Color(0.46, 0.14, 0.12), Color(0.20, 0.21, 0.24)][kind % 5]
		_box(Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3(size.x * 0.5, size.y, size.z * 0.5), colour)
		for x: float in [-0.3, 0.3]:
			_box(Vector3(size.x * x - 0.03, -0.0, -size.z * 0.5 - 0.008), Vector3(size.x * x + 0.03, size.y + 0.008, size.z * 0.5 + 0.008), colour.darkened(0.45))
		_box(Vector3(-0.08, size.y * 0.55, -size.z * 0.5 - 0.02), Vector3(0.08, size.y * 0.72, -size.z * 0.5), GOLD))


## Shopkeeper's scales: a dial over a pan of steel.
func _scales(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_box(Vector3(-0.17, 0, -0.14), Vector3(0.17, 0.1, 0.14), Color(0.12, 0.26, 0.25))
		_box(Vector3(-0.04, 0.1, -0.03), Vector3(0.04, 0.3, 0.05), Color(0.12, 0.26, 0.25))
		_drum_flat(Vector3(0, 0.44, -0.04), 0.16, CREAM)
		_drum_flat(Vector3(0, 0.44, -0.02), 0.18, GOLD)
		_rod(Vector3(0, 0.44, -0.07), Vector3(0.07, 0.54, -0.07), 0.008, RUST, 3)
		_drum(Vector3(0, 0.1, -0.02), 0.06, 0.06, STEEL, 8, 0.2))


# --- From afar ----------------------------------------------------------------------------------------------------

## A strip round a point, in WorldMap.Site.far: `glow` above 0 makes it a great pane as bright as that by night.
static func far_band(on: WorldMap.Site, at: Vector3, r0: float, y0: float, r1: float, y1: float, sides: int, colour: Color, glow := 0.0) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		on.far.quad(polar(at, a, r0, y0), polar(at, b, r0, y0), polar(at, b, r1, y1), polar(at, a, r1, y1), colour.srgb_to_linear() if glow <= 0.0 else colour)
		for k in 4:
			on.far.uv2s.append(Vector2(-4, glow) if glow > 0.0 else Vector2(-1, 0))


static func far_pane(on: WorldMap.Site, a: Vector3, b: Vector3, c: Vector3, d: Vector3, glow := 1.5, colour := LIGHT) -> void:
	on.far.quad(a, b, c, d, colour)
	for k in 4:
		on.far.uv2s.append(Vector2(-4, glow))


## A box of one colour without windows.
static func far_box(on: WorldMap.Site, low: Vector3, high: Vector3, colour: Color) -> void:
	var from := on.far.points.size()
	on.far.box(Transform3D.IDENTITY, low, high, colour.srgb_to_linear(), 63 - 8)
	for i in on.far.points.size() - from:
		on.far.uv2s.append(Vector2(-1, 0))
