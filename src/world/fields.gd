class_name Fields
extends RefCounted
## The farmland of Long Acre: a patchwork of fields between dry stone walls, hedges and wire. Nothing is stored: what grows
## at a place follows from its coordinates, so the ground, the plants and the walls agree without knowing of each other.

enum { PASTURE, WHEAT, PLOUGHED, GREENS, VINES, HAY, ORCHARD }

const WIDE := 84.0
const LONG := 112.0
const MARGIN := 3.5  # between a border and the first row
const ROW: Array[float] = [0.0, 1.6, 1.6, 1.6, 2.8, 0.0, 0.0]


## What grows at p (in Skelmar's metres), and how far it is to the border of the field.
static func at(p: Vector2) -> Vector2:
	if SkelmarMap.district_of(p) != &"acre":
		return Vector2(PASTURE, 0.0)
	var row := floori(p.y / LONG)
	var x := p.x + _shift(row)
	var column := floori(x / WIDE)
	var edge := minf(minf(x - column * WIDE, (column + 1) * WIDE - x), minf(p.y - row * LONG, (row + 1) * LONG - p.y))
	return Vector2(_kind(column, row), edge)


## Borders of one row of fields do not meet those of the next, as if the land had been divided over centuries.
static func _shift(row: int) -> float:
	return absi(hash([row, "row"])) % 61


static func _kind(column: int, row: int) -> int:
	return [PASTURE, WHEAT, PLOUGHED, GREENS, WHEAT, VINES, HAY, ORCHARD, PASTURE, WHEAT][absi(hash([column, row, "field"])) % 10]


static func _along_z(p: Vector2) -> bool:
	var row := floori(p.y / LONG)
	return absi(hash([floori((p.x + _shift(row)) / WIDE), row, "way"])) % 3 > 0


## For SkelmarMap.cover(): lushness and ash.
static func cover(p: Vector2) -> Vector2:
	var here := at(p)
	if here.y < MARGIN - 1.0:
		return Vector2(0.74, 0.0)
	match int(here.x):
		WHEAT: return Vector2(0.18, 0.35)
		PLOUGHED: return Vector2(0.3, 0.85)
		GREENS: return Vector2(0.6, 0.72)
		VINES: return Vector2(0.4, 0.3)
		HAY: return Vector2(0.22, 0.0)
		ORCHARD: return Vector2(0.95, 0.0)
	return Vector2(0.74, 0.0)


static func _free(map: WorldMap, x: float, z: float, margin: float) -> bool:
	return map.road_clearance(x, z) > margin + 1.5 and not map.is_built(x, z, margin) and map.height(x, z) > 2.5


## Trees of the orchards, for SkelmarCity._plant().
static func orchard(map: WorldMap, origin: Vector3, random: RandomNumberGenerator) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for gx in range(ceili(origin.x / 8.0), ceili((origin.x + City.CHUNK) / 8.0)):
		for gz in range(ceili(origin.z / 8.0), ceili((origin.z + City.CHUNK) / 8.0)):
			var x := gx * 8.0
			var z := gz * 8.0
			var here := at(SkelmarMap.local(x, z))
			if int(here.x) == ORCHARD and here.y > 5.0 and _free(map, x, z, 5.0) and random.randf() < 0.93:
				out.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.5, 0.62)), Vector3(x, map.height(x, z) - 0.05, z)))
	return out


static func draw(parts: CityParts, map: WorldMap, chunk: City.Chunk) -> void:
	var corner := SkelmarMap.local(chunk.origin.x, chunk.origin.z)
	var touches := false
	for a: float in [0.0, 0.5, 1.0]:
		for b: float in [0.0, 0.5, 1.0]:
			touches = touches or SkelmarMap.district_of(corner + Vector2(a, b) * City.CHUNK) == &"acre"
	if not touches:
		return
	_rows(parts, map, corner)
	_borders(parts, map, corner)
	_bales(parts, map, chunk)


