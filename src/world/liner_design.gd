class_name LinerDesign
extends RefCounted
## The Vesperine, 210 metres long: a white ocean liner with a long bow, five decks of balconies, two raked funnels and a promenade right round her.

const NAME := "VESPERINE"
const LENGTH := 210.0
const DECK := 11.0  # of the promenade, above the sea
const WALL := 9.6  # from her middle to the wall along the promenade
const ROOF := 16.2  # the underside of what is above it
const DECKS := 5
const STEP := 2.9
const BAY := 3.2
const GATE := 10.0  # where the gangway meets the rail on her left-hand side
const ATRIUM := 8.0
const SEA_BLUE := Color(0.035, 0.20, 0.25)
const GOLD := Color(0.72, 0.50, 0.17)
const TEAK := Color(0.50, 0.33, 0.19)
const HOUSE := Vector2(-66.0, 78.0)  # of the promenade's wall, bow and stern
const K := ShipMesh.Kind


static func form() -> ShipHull:
	var hull := ShipHull.new()
	hull.length = LENGTH
	hull.half = 14.0
	hull.draft = 7.5
	hull.top = DECK
	hull.bow_up = 3.8
	hull.bow_from = 0.20
	hull.rake = 15.0
	hull.entry = Vector2(92.0, 50.0)
	hull.fine = Vector2(1.5, 2.3)
	hull.run = Vector2(58.0, 19.0)
	hull.transom = Vector2.ZERO  # a round stern, as liners had them
	hull.tuck = 8.5
	hull.hollow = 2.1
	return hull


static func build(lite: bool) -> ShipParts:
	var s := ShipParts.new()
	s.lite = lite
	s.hull = form()
	s.big.flood = 0.15
	s.hull.draw(s.big, [[0.9, SEA_BLUE, K.SHELL, 0.12], [1.25, GOLD, K.PAINT, 0.0], [2.6, ShipParts.WHITE, K.SHELL, 0.16], [10.4, ShipParts.WHITE, K.PORTHOLES, 70.0],
		[10.62, SEA_BLUE, K.PAINT, 0.0], [DECK, ShipParts.WHITE, K.PAINT, 0.0]], 18 if lite else 44, lite)
	s.anchors(-91.0, 9.6)
	_promenade(s)
	_cabins(s)
	_top(s)
	_ends(s)
	_boats(s)
	s.festoon(Vector3(0, 15.2, -103.0), Vector3(0, 52.0, -29.6), 3.4, 0.03)
	s.festoon(Vector3(0, 52.0, -29.6), Vector3(0, 50.4, 13.0), 3.4, 0.05)
	s.festoon(Vector3(0, 50.4, 16.0), Vector3(0, 48.4, 47.0), 3.4, 0.05)
	s.festoon(Vector3(0, 48.4, 50.0), Vector3(0, 17.0, 103.0), 3.4, 0.03)
	for side: float in [-1.0, 1.0]:
		s.sign(NAME, side, -78.0, 7.4, 2.3, SEA_BLUE)
	s.sign(NAME, 0.0, 0.0, 8.2, 1.2, SEA_BLUE)
	s.sign("PORT MAREN", 0.0, 0.0, 6.9, 0.7, SEA_BLUE)
	_bodies(s)
	return s


