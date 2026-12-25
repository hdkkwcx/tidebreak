class_name Tower
extends RefCounted
## The skyline of the Mercery: where its office towers stand, and nine ways of building one. design() gives a Building its masses.
## What masses cannot say (crowns, piers, canopies, machines on the roof, lights) is drawn by the same code near and far, so that a
## tower keeps its outline when it comes into range. Lives only as long as one call. Building space as in Building.

## [road, side of it, metres along it, width, depth, set back, floors, form, palette, name over the door]
const TABLE: Array[Array] = [
	["G00", "G10", -1.0, 48.0, 30.0, 30.0, 4.0, 24, &"drum", 1, "MARROWFIELD ASSURANCE"],
	["G10", "G20", -1.0, 62.0, 34.0, 30.0, 4.0, 29, &"steps", 0, "PELLAMY HOUSE"],
	["G20", "G30", -1.0, 62.0, 30.0, 28.0, 4.0, 21, &"facet", 2, "VANE SKERRY PARTNERS"],
	["G00", "G10", 1.0, 42.0, 36.0, 32.0, 4.0, 30, &"pair", 3, "HALYARD MUTUAL"],
	["G00", "G10", 1.0, 104.0, 30.0, 30.0, 4.0, 19, &"frame", 5, "THORNBY QUILL"],
	["G10", "G20", 1.0, 40.0, 30.0, 34.0, 4.0, 26, &"prow", 1, "CORRAN & VEIL SHIPPING"],
	["G10", "G20", 1.0, 110.0, 30.0, 30.0, 4.0, 32, &"facet", 4, "THE TALLYSTONE"],
	["G20", "G30", 1.0, 48.0, 34.0, 30.0, 4.0, 27, &"blade", 2, "LARKMOOR TELEGRAPH"],
	["G01", "G11", -1.0, 42.0, 38.0, 34.0, 4.0, 22, &"terraces", 6, "SALTERN MARINE"],
	["G01", "G11", -1.0, 108.0, 28.0, 30.0, 4.0, 17, &"slab", 7, "OXBOW NOTARIES"],
	["G21", "G31", -1.0, 44.0, 34.0, 34.0, 4.0, 30, &"drum", 2, "EBB & FERRANT"],
	["G21", "G31", -1.0, 106.0, 32.0, 30.0, 4.0, 18, &"frame", 0, "UMBER EXCHANGE"],
	["G01", "G11", 1.0, 118.0, 26.0, 28.0, 4.0, 14, &"steps", 5, "QUARRENDER HOUSE"],
	["G21", "G31", 1.0, 112.0, 32.0, 34.0, 4.0, 25, &"prow", 3, "ORRIN SOUND UNDERWRITERS"],
	["G12", "G22", -1.0, 33.0, 32.0, 27.0, 3.5, 23, &"steps", 7, "FATHOM INSURANCE"],
	["G12", "G22", -1.0, 118.0, 32.0, 27.0, 3.5, 28, &"blade", 4, "TERN & LOWMARK"],
	["G02", "G12", 1.0, 56.0, 36.0, 32.0, 4.0, 29, &"pair", 6, "THE GANNETRY"],
	["G22", "G32", 1.0, 60.0, 34.0, 28.0, 4.0, 20, &"slab", 1, "STILLWATER HOLDINGS"],
]
## [wall, its layer, trim and spandrels, metal, coat of the panes]
const PALETTES: Array[Array] = [
	[Color(0.88, 0.79, 0.63), 11, Color(0.34, 0.29, 0.22), Color(0.22, 0.20, 0.17), 0.33],
	[Color(0.94, 0.94, 0.91), 11, Color(0.24, 0.30, 0.34), Color(0.72, 0.74, 0.74), 0.27],
	[Color(0.54, 0.64, 0.61), 11, Color(0.10, 0.22, 0.22), Color(0.46, 0.55, 0.53), 0.22],
	[Color(0.50, 0.36, 0.26), 11, Color(0.22, 0.15, 0.10), Color(0.42, 0.28, 0.17), 0.40],
	[Color(1.36, 1.56, 1.95), 16, Color(0.17, 0.18, 0.20), Color(0.62, 0.64, 0.64), 0.46],
	[Color(0.80, 0.46, 0.33), 11, Color(0.88, 0.82, 0.72), Color(0.20, 0.17, 0.15), 0.33],
	[Color(0.74, 0.80, 0.74), 11, Color(0.22, 0.32, 0.29), Color(0.26, 0.31, 0.30), 0.22],
	[Color(0.78, 0.60, 0.54), 11, Color(0.38, 0.27, 0.24), Color(0.30, 0.24, 0.21), 0.40],
]
const RISE := 3.7
const HALL := 6.6
## Meridian House: its street level and roof garden are built by MeridianHouse, the floors between by this.
const MERIDIAN_HALL := 8.0
const MERIDIAN_FLOORS := 36
const DECK := MERIDIAN_HALL + MERIDIAN_FLOORS * RISE  # 141.2 m, where one stands on the roof
const WARM := Color(1.0, 0.74, 0.44)
const COOL := Color(0.62, 0.86, 1.0)

var b: Building
var w: float  # half the width
var d: float

var _parts: CityParts  # near
var _batch: MeshBatch  # far
var _xf: Transform3D
var _mark := 0.0  # what a far building's vertices carry as alpha


func _init(building: Building) -> void:
	b = building
	w = b.lot.width * 0.5
	d = b.lot.depth


## Puts the towers on their lots, before anything else is built along those streets.
static func plan(map: SkelmarMap, lots: SkelmarLots) -> void:
	for i in TABLE.size():
		var row := TABLE[i]
		var road := map.road_between(row[0], row[1])
		var placed := false
		for slide: float in [0.0, 3.0, -3.0, 6.0, -6.0, 10.0, -10.0, 15.0, -15.0]:
			var front := map.frontage(road, row[2], row[3] + slide)
			front.origin += front.basis.z * float(row[6])
			if lots._fits(front, row[4], row[5]):
				lots._add(road, front, row[4], row[5], row[7], &"office", &"")
				map.lots[-1].design = i
				placed = true
				break
		if not placed:
			push_error("No room for " + String(row[10]))


## The height of the roof one could stand on, without crowns and masts.
static func roof_of(building: Building) -> float:
	var most := 0.0
	for mass in building.masses:
		most = maxf(most, mass.top())
	return most


# --- Masses ------------------------------------------------------------------------------------------------------

func design() -> void:
	b.plinth_height = 0.4
	b.shops = false
	match b.lot.style:
		&"meridian": _meridian()
		&"bank": _bank()
		&"grand_hotel": _hotel()
		_:
			var row := TABLE[b.lot.design]
			_dress(PALETTES[row[9]])
			call("_" + String(row[8]))


func _dress(palette: Array) -> void:
	b._paint(palette[0], palette[1], palette[2], 11, Color(0.14, 0.15, 0.16), Color(0.42, 0.42, 0.43), 11)
	b.metal = MeshBatch.tint(palette[3], 11)
	b.use = palette[4]


