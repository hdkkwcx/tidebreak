class_name Airfield
extends RefCounted
## Runway, taxiways and aprons of Sollen: slabs of concrete and tarmac with their markings, cut along the chunks of the city, because
## a runway of two kilometres is never near as a whole.

const TOP := 0.05  # over the ground
const WHITE := Color(0.86, 0.86, 0.82)
const YELLOW := Color(0.86, 0.62, 0.14)
const RUBBER := Color(0.16, 0.16, 0.165)
const APRON_EDGE := -78.6  # x of the row of floodlights
const SLAB := 26.0  # metres of runway laid in one go
## Seven strokes of a numeral: which ones each figure has. Top, upper left, upper right, middle, lower left, lower right, bottom.
const FIGURES := {"1": [2, 5], "3": [0, 2, 3, 5, 6], "6": [0, 1, 3, 4, 5, 6], "8": [0, 1, 2, 3, 4, 5, 6]}

static var _painted: Array[Array] = _markings()  # [area, colour, how high it lies]


## All paint, in metres from the middle of the island.
static func _markings() -> Array[Array]:
	var out: Array[Array] = []
	var way := SollenMap.RUNWAY
	var x := way.get_center().x
	for side: float in [-1.0, 1.0]:
		out.append([Rect2(x + side * 21.2 - 0.45, way.position.y, 0.9, way.size.y), WHITE, 0.012])
	var z := way.position.y + 130.0
	while z < way.end.y - 150.0:
		out.append([Rect2(x - 0.45, z, 0.9, 30.0), WHITE, 0.012])
		z += 50.0
	for end: float in [-1.0, 1.0]:
		var edge := way.get_center().y + end * way.size.y * 0.5
		for i in 12:  # the threshold
			var stripe := x + (i - 5.5) * 3.3
			out.append([_from_end(edge, end, stripe - 0.9, 8.0, 1.8, 30.0), WHITE, 0.012])
		for side: float in [-1.0, 1.0]:
			out.append([_from_end(edge, end, x + side * 9.0 - 3.0, 300.0, 6.0, 45.0), WHITE, 0.012])  # where to touch down
			for k in 3:
				out.append([_from_end(edge, end, x + side * (6.2 + k * 2.6) - 0.8, 150.0, 1.6, 22.0), WHITE, 0.012])
			out.append([_from_end(edge, end, x + side * 3.4 - 1.5, 190.0, 3.0, 420.0), RUBBER, 0.008])
		_figures("36" if end > 0.0 else "18", Vector2(x, edge - end * 56.0), end, out)
	# Yellow lines lead from the apron to both ends.
	var taxi := SollenMap.TAXIWAY.get_center().x
	out.append([Rect2(taxi - 0.15, SollenMap.TAXIWAY.position.y + 10.0, 0.3, SollenMap.TAXIWAY.size.y - 20.0), YELLOW, 0.012])
	for link in SollenMap.LINKS:
		out.append([Rect2(taxi, link + 9.85, x - taxi - 20.0, 0.3), YELLOW, 0.012])
		for k in 2:  # hold here until the runway is clear
			out.append([Rect2(way.position.x - 24.0 + k * 1.2, link + 1.0, 0.5, 18.0), YELLOW, 0.012])
	for i in 5:
		out.append([Rect2(-40.0, -330.0 + i * 130.0, taxi + 40.0, 0.3), YELLOW, 0.012])
	for pad in pads():
		for i in 4:
			out.append([Rect2(pad.x - 9.0, pad.y - 9.0 + i * 5.9, 0.4, 0.3), YELLOW, 0.012])
		out.append([Rect2(pad.x - 9.0, pad.y - 9.0, 18.0, 0.45), WHITE, 0.012])
		out.append([Rect2(pad.x - 9.0, pad.y + 8.55, 18.0, 0.45), WHITE, 0.012])
		out.append([Rect2(pad.x - 9.0, pad.y - 9.0, 0.45, 18.0), WHITE, 0.012])
		out.append([Rect2(pad.x + 8.55, pad.y - 9.0, 0.45, 18.0), WHITE, 0.012])
		out.append([Rect2(pad.x - 0.3, pad.y - 5.0, 0.6, 10.0), YELLOW, 0.012])
		out.append([Rect2(pad.x - 2.4, pad.y - 5.0, 4.8, 0.6), YELLOW, 0.012])
	return out