## The deck itself, the wall along it with its tall windows, chairs, lamps, lifebuoys and the rail.
static func _promenade(s: ShipParts) -> void:
	var white := ShipParts.paint(ShipParts.WHITE)
	var teak := ShipParts.paint(TEAK, K.TEAK)
	var edge := s.hull.edge(DECK, 20 if s.lite else 44, 0.05)
	s.big.flood = 0.42
	s.big.floor_of(edge, DECK, teak)
	var wall := ShipParts.plan(HOUSE.x, HOUSE.y, WALL, 12.0, 8.0)
	var line := ShipParts.around(wall)
	s.big.flood = 0.40
	s.big.wall(line, DECK, DECK + 0.8, white)
	s.big.wall(line, DECK + 3.5, ROOF, white)
	s.big.extra = 0.9
	s.big.wall(line, DECK + 0.8, DECK + 3.5, ShipParts.paint(Color(0.02, 0.028, 0.032), K.LOUNGE), -DECK - 0.8 + 0.1)
	s.big.extra = 0.0
	var rail := ShipParts.paint(Color(0.80, 0.79, 0.75))
	var right := s.hull.edge(DECK, 60, 0.14)
	var left := PackedVector2Array()
	for p in right:
		if p.y > -84.0:
			left.append(Vector2(-p.x, p.y))
	var open := PackedVector2Array()
	for p in right:
		if p.y > -84.0:
			open.append(p)
	s.fence(open, DECK, rail, true)
	# On the left there is a gap for the gangway.
	var ahead := PackedVector2Array()
	var behind := PackedVector2Array()
	for p in left:
		if p.y < GATE - 1.2:
			ahead.append(p)
		elif p.y > GATE + 1.2:
			behind.append(p)
	ahead.append(Vector2(-s.hull.wide(DECK, GATE - 1.15) + 0.14, GATE - 1.15))
	behind.insert(0, Vector2(-s.hull.wide(DECK, GATE + 1.15) + 0.14, GATE + 1.15))
	s.fence(ahead, DECK, rail, true)
	s.fence(behind, DECK, rail, true)
	s.fence(PackedVector2Array([Vector2(right[-1].x, right[-1].y), Vector2(-right[-1].x, right[-1].y)]), DECK, rail, true)
	if s.lite:
		return
	# Posts between the deck and the boats, and a hand rail of varnished wood.
	for side: float in [-1.0, 1.0]:
		for i in 17:
			var z := -52.0 + i * 8.0
			if side < 0.0 and absf(z - GATE) < 2.0:
				continue
			var x := (s.hull.wide(DECK, z) - 0.35) * side
			s.small.flood = 0.5
			s.small.rod(Vector3(x, DECK, z), Vector3(x, ROOF, z), 0.11, white, 7)
			s.small.lamp(Vector3(side * 11.6, ROOF - 0.05, z + 4.0), Vector3(0.5, 0.05, 0.16), ShipParts.WARM, 0.3, 7.0)
			# A lifebuoy on every other post.
			if i % 2 == 0:
				var ring := Transform3D(Basis(Vector3.UP, Vector3.LEFT * side, Vector3.BACK), Vector3(x - side * 0.14, DECK + 1.5, z))
				s.small.column(ring, 0.38, 0.38, 0.0, 0.1, 12, ShipParts.paint(Color(0.80, 0.20, 0.06)))
				s.small.column(ring.translated_local(Vector3.UP * 0.02), 0.2, 0.2, 0.0, 0.1, 10, white)
	_chairs(s)
	# Doors into the lounges.
	for side: float in [-1.0, 1.0]:
		for z: float in [-38.0, 0.0, 30.0, 62.0]:
			s.bit(Vector3(minf(side * WALL, side * (WALL + 0.09)), DECK, z - 0.95), Vector3(maxf(side * WALL, side * (WALL + 0.09)), DECK + 2.5, z + 0.95), ShipParts.paint(Color(0.30, 0.16, 0.08)))
			s.small.lamp(Vector3(side * (WALL + 0.15), DECK + 2.75, z), Vector3(0.08, 0.1, 0.5), ShipParts.WARM, 0.3, 8.0)


