class_name CargoDesigns
extends RefCounted
## The ships that work for their living: the container ship Tarrow Meridian, the tanker Ostra Keld and the grain ship Long Furrow.

const K := ShipMesh.Kind
const BOX := Vector3(2.44, 2.6, 12.19)
const ROWS := 11  # of containers side by side
const COLOURS: Array[Color] = [Color(0.47, 0.20, 0.15), Color(0.16, 0.25, 0.36), Color(0.17, 0.33, 0.29), Color(0.60, 0.36, 0.17), Color(0.56, 0.56, 0.53), Color(0.36, 0.15, 0.15),
	Color(0.20, 0.33, 0.43), Color(0.58, 0.51, 0.35), Color(0.24, 0.26, 0.28), Color(0.47, 0.20, 0.15), Color(0.30, 0.36, 0.27), Color(0.16, 0.25, 0.36)]

const MAIN := 9.0  # the container ship's deck
const HATCH := 10.6
const BAYS := 9
const BAY := 14.0
const FIRST := -72.0  # where the first bay begins
const LADDER := 57.5  # along her, on the right-hand side

const TANK_DECK := 4.6
const GRAIN_DECK := 6.4
const HOLDS := 5
const HOLD := 19.5


# --- The container ship ----------------------------------------------------------------------------------------------

static func container_form() -> ShipHull:
	var hull := ShipHull.new()
	hull.length = 200.0
	hull.half = 16.0
	hull.draft = 9.0
	hull.top = MAIN
	hull.bow_up = 5.2
	hull.bow_from = 0.17
	hull.rake = 11.0
	hull.entry = Vector2(72.0, 30.0)
	hull.fine = Vector2(1.6, 2.6)
	hull.run = Vector2(54.0, 14.0)
	hull.transom = Vector2(0.4, 0.94)
	hull.tuck = 3.4
	hull.forecastle = Vector2(-84.0, 4.1)
	return hull


static func container_ship(lite: bool) -> ShipParts:
	var s := ShipParts.new()
	s.lite = lite
	s.hull = container_form()
	var blue := Color(0.030, 0.095, 0.155)
	var red := Color(0.33, 0.065, 0.045)
	var white := ShipParts.paint(ShipParts.WHITE)
	var deck := ShipParts.paint(Color(0.17, 0.24, 0.22), K.DECK)
	var grey := ShipParts.paint(Color(0.40, 0.42, 0.42))
	s.big.flood = 0.05
	s.hull.draw(s.big, [[1.5, red, K.SHELL, 0.5], [1.75, ShipParts.WHITE, K.PAINT, 0.0], [MAIN, blue, K.SHELL, 0.32]], 16 if lite else 40, lite)
	s.hull.bulb(s.big, red, 7.0, 3.6, -2.7)
	s.anchors(-87.0, 9.6)
	s.big.flood = 0.22
	s.big.floor_of(s.hull.edge(MAIN, 16 if lite else 40, 0.05), MAIN, deck)
	_forecastle(s, MAIN, -84.0, 3.0, white, deck, grey)
	_stacks(s)
	_bridges(s, grey)
	_container_house(s, white, deck)
	_rim(s, MAIN, -83.0, [[1.0, LADDER - 0.9, LADDER + 0.9]], ShipParts.paint(Color(0.75, 0.74, 0.70)))
	for side: float in [-1.0, 1.0]:
		s.sign("TARROW MERIDIAN", side, -71.0, 7.0, 1.7, ShipParts.WHITE)
		s.sign("TARROW LINE", side, 8.0, 3.1, 4.4, Color(0.62, 0.63, 0.60))
	s.sign("TARROW MERIDIAN", 0.0, 0.0, 6.6, 1.3, ShipParts.WHITE)
	s.sign("LANDFALL", 0.0, 0.0, 5.0, 0.8, ShipParts.WHITE)
	if not lite:
		for side: float in [-1.0, 1.0]:
			s.winch(Vector3(side * 9.0, MAIN, 95.0), grey)
			s.bitts(Vector3(side * 13.4, MAIN, 96.0), grey)
			s.bitts(Vector3(side * 13.6, MAIN, 88.5), grey)
	s.hulls.append_array(s.hull.solids(MAIN, 8))
	s.spots[&"ladder"] = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(14.9, MAIN, LADDER))
	s.spots[&"bow"] = Transform3D(Basis.IDENTITY, Vector3(0, MAIN + 3.0, -88.0))
	s.spots[&"stern"] = Transform3D(Basis(Vector3.UP, PI), Vector3(3.0, MAIN, 97.0))
	s.spots[&"house"] = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(14.7, MAIN, 67.0))
	for i in BAYS + 1:  # between two bays
		s.spots[StringName("bay_%d" % i)] = Transform3D(Basis.IDENTITY, Vector3(14.9, MAIN, FIRST - 0.9 + i * BAY))
	return s


## How many containers stand on each other at a place. Lower before the bridge at the bow, and uneven as they come.
static func tiers(bay: int, row: int) -> int:
	var random := absi(hash([bay, row / 2, "tiers"])) % 10
	var most := 2 if bay == 0 else 3 if bay == 1 else 4
	if bay == 5:
		return 1 if row < 6 else 0  # they have begun to work here
	return maxi(most - (1 if random < 3 else 0) - (1 if random == 0 else 0), 1)