## A stack of floors with the same skin all round.
func _shaft(x0: float, x1: float, z0: float, z1: float, y: float, floors: int, skin: Array, roof := &"flat", bay := 4.5) -> Building.Mass:
	var mass := b._mass(x0, x1, z0, z1, y, maxi(floors, 1), RISE)
	mass.front = skin
	mass.back = skin
	mass.sides = skin
	mass.bay = bay
	mass.roof = roof
	mass.parapet = 1.3
	return mass


## The street floor: glass on three sides, deliveries at the back.
func _hall(x0: float, x1: float, z0: float, z1: float, ring := PackedVector2Array()) -> Building.Mass:
	var mass := b._mass(x0, x1, z0, z1, 0.0, 1, HALL)
	mass.ground = &"lobby"
	mass.sides = [&"lobby"]
	mass.front = [&"lobby"]
	mass.back = [&"roller", &"louvre", &"blank"]
	mass.ring = ring
	var span := x1 - x0
	if not ring.is_empty():
		span = 0.0
		for i in ring.size():  # the side that looks at the street
			var step := ring[(i + 1) % ring.size()] - ring[i]
			if absf(step.y) < 0.01 and step.x < 0.0:
				span = -step.x
		mass.back = [&"lobby"]
	mass.bay = 4.6 if span < 1.0 else span / (floorf(span / 4.6 / 2.0) * 2.0 + 1.0)  # an odd number, so that the door is in the middle
	mass.roof = &"terrace"
	mass.parapet = 1.0
	return mass


## A rectangle with its corners cut off.
static func octagon(x0: float, x1: float, z0: float, z1: float, cut: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x1 - cut, z0), Vector2(x0 + cut, z0), Vector2(x0, z0 + cut), Vector2(x0, z1 - cut), Vector2(x0 + cut, z1), Vector2(x1 - cut, z1),
		Vector2(x1, z1 - cut), Vector2(x1, z0 + cut)])


static func circle(cx: float, cz: float, radius: float, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		var a := TAU * (i - 0.5) / sides  # half a side round, so that one of them faces the street squarely
		out.append(Vector2(cx - sin(a) * radius, cz - cos(a) * radius))
	return out


## Pointed towards the street like a ship.
static func bow(x0: float, x1: float, z0: float, z1: float, nose: float, flat: float) -> PackedVector2Array:
	var cx := (x0 + x1) * 0.5
	return PackedVector2Array([Vector2(cx + flat, z0), Vector2(cx - flat, z0), Vector2(x0, z0 + nose), Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0 + nose)])


func _steps() -> void:
	_hall(-w, w, 0.0, d)
	var left := b.lot.floors - 2
	var y := HALL
	for step in 3:
		var floors := [left / 2, left / 3, left - left / 2 - left / 3][step] as int
		var inset := 1.0 + step * 2.7
		y = _shaft(-w + inset, w - inset, inset, d - inset, y, floors, [&"fins"], &"terrace" if step < 2 else &"flat", 4.0).top()


func _drum() -> void:
	var r := minf(w, d * 0.5)
	_hall(-r + 2.0, r - 2.0, d * 0.5 - r + 2.0, d * 0.5 + r - 2.0, circle(0.0, d * 0.5, r - 2.0, 16))
	var floors := b.lot.floors - 2
	var body := _shaft(-r, r, d * 0.5 - r, d * 0.5 + r, HALL, floors - 4, [&"ribbon"], &"terrace", 6.0)
	body.ring = circle(0.0, d * 0.5, r, 20)
	var crown := _shaft(-r + 3.6, r - 3.6, d * 0.5 - r + 3.6, d * 0.5 + r - 3.6, body.top(), 4, [&"glazed"], &"flat", 5.0)
	crown.ring = circle(0.0, d * 0.5, r - 3.6, 20)


func _facet() -> void:
	_hall(-w + 1.5, w - 1.5, 1.5, d - 1.5, octagon(-w + 1.5, w - 1.5, 1.5, d - 1.5, 4.2))
	var left := b.lot.floors - 2
	var y := HALL
	for step in 3:  # the corners are cut deeper the higher it goes
		var floors := [left / 3, left / 3, left - left / 3 * 2][step] as int
		var x := w - step * 0.9
		var mass := _shaft(-x, x, step * 0.9, d - step * 0.9, y, floors, [&"curtain"], &"terrace" if step < 2 else &"flat")
		mass.ring = octagon(mass.x0, mass.x1, mass.z0, mass.z1, 3.0 + step * 3.0)
		mass.parapet = 0.5 if step < 2 else 1.6
		y = mass.top()


func _pair() -> void:
	_hall(-w, w, 0.0, d)
	var left := b.lot.floors - 2
	_shaft(-w + 0.8, -1.6, 1.0, d - 5.0, HALL, left, [&"curtain"])
	_shaft(1.6, w - 0.8, 5.0, d - 1.0, HALL, left * 3 / 4, [&"curtain"], &"terrace")
	var neck := _shaft(-1.7, 1.7, 8.0, d - 8.0, HALL, left * 3 / 4 - 2, [&"glazed"], &"flat", 3.4)
	neck.parapet = 0.3


func _frame() -> void:
	_hall(-w + 1.8, w - 1.8, 1.8, d - 1.8)
	_shaft(-w, w, 0.0, d, HALL, b.lot.floors - 4, [&"grid"], &"terrace", 3.8)
	var top := _shaft(-w + 4.0, w - 4.0, 4.0, d - 4.0, HALL + (b.lot.floors - 4) * RISE, 2, [&"glazed"])
	top.parapet = 0.4


func _prow() -> void:
	_hall(-w + 1.0, w - 1.0, 3.0, d - 1.0, bow(-w + 1.0, w - 1.0, 3.0, d - 1.0, 9.0, 3.4))
	var body := _shaft(-w, w, 0.0, d, HALL, b.lot.floors - 5, [&"glazed"], &"terrace")
	body.ring = bow(-w, w, 0.0, d, 10.0, 2.2)
	body.parapet = 0.6
	var top := _shaft(-w + 2.5, w - 2.5, 6.0, d, body.top(), 3, [&"glazed"])
	top.ring = bow(-w + 2.5, w - 2.5, 6.0, d, 9.0, 1.6)


func _slab() -> void:
	_hall(-w, w, 0.0, d)
	var floors := b.lot.floors - 2
	_shaft(-w + 1.6, w - 1.6, 4.0, d * 0.5, HALL, floors, [&"ribbon"])
	_shaft(-w + 5.0, w - 1.6, d * 0.5, d - 3.0, HALL, floors - 5, [&"ribbon"], &"terrace")


func _blade() -> void:
	_hall(-w, w, 0.0, d)
	var body := _shaft(-w + 1.2, w - 1.2, 2.0, d - 2.0, HALL, b.lot.floors - 4, [&"curtain"], &"flat")
	body.parapet = 0.2


func _terraces() -> void:
	_hall(-w, w, 0.0, d)
	var floors := b.lot.floors - 2
	_shaft(-w + 1.0, w - 1.0, d * 0.6, d - 1.0, HALL, floors, [&"glazed"])
	for step in 5:  # down the side that gets the sun, each roof a garden
		var x1 := lerpf(w - 1.0, -w + 9.0, step / 5.0)
		var tall := floors * (step + 2) / 7
		var from := 0 if step == 0 else floors * (step + 1) / 7
		var mass := _shaft(-w + 1.0, x1, 1.5, d * 0.6, HALL + from * RISE, tall - from, [&"ribbon"], &"terrace")
		mass.parapet = 1.0