## Deck chairs in rows with their backs to the wall.
static func _chairs(s: ShipParts) -> void:
	var wood := ShipParts.paint(Color(0.44, 0.27, 0.14))
	var cloths: Array[Color] = [Color(0.10, 0.30, 0.36), Color(0.78, 0.74, 0.64), Color(0.10, 0.30, 0.36), Color(0.66, 0.44, 0.16)]
	for side: float in [-1.0, 1.0]:
		for row in chair_rows():
			for i in 6:
				var at := Transform3D(Basis(Vector3.UP, PI * 0.5 * side), Vector3(side * (WALL + 1.0), DECK, row - 3.4 + i * 1.36))  # its foot end to the rail
				var cloth := ShipParts.paint(cloths[(i + int(row)) % 4])
				s.small.flood = 0.5
				s.small.box(at, Vector3(-0.3, 0.30, -0.15), Vector3(0.3, 0.36, 0.75), cloth, 63 - 8)
				s.small.box(at * Transform3D(Basis(Vector3.RIGHT, 0.85), Vector3(0, 0.33, -0.15)), Vector3(-0.3, 0.0, -0.05), Vector3(0.3, 0.80, 0.0), cloth)
				for x: float in [-0.33, 0.33]:
					s.small.box(at, Vector3(x - 0.03, 0.0, -0.45), Vector3(x + 0.03, 0.40, -0.38), wood, 51)
					s.small.box(at, Vector3(x - 0.03, 0.0, 0.62), Vector3(x + 0.03, 0.34, 0.69), wood, 51)
					s.small.box(at, Vector3(x - 0.035, 0.34, -0.45), Vector3(x + 0.035, 0.40, 0.72), wood)
			s.solid(Vector3(minf(side * (WALL + 0.2), side * (WALL + 1.75)), DECK, row - 3.8), Vector3(maxf(side * (WALL + 0.2), side * (WALL + 1.75)), DECK + 0.42, row + 3.8))


static func chair_rows() -> Array[float]:
	return [-46.0, -28.0, -10.0, 20.0, 42.0, 52.0]


static func front(deck: int) -> float:
	return -69.0 + deck * 4.2


static func back(deck: int) -> float:
	return 82.0 - deck * 7.5


static func level(deck: int) -> float:
	return ROOF + 0.3 + deck * STEP