static func _stacks(s: ShipParts) -> void:
	var iron := ShipParts.paint(Color(0.20, 0.23, 0.24))
	var cover := ShipParts.paint(Color(0.30, 0.13, 0.09), K.DECK)
	for bay in BAYS:
		var z := FIRST + bay * BAY + 0.55
		s.big.flood = 0.16
		var reach := minf(13.55, s.hull.wide(MAIN, z) - 2.2)
		s.block(Vector3(-reach, MAIN, z - 0.1), Vector3(reach, HATCH, z + BOX.z + 0.1), iron, 63 - 8 - 4)
		s.block(Vector3(-reach - 0.1, HATCH - 0.28, z - 0.15), Vector3(reach + 0.1, HATCH, z + BOX.z + 0.15), cover, 63 - 8)
		s.solid(Vector3(-reach, MAIN, z - 0.1), Vector3(reach, HATCH, z + BOX.z + 0.1))
		var high: Array[int] = []
		for row in ROWS:
			var x := (row - ROWS * 0.5 + 0.5) * 2.465
			high.append(tiers(bay, row) if absf(x) + 1.22 < reach + 0.05 else 0)
		for row in ROWS:
			var x := (row - ROWS * 0.5 + 0.5) * 2.465
			for tier in high[row]:
				var number := absi(hash([bay, row, tier, "box"]))
				var colour := COLOURS[number % COLOURS.size()] * (0.85 + 0.3 * ((number / 16) % 100) / 100.0)
				var y := HATCH + tier * (BOX.y + 0.01)
				var faces := 48
				if row == ROWS - 1 or high[row + 1] <= tier:
					faces |= 1
				if row == 0 or high[row - 1] <= tier:
					faces |= 2
				if tier == high[row] - 1:
					faces |= 4
				_container(s, Vector3(x, y, z), colour, faces, (number % 991) / 991.0)
			if high[row] > 0:
				s.boxes.append([Transform3D(Basis.IDENTITY, Vector3(x, HATCH + high[row] * 1.3, z + BOX.z * 0.5)), Vector3(2.44, high[row] * 2.6, BOX.z)])


static func _container(s: ShipParts, at: Vector3, colour: Color, faces: int, number: float) -> void:
	var a := at - Vector3(1.22, 0, 0)
	var b := at + Vector3(1.22, 2.59, BOX.z)
	var mesh := s.big
	mesh.extra = number
	mesh.flood = 0.10
	var side := ShipMesh.look(colour, K.CONTAINER)
	var uv: Array[Vector2] = [Vector2(0, 0), Vector2(BOX.z, 0), Vector2(BOX.z, 2.6), Vector2(0, 2.6)]
	var short: Array[Vector2] = [Vector2(0, 0), Vector2(2.44, 0), Vector2(2.44, 2.6), Vector2(0, 2.6)]
	if faces & 1:
		mesh.patch([Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z)], [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], uv, side)
	if faces & 2:
		mesh.patch([Vector3(a.x, a.y, a.z), Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(a.x, b.y, a.z)], [Vector3.LEFT, Vector3.LEFT, Vector3.LEFT, Vector3.LEFT], uv, side)
	if faces & 16:
		mesh.patch([Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)], [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK], short, ShipMesh.look(colour, K.DOORS))
	if faces & 32:
		mesh.patch([Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z)], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], short, side)
	if faces & 4:
		mesh.box(Transform3D.IDENTITY, a, b, ShipMesh.look(colour * 0.8, K.PAINT), 4)
	mesh.extra = 0.0


## Steel frames between the bays, from which men lash the boxes down, with lamps on top.
static func _bridges(s: ShipParts, iron: Color) -> void:
	for i in BAYS + 1:
		var z := FIRST - 0.95 + i * BAY
		var wide := minf(14.0, s.hull.wide(MAIN, z) - 1.9)
		var top := HATCH + (5.2 if i > 1 else 2.6)
		s.big.flood = 0.3
		for side: float in [-1.0, 1.0]:
			s.block(Vector3(side * wide - 0.35, MAIN, z - 0.3), Vector3(side * wide + 0.35, top + 1.0, z + 0.3), iron, 51)
			if not s.lite:
				s.small.rod(Vector3(side * wide, MAIN, z), Vector3(side * (wide - 5.0), top, z), 0.07, iron, 4)
				s.small.rod(Vector3(side * (wide - 5.0), MAIN + 1.6, z), Vector3(side * wide, top, z), 0.07, iron, 4)
			s.lamp(Vector3(side * wide, top + 1.3, z), ShipParts.COOL, 0.16, 11.0)
		for y: float in [HATCH + 2.55, top]:
			s.block(Vector3(-wide, y - 0.16, z - 0.42), Vector3(wide, y, z + 0.42), iron)
			if y == top:
				s.fence(PackedVector2Array([Vector2(-wide, z - 0.4), Vector2(wide, z - 0.4)]), y, iron)
		if s.lite:
			continue
		for k in 5:
			var x := (k - 2) * wide * 0.4
			s.small.rod(Vector3(x, MAIN + 1.5, z), Vector3(x, top, z), 0.10, iron, 4)