func _meridian() -> void:
	b._paint(Color(0.93, 0.90, 0.83), 11, Color(0.15, 0.19, 0.21), 11, Color(0.14, 0.15, 0.16), Color(0.5, 0.5, 0.5), 11)
	b.metal = MeshBatch.tint(Color(0.60, 0.46, 0.27), 11)
	b.use = 0.27
	var hall := b._mass(-15.0, 15.0, 4.5, 36.0, 0.0, 1, MERIDIAN_HALL)
	hall.far_only = true
	hall.roof = &"none"
	hall.ground = &"lobby"
	hall.front = [&"lobby"]
	hall.sides = [&"lobby"]
	var low := MERIDIAN_FLOORS * 2 / 3
	var body := _shaft(-21.0, 21.0, 3.0, 37.0, MERIDIAN_HALL, low, [&"curtain"], &"terrace", 4.0)
	body.ring = octagon(-21.0, 21.0, 3.0, 37.0, 7.0)
	body.parapet = 0.9
	var upper := _shaft(-19.0, 19.0, 5.0, 36.0, body.top(), MERIDIAN_FLOORS - low, [&"curtain"], &"terrace", 4.0)
	upper.ring = octagon(-19.0, 19.0, 5.0, 36.0, 7.0)
	upper.parapet = 0.35  # the terrace has a railing of its own


func _bank() -> void:
	b._paint(Color(0.90, 0.85, 0.74), 11, Color(0.94, 0.90, 0.80), 11, Color(0.16, 0.13, 0.10), Color(0.36, 0.50, 0.46), 8)
	b.use = 0.33
	var hall := b._mass(-w, w, 4.0, d, 0.0, 1, 9.0)
	hall.far_only = true
	hall.roof = &"none"
	hall.front = [&"window_tall"]
	hall.sides = [&"window_tall"]
	var upper := b._mass(-w, w, 4.0, d, 9.0, 2, 3.6)
	upper.front = [&"window_tall"]
	upper.sides = [&"window_tall"]
	upper.back = [&"window"]
	upper.bay = 3.4
	upper.band = 0.2
	upper.parapet = 1.3


func _hotel() -> void:
	b._paint(Color(0.86, 0.74, 0.62), 11, Color(0.93, 0.89, 0.80), 11, Color(0.16, 0.24, 0.25), Color(0.4, 0.4, 0.42), 11)
	b.metal = MeshBatch.tint(Color(0.18, 0.17, 0.15), 11)
	var hall := b._mass(-w, w, 9.0, d, 0.0, 1, 5.6)
	hall.far_only = true
	hall.roof = &"none"
	hall.front = [&"window_wide"]
	hall.sides = [&"window_wide"]
	for part: Array in [[-w, -8.0, 9.0, 11], [-8.0, 8.0, 11.0, 13], [8.0, w, 9.0, 11]]:
		var mass := b._mass(part[0], part[1], part[2], d, 5.6, part[3], 3.2)
		mass.front = [&"balcony", &"window_tall"] if part[0] != -8.0 else [&"window_tall"]
		mass.back = [&"window"]
		mass.sides = [&"window_tall", &"blank"]
		mass.bay = 3.0 if part[0] != -8.0 else 3.2
		mass.band = 0.14
		mass.parapet = 1.2


# --- Drawing -----------------------------------------------------------------------------------------------------

func draw(parts: CityParts, xf: Transform3D) -> void:
	_parts = parts
	_xf = xf
	_details()


func draw_far(batch: MeshBatch, xf: Transform3D, mark: float) -> void:
	_batch = batch
	_xf = xf
	_mark = mark
	_details()


func _details() -> void:
	match b.lot.style:
		&"meridian": _meridian_details()
		&"bank": _bank_details()
		&"grand_hotel": _hotel_details()
		&"office":
			var row := TABLE[b.lot.design]
			for mass in b.masses:
				_corners(mass)
			_porch(row[10])
			call("_%s_details" % row[8])


func _palette() -> Array:
	return PALETTES[TABLE[b.lot.design][9]]


func _colour(colour: Color, layer: int) -> Color:
	if _parts:
		return MeshBatch.tint(colour, layer)
	var raw: Color = (colour * Building.LAYER_COLOUR[layer]).srgb_to_linear()
	raw.a = _mark
	return raw


func _into() -> MeshBatch:
	return _parts.solid if _parts else _batch


## Far quads need their second coordinates: a plain wall, or a lamp.
func _plain(kind := Vector2(-1, 0)) -> void:
	while _batch and _batch.uv2s.size() < _batch.points.size():
		_batch.uv2s.append(kind)


func _box(low: Vector3, high: Vector3, colour: Color, layer := 11, faces := 63) -> void:
	_into().box(_xf, low, high, _colour(colour, layer), faces, 5.0)
	_plain()


func _column(at: Vector3, low_radius: float, high_radius: float, tall: float, colour: Color, sides := 10, cap := true) -> void:
	_into().column(_xf * Transform3D(Basis.IDENTITY, at), low_radius, high_radius, 0.0, tall, sides, _colour(colour, 11), cap, 5.0)
	_plain()


func _rod(from: Vector3, to: Vector3, radius: float, colour: Color, sides := 4) -> void:
	_into().rod(_xf * from, _xf * to, radius, _colour(colour, 11), sides)
	_plain()


## A flat piece seen from both sides.
func _sheet(p: Vector3, q: Vector3, r: Vector3, s: Vector3, colour: Color, layer := 11) -> void:
	var u := Vector2(20, 1)
	_into().quad(_xf * p, _xf * q, _xf * r, _xf * s, _colour(colour, layer), u, u, u, u)
	_into().quad(_xf * q, _xf * p, _xf * s, _xf * r, _colour(colour, layer), u, u, u, u)
	_plain()


## A slab with the outline of a ring.
func _slab_of(ring: PackedVector2Array, low: float, high: float, colour: Color) -> void:
	var u := Vector2(20, 1)
	var c := _colour(colour, 11)
	for i in ring.size():
		var p := ring[i]
		var q := ring[(i + 1) % ring.size()]
		_into().quad(_xf * Vector3(p.x, low, p.y), _xf * Vector3(q.x, low, q.y), _xf * Vector3(q.x, high, q.y), _xf * Vector3(p.x, high, p.y), c, u, u, u, u)
	for i in range(1, ring.size() - 1, 2):
		var four: Array[Vector2] = [ring[0], ring[i], ring[i + 1], ring[mini(i + 2, ring.size() - 1)]]
		for y: float in [high, low]:
			var v := four.map(func(at: Vector2) -> Vector3: return _xf * Vector3(at.x, y, at.y))
			if y == high:
				_into().quad(v[0], v[1], v[2], v[3], c, u, u, u, u)
			else:
				_into().quad(v[3], v[2], v[1], v[0], c, u, u, u, u)
	_plain()