## Five decks of them: rounded fronts with windows, balconies along both sides, terraces at the back.
static func _cabins(s: ShipParts) -> void:
	var white := ShipParts.paint(ShipParts.WHITE)
	var teak := ShipParts.paint(TEAK, K.TEAK)
	var dark := ShipParts.paint(Color(0.02, 0.028, 0.032), K.LOUNGE)
	for i in DECKS:
		var y := level(i)
		var f := front(i)
		var b := back(i)
		s.big.flood = 0.2
		s.slab(ShipParts.plan(f - 0.9, b + 6.6, 13.9, 17.0, 5.0), y - 0.3, y, white, teak, white)
		var high := y + STEP - 0.3
		var bays := int((b - 2.0 + 36.0) / BAY)
		var from := b - 2.0 - bays * BAY
		# The part before the balconies, round the front.
		var nose := ShipParts.plan(f, from, 13.5, 16.0)
		var line := ShipParts.around(nose, false)
		s.big.flood = 0.26
		if i < 2 or i == DECKS - 1:
			s.big.wall(line, y, y + 0.75, white)
			s.big.extra = [0.6, 0.4, 0.0, 0.0, 0.05][i]
			s.big.wall(line, y + 0.75, y + 2.25, dark, -y - 0.35 + i * STEP, i * 31.0)
			s.big.extra = 0.0
			s.big.wall(line, y + 2.25, high, white)
		else:
			s.big.wall(line, y, high, ShipParts.paint(ShipParts.WHITE, K.WINDOWS), -y + i * STEP, i * 31.0)
		# The balconies.
		for side: float in [-1.0, 1.0]:
			var inner := PackedVector2Array([Vector2(12.0 * side, b - 2.0), Vector2(12.0 * side, from)])
			var outer := PackedVector2Array([Vector2(13.85 * side, b - 2.0), Vector2(13.85 * side, from)])
			if side < 0.0:
				inner.reverse()
				outer.reverse()
			s.big.flood = 0.12
			s.big.wall(inner, y, high, ShipParts.paint(ShipParts.WHITE, K.BALCONY), -y + i * STEP, side * 320.0)
			s.big.flood = 0.14
			s.big.wall(outer, y, y + 1.05, ShipParts.paint(Color(0.30, 0.45, 0.47), K.GLASS), -y)
			for k in bays + 1:
				if s.lite and k % 2 == 1:
					continue
				var z := from + k * BAY
				s.big.box(Transform3D.IDENTITY, Vector3(minf(12.0 * side, 13.6 * side), y, z - 0.06), Vector3(maxf(12.0 * side, 13.6 * side), high, z + 0.06), white, 48 + (1 if side > 0.0 else 2))
		# Between them one tall bay of glass over all the decks, where her stairs go up.
		s.big.extra = 0.8
		s.big.flood = 0.2
		for side: float in [-1.0, 1.0]:
			var x0 := minf(12.0 * side, 14.15 * side)
			var x1 := maxf(12.0 * side, 14.15 * side)
			s.block(Vector3(x0, y - 0.3, ATRIUM - 5.0), Vector3(x1, high + 0.3, ATRIUM + 5.0), dark, 48 + (1 if side > 0.0 else 2))
			s.big.extra = 0.0
			for z: float in [ATRIUM - 5.15, ATRIUM + 5.0]:
				s.block(Vector3(minf(12.0 * side, 14.4 * side), y - 0.3, z), Vector3(maxf(12.0 * side, 14.4 * side), high + 0.3, z + 0.15), ShipParts.paint(GOLD), 63 - 12)
			s.big.extra = 0.8
		s.big.extra = 0.0
		# The back of the house on its terrace.
		s.big.flood = 0.3
		s.big.extra = 0.6
		s.big.wall(PackedVector2Array([Vector2(-12.0, b - 2.0), Vector2(12.0, b - 2.0)]), y, y + 2.4, dark, -y - 0.1, 7.0)
		s.big.extra = 0.0
		s.big.wall(PackedVector2Array([Vector2(-13.85, b - 2.0), Vector2(-12.0, b - 2.0)]), y, high, white)
		s.big.wall(PackedVector2Array([Vector2(12.0, b - 2.0), Vector2(13.85, b - 2.0)]), y, high, white)
		s.big.wall(PackedVector2Array([Vector2(-12.0, b - 2.0), Vector2(12.0, b - 2.0)]), y + 2.4, high, white)
		var curve := PackedVector2Array()
		for p in ShipParts.plan(b - 7.0, b + 6.5, 13.8, 0.01, 5.0):
			if p.y > b - 2.0:
				curve.append(p)
		for k in range(curve.size() - 1, -1, -1):
			curve.append(Vector2(-curve[k].x, curve[k].y))
		s.fence(curve, y, ShipParts.paint(Color(0.80, 0.79, 0.75)))
		if not s.lite:
			for x: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
				_table(s, Vector3(x, y, b + 1.4))
	# The bridge has wings that reach out over the water.
	var y := level(DECKS - 1)
	var f := front(DECKS - 1)
	s.big.flood = 0.5
	for side: float in [-1.0, 1.0]:
		var x0 := minf(13.0 * side, 17.2 * side)
		var x1 := maxf(13.0 * side, 17.2 * side)
		s.block(Vector3(x0, y - 0.3, f + 9.5), Vector3(x1, y + 0.75, f + 13.0), white)
		s.big.extra = 0.10
		s.block(Vector3(x0, y + 0.75, f + 9.5), Vector3(x1, y + 2.25, f + 13.0), ShipParts.paint(Color(0.02, 0.028, 0.032), K.LOUNGE))
		s.big.extra = 0.0
		s.block(Vector3(x0, y + 2.25, f + 9.2), Vector3(x1 + 0.2 * side, y + STEP, f + 13.3), white)
		s.beacon(Vector3(17.3 * side, y + 0.4, f + 11.0), Color(0.1, 1.0, 0.4) if side > 0.0 else Color(1.0, 0.08, 0.05), 0.22)