static func _container_house(s: ShipParts, white: Color, deck: Color) -> void:
	var z0 := 62.0
	var z1 := 76.0
	var rows := ShipParts.paint(ShipParts.WHITE, K.WINDOWS)
	s.big.flood = 0.55
	s.house(ShipParts.square(z0, z1, 12.6), MAIN, MAIN + 2.9, rows, deck, -MAIN)
	s.house(ShipParts.square(z0 + 0.4, z1, 11.0), MAIN + 2.9, MAIN + 17.4, rows, deck, -MAIN, 40.0)
	for i in range(1, 6):  # galleries right across at the back, and lines that part the decks
		var y := MAIN + i * 2.9
		s.slab(PackedVector2Array([Vector2(11.5, z0 + 0.1), Vector2(11.5, z1 + 1.7)]), y - 0.12, y + 0.04, white, deck, white)
		for side: float in [-1.0, 1.0]:
			s.fence(PackedVector2Array([Vector2(side * 11.4, z1), Vector2(side * 11.4, z1 + 1.6), Vector2(0, z1 + 1.6)]), y + 0.04, white)
			if not s.lite:
				s.small.flood = 0.5
				s.small.rod(Vector3(side * 11.0, y - 2.9, z1 + 1.5), Vector3(side * 11.0, y, z1 + 1.5), 0.08, white, 5)
				# Stairs from gallery to gallery.
				s.small.box(Transform3D(Basis(Vector3.BACK, side * 0.72), Vector3(side * (5.5 + (i % 2) * 2.2), y - 1.45, z1 + 0.8)), Vector3(-2.1, -0.08, -0.4), Vector3(2.1, 0.08, 0.4), white)
				s.lamp(Vector3(side * 8.0, y - 0.35, z1 + 0.3), ShipParts.WARM, 0.13, 8.0)
	# The bridge, as wide as she is, leaning out over the boxes.
	var y := MAIN + 17.4
	s.slab(ShipParts.square(z0 - 1.0, z0 + 9.0, 16.4), y - 0.2, y + 0.1, white, deck, white)
	s.big.wall(ShipParts.around(ShipParts.square(z0 - 0.8, z0 + 7.0, 10.4)), y, y + 1.0, white)
	s.big.extra = 0.14
	s.big.wall(ShipParts.around(ShipParts.square(z0 - 0.8, z0 + 7.0, 10.4)), y + 1.0, y + 2.5, ShipParts.paint(Color(0.02, 0.028, 0.032), K.LOUNGE), -y - 0.5, 0.0, -0.25)
	s.big.extra = 0.0
	s.slab(ShipParts.square(z0 - 1.5, z0 + 7.6, 11.0), y + 2.5, y + 2.9, white, white, white)
	for side: float in [-1.0, 1.0]:
		s.fence(PackedVector2Array([Vector2(side * 10.4, z0 - 0.9), Vector2(side * 16.3, z0 - 0.9), Vector2(side * 16.3, z0 + 8.9), Vector2(side * 5.0, z0 + 8.9)]), y + 0.1, white)
		s.block(Vector3(side * 15.2 - 0.9, y, z0 - 1.0), Vector3(side * 15.2 + 0.9, y + 1.3, z0 + 1.2), white)
		s.beacon(Vector3(side * 16.4, y + 0.6, z0), Color(0.1, 1.0, 0.4) if side > 0.0 else Color(1.0, 0.08, 0.05), 0.24)
		s.big.lamp(Vector3(side * 12.5, y - 0.5, z0 - 0.9), Vector3(0.5, 0.2, 0.12), ShipParts.COOL, 0.4, 14.0)  # floodlights on the deck
		s.big.lamp(Vector3(side * 5.0, y - 0.5, z0 - 0.9), Vector3(0.5, 0.2, 0.12), ShipParts.COOL, 0.4, 14.0)
		_rescue_boat(s, Vector3(side * 13.6, MAIN + 5.4, 70.0))
	s.mast(Vector3(0, y + 2.9, z0 + 4.0), 9.0, white, [0.5, 0.8])
	# The funnel stands in a house of its own, with one more bay of boxes behind it.
	s.big.flood = 0.4
	s.house(ShipParts.square(79.0, 86.5, 7.5), MAIN, MAIN + 11.5, white, deck)
	var blue := ShipParts.paint(Color(0.030, 0.095, 0.155))
	s.big.flood = 0.7
	s.house(PackedVector2Array([Vector2(2.6, 79.4), Vector2(3.4, 80.6), Vector2(3.4, 85.0), Vector2(2.6, 86.0)]), MAIN + 11.5, MAIN + 19.0, blue, ShipParts.paint(Color(0.03, 0.03, 0.03), K.SOOT))
	s.big.wall(ShipParts.around(PackedVector2Array([Vector2(2.66, 79.35), Vector2(3.46, 80.6), Vector2(3.46, 85.0), Vector2(2.66, 86.05)])), MAIN + 14.2, MAIN + 16.4, ShipParts.paint(Color(0.66, 0.42, 0.10)))
	for x: float in [-1.4, 0.0, 1.4]:
		s.big.rod(Vector3(x, MAIN + 18.8, 83.0), Vector3(x, MAIN + 20.6, 83.5), 0.42, ShipParts.paint(Color(0.05, 0.05, 0.05), K.SOOT), 8)
	s.solid(Vector3(-12.6, MAIN, z0), Vector3(12.6, MAIN + 2.9, z1))
	s.solid(Vector3(-11.0, MAIN + 2.9, z0), Vector3(11.0, y, z1))
	s.solid(Vector3(-16.4, y - 0.2, z0 - 1.0), Vector3(16.4, y + 2.9, z0 + 9.0))
	s.solid(Vector3(-7.5, MAIN, 79.0), Vector3(7.5, MAIN + 19.0, 86.5))
	if not s.lite:
		for side: float in [-1.0, 1.0]:
			s.bit(Vector3(side * 12.65 - 0.06, MAIN + 0.1, 66.5), Vector3(side * 12.65 + 0.06, MAIN + 2.2, 67.5), ShipParts.paint(Color(0.22, 0.30, 0.32)))
			s.lamp(Vector3(side * 12.8, MAIN + 2.5, 67.0), ShipParts.WARM, 0.13)