func _lamp(low: Vector3, high: Vector3, colour: Color, day: float, night: float) -> void:
	if _parts:
		_parts.light(_xf, low, high, colour, day, night)
	else:
		_batch.box(_xf, low, high, colour)
		_plain(Vector2(-3 if day < 0.0 else -2, night))


## A red light that warns aircraft.
func _beacon(at: Vector3, size := 0.22) -> void:
	_rod(at, at + Vector3.UP * 0.5, 0.05, Color(0.2, 0.2, 0.2))
	var grow := size if _parts else size * 1.8  # or it would be lost between the pixels
	_lamp(at + Vector3(-grow, 0.5, -grow), at + Vector3(grow, 0.5 + grow * 2.0, grow), Color(1.0, 0.05, 0.03), -1.6, 9.0)


## Posts where two walls meet, which also hide that panes lie a little back.
func _corners(mass: Building.Mass) -> void:
	if _parts == null or mass.y < 0.1:
		return
	var set_back: bool = mass.front[0] in [&"fins", &"grid"]
	var ring := mass.ring
	if ring.is_empty():
		ring = PackedVector2Array([Vector2(mass.x1, mass.z0), Vector2(mass.x0, mass.z0), Vector2(mass.x0, mass.z1), Vector2(mass.x1, mass.z1)])
	if ring.size() > 12 or mass.front[0] == &"grid":
		return
	var radius := 0.55 if set_back else 0.24
	for corner in ring:
		var foot := Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(corner.x, mass.y, corner.y))
		_parts.solid.column(_xf * foot, radius, radius, 0.0, mass.floors * mass.rise, 4 if set_back else 6, b.wall if set_back else b.metal, false, mass.y)


## What one meets at the street: a canopy with lamps under it, the name, and beds with shrubs.
func _porch(title: String) -> void:
	if _parts == null:
		return
	var hall := b.masses[0]
	var z := hall.z0
	var dark: Color = _palette()[3]
	var high := 3.35
	var out := z - 3.0
	_box(Vector3(-3.6, high, out), Vector3(3.6, high + 0.22, z + 0.1), dark)
	_box(Vector3(-3.7, high + 0.22, out - 0.1), Vector3(3.7, high + 0.3, z + 0.1), Color(0.8, 0.8, 0.78))
	for x: float in [-2.4, -0.8, 0.8, 2.4]:
		_lamp(Vector3(x - 0.16, high - 0.03, z - 1.7), Vector3(x + 0.16, high, z - 1.38), WARM, 0.8, 5.0)
	_box(Vector3(-3.6, high + 0.3, out + 0.05), Vector3(3.6, high + 1.2, out + 0.2), Color(0.10, 0.12, 0.13))
	_parts.lamps.append(b.lot.transform * Transform3D(Basis.IDENTITY, Vector3(0, -2.9, z - 0.6)))
	var size := minf(0.62, 6.6 / maxf(title.length() * 0.62, 1.0))
	_parts.words.append([title, _xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, high + 0.75, out + 0.02)), size, Color(0.96, 0.92, 0.82), 1.3, &"strong"])
	_parts.boxes.append([_xf * Transform3D(Basis.IDENTITY, Vector3(0, high + 0.15, (out + z) * 0.5)), Vector3(7.2, 0.3, z - out), &"metal"])
	# A forecourt in large slabs, and beds of stone with planting.
	for i in 6:
		var x := lerpf(-w, w, i / 6.0)
		_box(Vector3(x + 0.02, -0.5, minf(z - 0.02, 0.0) - float(TABLE[b.lot.design][6]) + 0.1), Vector3(x + w / 3.0 - 0.02, 0.02, z), Color(0.60, 0.60, 0.58) if i % 2 else Color(0.66, 0.65, 0.62), 11, 4 + 32)
	for side: float in [-1.0, 1.0]:
		var x0 := minf(side * (w - 0.6), side * 5.0)
		var x1 := maxf(side * (w - 0.6), side * 5.0)
		var bed := z - 1.9
		_box(Vector3(x0, 0.0, bed), Vector3(x1, 0.48, bed + 0.9), Color(1.44, 1.66, 2.07), 16)
		_box(Vector3(x0 + 0.1, 0.48, bed + 0.1), Vector3(x1 - 0.1, 0.5, bed + 0.8), Color(0.16, 0.12, 0.09))
		_parts.boxes.append([_xf * Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, 0.24, bed + 0.45)), Vector3(x1 - x0, 0.48, 0.9)])
		for i in int((x1 - x0) / 1.5):
			var at := b.lot.transform * Vector3(x0 + 0.9 + i * 1.5, 0.42, bed + 0.45)
			_parts.place(&"shrub", Transform3D(Basis(Vector3.UP, i * 2.1).scaled(Vector3.ONE * (0.42 + 0.06 * (i % 3))), at))


## Cooling towers, a lift house and pipes, with the arm that hangs out the window cleaners.
func _machines(mass: Building.Mass, y := -1.0) -> void:
	var x0 := mass.x0 + 3.0
	var x1 := mass.x1 - 3.0
	var z0 := mass.z0 + 3.0
	var z1 := mass.z1 - 3.0
	var at := mass.top() if y < 0.0 else y
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var grey := Color(0.56, 0.57, 0.57)
	_box(Vector3(cx - (x1 - x0) * 0.2, at, cz), Vector3(cx + (x1 - x0) * 0.2, at + 3.4, z1), grey, 8)
	_beacon(Vector3(cx, at + 3.4, z1 - 1.0))
	if _parts == null:
		return
	for i in 3:
		var x := lerpf(x0 + 1.0, cx - 1.0, i / 2.0)
		_box(Vector3(x - 1.0, at + 0.3, z0 + 0.4), Vector3(x + 1.0, at + 1.9, z0 + 2.6), Color(0.66, 0.67, 0.66), 8)
		_column(Vector3(x, at + 1.9, z0 + 1.5), 0.75, 0.68, 0.35, Color(0.30, 0.31, 0.32), 12)
	for i in 3:
		_rod(Vector3(x0, at + 0.4, cz - 1.0 - i * 0.35), Vector3(x1, at + 0.4, cz - 1.0 - i * 0.35), 0.1, Color(0.70, 0.70, 0.68), 6)
	_box(Vector3(x1 - 1.8, at + 0.2, z0 + 0.2), Vector3(x1 - 0.2, at + 1.6, z0 + 1.8), Color(0.72, 0.56, 0.20))
	_rod(Vector3(x1 - 1.0, at + 1.6, z0 + 1.0), Vector3(x1 + 2.0, at + 3.2, z0 - 3.6), 0.12, Color(0.72, 0.56, 0.20), 5)


func _mast(at: Vector3, tall: float, lamp := true) -> void:
	var grey := Color(0.30, 0.32, 0.33)
	_column(at, 0.42, 0.22, tall * 0.55, grey, 6)
	_column(at + Vector3.UP * tall * 0.55, 0.16, 0.07, tall * 0.45, grey, 5)
	for i in 3:
		_box(at + Vector3(-0.9, tall * (0.3 + i * 0.1), -0.08), at + Vector3(0.9, tall * (0.3 + i * 0.1) + 0.12, 0.08), grey)
	if lamp:
		_beacon(at + Vector3.UP * tall, 0.26)