static func _table(s: ShipParts, at: Vector3) -> void:
	s.small.flood = 0.5
	s.small.column(Transform3D(Basis.IDENTITY, at), 0.05, 0.05, 0.0, 0.72, 5, ShipParts.paint(Color(0.6, 0.6, 0.6), K.METAL), false)
	s.small.column(Transform3D(Basis.IDENTITY, at), 0.5, 0.5, 0.72, 0.76, 10, ShipParts.paint(ShipParts.WHITE))
	s.small.column(Transform3D(Basis.IDENTITY, at), 1.5, 0.05, 2.1, 2.7, 8, ShipParts.paint(Color(0.78, 0.74, 0.64)), false)
	s.small.rod(at, at + Vector3.UP * 2.6, 0.03, ShipParts.paint(Color(0.44, 0.27, 0.14)), 4)


## The sun deck: an observation lounge, the mast, a pool, a court, the funnels.
static func _top(s: ShipParts) -> void:
	var y := level(DECKS)
	var white := ShipParts.paint(ShipParts.WHITE)
	var teak := ShipParts.paint(TEAK, K.TEAK)
	var f := front(DECKS - 1) - 0.6
	var b := back(DECKS - 1)
	s.big.flood = 0.40
	s.slab(ShipParts.plan(f, b, 13.95, 17.0, 3.0), y - 0.3, y, white, teak, white)
	# A screen of glass against the wind.
	var screen := ShipParts.plan(f + 1.0, b - 0.8, 13.5, 16.0, 2.5)
	s.big.flood = 0.25
	s.big.wall(ShipParts.around(screen), y, y + 1.1, ShipParts.paint(Color(0.42, 0.58, 0.60), K.GLASS), -y)
	# The lounge over the bridge, rounded all about, with a roof like a shell.
	var dark := ShipParts.paint(Color(0.02, 0.028, 0.032), K.LOUNGE)
	var lounge := ShipParts.plan(-46.0, -22.0, 10.5, 9.0, 6.0)
	s.big.flood = 0.6
	s.big.extra = 0.7
	s.big.wall(ShipParts.around(lounge), y, y + 3.3, dark, -y + 0.1)
	s.big.extra = 0.0
	s.slab(ShipParts.plan(-47.2, -21.0, 11.4, 9.6, 6.4), y + 3.3, y + 3.7, white, white, white)
	s.big.wall(ShipParts.around(ShipParts.plan(-44.0, -23.5, 9.0, 8.0, 5.0)), y + 3.7, y + 4.9, white, 0.0, 0.0, 1.6)
	s.big.floor_of(ShipParts.plan(-42.0, -25.0, 7.4, 6.5, 4.2), y + 4.9, white)
	s.mast(Vector3(0, y + 4.9, -32.6), 16.1, white, [0.45, 0.68, 0.86])
	for side: float in [-1.0, 1.0]:  # the domes of her antennas
		_ball(s, Vector3(side * 5.0, y + 6.3, -28.5), 1.5, white)
	# The pool, with lights under its edge.
	s.big.flood = 0.7
	s.block(Vector3(-5.4, y, -14.5), Vector3(5.4, y + 0.55, 1.5), white)
	s.big.quad(Vector3(-4.5, y + 0.58, 0.6), Vector3(4.5, y + 0.58, 0.6), Vector3(4.5, y + 0.58, -13.6), Vector3(-4.5, y + 0.58, -13.6), ShipParts.paint(Color(0.03, 0.42, 0.48), K.POOL))
	# The court between the funnels.
	s.big.quad(Vector3(-5.0, y + 0.03, 37.0), Vector3(5.0, y + 0.03, 37.0), Vector3(5.0, y + 0.03, 23.5), Vector3(-5.0, y + 0.03, 23.5), ShipParts.paint(Color(0.10, 0.30, 0.24), K.COURT))
	for z: float in [12.0, 46.0]:
		var base := ShipParts.plan(z - 8.5, z + 9.5, 7.2, 6.0, 5.0)
		s.big.flood = 0.55
		s.house(base, y, y + 3.0, ShipParts.paint(ShipParts.WHITE, K.WINDOWS), white, -y + 29.0, z)
		_funnel(s, Vector3(0, y + 3.0, z), 15.8 if z < 20.0 else 13.8)
	if s.lite:
		return
	for side: float in [-1.0, 1.0]:
		for k in 9:  # loungers round the pool
			for x: float in [7.4, 9.9]:
				var at := Transform3D(Basis(Vector3.UP, PI * 0.5 * side), Vector3(side * x, y, -14.4 + k * 1.9))
				s.small.flood = 0.5
				s.small.box(at, Vector3(-0.34, 0.25, -0.9), Vector3(0.34, 0.34, 0.9), ShipParts.paint(Color(0.80, 0.77, 0.68)))
				s.small.box(at * Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0, 0.3, -0.5)), Vector3(-0.34, 0.0, -0.05), Vector3(0.34, 0.75, 0.0), ShipParts.paint(Color(0.10, 0.30, 0.36)))
		for k in 12:
			s.lamp(Vector3(side * 13.3, y + 1.35, -34.0 + k * 7.0), ShipParts.WARM, 0.1)
		for k in 6:  # masts of the net round the court
			s.small.rod(Vector3(side * 5.4, y, 23.0 + k * 2.9), Vector3(side * 5.4, y + 3.6, 23.0 + k * 2.9), 0.05, white, 5)
		for k in 7:
			s.small.column(Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(side * 11.5, y, 25.0 + k * 5.0)), 0.42, 0.42, 0.0, 1.0, 9, white)  # the mouths of ventilators
			_ball(s, Vector3(side * 11.5, y + 1.1, 25.0 + k * 5.0), 0.5, white)


