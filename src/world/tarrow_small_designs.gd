class_name TarrowSmallDesigns
extends RefCounted
## The small boats that lie in Tarrowmouth: cutters that fish along the coast, and the launches of the harbour office. Metres, y from the water.

const K := ShipMesh.Kind
const CUTTERS: Array[Array] = [  # name, hull, house
	["MAIREAD", Color(0.06, 0.15, 0.24), Color(0.76, 0.72, 0.62)], ["SALT WREN", Color(0.42, 0.10, 0.07), Color(0.78, 0.76, 0.70)],
	["OLD BARGAIN", Color(0.08, 0.20, 0.15), Color(0.72, 0.60, 0.34)], ["TWO SISTERS", Color(0.70, 0.69, 0.64), Color(0.15, 0.30, 0.38)],
	["KITTIWAKE", Color(0.52, 0.28, 0.06), Color(0.77, 0.74, 0.66)]]
const LAUNCHES: Array[String] = ["TARROW 3", "TARROW 7"]


static func build(kind: StringName, livery: int) -> ShipParts:
	return _launch(livery) if kind == &"launch" else _cutter(livery)


static func _form(long: float, half: float, top: float, up: float) -> ShipHull:
	var hull := ShipHull.new()
	hull.length = long
	hull.half = half
	hull.draft = 1.4
	hull.top = top
	hull.bow_up = up
	hull.bow_from = 0.62
	hull.stern_up = 0.15
	hull.rake = 1.1
	hull.entry = Vector2(long * 0.52, long * 0.42)
	hull.fine = Vector2(1.7, 2.1)
	hull.run = Vector2(long * 0.32, long * 0.18)
	hull.transom = Vector2(0.62, 0.84)
	hull.tuck = 0.5
	hull.hollow = 1.3
	return hull


## Deck, bulwark and its cap, as both have them. The deck lies `low` under the top of the side. Returns its height.
static func _shell(s: ShipParts, colour: Color, low: float, deck: Color) -> float:
	var hull := s.hull
	s.hull.draw(s.big, [[0.12, Color(0.30, 0.08, 0.05), K.SHELL, 0.4], [0.24, ShipParts.WHITE, K.PAINT, 0.0], [hull.top - 0.22, colour, K.SHELL, 0.30], [hull.top, ShipParts.WHITE, K.PAINT, 0.0]], 18, false)
	var y := hull.top - low
	s.big.floor_of(hull.edge(y, 18, 0.05), y, deck)
	var wood := ShipParts.paint(Color(0.33, 0.21, 0.12), K.TEAK)
	var white := ShipParts.paint(ShipParts.WHITE)
	for side: float in [-1.0, 1.0]:
		var cap := PackedVector3Array()
		var inner: Array[PackedVector3Array] = []
		for i in 19:
			var z := lerpf(hull.stem(hull.top) + 0.12, hull.stern(hull.top) - 0.02, i / 18.0)
			var h := hull.sheer(z)
			cap.append(Vector3(side * maxf(hull.wide(h, z) - 0.03, 0.02), h + 0.02, z))
			inner.append(PackedVector3Array([Vector3(side * maxf(hull.wide(y, z) - 0.09, 0.01), y, z), Vector3(side * maxf(hull.wide(h, z) - 0.09, 0.01), h, z)]))
		s.big.pipe(cap, 0.055, wood, 5)
		for i in 18:
			var a := inner[i]
			var b := inner[i + 1]
			if side < 0.0:
				s.big.quad(a[0], a[1], b[1], b[0], white)
			else:
				s.big.quad(b[0], b[1], a[1], a[0], white)
	var back := hull.stern(hull.top) - 0.05
	var w := hull.wide(hull.top, back - 0.1)
	s.big.box(Transform3D.IDENTITY, Vector3(-w, y, back - 0.08), Vector3(w, hull.sheer(back) + 0.02, back), white)
	s.hulls.append_array(hull.solids(y, 3))
	return y


static func _tyres(s: ShipParts, every: float) -> void:
	var black := ShipParts.paint(Color(0.03, 0.03, 0.03), K.SOOT)
	for side: float in [-1.0, 1.0]:
		var z := -s.hull.length * 0.22
		while z < s.hull.length * 0.42:
			var ring := PackedVector3Array()
			var x := side * (s.hull.wide(s.hull.top - 0.5, z) + 0.10)
			for i in 11:
				ring.append(Vector3(x, s.hull.top - 0.48 + sin(TAU * i / 10.0) * 0.26, z + cos(TAU * i / 10.0) * 0.26))
			s.big.pipe(ring, 0.09, black, 5)
			z += every