## Stone piers that run up past the roof of each stage, and a lantern in an open hall on top.
func _steps_details() -> void:
	var stone: Color = _palette()[0]
	for i in range(1, b.masses.size()):
		var mass := b.masses[i]
		var up := 3.2 if i < 3 else 5.5
		for x: float in [mass.x0 + 0.6, mass.x1 - 0.6]:
			for z: float in [mass.z0 + 0.6, mass.z1 - 0.6]:
				_box(Vector3(x - 0.8, mass.top() - 9.0, z - 0.8), Vector3(x + 0.8, mass.top() + up, z + 0.8), stone, 11, 63 - 8)
				_box(Vector3(x - 0.55, mass.top() + up, z - 0.55), Vector3(x + 0.55, mass.top() + up + 1.4, z + 0.55), stone, 11, 63 - 8)
	var top := b.masses[-1]
	var y := top.top()
	var cx := 0.0
	var cz := (top.z0 + top.z1) * 0.5
	var a := (top.x1 - top.x0) * 0.32
	var c := (top.z1 - top.z0) * 0.32
	for i in 4:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(cx - a + i * a * 2.0 / 3.0 - 0.35, y, cz + side * c - 0.35), Vector3(cx - a + i * a * 2.0 / 3.0 + 0.35, y + 7.0, cz + side * c + 0.35), stone, 11, 63 - 8)
			if i in [1, 2]:
				_box(Vector3(cx + side * a - 0.35, y, cz - c + i * c * 2.0 / 3.0 - 0.35), Vector3(cx + side * a + 0.35, y + 7.0, cz - c + i * c * 2.0 / 3.0 + 0.35), stone, 11, 63 - 8)
	_lamp(Vector3(cx - a + 1.2, y + 0.4, cz - c + 1.2), Vector3(cx + a - 1.2, y + 6.4, cz + c - 1.2), WARM, 0.35, 1.5)
	_box(Vector3(cx - a - 0.8, y + 7.0, cz - c - 0.8), Vector3(cx + a + 0.8, y + 8.2, cz + c + 0.8), stone)
	_box(Vector3(cx - a * 0.6, y + 8.2, cz - c * 0.6), Vector3(cx + a * 0.6, y + 9.8, cz + c * 0.6), stone, 11, 63 - 8)
	_mast(Vector3(cx, y + 9.8, cz), 9.0)


## A bright ring floating over the roof, held by thin legs.
func _drum_details() -> void:
	var r := minf(w, d * 0.5)
	var cz := d * 0.5
	var body := b.masses[1]
	var top := b.masses[2]
	var pale: Color = _palette()[0]
	_slab_of(circle(0.0, cz, r + 0.35, 20), HALL - 0.6, HALL + 0.05, pale)
	_slab_of(circle(0.0, cz, r + 0.7, 20), body.top() + 1.2, body.top() + 1.7, pale)
	var ring := circle(0.0, cz, r - 1.6, 20)
	var inner := circle(0.0, cz, r - 2.6, 20)
	var y := top.top() + 3.2
	for i in 20:
		var j := (i + 1) % 20
		var p := func(from: PackedVector2Array, k: int, high: float) -> Vector3: return Vector3(from[k].x, high, from[k].y)
		_sheet(p.call(ring, i, y), p.call(ring, j, y), p.call(ring, j, y + 1.6), p.call(ring, i, y + 1.6), pale)
		_sheet(p.call(ring, i, y + 1.6), p.call(ring, j, y + 1.6), p.call(inner, j, y + 1.6), p.call(inner, i, y + 1.6), pale)
		var from: Vector3 = p.call(inner, i, y + 0.1)
		var to: Vector3 = p.call(inner, j, y + 0.1)
		if _parts:
			_parts.glow.rod(_xf * from, _xf * to, 0.3, COOL, 4)
			for k in range(_parts.glow.points.size() - 16, _parts.glow.points.size()):
				_parts.glow.uvs[k] = Vector2(0.4, 3.0)
		else:
			_batch.rod(_xf * from, _xf * to, 0.5, COOL, 4)
			_plain(Vector2(-2, 2.4))
		if i % 4 == 0:
			_rod(Vector3(ring[i].x * 0.86, top.top(), cz + (ring[i].y - cz) * 0.86), Vector3(ring[i].x, y, ring[i].y), 0.14, pale)
	_machines(top)
	if _parts:
		for i in 10:  # columns under the round tower, none before the door
			var at := circle(0.0, cz, r - 0.8, 10)[i]
			if absf(at.x) < 6.0 and at.y < cz:
				continue
			_column(Vector3(at.x, 0, at.y), 0.42, 0.42, HALL - 0.6, pale, 10, false)
			_parts.boxes.append([_xf * Transform3D(Basis.IDENTITY, Vector3(at.x, HALL * 0.5, at.y)), Vector3(0.7, HALL, 0.7)])


## The cut corners meet in a tall glass lantern with a needle on it.
func _facet_details() -> void:
	var top := b.masses[-1]
	var trim: Color = _palette()[2]
	var pale: Color = _palette()[3]
	_slab_of(octagon(-w - 0.2, w + 0.2, -0.2, d + 0.2, 3.1), HALL - 0.5, HALL + 0.05, pale)
	for i in range(1, 4):
		var mass := b.masses[i]
		var ring := octagon(mass.x0 - 0.35, mass.x1 + 0.35, mass.z0 - 0.35, mass.z1 + 0.35, 3.0 + (i - 1) * 3.0)
		_slab_of(ring, mass.top() - 0.4, mass.top() + 0.35, pale)
	var y := top.top()
	var cz := (top.z0 + top.z1) * 0.5
	var foot := octagon(top.x0 + 2.4, top.x1 - 2.4, top.z0 + 2.4, top.z1 - 2.4, 7.0)
	var tip := Vector3(0, y + 13.0, cz)
	for i in foot.size():
		var p := Vector3(foot[i].x, y, foot[i].y)
		var q := Vector3(foot[(i + 1) % foot.size()].x, y, foot[(i + 1) % foot.size()].y)
		var p1 := p.lerp(tip, 0.62)
		var q1 := q.lerp(tip, 0.62)
		_rod(p, p.lerp(tip, 0.7), 0.24, pale)
		_glass(p, q, q1, p1)
		_rod(p1, q1, 0.18, pale)
		if _parts:
			_rod(p.lerp(p1, 0.5), q.lerp(q1, 0.5), 0.1, trim)
	_lamp(Vector3(-2.2, y + 0.5, cz - 2.2), Vector3(2.2, y + 6.0, cz + 2.2), COOL, 0.3, 1.8)
	_mast(Vector3(0, y + 7.6, cz), 14.0)