static func _ball(s: ShipParts, at: Vector3, radius: float, colour: Color) -> void:
	var rows: Array[PackedVector3Array] = []
	var looks: Array[Color] = []
	for i in 6:
		var a := -PI * 0.45 + PI * 0.95 * i / 5.0
		var line := PackedVector3Array()
		for k in 11:
			var t := -TAU * k / 10.0
			line.append(at + Vector3(cos(t) * cos(a), sin(a), sin(t) * cos(a)) * radius)
		rows.append(line)
		looks.append(colour)
	(s.big if s.lite else s.small).skin(rows, looks, true)


## Raked, oval, the colour of deep water with a band of gold, and lit from below at night.
static func _funnel(s: ShipParts, foot: Vector3, high: float) -> void:
	var rings := [0.0, 0.16, 0.56, 0.60, 0.67, 0.71, 0.86, 0.861, 1.0]
	var blue := ShipParts.paint(SEA_BLUE * 1.25)
	var gold := ShipParts.paint(GOLD)
	var black := ShipParts.paint(Color(0.025, 0.026, 0.03), K.SOOT)
	var looks: Array[Color] = [blue, blue, blue, gold, blue, blue, blue, black, black]
	var rows: Array[PackedVector3Array] = []
	for t: float in rings:
		var line := PackedVector3Array()
		var long := lerpf(6.4, 5.0, t) + (0.18 if t > 0.8605 else 0.0)
		var wide := lerpf(3.9, 3.0, t) + (0.14 if t > 0.8605 else 0.0)
		for k in 25:
			var a := -TAU * k / 24.0
			var x := cos(a) * wide
			var z := sin(a) * long * (1.12 if sin(a) > 0.0 else 1.0)
			line.append(foot + Vector3(x, t * high - z * 0.16 * t, z + t * high * 0.26))
		rows.append(line)
	s.big.flood = 0.55
	s.big.skin(rows, looks, true)
	s.big.flood = 0.3
	var top := rows[-1]
	for k in range(0, 24, 2):
		var middle := foot + Vector3(0, high - 0.5, high * 0.26)
		s.big.quad(middle, top[k] + Vector3.DOWN * 0.3, top[k + 1] + Vector3.DOWN * 0.3, top[(k + 2) % 24] + Vector3.DOWN * 0.3, black)
	for z: float in [-2.4, 0.0, 2.4]:  # her real uptakes
		var at := foot + Vector3(0, high - 0.6, high * 0.26 + z)
		s.big.rod(at, at + Vector3(0, 1.9 - z * 0.16, 0.5), 0.55, black, 9)
	s.beacon(foot + Vector3(0, high + 1.6, high * 0.26 - 3.2), Color(1.0, 0.1, 0.05), 0.16)