## Ridges of crops, eight metres at a time.
static func _rows(parts: CityParts, map: WorldMap, corner: Vector2) -> void:
	var gold := SiteKit.paint(Color(0.78, 0.60, 0.26), 0)
	var straw := SiteKit.paint(Color(0.68, 0.52, 0.24), 0)
	var earth := SiteKit.paint(Color(0.30, 0.22, 0.16), 0)
	var leaf := SiteKit.paint(Color(0.26, 0.42, 0.16), 0)
	var vine := SiteKit.paint(Color(0.20, 0.34, 0.12), 0)
	var post := SiteKit.paint(SiteKit.WOOD)
	for spacing: float in [1.6, 2.8]:
		for along_z: bool in [true, false]:
			var from := corner.x if along_z else corner.y
			var start := corner.y if along_z else corner.x
			for line in range(ceili(from / spacing), ceili((from + City.CHUNK) / spacing)):
				for step in 16:
					var a := Vector2(line * spacing, start + step * 8.0) if along_z else Vector2(start + step * 8.0, line * spacing)
					var b := a + (Vector2(0, 8) if along_z else Vector2(8, 0))
					var middle := (a + b) * 0.5
					var here := at(middle)
					var kind := int(here.x)
					if ROW[kind] != spacing or here.y < MARGIN or _along_z(middle) != along_z:
						continue
					if at(a).y < MARGIN * 0.5 or at(b).y < MARGIN * 0.5:
						continue
					var wa := SkelmarMap.at(a)
					var wb := SkelmarMap.at(b)
					if not _free(map, wa.x, wa.y, 3.0) or not _free(map, wb.x, wb.y, 3.0):
						continue
					var p := Vector3(wa.x, map.height(wa.x, wa.y) - 0.06, wa.y) - parts.origin
					var q := Vector3(wb.x, map.height(wb.x, wb.y) - 0.06, wb.y) - parts.origin
					match kind:
						WHEAT:
							var tall := 0.60 + 0.05 * sin(line * 2.1)
							# Closed from row to row, a little lower between them, so that it reads as one field.
							_ridge(parts.solid, p, q, 0.84, tall, straw, gold, 0.55)
							_ridge(parts.solid, p + Vector3.UP * 0.02, q + Vector3.UP * 0.02, 1.5, tall * 0.72, straw, straw, 0.95)
							for k in 7:
								var t := (k + absf(sin(line * 12.9 + step * 7.7 + k))) / 7.0
								var on := p.lerp(q, t) + parts.origin
								parts.place(&"wheat", Transform3D(Basis(Vector3.UP, line * 1.7 + step + k), on + Vector3.UP * 0.1))
						PLOUGHED: _ridge(parts.solid, p, q, 0.7, 0.24, earth, earth)
						GREENS:
							_ridge(parts.solid, p, q, 0.55, 0.2, earth, earth)
							_ridge(parts.solid, p + Vector3.UP * 0.12, q + Vector3.UP * 0.12, 0.3, 0.3 + 0.08 * sin(line + step * 3.0), leaf, leaf)
						VINES:
							_hedge(parts.solid, p, q, 0.24, 0.45, 1.45 + 0.12 * sin(line * 3.0 + step * 1.9), vine)
							parts.solid.rod(p, p + Vector3.UP * 1.75, 0.045, post, 4)


## A long low roof: two slopes. The shader takes the coordinates as metres above the ground and openness to the sky.
static func _ridge(into: MeshBatch, p: Vector3, q: Vector3, half: float, tall: float, low: Color, high: Color, flat := 0.35) -> void:
	var side := (q - p).normalized().cross(Vector3.UP) * half
	var up := Vector3.UP * tall
	var inner := side * flat
	into.quad(q + side, q + inner + up, p + inner + up, p + side, low, Vector2(0.2, 1), Vector2(1.8, 1), Vector2(1.8, 1), Vector2(0.2, 1))
	into.quad(p - side, p - inner + up, q - inner + up, q - side, low, Vector2(0.2, 1), Vector2(1.8, 1), Vector2(1.8, 1), Vector2(0.2, 1))
	into.quad(p - inner + up, p + inner + up, q + inner + up, q - inner + up, high, Vector2(2, 1), Vector2(2, 1), Vector2(2, 1), Vector2(2, 1))


static func _hedge(into: MeshBatch, p: Vector3, q: Vector3, half: float, low: float, high: float, colour: Color) -> void:
	var run := q - p
	var x := run.normalized()
	var xf := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), p)
	into.box(xf, Vector3(0, low, -half), Vector3(run.length(), high, half), colour, 63, 3.0)


## Walls, hedges or wire on the borders, with a gap for a gate in each.
static func _borders(parts: CityParts, map: WorldMap, corner: Vector2) -> void:
	for row in range(floori(corner.y / LONG), floori((corner.y + City.CHUNK) / LONG) + 1):
		var first := floori((corner.x + _shift(row)) / WIDE)
		for column in range(first, first + 3):
			var x := column * WIDE - _shift(row)
			_border(parts, map, corner, Vector2(x, row * LONG), Vector2(0, 4), int(LONG / 4.0), hash([column, row, "side"]))
		if row * LONG >= corner.y:
			for piece in range(floori(corner.x / WIDE), floori((corner.x + City.CHUNK) / WIDE) + 1):
				_border(parts, map, corner, Vector2(piece * WIDE, row * LONG), Vector2(4, 0), int(WIDE / 4.0), hash([piece, row, "end"]))