## A sloping sheet of glass.
func _glass(p: Vector3, q: Vector3, r: Vector3, s: Vector3) -> void:
	var wide := p.distance_to(q)
	var tall := p.distance_to(s)
	if _parts:
		var use := b.use
		for i in maxi(roundi(wide / 3.0), 1):
			var n := maxi(roundi(wide / 3.0), 1)
			var from := float(i) / n
			var to := (i + 1.0) / n
			var h := absf(sin(i * 12.9 + p.x + p.y))
			_parts.glass.quad(_xf * p.lerp(q, from), _xf * p.lerp(q, to), _xf * s.lerp(r, to), _xf * s.lerp(r, from), Color(h, fposmod(h * 7.7, 1.0), fposmod(h * 3.3, 1.0), use),
				Vector2(0, 0), Vector2(3, 0), Vector2(3, 3.1), Vector2(0, 3.1))
	else:
		var c := _colour(_palette()[2], 11) if b.lot.style == &"office" else _colour(Color(0.15, 0.19, 0.21), 11)
		_batch.quad(_xf * p, _xf * q, _xf * r, _xf * s, c, Vector2(0, 1), Vector2(wide / 4.0, 1), Vector2(wide / 4.0, 1 + tall / RISE), Vector2(0, 1 + tall / RISE))
		_plain(Vector2(0.97, b.use))


## Two shafts tied by bridges; the taller ends in a screen of fins.
func _pair_details() -> void:
	var tall := b.masses[1]
	var low := b.masses[2]
	var metal: Color = _palette()[3]
	for part in [tall, low]:
		var mass: Building.Mass = part
		var count := 9
		for i in count + 1:
			var x := lerpf(mass.x0 + 0.1, mass.x1 - 0.1, float(i) / count)
			var up := 7.0 if mass == tall else 3.0
			for z: float in [mass.z0 + 0.1, mass.z1 - 0.1]:
				_box(Vector3(x - 0.09, mass.top() - 0.5, z - 0.35), Vector3(x + 0.09, mass.top() + up, z + 0.35), metal, 11, 63 - 8)
		if mass == tall:
			for z: float in [mass.z0 + 0.1, mass.z1 - 0.1]:
				_box(Vector3(mass.x0, mass.top() + 6.6, z - 0.4), Vector3(mass.x1, mass.top() + 7.1, z + 0.4), metal)
	_lamp(Vector3(tall.x0 + 0.6, tall.top() + 1.35, tall.z0 + 0.7), Vector3(tall.x1 - 0.6, tall.top() + 1.6, tall.z0 + 0.95), WARM, 0.4, 4.0)
	for share: float in [0.38, 0.72]:
		var y := HALL + roundf(low.floors * share) * RISE
		_box(Vector3(-2.4, y - 0.4, 6.4), Vector3(2.4, y + RISE + 0.2, 8.2), metal)
		if _parts:
			_lamp(Vector3(-1.6, y + 0.6, 6.36), Vector3(1.6, y + RISE - 0.6, 6.4), WARM, 0.15, 1.0)
	_machines(tall)
	_garden(low, 3.0)
	_mast(Vector3(tall.x0 + 4.0, tall.top(), tall.z1 - 5.0), 17.0)


## Trees and hedges on a roof one can see from higher up.
func _garden(mass: Building.Mass, edge := 1.6) -> void:
	if _parts == null:
		return
	var y := mass.top()
	_box(Vector3(mass.x0 + edge, y, mass.z0 + edge), Vector3(mass.x1 - edge, y + 0.5, mass.z0 + edge + 1.2), Color(0.55, 0.53, 0.48))
	var count := int((mass.x1 - mass.x0 - edge * 2.0) / 2.2)
	for i in count:
		var at := b.lot.transform * Vector3(mass.x0 + edge + 1.1 + i * 2.2, y + 0.4, mass.z0 + edge + 0.6)
		_parts.place(&"shrub", Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * (0.7 + 0.12 * (i % 3))), at))


## The frame goes on for two floors after the building stops.
func _frame_details() -> void:
	var body := b.masses[1]
	var stone: Color = _palette()[0]
	var y := body.top()
	var high := y + 9.4
	_slab_of(PackedVector2Array([Vector2(w, 0), Vector2(-w, 0), Vector2(-w, d), Vector2(w, d)]), HALL - 0.4, HALL + 0.02, stone)
	for side in Building.walls(body):
		var foot: Vector3 = side[0]
		var turn: Basis = side[1]
		var long: float = side[2]
		var count := maxi(roundi(long / 7.6), 2)
		for i in count:
			var at := foot + turn.x * long * (float(i) / count - 0.5) - turn.z * 0.4
			_box(Vector3(at.x - 0.42, y, at.z - 0.42), Vector3(at.x + 0.42, high, at.z + 0.42), stone, 11, 63 - 8)
			if _parts:
				_box(Vector3(at.x - 0.5, 0.0, at.z - 0.5), Vector3(at.x + 0.5, HALL - 0.4, at.z + 0.5), stone, 11, 63 - 12)
				_parts.boxes.append([_xf * Transform3D(Basis.IDENTITY, Vector3(at.x, HALL * 0.5, at.z)), Vector3(1.0, HALL, 1.0)])
	for level: float in [y + 4.4, high - 0.9]:
		_box(Vector3(-w, level, 0.0), Vector3(w, level + 0.9, 0.8), stone)
		_box(Vector3(-w, level, d - 0.8), Vector3(w, level + 0.9, d), stone)
		_box(Vector3(-w, level, 0.8), Vector3(-w + 0.8, level + 0.9, d - 0.8), stone, 11, 63 - 48)
		_box(Vector3(w - 0.8, level, 0.8), Vector3(w, level + 0.9, d - 0.8), stone, 11, 63 - 48)
	_lamp(Vector3(-w + 0.85, high - 1.1, 0.85), Vector3(w - 0.85, high - 0.95, 1.1), WARM, 0.4, 4.0)
	_garden(body, 1.4)
	_machines(b.masses[2])


## A tall fin on the roof carries on the line of the bow.
func _prow_details() -> void:
	var body := b.masses[1]
	var top := b.masses[2]
	var metal: Color = _palette()[3]
	var y := body.top()
	_slab_of(bow(-w - 0.25, w + 0.25, -0.25, d + 0.25, 10.0, 2.3), HALL - 0.5, HALL + 0.05, metal)
	_slab_of(bow(-w - 0.3, w + 0.3, -0.3, d + 0.3, 10.0, 2.3), y - 0.3, y + 0.65, metal)
	for x: float in [-1.5, 1.5]:  # two ribs up the nose, with a line of light between them
		_box(Vector3(x - 0.18, HALL, -0.75), Vector3(x + 0.18, y + 12.0, 0.3), metal, 11, 63 - 8)
	_lamp(Vector3(-0.12, HALL + 2.0, -0.3), Vector3(0.12, y + 11.0, -0.14), COOL, 0.4, 3.0)
	_sheet(Vector3(0, y, 0.2), Vector3(0, y, 9.0), Vector3(0, top.top() + 1.0, 9.0), Vector3(0, y + 12.0, 0.2), metal)
	for i in 5:
		_box(Vector3(-1.5, y + 1.5 + i * 2.2, -0.5), Vector3(1.5, y + 1.7 + i * 2.2, 0.2), metal)
	_beacon(Vector3(0, y + 12.0, -0.2))
	_machines(top)