## Gear on the long foredeck, and the open deck at the stern.
static func _ends(s: ShipParts) -> void:
	var white := ShipParts.paint(ShipParts.WHITE)
	var grey := ShipParts.paint(Color(0.30, 0.34, 0.36))
	# A bulwark inside the shell where that rises above the deck, so that its back is not seen through.
	var inner := s.hull.edge(DECK, 44, 0.35)
	for i in inner.size() - 1:
		var a := inner[i]
		var b := inner[i + 1]
		if b.y > -66.0:
			break
		var ha := s.hull.sheer(a.y)
		var hb := s.hull.sheer(b.y)
		if ha < DECK + 0.05:
			continue
		s.big.flood = 0.3
		for side: float in [-1.0, 1.0]:
			var out_a := Vector3(s.hull.wide(ha, a.y) * side, ha, a.y)
			var out_b := Vector3(s.hull.wide(hb, b.y) * side, hb, b.y)
			var in_a := Vector3(a.x * side, DECK, a.y)
			var in_b := Vector3(b.x * side, DECK, b.y)
			if side > 0.0:
				s.big.quad(in_a, in_b, out_b, out_a, white)
			else:
				s.big.quad(in_b, in_a, out_a, out_b, white)
	s.big.flood = 0.4
	for side: float in [-1.0, 1.0]:  # the breakwater
		s.big.box(Transform3D(Basis(Vector3.UP, -side * 0.45), Vector3(side * 3.6, DECK, -76.0)), Vector3(-4.0, 0, -0.1), Vector3(4.0, 1.5, 0.1), white)
	s.block(Vector3(-2.2, DECK, -73.5), Vector3(2.2, DECK + 0.9, -69.6), white)
	if not s.lite:
		for side: float in [-1.0, 1.0]:
			s.winch(Vector3(side * 2.6, DECK, -86.0), grey)
			s.winch(Vector3(side * 5.2, DECK, 97.0), grey)
			s.bitts(Vector3(side * 4.4, DECK, -90.5), grey)
			s.bitts(Vector3(side * 7.2, DECK, -80.0), grey)
			s.bitts(Vector3(side * 8.6, DECK, 99.0), grey)
			for k in 4:  # ventilators with wide mouths
				var at := Vector3(side * (4.2 + k % 2 * 2.0), DECK, -72.5 + k * 1.1)
				s.small.column(Transform3D(Basis.IDENTITY, at), 0.30, 0.30, 0.0, 1.5, 9, white)
				_ball(s, at + Vector3(0, 1.6, -0.15), 0.44, white)
			s.small.pipe(PackedVector3Array([Vector3(side * 2.6, DECK + 0.5, -87.0), Vector3(side * 2.4, DECK + 0.15, -90.0), Vector3(side * 2.0, DECK + 0.1, -93.0)]), 0.12, ShipParts.paint(Color(0.08, 0.08, 0.08), K.METAL), 5)
	s.big.rod(Vector3(0, DECK, -101.0), Vector3(0, DECK + 7.5, -102.5), 0.10, white, 6)
	s.big.rod(Vector3(0, DECK, 102.5), Vector3(0, DECK + 6.0, 104.5), 0.09, white, 6)
	# Aft, a round pool and its bar.
	s.big.flood = 0.7
	s.big.column(Transform3D(Basis.IDENTITY, Vector3(0, DECK, 90.0)), 4.4, 4.4, 0.0, 0.5, 20, white)
	s.big.column(Transform3D(Basis.IDENTITY, Vector3(0, DECK, 90.0)), 3.7, 3.7, 0.5, 0.52, 20, ShipParts.paint(Color(0.03, 0.42, 0.48), K.POOL))


