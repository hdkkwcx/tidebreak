class_name TramWay
extends RefCounted
## Draws what belongs to the trams in the streets of a chunk: rails, the wire and its poles, stops. Runs on a worker thread.

const GAUGE := 0.7175  # from the middle of the track to the middle of a rail
const RAIL_HALF := 0.12  # of the strip a rail is painted on
const SPAN := 5.75  # height of the wire that carries the wire
const POLE := 6.5
const TEAL := Color(0.10, 0.25, 0.26)
const CREAM := Color(0.90, 0.87, 0.78)
const STONE := Color(0.50, 0.49, 0.47)
const INK := Color(0.10, 0.14, 0.15)
const PER_LIST := 9  # stops named on a line map

## Hours with many people at the stops, and the quieter hours around them.
const RUSH: Array[Vector2] = [Vector2(6.6, 9.4), Vector2(15.4, 18.6)]
const OPEN := Vector2(5.2, 1.0)


static func draw(parts: CityParts, map: WorldMap, chunk: City.Chunk) -> void:
	var trams: TramLines = (map as SkelmarMap).trams
	for piece: Array in trams.by_chunk.get(chunk.key, []):
		_rails(parts.rails, piece[0], piece[1], piece[2], parts.origin)
		_wire(parts, piece[0], piece[1], piece[2])
	for span in trams.spans:
		if map.chunk_of(span.at) == chunk.key:
			_span(parts, span)
	for stop in trams.stops:
		if map.chunk_of(stop.at.origin) == chunk.key:
			_stop(parts, trams, stop)


# --- Rails and wire ----------------------------------------------------------------------------------------------

static func _rails(into: MeshBatch, track: TramLines.Track, first: int, last: int, origin: Vector3) -> void:
	var points := track.points
	var side := func(i: int) -> Vector3:
		var a := points[maxi(i - 1, 0)] if i > 0 or not track.closed else points[-2]
		var b := points[mini(i + 1, points.size() - 1)] if i < points.size() - 1 or not track.closed else points[1]
		return (b - a).slide(Vector3.UP).normalized().cross(Vector3.UP)
	var white := Color.WHITE
	var up := Vector3.UP * 0.008
	for i in range(first + 1, last + 1):
		var ra: Vector3 = side.call(i - 1)
		var rb: Vector3 = side.call(i)
		var a := points[i - 1] - origin + up
		var b := points[i] - origin + up
		var along := Vector2(track.marks[i - 1], track.marks[i])
		for s: float in [-1.0, 1.0]:
			var l := s * GAUGE - RAIL_HALF
			var r := s * GAUGE + RAIL_HALF
			into.quad(a + ra * l, a + ra * r, b + rb * r, b + rb * l, white, Vector2(RAIL_HALF * s, along.x), Vector2(-RAIL_HALF * s, along.x),
				Vector2(-RAIL_HALF * s, along.y), Vector2(RAIL_HALF * s, along.y))


static func _wire(parts: CityParts, track: TramLines.Track, first: int, last: int) -> void:
	var dark := SiteKit.paint(Color(0.10, 0.09, 0.08))
	var up := Vector3.UP * TramModel.WIRE - parts.origin
	var from := first
	for i in range(first + 1, last + 1):
		var straight := i < last and track.marks[i] - track.marks[from] < 14.0 \
			and (track.points[i + 1] - track.points[i]).angle_to(track.points[from + 1] - track.points[from]) < 0.02
		if not straight:
			parts.solid.rod(track.points[from] + up, track.points[i] + up, 0.014, dark, 3)
			from = i