## Blind end walls of stone that stand taller and wider than the glass between them.
func _slab_details() -> void:
	var thin := b.masses[1]
	var wide := b.masses[2]
	var stone: Color = [Color(1.36, 1.56, 1.95), 16][0]
	var y := thin.top()
	_box(Vector3(-w, HALL - 0.2, 3.2), Vector3(-w + 1.8, y + 5.0, d * 0.5 + 0.6), stone, 16)
	_box(Vector3(w - 1.8, HALL - 0.2, 3.2), Vector3(w, y + 8.0, d * 0.5 + 0.6), stone, 16)
	_box(Vector3(w - 1.8, HALL - 0.2, d * 0.5 + 0.6), Vector3(w, wide.top() + 2.5, d - 2.4), stone, 16)
	_box(Vector3(-w + 1.8, y + 4.0, 3.4), Vector3(w - 1.8, y + 4.6, d * 0.5), Color(0.8, 0.8, 0.78))
	_lamp(Vector3(-w + 2.0, y + 3.8, 4.0), Vector3(w - 2.0, y + 3.95, 4.3), WARM, 0.4, 3.5)
	_lamp(Vector3(w - 1.0, HALL + 1.0, 3.06), Vector3(w - 0.75, y + 7.4, 3.18), WARM, 0.35, 2.2)
	_beacon(Vector3(w - 0.9, y + 8.0, d * 0.3))
	_machines(wide)
	_garden(wide, 1.6)


## The roof is one steep slope of glass, high at the back.
func _blade_details() -> void:
	var body := b.masses[1]
	var y := body.top()
	var high := y + 17.0
	var trim: Color = _palette()[2]
	var metal: Color = _palette()[3]
	var z0 := body.z0
	var z1 := body.z1
	_glass(Vector3(body.x1, y, z0), Vector3(body.x0, y, z0), Vector3(body.x0, high, z1 - 1.6), Vector3(body.x1, high, z1 - 1.6))
	for x: float in [body.x0, body.x1]:
		_sheet(Vector3(x, y, z0), Vector3(x, y, z1), Vector3(x, high, z1), Vector3(x, high, z1 - 1.6), trim)
		_rod(Vector3(x, y, z0), Vector3(x, high, z1 - 1.6), 0.3, metal, 4)
	_sheet(Vector3(body.x0, y, z1), Vector3(body.x1, y, z1), Vector3(body.x1, high, z1), Vector3(body.x0, high, z1), trim)
	_sheet(Vector3(body.x0, high, z1), Vector3(body.x1, high, z1), Vector3(body.x1, high, z1 - 1.6), Vector3(body.x0, high, z1 - 1.6), metal)
	for i in range(1, 6):
		var t := i / 6.0
		_rod(Vector3(body.x0, lerpf(y, high, t), lerpf(z0, z1 - 1.6, t)), Vector3(body.x1, lerpf(y, high, t), lerpf(z0, z1 - 1.6, t)), 0.12, metal)
	_lamp(Vector3(body.x0 + 0.5, high + 0.02, z1 - 1.0), Vector3(body.x1 - 0.5, high + 0.2, z1 - 0.7), COOL, 0.4, 4.0)
	_beacon(Vector3(body.x0 + 1.0, high, z1 - 0.8))
	_beacon(Vector3(body.x1 - 1.0, high, z1 - 0.8))
	# Two dark seams divide the front.
	for x: float in [-w * 0.33, w * 0.33]:
		_box(Vector3(x - 0.45, HALL, z0 - 0.5), Vector3(x + 0.45, y + 0.5, z0 + 0.1), trim, 11, 63 - 8)


func _terraces_details() -> void:
	for i in range(2, b.masses.size()):
		_garden(b.masses[i], 1.2)
	var tall := b.masses[1]
	var metal: Color = _palette()[3]
	var pale: Color = _palette()[0]
	for x: float in [tall.x0 - 0.3, tall.x1 + 0.3]:
		_box(Vector3(x - 0.5, HALL, tall.z0 - 0.3), Vector3(x + 0.5, tall.top() + 4.0, tall.z1 + 0.3), pale, 11, 63 - 8)
	_box(Vector3(tall.x0, tall.top() + 3.0, tall.z0 - 0.3), Vector3(tall.x1, tall.top() + 3.8, tall.z0 + 0.6), pale)
	_lamp(Vector3(tall.x0 + 0.5, tall.top() + 2.75, tall.z0), Vector3(tall.x1 - 0.5, tall.top() + 2.9, tall.z0 + 0.3), WARM, 0.4, 4.0)
	_machines(tall)
	_mast(Vector3(tall.x1 - 4.0, tall.top(), tall.z1 - 4.0), 12.0)
	for i in 4:  # sun screens over the gardens
		var mass := b.masses[2 + i]
		_box(Vector3(mass.x1 - 5.0, mass.top() + 2.9, mass.z0 + 0.4), Vector3(mass.x1 - 0.4, mass.top() + 3.05, mass.z0 + 5.4), metal)
		if _parts:
			for x: float in [mass.x1 - 4.8, mass.x1 - 0.6]:
				_rod(Vector3(x, mass.top(), mass.z0 + 0.6), Vector3(x, mass.top() + 2.9, mass.z0 + 0.6), 0.06, metal)
				_rod(Vector3(x, mass.top(), mass.z0 + 5.2), Vector3(x, mass.top() + 2.9, mass.z0 + 5.2), 0.06, metal)