## Lifeboats under their davits along the promenade, above everybody's heads.
static func _boats(s: ShipParts) -> void:
	var orange := ShipParts.paint(Color(0.80, 0.25, 0.05))
	var white := ShipParts.paint(ShipParts.WHITE)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var z := -49.0 + i * 13.4
			if side < 0.0 and absf(z - GATE) < 8.0:
				continue
			var x := side * 13.1
			s.big.flood = 0.5
			var rows: Array[PackedVector3Array] = []
			var looks: Array[Color] = []
			var around := 9 if s.lite else 13
			for r in 9:
				var a := -1.45 + 2.9 * r / 8.0  # from keel to roof
				var line := PackedVector3Array()
				for k in around:
					var t := -TAU * k / (around - 1)
					var round := cos(a) ** 0.55
					var c := cos(t)
					var e := sin(t)
					line.append(Vector3(x + signf(c) * absf(c) ** 0.75 * 1.55 * round, 14.75 + sin(a) * (1.35 if a < 0.0 else 1.15), z + signf(e) * absf(e) ** 0.75 * 4.9 * lerpf(1.0, round, 0.45)))
				rows.append(line)
				looks.append(white if r < 4 else orange)
			s.big.skin(rows, looks, true)
			s.big.extra = 0.0
			if s.lite:
				continue
			for d: float in [-3.4, 3.4]:
				s.small.flood = 0.4
				s.small.pipe(PackedVector3Array([Vector3(side * 10.2, ROOF - 0.1, z + d), Vector3(side * 12.0, ROOF - 0.15, z + d), Vector3(side * 13.1, ROOF - 0.1, z + d)]), 0.14, white, 6)
				s.small.rod(Vector3(x, 15.8, z + d), Vector3(x, ROOF, z + d), 0.04, ShipParts.paint(Color(0.2, 0.2, 0.2), K.METAL), 4)
			s.small.lamp(Vector3(x + side * 1.5, 14.9, z), Vector3(0.04, 0.16, 1.9), Color(0.03, 0.05, 0.06), 0.4, 0.4)


static func _bodies(s: ShipParts) -> void:
	s.hulls.append_array(s.hull.solids(DECK, 9))
	s.solid_house(ShipParts.plan(HOUSE.x, HOUSE.y, WALL, 12.0, 8.0), DECK, ROOF)
	s.solid_house(ShipParts.plan(front(1), back(1), 13.8, 17.0, 5.0), ROOF, level(DECKS) - STEP * 2.0)
	s.solid_house(ShipParts.plan(front(3), back(4), 13.8, 17.0, 5.0), level(DECKS) - STEP * 2.0, level(DECKS))
	s.solid_house(ShipParts.plan(-46.0, -22.0, 10.5, 9.0, 6.0), level(DECKS), level(DECKS) + 4.0)
	for z: float in [12.0, 46.0]:
		s.solid_house(ShipParts.plan(z - 8.5, z + 9.5, 7.2, 6.0, 5.0), level(DECKS), level(DECKS) + 3.0)
		s.solid(Vector3(-3.0, level(DECKS) + 3.0, z - 3.0), Vector3(3.0, level(DECKS) + 16.0, z + 8.0))
	s.boxes.append([Transform3D(Basis.IDENTITY, Vector3(0, DECK + 0.3, 90.0)), Vector3(7.6, 0.6, 7.6)])
	s.solid(Vector3(-7.0, DECK, -76.4), Vector3(7.0, DECK + 1.5, -69.6))
	# Nobody climbs about among the winches at the bow.
	s.solid(Vector3(-13.0, DECK, -84.6), Vector3(13.0, DECK + 1.5, -84.0))
	s.spots[&"gangway"] = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-12.2, DECK, GATE))
	s.spots[&"bow"] = Transform3D(Basis.IDENTITY, Vector3(0, DECK, -80.0))
	s.spots[&"stern"] = Transform3D(Basis(Vector3.UP, PI), Vector3(0, DECK, 100.0))
	s.spots[&"pool"] = Transform3D(Basis.IDENTITY, Vector3(0, DECK, 84.0))
	s.spots[&"port"] = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-12.9, DECK, 34.0))
	s.spots[&"starboard"] = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(12.9, DECK, 34.0))