## The middles of the helicopter pads.
static func pads() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in 4:
		out.append(SollenMap.PADS.position + Vector2(35.0 if i % 2 == 0 else 95.0, 38.0 if i < 2 else 112.0))
	return out


static func _from_end(edge: float, end: float, x: float, from: float, wide: float, long: float) -> Rect2:
	return Rect2(x, edge - from - long if end > 0.0 else edge + from, wide, long)


## Numerals nine metres tall, read by whoever comes in over that end.
static func _figures(text: String, middle: Vector2, end: float, out: Array[Array]) -> void:
	var strokes: Array[Rect2] = [Rect2(-1.9, -4.5, 3.8, 0.9), Rect2(-1.9, -4.5, 0.9, 4.9), Rect2(1.0, -4.5, 0.9, 4.9), Rect2(-1.9, -0.45, 3.8, 0.9), Rect2(-1.9, -0.4, 0.9, 4.9),
		Rect2(1.0, -0.4, 0.9, 4.9), Rect2(-1.9, 3.6, 3.8, 0.9)]
	for i in text.length():
		for k: int in FIGURES[text[i]]:
			var stroke := strokes[k]
			stroke.position.x += (i - 0.5) * 6.0
			if end < 0.0:
				stroke.position = -stroke.position - stroke.size
			out.append([Rect2(middle + stroke.position, stroke.size), WHITE, 0.012])


## What lies on the chunk these parts belong to.
static func draw(parts: CityParts) -> void:
	var here := Rect2(Vector2(parts.origin.x, parts.origin.z) - SollenMap.MIDDLE, Vector2.ONE * City.CHUNK)
	var own := Transform3D(Basis.IDENTITY, Vector3(-here.position.x, SollenMap.LEVEL, -here.position.y))
	for n in SollenMap.PAVED.size():
		var area := SollenMap.PAVED[n].intersection(here)
		if not area.has_area():
			continue
		var tarmac := n == 0 or n == 1 or n > 3
		var piece := SLAB if tarmac else 13.0
		for iz in range(floori(area.position.y / piece), ceili(area.end.y / piece)):
			for ix in range(floori(area.position.x / piece), ceili(area.end.x / piece)):
				var slab := Rect2(ix * piece, iz * piece, piece, piece).intersection(area)
				if not slab.has_area():
					continue
				var tone := 0.94 + 0.12 * fposmod(sin(ix * 12.9 + iz * 78.2) * 437.5, 1.0)
				var colour := (Color(0.50, 0.51, 0.52) if n == 0 else Color(0.58, 0.59, 0.59)) if tarmac else Color(0.40, 0.40, 0.385)
				var gap := 0.0 if tarmac else 0.03
				parts.solid.box(own, Vector3(slab.position.x + gap, -0.8, slab.position.y + gap), Vector3(slab.end.x - gap, TOP, slab.end.y - gap), SiteKit.paint(colour * tone, 17 if tarmac else 11), 63 - 8, 3.0)
		parts.boxes.append([own * Transform3D(Basis.IDENTITY, Vector3(area.get_center().x, TOP - 0.6, area.get_center().y)), Vector3(area.size.x, 1.2, area.size.y), &"stone"])
	for mark in _painted:
		var area: Rect2 = (mark[0] as Rect2).intersection(here)
		if area.has_area():
			parts.solid.box(own, Vector3(area.position.x, TOP, area.position.y), Vector3(area.end.x, TOP + mark[2], area.end.y), SiteKit.paint(mark[1]), 4)


	_dress(parts, here, own)