## A closed boat in its slides.
static func _rescue_boat(s: ShipParts, at: Vector3) -> void:
	var orange := ShipParts.paint(Color(0.80, 0.22, 0.04))
	var rows: Array[PackedVector3Array] = []
	var looks: Array[Color] = []
	for r in 7:
		var a := -1.45 + 2.9 * r / 6.0
		var line := PackedVector3Array()
		for k in 11:
			var t := -TAU * k / 10.0
			var round := cos(a) ** 0.5
			line.append(at + Vector3(cos(t) * 1.35 * round, sin(a) * 1.35, sin(t) * 3.7 * lerpf(1.0, round, 0.5)))
		rows.append(line)
		looks.append(orange)
	s.big.flood = 0.4
	s.big.skin(rows, looks, true)
	for z: float in [-2.4, 2.4]:
		s.bit(at + Vector3(-1.6, -2.6, z - 0.12), at + Vector3(1.6, -1.2, z + 0.12), ShipParts.paint(ShipParts.WHITE))


## The raised bow: its deck, the step up to it, a breakwater, windlasses and the foremast.
static func _forecastle(s: ShipParts, deck_y: float, from: float, up: float, white: Color, deck: Color, grey: Color) -> void:
	var y := deck_y + up
	var half := PackedVector2Array()
	for p in s.hull.edge(y, 44, 0.3):
		if p.y < from:
			half.append(p)
	half.append(Vector2(s.hull.wide(y, from) - 0.3, from))
	s.big.flood = 0.3
	s.big.floor_of(half, y, deck)
	var low := s.hull.wide(deck_y, from) - 0.3  # her side leans out, so the wall is narrower at its foot
	s.big.quad(Vector3(-low, deck_y, from), Vector3(low, deck_y, from), Vector3(half[-1].x, y, from), Vector3(-half[-1].x, y, from), white)
	# The inside of the shell above it.
	for i in half.size() - 1:
		var a := half[i]
		var b := half[i + 1]
		var ha := maxf(s.hull.sheer(a.y), y)
		var hb := maxf(s.hull.sheer(b.y), y)
		for side: float in [-1.0, 1.0]:
			var out_a := Vector3((a.x + 0.3) * side, ha, a.y)
			var out_b := Vector3((b.x + 0.3) * side, hb, b.y)
			if side > 0.0:
				s.big.quad(Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), out_b, out_a, grey)
			else:
				s.big.quad(Vector3(-b.x, y, b.y), Vector3(-a.x, y, a.y), out_a, out_b, grey)
	var points := PackedVector3Array()
	for p in half:
		for h: float in [deck_y, y]:
			points.append(Vector3(p.x, h, p.y))
			points.append(Vector3(-p.x, h, p.y))
	s.hulls.append(points)
	for side: float in [-1.0, 1.0]:
		var rim := PackedVector2Array()
		for p in half:
			rim.append(Vector2(p.x * side, p.y))
		s.keep_in(rim, y)
		s.winch(Vector3(side * 3.0, y, from - 5.5), grey)
		s.bitts(Vector3(side * 5.0, y, from - 2.2), grey)
	# A stair up to it on either side.
	for side: float in [-1.0, 1.0]:
		var x := side * (low - 1.6)
		for k in 10:
			s.block(Vector3(x - 0.5, deck_y, from + (9 - k) * 0.3), Vector3(x + 0.5, deck_y + up * (k + 1) / 10.0, from + (10 - k) * 0.3), grey, 63 - 8)
		var ramp := PackedVector3Array()
		for w: float in [-0.5, 0.5]:
			ramp.append_array([Vector3(x + w, deck_y, from), Vector3(x + w, y, from), Vector3(x + w, deck_y, from + 3.1)])
		s.hulls.append(ramp)
	var foot := Vector3(0, y, from - 3.0)
	s.big.rod(foot, foot + Vector3(0, 10.0, 0), 0.34, white, 8)
	s.big.rod(foot + Vector3(-1.3, 7.4, 0), foot + Vector3(1.3, 7.4, 0), 0.14, white, 5)
	s.beacon(foot + Vector3(0, 10.3, 0), ShipParts.COOL, 0.26)
	s.beacon(foot + Vector3(0, 7.0, 0.5), ShipParts.COOL, 0.2)


## The rail along both sides and round the stern, with gaps: [[side, from, to], ...].
static func _rim(s: ShipParts, deck_y: float, from: float, gaps: Array[Array], colour: Color) -> void:
	var edge := PackedVector2Array()
	var last := 0.0
	for p in s.hull.edge(deck_y, 70, 0.14):
		if p.y > from:
			# No piece is longer than a metre and a half near a gap, so that it can be cut there.
			edge.append(p)
			last = p.x
	for side: float in [-1.0, 1.0]:
		var run := PackedVector2Array()
		for p in edge:
			var open := false
			for gap in gaps:
				if gap[0] == side and p.y > gap[1] and p.y < gap[2]:
					open = true
			for gap in gaps:
				if gap[0] == side and not run.is_empty() and run[-1].y < gap[1] and p.y >= gap[1]:
					run.append(Vector2(run[-1].x, gap[1]))
					s.fence(run, deck_y, colour, true)
					run = PackedVector2Array([Vector2(p.x * side, gap[2])])
			if not open and (run.is_empty() or p.y > run[-1].y):
				run.append(Vector2(p.x * side, p.y))
		s.fence(run, deck_y, colour, true)
	s.fence(PackedVector2Array([Vector2(last, edge[-1].y), Vector2(-last, edge[-1].y)]), deck_y, colour, true)