static func _border(parts: CityParts, map: WorldMap, corner: Vector2, from: Vector2, step: Vector2, count: int, number: int) -> void:
	var kind := absi(number) % 5  # 0, 1 stone, 2, 3 hedge, 4 wire
	var gate := 4 + absi(number / 7) % (count - 8)
	var stone := SiteKit.paint(Color(0.8, 0.92, 1.15) * 1.7, 16)
	for i in count:
		var a := from + step * i
		var middle := a + step * 0.5
		if not Rect2(corner, Vector2.ONE * City.CHUNK).has_point(middle) or SkelmarMap.district_of(middle) != &"acre":
			continue
		var wa := SkelmarMap.at(a)
		var wb := SkelmarMap.at(a + step)
		if not _free(map, wa.x, wa.y, 4.0) or not _free(map, wb.x, wb.y, 4.0):
			continue
		var p := Vector3(wa.x, map.height(wa.x, wa.y), wa.y) - parts.origin
		var q := Vector3(wb.x, map.height(wb.x, wb.y), wb.y) - parts.origin
		var run := q - p
		var x := run.normalized()
		var xf := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), p)
		if i == gate:
			for end: Vector3 in [p, q]:
				parts.solid.rod(end - Vector3.UP * 0.3, end + Vector3.UP * 1.3, 0.09, SiteKit.paint(SiteKit.WOOD), 5)
			if number % 2:  # shut
				for y: float in [0.35, 0.65, 0.95, 1.2]:
					parts.solid.rod(p + Vector3.UP * y, q + Vector3.UP * y, 0.03, SiteKit.paint(SiteKit.WOOD), 4)
				parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(run.length() * 0.5, 0.6, 0)), Vector3(run.length(), 1.2, 0.12), &"wood"])
			continue
		match kind:
			0, 1:
				var high := 0.95 + 0.1 * sin(i * 2.7 + number)
				parts.solid.box(xf, Vector3(-0.05, -0.6, -0.27), Vector3(run.length() + 0.05, high, 0.27), stone, 63 - 8, 3.0)
				parts.solid.box(xf, Vector3(0, high, -0.2), Vector3(run.length(), high + 0.1, 0.2), stone, 63 - 8, 3.0)
				parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(run.length() * 0.5, high * 0.5 - 0.3, 0)), Vector3(run.length(), high + 0.7, 0.54), &"stone"])
			2, 3:
				for k in 3:
					var on := p.lerp(q, (k + 0.5) / 3.0) + parts.origin
					parts.place(&"shrub", Transform3D(Basis(Vector3.UP, i * 2.4 + k).scaled(Vector3(1.15, 1.3, 1.15)), on - Vector3.UP * 0.15))
				parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(run.length() * 0.5, 0.5, 0)), Vector3(run.length(), 1.0, 0.5), &"earth"])
			4:
				var fence := Transform3D(xf.basis.orthonormalized(), (p + q) * 0.5 + Vector3.UP * 0.54)
				parts.boxes.append([fence, Vector3(run.length() + 0.1, 1.16, 0.1), &"metal"])
				parts.solid.rod(p - Vector3.UP * 0.3, p + Vector3.UP * 1.15, 0.05, SiteKit.paint(SiteKit.WOOD), 5)
				for y: float in [0.4, 0.75, 1.08]:
					parts.solid.rod(p + Vector3.UP * y, q + Vector3.UP * y, 0.012, SiteKit.paint(SiteKit.STEEL), 3)


## Round bales left on the stubble.
static func _bales(parts: CityParts, map: WorldMap, chunk: City.Chunk) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.seed, chunk.key, "bales"])
	var straw := SiteKit.paint(Color(0.80, 0.62, 0.30), 0)
	for i in 40:
		var x := chunk.origin.x + random.randf() * City.CHUNK
		var z := chunk.origin.z + random.randf() * City.CHUNK
		var turn := random.randf() * TAU
		var here := at(SkelmarMap.local(x, z))
		if int(here.x) != HAY or here.y < 7.0 or not _free(map, x, z, 5.0) or random.randf() < 0.35:
			continue
		var xf := Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, map.height(x, z) + 0.62, z) - parts.origin)
		parts.solid.column(xf, 0.68, 0.68, -0.62, 0.62, 12, straw, true)
		parts.boxes.append([xf, Vector3(1.2, 1.24, 1.2), &"earth"])