static func _cutter(livery: int) -> ShipParts:
	var look := CUTTERS[livery % CUTTERS.size()]
	var s := ShipParts.new()
	s.hull = _form(13.0 + livery % 3 * 0.8, 2.25, 1.35, 1.25)
	s.big.flood = 0.05
	var deck := _shell(s, look[1], 0.72, ShipParts.paint(Color(0.30, 0.33, 0.30), K.DECK))
	_tyres(s, 2.6)
	var one := Transform3D.IDENTITY
	var house := ShipParts.paint(look[2])
	var white := ShipParts.paint(ShipParts.WHITE)
	var glass := ShipParts.paint(Color(0.05, 0.07, 0.08), K.GLASS)
	var teak := ShipParts.paint(Color(0.33, 0.21, 0.12), K.TEAK)
	var spar := ShipParts.paint(Color(0.50, 0.33, 0.12))
	var steel := ShipParts.paint(Color(0.35, 0.37, 0.38), K.METAL)
	s.big.flood = 0.12
	# The wheelhouse stands forward, glass all round.
	var z0 := -2.9
	var z1 := -0.7
	var eaves := deck + 2.35
	s.block(Vector3(-1.05, deck, z0), Vector3(1.05, deck + 1.25, z1), house)
	s.block(Vector3(-1.0, deck + 1.25, z0 + 0.04), Vector3(1.0, eaves - 0.22, z1 - 0.04), glass)
	for x: float in [-1.0, -0.35, 0.35, 1.0]:
		for z: float in [z0 + 0.04, z1 - 0.04]:
			s.big.box(one, Vector3(x - 0.06, deck + 1.2, z - 0.06), Vector3(x + 0.06, eaves, z + 0.06), house)
	for x: float in [-1.0, 1.0]:
		s.big.box(one, Vector3(x - 0.055, deck + 1.2, -1.85), Vector3(x + 0.055, eaves, -1.70), house)
	s.block(Vector3(-1.2, eaves - 0.24, z0 - 0.28), Vector3(1.2, eaves - 0.1, z1 + 0.25), white)
	s.big.box(one, Vector3(-0.32, deck + 0.05, z1 - 0.01), Vector3(0.32, deck + 1.95, z1 + 0.04), teak)
	s.boxes.append([Transform3D(Basis.IDENTITY, Vector3(0, (deck + eaves) * 0.5, (z0 + z1) * 0.5)), Vector3(2.1, eaves - deck, z1 - z0)])
	# Mast, boom and stays; the net on its drum, floats on it.
	var top := deck + 6.4
	s.big.rod(Vector3(0, eaves - 0.2, -0.95), Vector3(0, top, -0.85), 0.07, spar, 7)
	s.big.rod(Vector3(0, eaves + 0.5, -0.85), Vector3(0, top - 1.7, 3.9), 0.05, spar, 6)
	var bow := -s.hull.length * 0.46
	for stay: Array in [[top - 0.3, Vector3(0, top - 1.7, 3.9)], [top - 0.3, Vector3(0, s.hull.sheer(bow) + 0.05, bow)], [top - 0.5, Vector3(1.9, s.hull.top, 0.9)], [top - 0.5, Vector3(-1.9, s.hull.top, 0.9)]]:
		s.big.rod(Vector3(0, stay[0], -0.85), stay[1], 0.012, steel, 3)
	var net: Color = [Color(0.10, 0.28, 0.22), Color(0.55, 0.24, 0.07), Color(0.13, 0.22, 0.34)][livery % 3]
	var drum := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, deck + 0.85, s.hull.length * 0.33))
	s.big.column(drum, 0.50, 0.50, -1.05, 1.05, 12, ShipParts.paint(net, K.SOOT))
	for x: float in [-1.12, 1.12]:
		for way: float in [-1.0, 1.0]:  # a column is closed at one end only
			s.big.column(Transform3D(Basis(Vector3.BACK, PI * 0.5 * way), drum.origin + Vector3(x, 0, 0)), 0.72, 0.72, -0.04, 0.04, 14, house)
		s.big.box(one, Vector3(x * 1.1 - 0.06, deck, drum.origin.z - 0.25), Vector3(x * 1.1 + 0.06, deck + 1.0, drum.origin.z + 0.25), steel)
	s.boxes.append([Transform3D(Basis.IDENTITY, drum.origin), Vector3(2.5, 1.7, 1.3)])
	var orange := ShipParts.paint(Color(0.65, 0.26, 0.06))
	for i in 7:
		s.big.column(Transform3D(Basis.IDENTITY, Vector3(-0.9 + i * 0.3, deck + 1.33, drum.origin.z + sin(i * 2.0) * 0.14)), 0.09, 0.09, 0.0, 0.16, 7, orange)
	# Fish boxes, a hatch, buoys at the rail.
	var at: Array[Vector3] = [Vector3(-1.25, 0, 0.6), Vector3(-1.25, 0.28, 0.62), Vector3(1.2, 0, 2.1), Vector3(1.2, 0.28, 2.05), Vector3(-1.22, 0, 1.5)]
	for i in at.size():
		s.big.box(Transform3D(Basis(Vector3.UP, i * 0.05 - 0.1), at[i] + Vector3.UP * deck), Vector3(-0.36, 0, -0.27), Vector3(0.36, 0.26, 0.27),
			ShipParts.paint([Color(0.20, 0.34, 0.50), Color(0.62, 0.55, 0.20), Color(0.45, 0.16, 0.10)][i % 3]))
	s.big.box(one, Vector3(-0.6, deck, 1.0), Vector3(0.6, deck + 0.3, 2.2), teak)
	for i in 3:
		var z := 3.0 + i * 0.5
		s.big.column(Transform3D(Basis.IDENTITY, Vector3(s.hull.wide(s.hull.top, z) - 0.22, s.hull.top - 0.1, z)), 0.16, 0.20, 0.0, 0.34, 9, orange)
	s.big.lamp(Vector3(0, top + 0.05, -0.85), Vector3.ONE * 0.06, ShipParts.COOL, 0.4, 8.0)
	s.big.lamp(Vector3(0, eaves - 0.3, z1 + 0.3), Vector3(0.14, 0.05, 0.05), ShipParts.WARM, 0.3, 9.0)
	for side: float in [-1.0, 1.0]:
		s.sign(look[0], side, -s.hull.length * 0.30, 0.98, 0.26, ShipParts.WHITE if livery != 3 else Color(0.1, 0.2, 0.25))
	return s