# --- The tanker ------------------------------------------------------------------------------------------------------

static func tanker_form() -> ShipHull:
	var hull := ShipHull.new()
	hull.length = 160.0
	hull.half = 12.0
	hull.draft = 9.0
	hull.top = TANK_DECK
	hull.bow_up = 5.4
	hull.bow_from = 0.15
	hull.rake = 7.0
	hull.entry = Vector2(38.0, 20.0)
	hull.fine = Vector2(2.1, 2.7)
	hull.run = Vector2(40.0, 13.0)
	hull.transom = Vector2(0.4, 0.86)
	hull.tuck = 2.2
	hull.forecastle = Vector2(-64.0, 3.6)
	return hull


static func tanker(lite: bool) -> ShipParts:
	var s := ShipParts.new()
	s.lite = lite
	s.hull = tanker_form()
	var black := Color(0.030, 0.034, 0.038)
	var red := Color(0.36, 0.075, 0.05)
	var white := ShipParts.paint(Color(0.84, 0.81, 0.73))
	var deck := ShipParts.paint(Color(0.34, 0.15, 0.11), K.DECK)
	var grey := ShipParts.paint(Color(0.46, 0.48, 0.47))
	s.big.flood = 0.05
	s.hull.draw(s.big, [[0.7, red, K.SHELL, 0.9], [TANK_DECK, black, K.SHELL, 0.45]], 16 if lite else 36, lite)
	s.anchors(-74.0, 5.6)
	s.big.flood = 0.22
	s.big.floor_of(s.hull.edge(TANK_DECK, 16 if lite else 36, 0.05), TANK_DECK, deck)
	_forecastle(s, TANK_DECK, -64.0, 2.6, white, deck, grey)
	_pipes(s, grey)
	_aft_house(s, TANK_DECK, 50.0, 64.0, 10.4, 5, white, deck, ShipParts.paint(Color(0.05, 0.19, 0.15)), ShipParts.paint(Color(0.66, 0.42, 0.10)))
	_rim(s, TANK_DECK, -63.0, [], ShipParts.paint(Color(0.72, 0.68, 0.60)))
	for side: float in [-1.0, 1.0]:
		s.sign("OSTRA KELD", side, -70.0, 4.9, 1.15, ShipParts.WHITE)
		s.sign("NO SMOKING", side, 0.0, 1.7, 1.5, Color(0.60, 0.60, 0.56))
	s.block(Vector3(-7.4, TANK_DECK + 5.9, 50.55), Vector3(7.4, TANK_DECK + 8.5, 50.8), ShipParts.paint(ShipParts.WHITE))
	s.sign("NO SMOKING", 2.0, 50.5, TANK_DECK + 6.45, 1.5, Color(0.55, 0.06, 0.04))
	s.sign("OSTRA KELD", 0.0, 0.0, 3.0, 1.0, ShipParts.WHITE)
	s.sign("PORT MAREN", 0.0, 0.0, 1.7, 0.7, ShipParts.WHITE)
	s.hulls.append_array(s.hull.solids(TANK_DECK, 7))
	s.spots[&"manifold"] = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(10.6, TANK_DECK, 0.0))
	s.spots[&"bow"] = Transform3D(Basis.IDENTITY, Vector3(0, TANK_DECK + 2.6, -69.0))
	return s