static func _span(parts: CityParts, span: TramLines.Span) -> void:
	var paint := SiteKit.paint(TEAL)
	var dark := SiteKit.paint(Color(0.12, 0.12, 0.12))
	var tops := PackedVector3Array()
	for pole in span.poles:
		var foot := Transform3D(pole.basis, pole.origin - parts.origin)
		parts.solid.column(foot, 0.17, 0.15, -0.3, 0.55, 8, paint, true, 3.0)
		parts.solid.column(foot, 0.10, 0.075, 0.5, POLE, 8, paint, true, 3.0)
		parts.boxes.append([foot * Transform3D(Basis.IDENTITY, Vector3(0, POLE * 0.5, 0)), Vector3(0.26, POLE, 0.26), &"metal"])
		tops.append(foot * Vector3(0, SPAN + 0.35, 0))
	if span.wires.is_empty():
		return
	if tops.size() == 2:
		var a := tops[0]
		var b := tops[1]
		var line := PackedVector3Array([a])
		var hung: Array[Vector3] = []
		for wire in span.wires:
			hung.append(wire - parts.origin)
		hung.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.distance_squared_to(a) < q.distance_squared_to(a))
		for p in hung:
			var hanger := Vector3(p.x, p.y + SPAN, p.z)
			line.append(hanger)
			parts.solid.rod(p + Vector3.UP * TramModel.WIRE, hanger, 0.012, dark, 3)
			parts.solid.box(Transform3D(Basis.IDENTITY, p + Vector3.UP * TramModel.WIRE), Vector3(-0.03, 0.0, -0.03), Vector3(0.03, 0.12, 0.03), dark)
		line.append(b)
		for i in range(1, line.size()):
			parts.solid.rod(line[i - 1], line[i], 0.012, dark, 3)
	else:
		var pole := span.poles[0]
		var foot := Transform3D(pole.basis, pole.origin - parts.origin)
		var reach := 0.0
		for wire in span.wires:
			reach = maxf(reach, Vector2(wire.x - pole.origin.x, wire.z - pole.origin.z).length())
			var p := wire - parts.origin
			parts.solid.rod(p + Vector3.UP * TramModel.WIRE, Vector3(p.x, foot.origin.y + 5.45, p.z), 0.012, dark, 3)
			parts.solid.box(Transform3D(Basis.IDENTITY, p + Vector3.UP * TramModel.WIRE), Vector3(-0.03, 0.0, -0.03), Vector3(0.03, 0.12, 0.03), dark)
		var tip := foot * Vector3(0, 5.45, -reach - 0.35)
		parts.solid.rod(foot * Vector3(0, 5.45, 0), tip, 0.035, paint, 5)
		parts.solid.rod(foot * Vector3(0, POLE - 0.1, 0), tip, 0.012, dark, 3)


# --- Stops -------------------------------------------------------------------------------------------------------

## A place at a stop, in the chunk: x away from the track, z back along it, on the ground there and as steep as the street.
static func _frame(parts: CityParts, stop: TramLines.Stop, ahead: float, out: float, high := WorldMap.PAVEMENT_RISE) -> Transform3D:
	var p := stop.leg.point(stop.along + ahead, stop.leg.lane + out)
	var q := stop.leg.point(stop.along + ahead - 1.0, stop.leg.lane + out)
	var back := (q - p).normalized()
	return Transform3D(Basis(Vector3.UP.cross(back).normalized(), Vector3.UP, back), p + Vector3.UP * high - parts.origin)


## How far behind the track the pavement ends.
static func back_of(stop: TramLines.Stop) -> float:
	return stop.leg.kerb + maxf(stop.leg.pavement, WorldMap.VERGE) - stop.leg.lane


## Where a shelter begins.
static func shelter_from(stop: TramLines.Stop) -> float:
	return back_of(stop) - 0.12 - clampf(back_of(stop) - TramLines.flat_until(stop) - 1.0, 0.95, 1.35)


static func _stop(parts: CityParts, trams: TramLines, stop: TramLines.Stop) -> void:
	_platform(parts, stop)
	if stop.half > 12.0:
		_interchange(parts, trams, stop)
	else:
		_shelter(parts, trams, stop)
	_flag(parts, stop, stop.half - 0.7)
	_people(parts, stop)
	var low := stop.at * Transform3D(Basis.IDENTITY, Vector3(1.0, 0, 0))
	parts.lamps.append(Transform3D(low.basis.rotated(Vector3.UP, PI * 0.5), _frame(parts, stop, -2.0, shelter_from(stop) + 0.2).origin + parts.origin + Vector3.DOWN * 1.9))