## Eight stone ribs climb the corners and close over the terrace like a crown; a line of light, the meridian, runs up the front.
func _meridian_details() -> void:
	var stone := Color(0.93, 0.90, 0.83)
	var bronze := Color(0.60, 0.46, 0.27)
	var low := b.masses[1]
	var high := b.masses[2]
	_slab_of(octagon(-21.4, 21.4, 2.6, 37.4, 7.2), MERIDIAN_HALL - 0.6, MERIDIAN_HALL + 0.1, stone)
	_slab_of(octagon(-21.4, 21.4, 2.6, 37.4, 7.2), low.top() - 0.3, low.top() + 0.95, stone)
	for i in low.ring.size():
		var foot := low.ring[i]
		var head := high.ring[i]
		_rib(Vector3(foot.x, 0.0 if _parts else 0.2, foot.y), Vector3(foot.x, low.top() + 2.2, foot.y), 0.95, stone)
		_rib(Vector3(head.x, low.top(), head.y), Vector3(head.x, DECK + 4.6, head.y), 0.8, stone)
		if _parts:
			_parts.boxes.append([_xf * Transform3D(Basis.IDENTITY, Vector3(foot.x, MERIDIAN_HALL * 0.5, foot.y)), Vector3(1.5, MERIDIAN_HALL, 1.5)])
	# The crown: two rings of stone on the ribs, open to the sky and the view.
	for i in high.ring.size():
		var p := high.ring[i]
		var q := high.ring[(i + 1) % high.ring.size()]
		_rib(Vector3(p.x, DECK + 4.6, p.y), Vector3(q.x, DECK + 4.6, q.y), 0.62, stone)
		if _parts:
			_parts.glow.rod(_xf * Vector3(p.x * 0.97, DECK + 4.12, 20.5 + (p.y - 20.5) * 0.97), _xf * Vector3(q.x * 0.97, DECK + 4.12, 20.5 + (q.y - 20.5) * 0.97), 0.07, WARM, 4)
			for k in range(_parts.glow.points.size() - 16, _parts.glow.points.size()):
				_parts.glow.uvs[k] = Vector2(0.5, 5.0)
	for z: float in [low.z0 - 0.42]:
		for x: float in [-0.75, 0.75]:
			_box(Vector3(x - 0.16, MERIDIAN_HALL, z - 0.5), Vector3(x + 0.16, low.top() + 1.0, z + 0.4), bronze, 11, 63 - 8)
			_box(Vector3(x - 0.16, low.top(), high.z0 - 0.92), Vector3(x + 0.16, DECK + 7.6, high.z0 - 0.02), bronze, 11, 63 - 8)
	_lamp(Vector3(-0.2, MERIDIAN_HALL + 0.6, low.z0 - 0.5), Vector3(0.2, low.top() + 0.8, low.z0 - 0.3), Color(1.0, 0.86, 0.62), 1.2, 5.0)
	_lamp(Vector3(-0.2, low.top() + 0.8, high.z0 - 0.5), Vector3(0.2, DECK + 7.4, high.z0 - 0.3), Color(1.0, 0.86, 0.62), 1.2, 5.0)
	# The lift house with its mast.
	_box(Vector3(-7.0, DECK, 24.0), Vector3(7.0, DECK + 4.4, 33.0), stone, 11, 63 - 8 if _parts == null else 1 + 2 + 4 + 16)
	_box(Vector3(-7.4, DECK + 4.4, 23.6), Vector3(7.4, DECK + 4.8, 33.4), bronze)
	_box(Vector3(-4.5, DECK + 4.8, 26.0), Vector3(4.5, DECK + 8.6, 32.0), Color(0.45, 0.42, 0.36), 8, 63 - 8)
	_mast(Vector3(0, DECK + 8.6, 29.0), 18.0, false)  # its lamp is one of those Ines switches on, see Masts


## A square bar between two points, thick enough to be stone.
func _rib(from: Vector3, to: Vector3, half: float, colour: Color) -> void:
	_into().rod(_xf * from, _xf * to, half, _colour(colour, 11), 4)
	_plain()


func _bank_details() -> void:
	var stone := Color(0.94, 0.90, 0.80)
	var top := b.masses[1]
	# Six columns carry a pediment over the steps.
	for i in 6:
		var x := lerpf(-w + 3.0, w - 3.0, i / 5.0)
		_column(Vector3(x, 0.9, 2.0), 0.72, 0.60, 7.4, stone, 14, false)
		_box(Vector3(x - 0.95, 0.45, 1.05), Vector3(x + 0.95, 0.9, 2.95), stone)
		_box(Vector3(x - 0.9, 8.3, 1.1), Vector3(x + 0.9, 8.8, 2.9), stone)
		if _parts:
			_parts.boxes.append([_xf * Transform3D(Basis.IDENTITY, Vector3(x, 4.4, 2.0)), Vector3(1.3, 8.8, 1.3)])
			for k in 8:  # what light and shade make of fluting
				var a := TAU * k / 8.0
				_rod(Vector3(x + cos(a) * 0.68, 1.0, 2.0 + sin(a) * 0.68), Vector3(x + cos(a) * 0.58, 8.3, 2.0 + sin(a) * 0.58), 0.07, stone, 3)
	_box(Vector3(-w - 0.2, 8.8, 0.7), Vector3(w + 0.2, 10.6, 4.1), stone)
	_box(Vector3(-w - 0.7, 10.6, 0.2), Vector3(w + 0.7, 11.1, 4.1), stone)
	var peak := Vector3(0, 14.6, 0.9)
	_sheet(Vector3(w + 0.2, 11.1, 0.9), Vector3(-w - 0.2, 11.1, 0.9), peak, peak, stone)
	for side: float in [-1.0, 1.0]:
		var p := Vector3(side * (w + 0.7), 11.1, 0.2)
		_sheet(p, Vector3(p.x, 11.1, 4.1), Vector3(0, 15.0, 4.1), Vector3(0, 15.0, 0.2), Color(0.36, 0.50, 0.46), 8)
		_rod(p + Vector3(0, 0.1, 0.1), Vector3(0, 15.1, 0.3), 0.3, stone, 4)
	_box(Vector3(-w - 0.4, top.top(), 3.7), Vector3(w + 0.4, top.top() + 0.5, 4.2), stone)
	if _parts:
		_column(Vector3(0, 12.6, 0.78), 1.0, 1.0, 0.0, stone, 16)
		_machines(top)


func _hotel_details() -> void:
	var middle := b.masses[2]
	var stone := Color(0.93, 0.89, 0.80)
	var green := Color(0.34, 0.50, 0.46)
	var y := middle.top()
	# A copper roof with round windows on the middle part, and the name in lights over the edge.
	_box(Vector3(-8.4, y + 1.2, 10.7), Vector3(8.4, y + 1.6, d + 0.2), stone)
	for z: Array in [[11.0, 15.0, 1.0], [d, d - 4.0, -1.0]]:
		_sheet(Vector3(8.2, y + 1.6, z[0]), Vector3(-8.2, y + 1.6, z[0]), Vector3(-6.0, y + 7.0, z[1]), Vector3(6.0, y + 7.0, z[1]), green, 8)
	for side: float in [-1.0, 1.0]:
		_sheet(Vector3(side * 8.2, y + 1.6, 11.0), Vector3(side * 8.2, y + 1.6, d), Vector3(side * 6.0, y + 7.0, d - 4.0), Vector3(side * 6.0, y + 7.0, 15.0), green, 8)
	_box(Vector3(-6.0, y + 6.9, 15.0), Vector3(6.0, y + 7.2, d - 4.0), stone)
	_rod(Vector3(0, y + 7.0, 20.0), Vector3(0, y + 15.0, 20.0), 0.09, stone, 5)
	_beacon(Vector3(0, y + 15.0, 20.0), 0.16)
	for i in [1, 3]:
		var wing := b.masses[i]
		_box(Vector3(wing.x0 - 0.3, wing.top() + 1.2, wing.z0 - 0.4), Vector3(wing.x1 + 0.3, wing.top() + 1.6, wing.z0 + 0.3), stone)
		_machines(wing, wing.top())
	var sign_y := y + 2.6
	if _parts:
		for x: float in [-7.0, -2.4, 2.4, 7.0]:
			_rod(Vector3(x, y, 11.4), Vector3(x, sign_y + 1.8, 10.6), 0.06, Color(0.2, 0.2, 0.2))
		_parts.words.append(["THE SOUND HOTEL", _xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, sign_y + 0.8, 10.45)), 1.5, Color(1.0, 0.62, 0.26), 2.2, &"title"])
	else:
		_lamp(Vector3(-7.4, sign_y + 0.3, 10.4), Vector3(7.4, sign_y + 1.3, 10.5), Color(1.0, 0.62, 0.26), 0.4, 1.0)