## Lines from end to end, the catwalk over them, valves, tank hatches, and the manifold amidships with its hose crane.
static func _pipes(s: ShipParts, grey: Color) -> void:
	var y := TANK_DECK
	var colours: Array[Color] = [ShipParts.paint(Color(0.60, 0.58, 0.52)), ShipParts.paint(Color(0.60, 0.58, 0.52)), ShipParts.paint(Color(0.14, 0.30, 0.24)), ShipParts.paint(Color(0.62, 0.42, 0.10)), ShipParts.paint(Color(0.52, 0.12, 0.08))]
	var walk := ShipParts.paint(Color(0.50, 0.50, 0.46), K.DECK)
	s.big.flood = 0.35
	for i in colours.size():
		var x := -1.0 - i * 0.95
		s.big.rod(Vector3(x, y + 1.05, -58.0), Vector3(x, y + 1.05, 50.0), 0.33 - 0.03 * i, colours[i], 8)
		if not s.lite:
			for k in 10:  # loops that take up the heat of the sun, and flanges
				var z := -52.0 + k * 11.0
				s.small.rod(Vector3(x, y + 1.05, z), Vector3(x, y + 1.05, z + 0.22), 0.46 - 0.03 * i, colours[i], 8)
	s.block(Vector3(0.5, y + 2.1, -60.0), Vector3(2.1, y + 2.22, 50.0), walk)
	for x: float in [0.55, 2.05]:
		s.fence(PackedVector2Array([Vector2(x, -60.0), Vector2(x, 50.0)]), y + 2.22, grey)
	for k in 12:
		var z := -57.0 + k * 9.6
		s.block(Vector3(0.5, y, z - 0.08), Vector3(0.66, y + 2.1, z + 0.08), grey, 51)
		s.block(Vector3(1.94, y, z - 0.08), Vector3(2.1, y + 2.1, z + 0.08), grey, 51)
		s.block(Vector3(-5.4, y, z - 0.1), Vector3(0.5, y + 0.66, z + 0.1), grey, 55)
		s.lamp(Vector3(1.3, y + 4.2, z), ShipParts.WARM, 0.13, 9.0)
		if not s.lite:
			s.small.rod(Vector3(1.94, y + 2.1, z), Vector3(1.94, y + 4.3, z), 0.05, grey, 4)
		for side: float in [-1.0, 1.0]:
			# Hatches of the tanks, and ribs of the deck on which one stumbles.
			var at := Vector3(side * 7.4, y, z + 2.4)
			s.big.column(Transform3D(Basis.IDENTITY, at), 0.95, 0.95, 0.0, 0.85, 12, colours[4] if side > 0.0 else grey)
			s.boxes.append([Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.4), Vector3(1.7, 0.85, 1.7)])
			if not s.lite:
				s.small.rod(at + Vector3(side * 1.8, 0, 1.0), at + Vector3(side * 1.8, 2.2, 1.0), 0.13, colours[3], 6)
				s.small.column(Transform3D(Basis.IDENTITY, at + Vector3(side * 1.8, 2.2, 1.0)), 0.32, 0.22, 0.0, 0.3, 8, colours[3])
				_valve(s, at + Vector3(-side * 2.0, 0, -1.6), colours[4])
	# Across the middle: five mouths on each side with their blinds, over a tray.
	for side: float in [-1.0, 1.0]:
		s.block(Vector3(minf(side * 7.6, side * 11.0), y, -6.2), Vector3(maxf(side * 7.6, side * 11.0), y + 0.45, 6.2), colours[2], 55)
		for i in 5:
			var z := -4.6 + i * 2.3
			s.big.rod(Vector3(-1.0 - i * 0.95, y + 1.6, z), Vector3(side * 10.2, y + 1.6, z), 0.27, colours[i], 8)
			s.big.rod(Vector3(side * 10.1, y + 1.6, z), Vector3(side * 10.42, y + 1.6, z), 0.46, grey, 10)
			s.big.box(Transform3D(Basis.IDENTITY, Vector3(side * 10.44, y + 1.6, z)), Vector3(-0.02, -0.34, -0.34), Vector3(0.02, 0.34, 0.34), grey)
			_valve(s, Vector3(side * 8.4, y + 1.1, z), colours[4])
	s.solid(Vector3(-11.0, y, -6.2), Vector3(11.0, y + 2.0, 6.2))
	s.solid(Vector3(-5.4, y, -60.0), Vector3(2.1, y + 2.22, 50.0))
	var post := Vector3(4.4, y, 8.5)
	s.big.column(Transform3D(Basis.IDENTITY, post), 0.75, 0.6, 0.0, 8.0, 12, colours[3])
	s.big.box(Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, 0.22), post + Vector3(0, 8.2, 0)), Vector3(-0.35, -0.35, -13.5), Vector3(0.35, 0.35, 1.2), colours[3])
	s.beacon(post + Vector3(0, 9.0, 0), Color(1.0, 0.12, 0.05), 0.2)


static func _valve(s: ShipParts, at: Vector3, colour: Color) -> void:
	if s.lite:
		return
	s.small.rod(at, at + Vector3.UP * 1.25, 0.06, colour, 4)
	s.small.column(Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.25), 0.34, 0.34, 0.0, 0.05, 8, colour)