static func _platform(parts: CityParts, stop: TramLines.Stop) -> void:
	var made := MeshBatch.new()
	var end := stop.half + 2.4
	var flat := TramLines.flat_until(stop)
	var outs: Array[float] = [TramLines.EDGE, TramLines.EDGE + 0.14, TramLines.EDGE + 0.34, TramLines.EDGE + 0.62, flat]
	var kinds := [SiteKit.paint(Color(0.86, 0.85, 0.80)), SiteKit.paint(STONE), SiteKit.paint(Color(0.86, 0.70, 0.28)), SiteKit.paint(STONE), SiteKit.paint(STONE)]
	var bare := stop.leg.pavement <= 0.0
	if bare:
		outs.append(back_of(stop))
	else:
		outs.append(flat + 0.5)
		outs.append(maxf(flat + 1.0, stop.leg.kerb - stop.leg.lane + 0.05))
		kinds.append(SiteKit.paint(STONE))
	var steps := ceili(end * 2.0 / 1.2)
	var at := func(i: int, out: float, lift: float) -> Vector3:
		var ahead := lerpf(-end, end, float(i) / steps)
		var p := stop.leg.point(stop.along + ahead, stop.leg.lane + out)
		return p + Vector3.UP * (0.012 + TramLines.surface(stop, ahead, out) if is_nan(lift) else lift) - parts.origin
	var plain := Vector2(3, 1)
	for i in steps:
		for k in outs.size() - 1:
			made.quad(at.call(i, outs[k], NAN), at.call(i, outs[k + 1], NAN), at.call(i + 1, outs[k + 1], NAN), at.call(i + 1, outs[k], NAN), kinds[k], plain, plain, plain, plain)
		made.quad(at.call(i + 1, outs[0], -0.06), at.call(i, outs[0], -0.06), at.call(i, outs[0], NAN), at.call(i + 1, outs[0], NAN), kinds[0], plain, plain, plain, plain)
		if bare:
			var o: float = outs[-1]
			made.quad(at.call(i, o, -1.2), at.call(i + 1, o, -1.2), at.call(i + 1, o, NAN), at.call(i, o, NAN), kinds[1], plain, plain, plain, plain)
	var deep := -1.2 if bare else -0.06
	for k in outs.size() - 1:
		made.quad(at.call(0, outs[k], deep), at.call(0, outs[k + 1], deep), at.call(0, outs[k + 1], NAN), at.call(0, outs[k], NAN), kinds[1], plain, plain, plain, plain)
		made.quad(at.call(steps, outs[k + 1], deep), at.call(steps, outs[k], deep), at.call(steps, outs[k], NAN), at.call(steps, outs[k + 1], NAN), kinds[1], plain, plain, plain, plain)
	parts.solid.merge(made)
	parts.faces.append_array(made.faces())


static func _wall(parts: CityParts, xf: Transform3D, low: Vector3, high: Vector3, made_of := &"metal") -> void:
	parts.boxes.append([Transform3D(xf.basis.orthonormalized(), xf * ((low + high) * 0.5)), high - low, made_of])


static func _box(parts: CityParts, xf: Transform3D, low: Vector3, high: Vector3, colour: Color, layer := 11) -> void:
	parts.solid.box(xf, low, high, SiteKit.paint(colour, layer), 63, 3.0)


static func _pane(parts: CityParts, xf: Transform3D, a: Vector3, b: Vector3, high: float) -> void:
	var up := Vector3.UP * high
	parts.clear.quad(xf * a, xf * b, xf * (b + up), xf * (a + up), Color.WHITE)