## Stands along the apron: floodlights, and what is wheeled about between machines.
static func _dress(parts: CityParts, here: Rect2, own: Transform3D) -> void:
	var steel := SiteKit.paint(Color(0.46, 0.48, 0.46))
	var yellow := SiteKit.paint(YELLOW)
	var dark := SiteKit.paint(SiteKit.DARK)
	for i in 7:
		var p := Vector2(APRON_EDGE, -374.0 + i * 108.0)
		if not here.has_point(p):
			continue
		var foot := own * Transform3D(Basis.IDENTITY, Vector3(p.x, 0, p.y))
		parts.solid.box(foot, Vector3(-0.6, -0.4, -0.6), Vector3(0.6, 0.5, 0.6), SiteKit.paint(SiteKit.CONCRETE))
		parts.solid.column(foot, 0.22, 0.12, 0.0, 17.0, 8, steel, true)
		parts.solid.box(foot, Vector3(-0.3, 16.4, -1.9), Vector3(0.3, 17.6, 1.9), dark)
		for k in 4:
			parts.light(foot, Vector3(0.3, 16.6, -1.75 + k * 0.92), Vector3(0.36, 17.4, -1.0 + k * 0.92), Color(1.0, 0.95, 0.84), 0.15, 9.0)
		parts.boxes.append([foot * Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0)), Vector3(1.1, 6.0, 1.1), &"metal"])
		var lamp := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(p.x + 1.0, SollenMap.LEVEL + TOP, p.y + 6.0) + Vector3(SollenMap.MIDDLE.x, 0, SollenMap.MIDDLE.y))
		parts.lamps.append(lamp)
		parts.place(&"lamp", lamp)
	for row: Array in [[-62.0, -318.0, 0.3], [-58.0, -236.0, 1.9], [-66.0, -150.0, 0.0], [-52.0, 300.0, 0.6], [-60.0, 474.0, 2.4], [-30.0, -60.0, 1.2]]:
		if not here.has_point(Vector2(row[0], row[1])):
			continue
		var cart := own * Transform3D(Basis(Vector3.UP, row[2]), Vector3(row[0], TOP, row[1]))
		# A tug with two trailers of boxes behind it.
		parts.solid.box(cart, Vector3(-0.8, 0.3, -1.4), Vector3(0.8, 0.95, 1.4), yellow)
		parts.solid.box(cart, Vector3(-0.75, 0.95, 0.3), Vector3(0.75, 1.5, 1.35), dark)
		for t in 3:
			for side: float in [-0.85, 0.65]:
				for z: float in [-0.9, 0.7]:
					parts.solid.column(cart * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(side, 0.3, z + t * 3.6)), 0.3, 0.3, 0.0, 0.2, 9, dark, true)
			if t > 0:
				parts.solid.box(cart, Vector3(-0.85, 0.5, -1.4 + t * 3.6), Vector3(0.85, 0.62, 1.4 + t * 3.6), steel)
				parts.solid.rod(cart * Vector3(0, 0.5, -2.2 + t * 3.6), cart * Vector3(0, 0.5, -1.4 + t * 3.6), 0.05, dark, 4)
				for b in 2:
					parts.solid.box(cart, Vector3(-0.7, 0.62, -1.25 + t * 3.6 + b * 1.3), Vector3(0.7, 1.3 + 0.3 * ((t + b) % 2), -0.1 + t * 3.6 + b * 1.3), SiteKit.paint([Color(0.36, 0.38, 0.25), Color(0.48, 0.42, 0.28)][(t + b) % 2]))
		parts.boxes.append([cart * Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 3.6)), Vector3(1.8, 1.5, 10.2), &"metal"])


## The same from afar: bare areas, and paint wide enough to be seen.
static func draw_far(far: MeshBatch, origin: Vector3) -> void:
	var here := Rect2(Vector2(origin.x, origin.z) - SollenMap.MIDDLE, Vector2.ONE * City.CHUNK)
	var own := Transform3D(Basis.IDENTITY, Vector3(-here.position.x, SollenMap.LEVEL, -here.position.y))
	for n in SollenMap.PAVED.size():
		var area := SollenMap.PAVED[n].intersection(here)
		if area.has_area():
			far.box(own, Vector3(area.position.x, -0.5, area.position.y), Vector3(area.end.x, TOP, area.end.y), (Color(0.30, 0.31, 0.31) if n in [0, 1] or n > 3 else Color(0.35, 0.35, 0.34)).srgb_to_linear(), 4)
	for mark in _painted:
		var area: Rect2 = (mark[0] as Rect2).intersection(here)
		if area.has_area() and area.size.x > 0.8 and area.size.y > 0.8:
			far.box(own, Vector3(area.position.x, TOP, area.position.y), Vector3(area.end.x, TOP + 0.08, area.end.y), (mark[1] as Color).srgb_to_linear(), 4)
	while far.uv2s.size() < far.points.size():
		far.uv2s.append(Vector2(-1, 0))  # plain, without windows