## House, bridge, funnel and boats at the stern of a smaller ship.
static func _aft_house(s: ShipParts, deck_y: float, z0: float, z1: float, half: float, decks: int, white: Color, deck: Color, funnel: Color, band: Color) -> void:
	var rows := ShipParts.paint(ShipParts.WHITE, K.WINDOWS)
	s.big.flood = 0.55
	for i in decks:
		var y := deck_y + i * 2.9
		var wide := half - (0.0 if i == 0 else 1.3)
		s.house(ShipParts.square(z0 + (0.0 if i == 0 else 0.7), z1 - i * 0.9, wide), y, y + 2.9, rows, deck, -deck_y, i * 17.0)
		if i > 0:
			for side: float in [-1.0, 1.0]:
				s.fence(PackedVector2Array([Vector2(side * (half - 0.1), z0 + 0.1), Vector2(side * (half - 0.1), z1 - i * 0.9 + 0.8), Vector2(0, z1 - i * 0.9 + 0.8)]), y, white)
			s.slab(ShipParts.square(z0, z1 - i * 0.9 + 0.9, half), y - 0.14, y, white, deck, white)
			for side: float in [-1.0, 1.0]:
				s.lamp(Vector3(side * (half - 0.9), y - 0.3, z0 + 5.0), ShipParts.WARM, 0.13, 8.0)
				s.lamp(Vector3(side * 4.0, y - 0.3, z1 - i * 0.9 + 1.0), ShipParts.WARM, 0.13, 8.0)
	s.solid(Vector3(-half, deck_y, z0), Vector3(half, deck_y + decks * 2.9, z1))
	var y := deck_y + decks * 2.9
	s.slab(ShipParts.square(z0 - 0.8, z0 + 7.5, half + 1.6), y - 0.2, y + 0.1, white, deck, white)
	var bridge := ShipParts.around(ShipParts.square(z0 - 0.4, z0 + 6.0, half - 3.0))
	s.big.wall(bridge, y, y + 1.0, white)
	s.big.extra = 0.14
	s.big.wall(bridge, y + 1.0, y + 2.5, ShipParts.paint(Color(0.02, 0.028, 0.032), K.LOUNGE), -y - 0.5, 0.0, -0.25)
	s.big.extra = 0.0
	s.slab(ShipParts.square(z0 - 1.0, z0 + 6.6, half - 2.5), y + 2.5, y + 2.85, white, white, white)
	s.solid(Vector3(-half + 3.0, y, z0 - 0.4), Vector3(half - 3.0, y + 2.85, z0 + 6.0))
	s.mast(Vector3(0, y + 2.85, z0 + 3.0), 7.5, white, [0.5, 0.82])
	for side: float in [-1.0, 1.0]:
		s.fence(PackedVector2Array([Vector2(side * (half - 3.0), z0 - 0.7), Vector2(side * (half + 1.5), z0 - 0.7), Vector2(side * (half + 1.5), z0 + 7.4), Vector2(side * 3.0, z0 + 7.4)]), y + 0.1, white)
		s.beacon(Vector3(side * (half + 1.6), y + 0.6, z0), Color(0.1, 1.0, 0.4) if side > 0.0 else Color(1.0, 0.08, 0.05), 0.22)
		s.big.lamp(Vector3(side * 6.0, y - 0.5, z0 - 0.7), Vector3(0.45, 0.2, 0.12), ShipParts.COOL, 0.4, 14.0)
		_rescue_boat(s, Vector3(side * (half + 0.3), deck_y + 7.4, z0 + 8.5))
	var f := z1 - decks * 0.9 + 1.0
	s.big.flood = 0.7
	var line := PackedVector2Array([Vector2(1.7, f - 2.6), Vector2(2.4, f - 1.6), Vector2(2.4, f + 1.8), Vector2(1.6, f + 2.8)])
	s.house(line, deck_y + 2.9, y + 5.0, funnel, ShipParts.paint(Color(0.03, 0.03, 0.03), K.SOOT))
	for p in 4:
		line[p].x += 0.06
	s.big.wall(ShipParts.around(line), y + 1.4, y + 3.0, band)
	s.big.wall(ShipParts.around(line), y + 4.3, y + 5.05, ShipParts.paint(Color(0.03, 0.03, 0.03), K.SOOT))
	for x: float in [-0.9, 0.9]:
		s.big.rod(Vector3(x, y + 4.8, f), Vector3(x, y + 6.3, f + 0.4), 0.36, ShipParts.paint(Color(0.05, 0.05, 0.05), K.SOOT), 8)


# --- The grain ship --------------------------------------------------------------------------------------------------

static func grain_form() -> ShipHull:
	var hull := ShipHull.new()
	hull.length = 150.0
	hull.half = 11.0
	hull.draft = 7.5
	hull.top = GRAIN_DECK
	hull.bow_up = 4.8
	hull.bow_from = 0.16
	hull.rake = 8.0
	hull.entry = Vector2(40.0, 20.0)
	hull.fine = Vector2(1.9, 2.6)
	hull.run = Vector2(38.0, 13.0)
	hull.transom = Vector2(0.4, 0.86)
	hull.tuck = 2.6
	hull.forecastle = Vector2(-60.0, 3.6)
	return hull