## Lettering that is read by somebody who looks along +x (degrees 0), i.e. from the track; 180 from behind.
static func _words(parts: CityParts, xf: Transform3D, text: String, at: Vector3, high: float, colour: Color, lit := 0.0, degrees := 0.0, side := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	parts.words.append([text, xf * Transform3D(Basis(Vector3.UP, -PI * 0.5 + deg_to_rad(degrees)), at), high, colour, lit, &"strong", side])


static func _shelter(parts: CityParts, trams: TramLines, stop: TramLines.Stop) -> void:
	const L := 2.7
	const TALL := 2.62
	var front := shelter_from(stop)
	var xf := _frame(parts, stop, -2.0, front, WorldMap.PAVEMENT_RISE if stop.leg.pavement > 0.0 else 0.31)
	var deep := back_of(stop) - 0.12 - front
	for z: float in [-L + 0.1, 0.0, L - 0.1]:
		_box(parts, xf, Vector3(deep - 0.09, -0.3, z - 0.045), Vector3(deep, TALL, z + 0.045), TEAL)
	for z: float in [-L + 0.1, L - 0.1]:
		_box(parts, xf, Vector3(0.02, -0.3, z - 0.035), Vector3(0.09, TALL, z + 0.035), TEAL)
	# The roof falls towards the back, where a gutter runs. Its edge carries the name.
	_box(parts, xf, Vector3(-0.35, TALL, -L - 0.25), Vector3(deep + 0.05, TALL + 0.07, L + 0.25), TEAL.darkened(0.2))
	_box(parts, xf, Vector3(-0.30, TALL - 0.035, -L - 0.2), Vector3(deep, TALL, L + 0.2), Color(0.62, 0.47, 0.31))
	_box(parts, xf, Vector3(-0.42, TALL - 0.06, -L - 0.3), Vector3(-0.35, TALL + 0.32, L + 0.3), TEAL)
	_box(parts, xf, Vector3(-0.43, TALL - 0.10, -L - 0.3), Vector3(-0.34, TALL - 0.06, L + 0.3), TramLines.COLOURS[stop.lines[0]])
	_wall(parts, xf, Vector3(-0.42, TALL - 0.05, -L - 0.3), Vector3(deep + 0.05, TALL + 0.3, L + 0.3))
	_words(parts, xf, stop.name, Vector3(-0.43, TALL + 0.13, 0), 0.24, CREAM, 0.7)
	parts.light(xf, Vector3(deep * 0.4, TALL - 0.07, -L + 0.4), Vector3(deep * 0.4 + 0.1, TALL - 0.035, L - 0.4), Color(1.0, 0.93, 0.80), 0.5, 3.4)
	# Glass behind and at the windward end; the other end holds the line map.
	for z: float in [-L * 0.5, L * 0.5]:
		_pane(parts, xf, Vector3(deep - 0.045, 0.18, z - L * 0.5 + 0.1), Vector3(deep - 0.045, 0.18, z + L * 0.5 - 0.1), 2.1)
	_wall(parts, xf, Vector3(deep - 0.08, 0, -L), Vector3(deep, 2.3, L))
	_pane(parts, xf, Vector3(0.09, 0.18, L - 0.1), Vector3(deep - 0.09, 0.18, L - 0.1), 2.1)
	_wall(parts, xf, Vector3(0.05, 0, L - 0.13), Vector3(deep, 2.3, L - 0.07))
	# Bench of slats.
	for x: float in [deep - 0.52, deep - 0.38, deep - 0.24]:
		_box(parts, xf, Vector3(x - 0.055, 0.44, -0.2), Vector3(x + 0.055, 0.475, L - 0.35), SiteKit.WOOD)
	for z: float in [0.0, 1.05, 2.1]:
		_box(parts, xf, Vector3(deep - 0.5, 0.0, z - 0.03), Vector3(deep - 0.22, 0.44, z + 0.03), TEAL)
	_wall(parts, xf, Vector3(deep - 0.58, 0, -0.2), Vector3(deep - 0.16, 0.47, L - 0.35), &"wood")
	_map_board(parts, trams, stop, xf * Transform3D(Basis.IDENTITY, Vector3(deep - 0.13, 0, -1.25)))
	parts.place(&"bin", Transform3D(Basis(Vector3.UP, PI * 0.5).rotated(Vector3.UP, atan2(xf.basis.z.x, xf.basis.z.z)), xf * Vector3(deep - 0.35, 0, -L - 0.65) + parts.origin))


## A case with the stops still to come, one column for each line, and the hours of service.
static func _map_board(parts: CityParts, trams: TramLines, stop: TramLines.Stop, xf: Transform3D) -> void:
	var wide := 0.74 * stop.lines.size() + 0.06
	_box(parts, xf, Vector3(-0.03, 0.72, -wide * 0.5 - 0.05), Vector3(0.03, 2.02, wide * 0.5 + 0.05), TEAL)
	_box(parts, xf, Vector3(-0.035, 0.76, -wide * 0.5), Vector3(-0.028, 1.98, wide * 0.5), Color(0.95, 0.94, 0.90))
	for k in stop.lines.size():
		var number: int = stop.lines[k]
		# Someone who looks along +x has -z on the left.
		var left := -wide * 0.5 + 0.03 + k * 0.74
		var colour: Color = TramLines.COLOURS[number]
		_box(parts, xf, Vector3(-0.04, 1.80, left), Vector3(-0.034, 1.94, left + 0.70), colour)
		_words(parts, xf, "LINE %d" % number, Vector3(-0.043, 1.87, left + 0.35), 0.075, Color.WHITE)
		var line := trams.lines[number]
		var at := line.stops.find(stop)
		var names := PackedStringArray()
		for i in PER_LIST:
			names.append(line.stops[(at + i) % line.stops.size()].name)
		const ROW := 0.0925
		_box(parts, xf, Vector3(-0.038, 1.72 - (PER_LIST - 1) * ROW - 0.03, left + 0.06), Vector3(-0.034, 1.72, left + 0.08), colour)
		for i in PER_LIST:
			var y := 1.72 - i * ROW
			_box(parts, xf, Vector3(-0.042, y - 0.02, left + 0.05), Vector3(-0.036, y + 0.02, left + 0.09), INK if i == 0 else colour)
			_words(parts, xf, names[i], Vector3(-0.043, y, left + 0.13), 0.052, INK, 0.0, 0.0, HORIZONTAL_ALIGNMENT_LEFT)
		_words(parts, xf, "First 5:00   Last 1:30\nFare 2 marks", Vector3(-0.043, 0.86, left + 0.35), 0.042, INK)


## The sign one sees from afar: the lines and the name, readable from both sides.
static func _flag(parts: CityParts, stop: TramLines.Stop, ahead: float) -> void:
	var xf := _frame(parts, stop, ahead, shelter_from(stop) + 0.45, WorldMap.PAVEMENT_RISE)
	parts.solid.column(xf, 0.045, 0.045, -0.3, 3.25, 7, SiteKit.paint(TEAL), true, 3.0)
	_wall(parts, xf, Vector3(-0.05, 0, -0.05), Vector3(0.05, 3.2, 0.05))
	_box(parts, xf, Vector3(-0.98, 2.55, -0.035), Vector3(-0.05, 3.15, 0.035), CREAM)
	_box(parts, xf, Vector3(-1.0, 2.50, -0.04), Vector3(-0.05, 2.55, 0.04), TEAL)
	var wide := 0.93 / stop.lines.size()
	for k in stop.lines.size():
		var number: int = stop.lines[k]
		var x := -0.98 + wide * k
		_box(parts, xf, Vector3(x, 2.80, -0.04), Vector3(x + wide, 3.15, 0.04), TramLines.COLOURS[number])
		for way: float in [90.0, -90.0]:
			_words(parts, xf, str(number), Vector3(x + wide * 0.5, 2.975, 0.045 * signf(way)), 0.26, Color.WHITE, 0.8, way)
	for way: float in [90.0, -90.0]:
		var high := minf(0.15, 1.25 / stop.name.length())
		_words(parts, xf, stop.name, Vector3(-0.515, 2.67, 0.04 * signf(way)), high, INK, 0.0, way)


# --- The interchange ---------------------------------------------------------------------------------------------

static func _interchange(parts: CityParts, trams: TramLines, stop: TramLines.Stop) -> void:
	const LONG := 14.0
	const EDGE_AT := 1.62
	var back := back_of(stop) - 0.1
	var pillar := 4.0
	var bays := 4
	for i in bays * 2 + 1:
		var z := -LONG + 0.8 + i * (LONG - 0.8) / bays
		var xf := _frame(parts, stop, -z, 0.0)
		if i % 2 == 0:
			# A trunk that forks to both edges of the roof.
			parts.solid.column(xf * Transform3D(Basis.IDENTITY, Vector3(pillar, 0, 0)), 0.15, 0.11, -0.2, 2.9, 10, SiteKit.paint(TEAL), true, 3.0)
			parts.solid.rod(xf * Vector3(pillar, 2.7, 0), xf * Vector3(EDGE_AT + 0.35, 3.72, 0), 0.07, SiteKit.paint(TEAL), 6)
			parts.solid.rod(xf * Vector3(pillar, 2.7, 0), xf * Vector3(back - 0.2, 3.72, 0), 0.07, SiteKit.paint(TEAL), 6)
			_wall(parts, xf, Vector3(pillar - 0.13, 0, -0.13), Vector3(pillar + 0.13, 3.0, 0.13))
		_box(parts, xf, Vector3(EDGE_AT + 0.1, 3.70, -0.06), Vector3(back - 0.05, 3.82, 0.06), Color(0.55, 0.40, 0.26))
	var pieces := 7
	for i in pieces:
		var z := -LONG + (i + 0.5) * LONG * 2.0 / pieces
		var h := LONG / pieces + 0.02
		var xf := _frame(parts, stop, -z, 0.0)
		_box(parts, xf, Vector3(EDGE_AT, 3.82, -h), Vector3(back, 3.86, h), Color(0.66, 0.50, 0.33))
		_box(parts, xf, Vector3(EDGE_AT - 0.03, 3.86, -h), Vector3(pillar - 0.7, 3.98, h), TEAL)
		_box(parts, xf, Vector3(pillar - 0.7, 3.86, -h), Vector3(pillar + 0.4, 3.93, h), Color(0.42, 0.55, 0.55))
		_box(parts, xf, Vector3(pillar + 0.4, 3.86, -h), Vector3(back + 0.03, 3.98, h), TEAL)
		_box(parts, xf, Vector3(EDGE_AT - 0.08, 3.68, -h), Vector3(EDGE_AT - 0.03, 4.12, h), TEAL)
		_wall(parts, xf, Vector3(EDGE_AT - 0.05, 3.7, -h), Vector3(back, 4.0, h))
		parts.light(xf, Vector3(EDGE_AT + 0.9, 3.77, -h + 0.5), Vector3(EDGE_AT + 1.05, 3.82, h - 0.5), Color(1.0, 0.93, 0.80), 0.5, 3.4)
		if i % 2 == 1:
			# Seats back to back round the line of pillars.
			for side: float in [-1.0, 1.0]:
				_box(parts, xf, Vector3(pillar + minf(side * 0.42, side * 0.06), 0.43, -1.1), Vector3(pillar + maxf(side * 0.42, side * 0.06), 0.475, 1.1), SiteKit.WOOD)
			_box(parts, xf, Vector3(pillar - 0.03, 0.47, -1.1), Vector3(pillar + 0.03, 0.86, 1.1), SiteKit.WOOD)
			for leg: float in [-0.9, 0.9]:
				_box(parts, xf, Vector3(pillar - 0.32, 0, leg - 0.04), Vector3(pillar + 0.32, 0.43, leg + 0.04), TEAL)
			_wall(parts, xf, Vector3(pillar - 0.42, 0, -1.1), Vector3(pillar + 0.42, 0.85, 1.1), &"wood")
		if i in [1, 5]:
			_words(parts, xf, stop.name, Vector3(EDGE_AT - 0.09, 3.90, 0), 0.32, CREAM, 0.7)
	# A board over each berth says what stops there.
	for k in stop.lines.size():
		var number: int = stop.lines[k]
		var here := _frame(parts, stop, float(stop.berths[number]), 0.0)
		for z: float in [-0.9, 0.9]:
			_box(parts, here, Vector3(2.98, 3.2, z - 0.02), Vector3(3.02, 3.82, z + 0.02), TEAL)
		_box(parts, here, Vector3(2.92, 2.62, -1.25), Vector3(3.08, 3.24, 1.25), INK)
		_wall(parts, here, Vector3(2.92, 2.62, -1.25), Vector3(3.08, 3.24, 1.25))
		for way: float in [0.0, 180.0]:
			var x := 2.91 if way == 0.0 else 3.09
			_words(parts, here, "%s   Line %d" % ["AB"[k], number], Vector3(x, 3.08, 0), 0.17, Color(TramLines.COLOURS[number]), 1.4, way)
			_words(parts, here, TramLines.TOWARDS[number][1 if number == 1 else 0], Vector3(x, 2.82, 0), 0.19, Color(1.0, 0.76, 0.35), 1.6, way)
	# Line map, ticket machines, a clock on the middle pillar.
	var middle := _frame(parts, stop, 6.6, pillar - 0.16)
	_map_board(parts, trams, stop, middle)
	_wall(parts, middle, Vector3(-0.05, 0.7, -0.85), Vector3(0.05, 2.05, 0.85))
	for z: float in [-0.7, 0.7]:
		_box(parts, middle, Vector3(-0.02, -0.1, z - 0.03), Vector3(0.02, 0.75, z + 0.03), TEAL)
	for ahead: float in [-7.4, -8.3]:
		var machine := _frame(parts, stop, ahead, pillar)
		_box(parts, machine, Vector3(-0.27, 0, -0.34), Vector3(0.27, 1.72, 0.34), Color(0.52, 0.28, 0.08))
		_box(parts, machine, Vector3(-0.285, 0.95, -0.26), Vector3(-0.27, 1.55, 0.26), INK)
		parts.light(machine, Vector3(-0.292, 1.16, -0.19), Vector3(-0.284, 1.50, 0.19), Color(0.55, 0.85, 0.80), 0.8, 1.6)
		_box(parts, machine, Vector3(-0.30, 0.55, -0.14), Vector3(-0.265, 0.72, 0.14), Color(0.3, 0.32, 0.33))
		_words(parts, machine, "TICKETS", Vector3(-0.28, 1.63, 0), 0.09, Color.WHITE)
		_wall(parts, machine, Vector3(-0.28, 0, -0.34), Vector3(0.28, 1.72, 0.34))
	for ahead: float in [-11.4, 11.4]:
		var at := _frame(parts, stop, ahead, pillar + 0.75)
		parts.place(&"bin", Transform3D(at.basis.orthonormalized(), at.origin + parts.origin))
		parts.lamps.append(Transform3D(at.basis.orthonormalized(), at.origin + parts.origin + Vector3.DOWN * 2.6))


# --- People ------------------------------------------------------------------------------------------------------

## Where people stand or sit, turned to the track. ahead and out as in Stop.spot().
static func waiting(stop: TramLines.Stop) -> Array[Array]:
	var out: Array[Array] = []  # [ahead, out, clip, hours, share]
	var front := shelter_from(stop)
	var line := front - 0.45
	if stop.half > 12.0:
		for i in 9:
			var ahead := -13.0 + i * 3.1
			out.append([ahead, 2.55 + 0.35 * (i % 3), [&"Stand", &"Idle_FoldArms", &"Idle_TalkingPhone"][i % 3], OPEN, 0.4])
			out.append([ahead + 0.8, 2.35 + 0.3 * ((i + 1) % 3), [&"Idle_Talking", &"Stand", &"Stand"][i % 3], RUSH[i % 2], 0.75])
		for ahead: float in [-8.0, 0.0, 8.0]:
			for shift: float in [-0.7, 0.1, 0.75]:
				out.append([ahead + shift, 3.72, &"Sitting_Idle", OPEN, 0.4])
		return out
	var deep := back_of(stop) - 0.12 - front
	for z: float in [0.35, 1.1, 1.85]:
		out.append([-2.0 - z, front + deep - 0.36, &"Sitting_Idle" if z != 1.1 else &"Sitting_Talking", OPEN, 0.32])
	out.append([-0.9, line + 0.1, &"Idle_TalkingPhone", OPEN, 0.3])
	out.append([1.6, line + 0.15, &"Stand", OPEN, 0.35])
	for i in 5:
		out.append([[-3.4, -1.7, 2.6, 3.8, 5.2][i], line - 0.1 + 0.25 * (i % 2), [&"Stand", &"Idle_FoldArms", &"Idle_Talking", &"Stand", &"Idle_TalkingPhone"][i], RUSH[0], 0.7])
		out.append([[-3.0, -1.4, 2.9, 4.2, 5.6][i], line + 0.05 - 0.2 * (i % 2), [&"Idle_FoldArms", &"Stand", &"Stand", &"Idle_Talking", &"Stand"][i], RUSH[1], 0.7])
	return out


static func _people(parts: CityParts, stop: TramLines.Stop) -> void:
	for one in waiting(stop):
		var at := stop.spot(one[0], one[1])
		if String(one[2]).begins_with("Sitting") and stop.leg.pavement > 0.0:
			at.y = stop.leg.point(stop.along + float(one[0]), 0.0).y + WorldMap.PAVEMENT_RISE
		var way := stop.leg.heading(stop.along + float(one[0]))
		var look := way.cross(Vector3.UP) * -1.0  # to the track
		look = look.rotated(Vector3.UP, 0.5 * sin(at.x * 3.0 + at.z))
		if String(one[2]).begins_with("Sitting"):
			look = way.cross(Vector3.UP) * -1.0
		parts.spots.append(DailyLife.spot(Transform3D(Basis.looking_at(look, Vector3.UP), at), one[2], &"civilian", one[3], one[4], 0, false))