static func _launch(number: int) -> ShipParts:
	var s := ShipParts.new()
	s.hull = _form(11.5, 1.75, 1.15, 0.75)
	s.big.flood = 0.06
	var deck := _shell(s, Color(0.60, 0.30, 0.04), 0.30, ShipParts.paint(Color(0.30, 0.33, 0.33), K.DECK))
	_tyres(s, 1.9)
	var one := Transform3D.IDENTITY
	var white := ShipParts.paint(ShipParts.WHITE)
	var glass := ShipParts.paint(Color(0.05, 0.07, 0.08), K.GLASS)
	var steel := ShipParts.paint(Color(0.62, 0.63, 0.62), K.METAL)
	s.big.flood = 0.15
	var eaves := deck + 2.05
	s.block(Vector3(-1.05, deck, -2.3), Vector3(1.05, deck + 0.95, 1.5), white)
	s.block(Vector3(-1.0, deck + 0.95, -2.2), Vector3(1.0, eaves - 0.16, 1.45), glass)
	for z: float in [-2.2, -0.9, 0.3, 1.45]:
		for x: float in [-1.0, 1.0]:
			s.big.box(one, Vector3(x - 0.05, deck + 0.9, z - 0.05), Vector3(x + 0.05, eaves, z + 0.05), white)
	s.block(Vector3(-1.18, eaves - 0.17, -2.5), Vector3(1.18, eaves - 0.05, 1.75), ShipParts.paint(Color(0.05, 0.16, 0.18)))
	s.boxes.append([Transform3D(Basis.IDENTITY, Vector3(0, (deck + eaves) * 0.5, -0.4)), Vector3(2.1, eaves - deck, 3.8)])
	s.big.rod(Vector3(0, eaves - 0.1, -0.6), Vector3(0, eaves + 1.7, -0.4), 0.04, steel, 6)
	s.big.rod(Vector3(-0.5, eaves + 1.1, -0.48), Vector3(0.5, eaves + 1.1, -0.48), 0.025, steel, 5)
	s.big.lamp(Vector3(0, eaves + 1.75, -0.4), Vector3.ONE * 0.06, ShipParts.COOL, 0.4, 8.0)
	s.big.lamp(Vector3(0, eaves + 0.05, 1.3), Vector3(0.12, 0.08, 0.12), Color(1.0, 0.55, 0.12), 0.4, 7.0)
	for side: float in [-1.0, 1.0]:  # benches aft, a rail round the bow
		s.big.box(one, Vector3(minf(side * 0.75, side * 1.25), deck, 2.2), Vector3(maxf(side * 0.75, side * 1.25), deck + 0.42, 4.6), ShipParts.paint(Color(0.33, 0.21, 0.12), K.TEAK))
		var line := PackedVector3Array()
		for i in 6:
			var z := -2.6 - i * 0.55
			line.append(Vector3(side * maxf(s.hull.wide(s.hull.sheer(z), z) - 0.12, 0.03), s.hull.sheer(z) + 0.55, z))
		s.big.pipe(line, 0.022, steel, 5)
		for p in line:
			s.big.rod(p, p - Vector3(0, 0.55, 0), 0.018, steel, 4)
		s.sign(LAUNCHES[number % LAUNCHES.size()], side, -2.2, 0.55, 0.26, ShipParts.WHITE)
	return s