static func grain_ship(lite: bool) -> ShipParts:
	var s := ShipParts.new()
	s.lite = lite
	s.hull = grain_form()
	var green := Color(0.050, 0.150, 0.095)
	var red := Color(0.30, 0.07, 0.05)
	var white := ShipParts.paint(Color(0.86, 0.84, 0.78))
	var deck := ShipParts.paint(Color(0.18, 0.25, 0.20), K.DECK)
	var grey := ShipParts.paint(Color(0.45, 0.46, 0.44))
	var ochre := ShipParts.paint(Color(0.66, 0.43, 0.12))
	s.big.flood = 0.05
	s.hull.draw(s.big, [[2.2, red, K.SHELL, 0.6], [2.4, ShipParts.WHITE, K.PAINT, 0.0], [GRAIN_DECK, green, K.SHELL, 0.5]], 16 if lite else 36, lite)
	s.anchors(-70.5, 7.0)
	s.big.flood = 0.22
	s.big.floor_of(s.hull.edge(GRAIN_DECK, 16 if lite else 36, 0.05), GRAIN_DECK, deck)
	_forecastle(s, GRAIN_DECK, -60.0, 2.6, white, deck, grey)
	for i in HOLDS:
		_hold(s, -55.0 + i * HOLD, i, white, ochre)
	for i in HOLDS - 1:  # cranes between the holds, their jibs laid down
		var foot := Vector3(0, GRAIN_DECK, -55.0 + i * HOLD + 16.9)
		s.big.flood = 0.45
		s.big.column(Transform3D(Basis.IDENTITY, foot), 1.25, 1.05, 0.0, 9.5, 14, ochre)
		s.block(foot + Vector3(-1.7, 9.5, -1.7), foot + Vector3(1.7, 12.6, 1.5), ochre)
		s.block(foot + Vector3(-1.72, 10.7, -1.76), foot + Vector3(0.2, 12.1, -1.2), ShipParts.paint(Color(0.03, 0.04, 0.045), K.LOUNGE))
		for x: float in [-0.9, 0.9]:
			s.big.rod(foot + Vector3(x, 10.0, -1.6), foot + Vector3(x * 0.3, 13.0, -17.0), 0.20, ochre, 5)
		s.big.rod(foot + Vector3(0, 12.6, 0), foot + Vector3(0, 15.5, 0.6), 0.22, ochre, 5)
		if not lite:
			for k in 7:
				var t := k / 7.0
				var at := foot + Vector3(0, lerpf(10.0, 13.0, t), lerpf(-1.6, -17.0, t))
				var next := foot + Vector3(0, lerpf(10.0, 13.0, t + 0.14), lerpf(-1.6, -17.0, t + 0.14))
				s.small.rod(at + Vector3(0.9 - 0.63 * t, 0, 0), next - Vector3(0.9 - 0.63 * t, 0, 0), 0.07, ochre, 4)
			for x: float in [-0.3, 0.3]:
				s.small.rod(foot + Vector3(x, 15.4, 0.6), foot + Vector3(x, 13.0, -16.8), 0.03, ShipParts.paint(Color(0.1, 0.1, 0.1), K.SOOT), 3)
		s.beacon(foot + Vector3(0, 15.8, 0.6), ShipParts.COOL, 0.18)
		s.solid(foot + Vector3(-1.2, 0, -1.2), foot + Vector3(1.2, 9.5, 1.2))
		s.solid(foot + Vector3(-1.7, 9.5, -1.7), foot + Vector3(1.7, 12.6, 1.5))
	_aft_house(s, GRAIN_DECK, 46.0, 59.0, 9.4, 4, white, deck, ShipParts.paint(Color(0.66, 0.43, 0.12)), ShipParts.paint(green))
	_rim(s, GRAIN_DECK, -59.0, [], ShipParts.paint(Color(0.75, 0.74, 0.70)))
	for side: float in [-1.0, 1.0]:
		s.sign("LONG FURROW", side, -63.5, 6.5, 1.3, ShipParts.WHITE)
	s.sign("LONG FURROW", 0.0, 0.0, 4.6, 1.1, ShipParts.WHITE)
	s.sign("SKELMAR", 0.0, 0.0, 3.4, 0.7, ShipParts.WHITE)
	s.hulls.append_array(s.hull.solids(GRAIN_DECK, 7))
	s.spots[&"hatch"] = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(9.3, GRAIN_DECK, -8.0))
	s.spots[&"bow"] = Transform3D(Basis.IDENTITY, Vector3(0, GRAIN_DECK + 2.6, -65.0))
	return s


## A hold with its covers rolled to both sides and the grain in it.
static func _hold(s: ShipParts, z: float, number: int, white: Color, ochre: Color) -> void:
	var y := GRAIN_DECK
	var rim := ShipParts.paint(Color(0.38, 0.16, 0.10))
	var wide := minf(6.0, s.hull.wide(y, z) - 3.4)
	s.big.flood = 0.35
	for side: float in [-1.0, 1.0]:
		s.block(Vector3(side * wide - 0.15, y, z), Vector3(side * wide + 0.15, y + 1.7, z + 14.5), rim, 63 - 8)
		s.block(Vector3(-wide, y, z + 7.25 + side * 7.25 - 0.15), Vector3(wide, y + 1.7, z + 7.25 + side * 7.25 + 0.15), rim, 63 - 8)
		# The covers stand beside it on their rails.
		var x0 := side * (wide + 0.3)
		var x1 := side * (wide + 2.5)
		s.block(Vector3(minf(x0, x1), y + 1.7, z + 0.1), Vector3(maxf(x0, x1), y + 2.3, z + 14.4), ochre)
		for k in 6:
			s.bit(Vector3(minf(x0, x1), y + 2.3, z + 1.1 + k * 2.4), Vector3(maxf(x0, x1), y + 2.42, z + 1.3 + k * 2.4), ochre)
		s.solid(Vector3(minf(side * (wide - 0.15), x1), y, z), Vector3(maxf(side * (wide - 0.15), x1), y + 2.3, z + 14.5))
	s.solid(Vector3(-wide, y, z - 0.15), Vector3(wide, y + 1.7, z + 0.15))
	s.solid(Vector3(-wide, y, z + 14.35), Vector3(wide, y + 1.7, z + 14.65))
	s.solid(Vector3(-wide, y - 0.5, z), Vector3(wide, y + 0.6, z + 14.5))
	# Heaped as it ran out of the spout, lower where they have not got to yet.
	var gold := ShipParts.paint(Color(0.74, 0.50, 0.20), K.GRAIN)
	var rows: Array[PackedVector3Array] = []
	var looks: Array[Color] = []
	var full: float = [1.3, 1.1, 0.9, 1.2, 0.8][number]
	for i in 7:
		var line := PackedVector3Array()
		for k in 9:
			var p := Vector2(k / 8.0 * 2.0 - 1.0, 1.0 - i / 6.0 * 2.0)
			var heap := maxf(1.0 - (p - Vector2(0.1 * sin(number * 2.0), -0.2)).length(), 0.0)
			line.append(Vector3(p.x * (wide - 0.1), y + 0.1 + heap * full * 1.6, z + 7.25 + p.y * 7.1))
		rows.append(line)
		looks.append(gold)
	s.big.skin(rows, looks)
	s.lamp(Vector3(0, y + 2.9, z + 14.9), ShipParts.WARM, 0.15, 9.0)
