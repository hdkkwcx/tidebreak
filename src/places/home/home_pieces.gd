class_name HomePieces
extends HomeRooms
## What can stand in a home, and where. Every home has fixed spots, each for one kind of thing, so nothing ever blocks the
## way. A piece is drawn with its back at z = 0, facing -z, like the shelves of Interiors.

## kind -> what the list calls it
const KINDS := {&"bed": "Bed", &"stove": "Stove", &"table": "Table", &"sofa": "Sofa", &"chair": "Armchair", &"rug": "Rug", &"shelf": "Shelf", &"desk": "Desk", &"plant": "Plant",
	&"clock": "By the wall", &"picture": "Pictures", &"lamp": "Lamplight", &"wall": "Walls", &"window": "Curtains"}
## home -> kind -> [x, z, turn]. An x of 100 or -100 stands for the left or the right wall of someone walking in.
const SPOTS := {
	&"flat": {&"bed": [-100, 8.5, -90], &"stove": [100, 6.6, 90], &"table": [1.9, 5.9, 0], &"sofa": [100, 2.7, 90], &"rug": [3.1, 2.7, 90], &"shelf": [-100, 4.3, -90],
		&"picture": [100, 2.7, 90], &"lamp": [], &"wall": [], &"window": []},
	&"cottage": {&"bed": [-100, 7.4, -90], &"stove": [100, 5.6, 90], &"table": [2.3, 5.7, 0], &"sofa": [100, 2.7, 90], &"chair": [2.2, 3.1, 0], &"rug": [3.7, 2.6, 90], &"shelf": [-100, 2.3, -90],
		&"desk": [-100, 4.6, -90], &"plant": [-2.5, 0.4, 180], &"clock": [-2.4, 8.58, 0], &"picture": [100, 2.7, 90], &"lamp": [], &"wall": [], &"window": []},
}
const LIMEWASH := Color(0.80, 0.78, 0.72)
## id -> kind, title, detail, price, comfort. `gift` pieces are never for sale.
const ALL := {
	&"bed_cot": {"kind": &"bed", "title": "Ship's cot", "detail": "Folds away. Nobody ever has.", "price": 90, "comfort": 1},
	&"bed_pine": {"kind": &"bed", "title": "Pine bed", "detail": "Wool blanket in rust. Creaks on one side only.", "price": 260, "comfort": 3},
	&"bed_iron": {"kind": &"bed", "title": "Iron bedstead", "detail": "Brass knobs, a quilt in sea colours.", "price": 480, "comfort": 5},
	&"bed_captain": {"kind": &"bed", "title": "Captain's bed", "detail": "Drawers below, a rail against heavy weather.", "price": 900, "comfort": 7},
	&"stove_ring": {"kind": &"stove", "title": "Two rings on a crate", "detail": "It boils water. Given time, it boils it again.", "price": 80, "comfort": 1},
	&"stove_cream": {"kind": &"stove", "title": "Cream range", "detail": "Oven, sink and a rail for the towel.", "price": 390, "comfort": 3},
	&"stove_teal": {"kind": &"stove", "title": "Harbour kitchen", "detail": "Teal doors, oak top, copper pans on hooks.", "price": 850, "comfort": 5},
	&"table_crate": {"kind": &"table", "title": "Cable drum", "detail": "From the yard. Still says THIS WAY UP.", "price": 40, "comfort": 1},
	&"table_oak": {"kind": &"table", "title": "Oak table for two", "detail": "With two stools and an old ring from a cup.", "price": 210, "comfort": 2},
	&"table_white": {"kind": &"table", "title": "White table", "detail": "Painted legs, a cloth, a jug.", "price": 300, "comfort": 3},
	&"table_slate": {"kind": &"table", "title": "Slate top", "detail": "Cut on the island. Two men carried it up. One came back.", "price": 620, "comfort": 4},
	&"sofa_bench": {"kind": &"sofa", "title": "Ferry bench", "detail": "Slatted, from the old Marrick. Seats four strangers.", "price": 120, "comfort": 1},
	&"sofa_moss": {"kind": &"sofa", "title": "Moss sofa", "detail": "Deep, and hard to leave.", "price": 420, "comfort": 3},
	&"sofa_rust": {"kind": &"sofa", "title": "Rust velvet", "detail": "Somebody at the Trust ordered it and was then moved on.", "price": 780, "comfort": 5},
	&"sofa_navy": {"kind": &"sofa", "title": "Navy corner", "detail": "Buttons, brass feet, cushions in mustard.", "price": 690, "comfort": 4},
	&"chair_wicker": {"kind": &"chair", "title": "Wicker chair", "detail": "It comments on every movement.", "price": 110, "comfort": 1},
	&"chair_teal": {"kind": &"chair", "title": "Teal armchair", "detail": "For one person and one book.", "price": 330, "comfort": 3},
	&"chair_hide": {"kind": &"chair", "title": "Leather chair", "detail": "From a harbour master's office. It expects reports.", "price": 640, "comfort": 4},
	&"rug_rag": {"kind": &"rug", "title": "Rag rug", "detail": "Every shirt somebody ever tore.", "price": 60, "comfort": 1},
	&"rug_red": {"kind": &"rug", "title": "Red rug", "detail": "Three borders, one inside the other.", "price": 240, "comfort": 2},
	&"rug_sea": {"kind": &"rug", "title": "Sea chart", "detail": "The sound, woven. The skerries are where your toes find them.", "price": 380, "comfort": 3},
	&"rug_checks": {"kind": &"rug", "title": "Black and cream", "detail": "For a room that means it.", "price": 310, "comfort": 2},
	&"shelf_planks": {"kind": &"shelf", "title": "Planks and bricks", "detail": "Honest about both.", "price": 45, "comfort": 1},
	&"shelf_pine": {"kind": &"shelf", "title": "Pine shelves", "detail": "Tins, books, a radio that gets one station.", "price": 190, "comfort": 2},
	&"shelf_oak": {"kind": &"shelf", "title": "Glass-fronted oak", "detail": "What stands in here looks as if it mattered.", "price": 540, "comfort": 4},
	&"desk_plain": {"kind": &"desk", "title": "Plain desk", "detail": "One drawer. It sticks.", "price": 150, "comfort": 1},
	&"desk_chart": {"kind": &"desk", "title": "Chart table", "detail": "Shallow drawers for paper as wide as a bed.", "price": 460, "comfort": 3},
	&"desk_bench": {"kind": &"desk", "title": "Workbench", "detail": "A vice, a lamp, and half of an outboard motor.", "price": 280, "comfort": 2},
	&"plant_geranium": {"kind": &"plant", "title": "Geranium", "detail": "Red. Forgives a week without water.", "price": 40, "comfort": 1},
	&"plant_palm": {"kind": &"plant", "title": "Indoor palm", "detail": "Homesick, like everybody from the mainland.", "price": 140, "comfort": 2},
	&"plant_lemon": {"kind": &"plant", "title": "Lemon tree", "detail": "Three lemons. Do not count on a fourth.", "price": 260, "comfort": 3},
	&"clock_ship": {"kind": &"clock", "title": "Tide clock", "detail": "One hand. High water, low water, and nothing about you.", "price": 290, "comfort": 2},
	&"clock_long": {"kind": &"clock", "title": "Long clock", "detail": "Penrose says it is right. He says so of all of them.", "price": 720, "comfort": 4},
	&"clock_stove": {"kind": &"clock", "title": "Tiled stove", "detail": "Blue tiles, and warm to lean on.", "price": 560, "comfort": 4},
	&"clock_lens": {"kind": &"clock", "title": "The old lens", "detail": "Marit Quayle's. It still finds every light in the room.", "price": 0, "comfort": 6, "gift": true},
	&"picture_ferry": {"kind": &"picture", "title": "The noon ferry", "detail": "Late, as in life.", "price": 70, "comfort": 1},
	&"picture_peak": {"kind": &"picture", "title": "The mountain, three times", "detail": "Morning, noon, and the evening it smoked.", "price": 180, "comfort": 2},
	&"picture_net": {"kind": &"picture", "title": "Net and floats", "detail": "Green glass. It rattles when a lorry passes.", "price": 130, "comfort": 1},
	&"picture_lamplight": {"kind": &"picture", "title": "Four nights at the Lamplight", "detail": "The bill for all four films, with four stubs behind the glass.", "price": 0, "comfort": 4, "gift": true},
	&"picture_town": {"kind": &"picture", "title": "The town as it was", "detail": "Maud's drawing. Every house, and what it used to be.", "price": 0, "comfort": 4, "gift": true},
	&"picture_storm": {"kind": &"picture", "title": "Storm at the skerries", "detail": "A large one, in a gold frame. The boat gets home. One decides that.", "price": 520, "comfort": 3},
	&"lamp_amber": {"kind": &"lamp", "title": "Amber shades", "detail": "Evening from noon onward.", "price": 60, "comfort": 1},
	&"lamp_rose": {"kind": &"lamp", "title": "Rose shades", "detail": "Kind to walls, and to faces.", "price": 80, "comfort": 1},
	&"lamp_clear": {"kind": &"lamp", "title": "Clear glass", "detail": "One sees everything. One has to dust.", "price": 50, "comfort": 1},
	&"lamp_sea": {"kind": &"lamp", "title": "Sea glass", "detail": "Like sitting under a jetty, on a good day.", "price": 110, "comfort": 1},
	&"wall_cream": {"kind": &"wall", "title": "Warm cream", "detail": "What everybody has, for a reason.", "price": 60, "comfort": 1, "paint": Color(0.86, 0.78, 0.62), "dado": Color(0.62, 0.46, 0.32)},
	&"wall_sage": {"kind": &"wall", "title": "Sage", "detail": "Green below, paler above.", "price": 70, "comfort": 1, "paint": Color(0.68, 0.74, 0.62), "dado": Color(0.32, 0.42, 0.34)},
	&"wall_harbour": {"kind": &"wall", "title": "Harbour blue", "detail": "The colour of the water when nobody is looking.", "price": 80, "comfort": 1, "paint": Color(0.50, 0.64, 0.70), "dado": Color(0.18, 0.30, 0.38)},
	&"wall_brick": {"kind": &"wall", "title": "Brick red", "detail": "Makes a large room smaller and a cold one warm.", "price": 80, "comfort": 1, "paint": Color(0.66, 0.38, 0.28), "dado": Color(0.36, 0.17, 0.13)},
	&"wall_night": {"kind": &"wall", "title": "Night watch", "detail": "Dark blue to the ceiling. Buy a good lamp.", "price": 90, "comfort": 1, "paint": Color(0.18, 0.23, 0.32), "dado": Color(0.10, 0.13, 0.19)},
	&"window_linen": {"kind": &"window", "title": "Linen", "detail": "Lets the morning in, politely.", "price": 55, "comfort": 1, "cloth": Color(0.84, 0.80, 0.70)},
	&"window_rust": {"kind": &"window", "title": "Rust red", "detail": "Heavy. The street stays in the street.", "price": 120, "comfort": 2, "cloth": Color(0.52, 0.22, 0.15)},
	&"window_stripe": {"kind": &"window", "title": "Deckchair stripes", "detail": "It is always August behind them.", "price": 95, "comfort": 1, "cloth": Color(0.22, 0.40, 0.44), "stripe": Color(0.86, 0.82, 0.72)},
}
## Colour of the lamps, for the pieces that change it.
const LIGHTS := {&"lamp_amber": Color(1.0, 0.70, 0.40), &"lamp_rose": Color(1.0, 0.72, 0.62), &"lamp_clear": Color(1.0, 0.93, 0.80), &"lamp_sea": Color(0.66, 0.95, 0.86)}
const MOSS := Color(0.36, 0.42, 0.30)
const NAVY := Color(0.14, 0.19, 0.30)
const MUSTARD := Color(0.74, 0.54, 0.20)
const WICKER := Color(0.68, 0.52, 0.32)


static func of_kind(kind_: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in ALL:
		if ALL[id].kind == kind_:
			out.append(id)
	return out


## Where a kind stands in a home, in room space, its back at z = 0. Half is half the room's width.
static func spot_of(home: StringName, kind_: StringName, half: float) -> Transform3D:
	var spot: Array = SPOTS[home][kind_]
	if spot.is_empty():
		return Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 5.0))
	var x: float = spot[0] if absf(spot[0]) < 99.0 else signf(spot[0]) * (half - 0.03)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(spot[2])), Vector3(x, 0, spot[1]))


## Draws everything that stands in a home. to_chunk takes room space to that of the room's mesh. The mesh, the panels that
## shine, and what blocks the way are left in parts.
static func furnish_home(home: StringName, standing: Dictionary, half: float, bay: float, to_chunk: Transform3D) -> CityParts:
	var made := HomePieces.new()
	made._parts = CityParts.new()
	made._parts.lining = MeshBatch.new()
	made._solid = made._parts.lining
	made._half = half
	made._spec = Interiors.ROOMS[home]
	made._tall = made._spec.ceiling
	made._deep = CELLAR_Z - 0.1 if home == &"cottage" else float(made._spec.depth) - 0.02
	made._random.seed = hash(home)
	for kind_: StringName in SPOTS[home]:
		var id := StringName(standing.get(kind_, &""))
		if not ALL.has(id):
			continue
		made._xf = to_chunk
		match kind_:
			&"wall": made._walls(ALL[id].paint, ALL[id].dado)
			&"window": made._curtains(ALL[id].cloth, ALL[id].get("stripe", ALL[id].cloth), bay)
			&"lamp": made._shades(home, LIGHTS[id])
			_:
				made._xf = to_chunk * spot_of(home, kind_, half)
				made.call("_" + id)
	return made._parts


# ---- the room itself -------------------------------------------------------------------------------------------------

## Paint, a finger's breadth in front of the bare walls. The front is papered between its openings.
func _walls(colour: Color, dado: Color) -> void:
	const HIGH := 0.95
	var u := Vector2(5, 1)
	var e := 0.008
	for line: Array in [[Vector3(-_half + e, 0, _deep), Vector3(-_half + e, 0, WALL)], [Vector3(_half, 0, _deep - e), Vector3(-_half, 0, _deep - e)], [Vector3(_half - e, 0, WALL), Vector3(_half - e, 0, _deep)]]:
		for band: Array in [[0.0, HIGH, dado], [HIGH, _tall, colour]]:
			var low := Vector3.UP * float(band[0])
			var high := Vector3.UP * float(band[1])
			_solid.quad(_xf * (line[0] + low), _xf * (line[1] + low), _xf * (line[1] + high), _xf * (line[0] + high), paint(band[2]), u, u, u, u)
	var bay: float = _spec.bay
	var hole := Vector2(0.6, 0.85) * Vector2(bay / 3.0, _spec.rise / FacadeKit.H)
	var top: float = 2.5 * _spec.rise / FacadeKit.H
	var face := func(x0: float, x1: float, y0: float, y1: float) -> void:
		for band: Array in [[0.0, HIGH, dado], [HIGH, _tall, colour]]:
			var a := maxf(y0, band[0])
			var b := minf(y1, band[1])
			if b - a > 0.005 and x1 - x0 > 0.005:
				_solid.quad(_xf * Vector3(x0, a, WALL + e), _xf * Vector3(x1, a, WALL + e), _xf * Vector3(x1, b, WALL + e), _xf * Vector3(x0, b, WALL + e), paint(band[2]), u, u, u, u)
	var door := 0.62 * bay / 3.0
	for side: float in [-1.0, 1.0]:
		var middle := side * bay
		var spans := [[middle - hole.x - 0.04, middle + hole.x + 0.04]]
		face.call(minf(side * door, spans[0][0]) if side > 0.0 else spans[0][1], spans[0][0] if side > 0.0 else side * door, 0.0, _tall)
		face.call(spans[0][1] if side > 0.0 else -_half, _half if side > 0.0 else spans[0][0], 0.0, _tall)
		face.call(spans[0][0], spans[0][1], 0.0, hole.y - 0.04)
		face.call(spans[0][0], spans[0][1], minf(top + 0.04, _tall), _tall)


func _curtains(cloth: Color, stripe: Color, bay: float) -> void:
	for side: float in [-1.0, 1.0]:
		var middle := side * bay
		var wide := 0.6 * bay / 3.0
		_rod(Vector3(middle - wide - 0.4, 2.62, WALL + 0.1), Vector3(middle + wide + 0.4, 2.62, WALL + 0.1), 0.016, BRASS, 6)
		for edge: float in [-1.0, 1.0]:
			for i in 6:
				var x := middle + edge * (wide - 0.12 + i * 0.085)
				var deep := WALL + 0.07 + 0.035 * (i % 2)
				_box(Vector3(minf(x, x + edge * 0.085), 0.45, deep), Vector3(maxf(x, x + edge * 0.085), 2.6, deep + 0.03), stripe if i % 2 else cloth)


## New shades over the bare ones. The lamps themselves are tinted by HomeLife.
func _shades(home: StringName, colour: Color) -> void:
	for spot: Vector2 in BURNING[home]:
		if home == &"cottage" and spot.y > CELLAR_Z:
			continue
		var y := _tall - 0.66
		_drum(Vector3(spot.x, y, spot.y), 0.31, 0.26, colour.lerp(Color(0.8, 0.8, 0.8), 0.25), 16, 0.16)
		var from := _parts.glow.points.size()
		_parts.glow.column(Transform3D(_xf.basis, _xf * Vector3(spot.x, y - 0.005, spot.y)), 0.28, 0.28, 0.0, 0.004, 16, colour, true)
		for i in range(from, _parts.glow.points.size()):
			_parts.glow.uvs[i] = Vector2(2.4, 2.4)


# ---- small helpers ---------------------------------------------------------------------------------------------------

func _legs(low: Vector3, high: Vector3, thick: float, colour: Color) -> void:
	for x: float in [low.x, high.x - thick]:
		for z: float in [low.z, high.z - thick]:
			_box(Vector3(x, low.y, z), Vector3(x + thick, high.y, z + thick), colour)


## Framed and flat against the wall behind.
func _framed(x: float, y: float, wide: float, high: float, frame: Color, view: Callable) -> void:
	_box(Vector3(x - wide * 0.5, y, -0.04), Vector3(x + wide * 0.5, y + high, -0.012), frame)
	view.call(Vector3(x - wide * 0.5 + 0.05, y + 0.05, -0.046), wide - 0.1, high - 0.1)


func _patch(low: Vector3, wide: float, high: float, colour: Color, lift := 0.0) -> void:
	_box(low - Vector3(0, 0, lift), low + Vector3(wide, high, 0.004), colour, 11, 32)


## Sky over sea, with room for what goes on in front of it.
func _sea_view(low: Vector3, wide: float, high: float, sky: Color, sea: Color) -> void:
	_patch(low, wide, high * 0.42, sea)
	_patch(low + Vector3(0, high * 0.42, 0), wide, high * 0.58, sky)


func _peak(low: Vector3, wide: float, high: float, colour: Color) -> void:
	for i in 7:
		var share := 1.0 - i / 7.0
		_patch(low + Vector3(wide * (1.0 - share) * 0.5, high * i / 7.0, 0), wide * share, high / 7.0 + 0.001, colour.lightened(i * 0.03), 0.003)


# ---- beds: 1.6 wide, 2.1 long ----------------------------------------------------------------------------------------

func _bedding(cover: Color, fold: Color, y: float, half: float) -> void:
	_box(Vector3(-half, y, -2.02), Vector3(half, y + 0.18, -0.06), CREAM)
	_box(Vector3(-half - 0.03, y + 0.06, -2.05), Vector3(half + 0.03, y + 0.23, -0.72), cover)
	_box(Vector3(-half - 0.032, y + 0.19, -0.9), Vector3(half + 0.032, y + 0.236, -0.62), fold)
	for x: float in ([-half * 0.5, half * 0.5] if half > 0.6 else [0.0]):
		_box(Vector3(x - 0.3, y + 0.17, -0.52), Vector3(x + 0.3, y + 0.29, -0.12), Color(0.88, 0.86, 0.80))


func _bed_cot() -> void:
	_wall(Vector3(-0.42, 0, -2.0), Vector3(0.42, 0.5, 0))
	for z: float in [-1.9, -0.15]:
		_rod(Vector3(-0.4, 0, z), Vector3(0.4, 0.36, z), 0.018, STEEL)
		_rod(Vector3(0.4, 0, z), Vector3(-0.4, 0.36, z), 0.018, STEEL)
	_box(Vector3(-0.42, 0.34, -2.0), Vector3(0.42, 0.38, 0), Color(0.40, 0.42, 0.32))
	_box(Vector3(-0.38, 0.38, -1.95), Vector3(0.38, 0.45, -0.05), Color(0.62, 0.60, 0.52))
	_box(Vector3(-0.40, 0.42, -1.9), Vector3(0.40, 0.47, -0.7), Color(0.30, 0.34, 0.30))
	_box(Vector3(-0.28, 0.45, -0.45), Vector3(0.28, 0.54, -0.1), CREAM)


func _bed_pine() -> void:
	_block(Vector3(-0.72, 0.12, -2.08), Vector3(0.72, 0.34, 0), PINE)
	_legs(Vector3(-0.72, 0, -2.08), Vector3(0.72, 0.12, 0), 0.08, PINE)
	_box(Vector3(-0.72, 0.34, -0.05), Vector3(0.72, 0.95, 0), PINE)
	_bedding(RUST, RUST.lightened(0.2), 0.34, 0.66)


func _bed_iron() -> void:
	_wall(Vector3(-0.8, 0, -2.1), Vector3(0.8, 0.6, 0))
	for z: float in [-2.08, -0.04]:
		var high := 1.15 if z > -1.0 else 0.75
		for x: float in [-0.78, 0.78]:
			_rod(Vector3(x, 0, z), Vector3(x, high, z), 0.022, IRON, 8)
			_drum(Vector3(x, high, z), 0.035, 0.06, BRASS, 10, 0.02)
		_rod(Vector3(-0.78, high - 0.05, z), Vector3(0.78, high - 0.05, z), 0.018, IRON, 6)
		for i in 7:
			_rod(Vector3(-0.58 + i * 0.193, 0.34, z), Vector3(-0.58 + i * 0.193, high - 0.05, z), 0.009, IRON, 5)
	_box(Vector3(-0.76, 0.28, -2.05), Vector3(0.76, 0.34, -0.05), IRON)
	_bedding(Color(0.24, 0.42, 0.46), Color(0.76, 0.72, 0.60), 0.34, 0.72)
	for i in 4:
		for k in 3:
			_box(Vector3(-0.68 + i * 0.36, 0.571, -1.95 + k * 0.34), Vector3(-0.42 + i * 0.36, 0.576, -1.71 + k * 0.34), [Color(0.60, 0.70, 0.66), Color(0.16, 0.28, 0.36), MUSTARD][(i + k) % 3], 11, 4)


func _bed_captain() -> void:
	_block(Vector3(-0.82, 0, -2.12), Vector3(0.82, 0.5, 0), DARK_OAK)
	for i in 3:
		_box(Vector3(0.82, 0.08, -2.0 + i * 0.66), Vector3(0.835, 0.42, -1.42 + i * 0.66), OAK)
		_box(Vector3(-0.835, 0.08, -2.0 + i * 0.66), Vector3(-0.82, 0.42, -1.42 + i * 0.66), OAK)
		for x: float in [-0.85, 0.835]:
			_box(Vector3(x, 0.24, -1.76 + i * 0.66), Vector3(x + 0.015, 0.27, -1.62 + i * 0.66), BRASS)
	_box(Vector3(-0.82, 0.5, -0.08), Vector3(0.82, 1.35, 0), DARK_OAK)
	_box(Vector3(-0.7, 0.7, -0.09), Vector3(0.7, 1.25, -0.08), OAK, 11, 32)
	_box(Vector3(-0.82, 0.5, -2.12), Vector3(0.82, 0.86, -2.06), DARK_OAK)
	_rod(Vector3(-0.82, 0.92, -2.09), Vector3(0.82, 0.92, -2.09), 0.02, BRASS, 8)
	_bedding(NAVY, CREAM, 0.5, 0.74)


# ---- stoves: 2.4 along the wall, 0.65 deep ---------------------------------------------------------------------------

func _hob(x: float, y: float) -> void:
	_box(Vector3(x - 0.3, y, -0.58), Vector3(x + 0.3, y + 0.025, -0.08), IRON)
	for spot: Vector2 in [Vector2(-0.15, -0.45), Vector2(0.15, -0.45), Vector2(-0.15, -0.2), Vector2(0.15, -0.2)]:
		_drum(Vector3(x + spot.x, y + 0.025, spot.y), 0.075, 0.01, Color(0.05, 0.05, 0.05), 10)


func _pan(at: Vector3, colour: Color) -> void:
	_drum(at, 0.1, 0.12, colour, 12, 0.11)
	_rod(at + Vector3(0.1, 0.09, 0), at + Vector3(0.28, 0.11, 0), 0.012, IRON, 5)


func _stove_ring() -> void:
	for i in 2:
		_block(Vector3(-0.8 + i * 0.75, 0, -0.55), Vector3(-0.1 + i * 0.75, 0.7, -0.05), PINE.darkened(0.15 + 0.08 * i))
		for y: float in [0.05, 0.28, 0.51]:
			_box(Vector3(-0.8 + i * 0.75, y, -0.565), Vector3(-0.1 + i * 0.75, y + 0.16, -0.55), PINE)
	_box(Vector3(-0.7, 0.7, -0.45), Vector3(-0.15, 0.78, -0.15), CREAM)
	for x: float in [-0.56, -0.29]:
		_drum(Vector3(x, 0.78, -0.3), 0.08, 0.015, IRON, 10)
	_pan(Vector3(-0.56, 0.795, -0.3), STEEL)
	_drum(Vector3(0.3, 0.7, -0.3), 0.17, 0.09, CREAM, 14, 0.2)


func _units(doors: Color, top: Color, wide: float) -> void:
	_block(Vector3(-wide * 0.5, 0, -0.6), Vector3(wide * 0.5, 0.88, 0), doors.darkened(0.15))
	_box(Vector3(-wide * 0.5 - 0.02, 0.88, -0.64), Vector3(wide * 0.5 + 0.02, 0.93, 0), top)
	var count := roundi(wide / 0.6)
	for i in count:
		var x := -wide * 0.5 + i * wide / count
		_box(Vector3(x + 0.02, 0.12, -0.615), Vector3(x + wide / count - 0.02, 0.84, -0.6), doors)
		_box(Vector3(x + 0.2, 0.74, -0.635), Vector3(x + 0.36, 0.76, -0.615), BRASS)


func _sink(x: float) -> void:
	_box(Vector3(x - 0.27, 0.931, -0.52), Vector3(x + 0.27, 0.938, -0.1), STEEL)
	_box(Vector3(x - 0.22, 0.938, -0.47), Vector3(x + 0.22, 0.942, -0.16), Color(0.18, 0.19, 0.20), 11, 4)
	_rod(Vector3(x, 0.93, -0.07), Vector3(x, 1.18, -0.07), 0.014, STEEL, 6)
	_rod(Vector3(x, 1.18, -0.07), Vector3(x, 1.15, -0.27), 0.014, STEEL, 6)


func _stove_cream() -> void:
	_units(CREAM, OAK, 2.4)
	_box(Vector3(0.3, 0.1, -0.64), Vector3(1.0, 0.86, -0.6), Color(0.78, 0.76, 0.68))
	_box(Vector3(0.38, 0.2, -0.65), Vector3(0.92, 0.62, -0.64), IRON)
	_rod(Vector3(0.38, 0.72, -0.68), Vector3(0.92, 0.72, -0.68), 0.012, STEEL, 6)
	_box(Vector3(0.5, 0.4, -0.695), Vector3(0.74, 0.73, -0.665), RUST)
	_hob(0.65, 0.93)
	_sink(-0.55)
	_pan(Vector3(0.5, 0.965, -0.2), RUST)
	_shelving(Vector3(0, 1.5, -0.01), 0.0, 2.0, 0.55, 0.24, 2, PINE, _tins([CREAM, TEAL, RUST]))


func _stove_teal() -> void:
	_units(Color(0.18, 0.40, 0.42), OAK, 2.4)
	_hob(0.65, 0.93)
	_sink(-0.55)
	_box(Vector3(-1.2, 0.94, -0.012), Vector3(1.2, 1.5, 0), TILE)
	for i in 8:
		_box(Vector3(-1.05 + i * 0.3, 0.94, -0.014), Vector3(-1.045 + i * 0.3, 1.5, -0.012), TILE.darkened(0.25))
	_box(Vector3(0.3, 1.75, -0.45), Vector3(1.0, 2.2, 0), Color(0.18, 0.40, 0.42))
	_box(Vector3(0.26, 1.69, -0.5), Vector3(1.04, 1.76, 0), BRASS.darkened(0.2))
	_rod(Vector3(-1.1, 1.82, -0.12), Vector3(0.1, 1.82, -0.12), 0.012, BRASS, 6)
	for i in 4:
		var x := -0.98 + i * 0.3
		_rod(Vector3(x, 1.82, -0.12), Vector3(x, 1.68, -0.12), 0.006, BRASS, 4)
		_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x, 1.57 - 0.01 * i, -0.09)), 0.13 - i * 0.015, 0.12 - i * 0.015, 0.0, 0.05, 14, paint(Color(0.72, 0.36, 0.20)), true, 4.0)
	_pan(Vector3(0.8, 0.965, -0.45), Color(0.72, 0.36, 0.20))
	_drum(Vector3(-1.05, 0.93, -0.3), 0.06, 0.2, CREAM, 10, 0.05)


# ---- tables: round the middle, 1.6 by 1.0 ----------------------------------------------------------------------------

func _table_crate() -> void:
	_wall(Vector3(-0.5, 0, -0.5), Vector3(0.5, 0.66, 0.5))
	_drum(Vector3(0, 0, 0), 0.52, 0.05, PINE, 20)
	_drum(Vector3(0, 0.05, 0), 0.27, 0.56, PINE.darkened(0.2), 16)
	_drum(Vector3(0, 0.61, 0), 0.52, 0.05, PINE, 20)
	_drum(Vector3(0.15, 0.66, 0.1), 0.04, 0.09, TEAL, 10)
	_seat_at(Vector3(0, 0, -0.95), 180.0, PINE.darkened(0.1))


func _table_oak() -> void:
	_wall(Vector3(-0.75, 0, -0.45), Vector3(0.75, 0.76, 0.45))
	_box(Vector3(-0.75, 0.7, -0.45), Vector3(0.75, 0.76, 0.45), OAK)
	_legs(Vector3(-0.7, 0, -0.4), Vector3(0.7, 0.7, 0.4), 0.07, OAK)
	_stool(Vector3(0, 0, -0.8))
	_stool(Vector3(0, 0, 0.8))
	_drum(Vector3(-0.25, 0.76, 0), 0.12, 0.02, CREAM, 12)
	_drum(Vector3(0.3, 0.76, 0.1), 0.035, 0.24, Color(0.14, 0.30, 0.20), 8, 0.015)


func _table_white() -> void:
	_wall(Vector3(-0.8, 0, -0.45), Vector3(0.8, 0.77, 0.45))
	_box(Vector3(-0.8, 0.72, -0.45), Vector3(0.8, 0.76, 0.45), WHITE)
	_box(Vector3(-0.55, 0.76, -0.46), Vector3(0.55, 0.768, 0.46), Color(0.60, 0.70, 0.70))
	_legs(Vector3(-0.74, 0, -0.4), Vector3(0.74, 0.72, 0.4), 0.08, WHITE)
	for x: float in [-0.4, 0.4]:
		_seat_at(Vector3(x, 0, -0.78), 180.0, Color(0.60, 0.70, 0.70))
	_seat_at(Vector3(0, 0, 0.78), 0.0, Color(0.60, 0.70, 0.70))
	_drum(Vector3(0, 0.768, 0), 0.07, 0.2, Color(0.24, 0.42, 0.50), 12, 0.05)
	for i in 5:
		_rod(Vector3(0, 0.95, 0), Vector3(cos(i * 1.3) * 0.14, 1.18 + 0.03 * (i % 2), sin(i * 1.3) * 0.14), 0.006, MOSS, 4)
		_drum(Vector3(cos(i * 1.3) * 0.14, 1.17 + 0.03 * (i % 2), sin(i * 1.3) * 0.14), 0.03, 0.03, MUSTARD, 7, 0.02)


func _table_slate() -> void:
	_wall(Vector3(-0.8, 0, -0.48), Vector3(0.8, 0.78, 0.48))
	_box(Vector3(-0.8, 0.7, -0.48), Vector3(0.8, 0.77, 0.48), Color(0.17, 0.19, 0.21), 16)
	for x: float in [-0.5, 0.5]:
		_box(Vector3(x - 0.08, 0, -0.3), Vector3(x + 0.08, 0.7, 0.3), DARK_OAK)
	_box(Vector3(-0.5, 0.2, -0.05), Vector3(0.5, 0.3, 0.05), DARK_OAK)
	for x: float in [-0.4, 0.4]:
		for side: float in [-1.0, 1.0]:
			_seat_at(Vector3(x, 0, side * 0.8), 180.0 if side < 0.0 else 0.0, Color(0.30, 0.16, 0.10))
	_drum(Vector3(0, 0.77, 0), 0.19, 0.06, BRASS, 16, 0.22)
	for i in 4:
		_drum(Vector3(cos(i * 1.7) * 0.09, 0.8, sin(i * 1.7) * 0.09), 0.045, 0.07, [MUSTARD, Color(0.60, 0.18, 0.12), MOSS][i % 3], 9, 0.03)


# ---- seats: a sofa is 2.2 wide and 0.95 deep -------------------------------------------------------------------------

func _soft(wide: float, cloth: Color, seats: int, cushion: Color, feet := DARK_OAK) -> void:
	var w := wide * 0.5
	_wall(Vector3(-w, 0, -0.92), Vector3(w, 0.8, 0))
	_legs(Vector3(-w + 0.05, 0, -0.88), Vector3(w - 0.05, 0.12, -0.05), 0.06, feet)
	_box(Vector3(-w, 0.12, -0.9), Vector3(w, 0.42, 0), cloth.darkened(0.12))
	_box(Vector3(-w, 0.42, -0.24), Vector3(w, 0.88, 0), cloth)
	for x: float in [-w, w - 0.2]:
		_box(Vector3(x, 0.12, -0.92), Vector3(x + 0.2, 0.64, 0), cloth.darkened(0.06))
	var each := (wide - 0.4) / seats
	for i in seats:
		_box(Vector3(-w + 0.2 + i * each + 0.01, 0.42, -0.88), Vector3(-w + 0.2 + (i + 1) * each - 0.01, 0.53, -0.24), cloth.lightened(0.07))
		_box(Vector3(-w + 0.2 + i * each + 0.02, 0.53, -0.34), Vector3(-w + 0.2 + (i + 1) * each - 0.02, 0.92, -0.2), cloth.lightened(0.04))
	if seats > 1:
		for x: float in [-w + 0.28, w - 0.62]:
			_box(Vector3(x, 0.53, -0.48), Vector3(x + 0.36, 0.86, -0.34), cushion)


func _sofa_bench() -> void:
	_wall(Vector3(-1.05, 0, -0.6), Vector3(1.05, 0.8, 0))
	for x: float in [-0.95, -0.04, 0.87]:
		_box(Vector3(x, 0, -0.55), Vector3(x + 0.08, 0.42, -0.02), Color(0.20, 0.34, 0.34))
		_box(Vector3(x, 0.42, -0.1), Vector3(x + 0.08, 0.92, -0.02), Color(0.20, 0.34, 0.34))
	for i in 5:
		_box(Vector3(-1.05, 0.42, -0.57 + i * 0.1), Vector3(1.05, 0.45, -0.5 + i * 0.1), OAK)
	for i in 3:
		_box(Vector3(-1.05, 0.54 + i * 0.13, -0.13), Vector3(1.05, 0.63 + i * 0.13, -0.1), OAK)


func _sofa_moss() -> void:
	_soft(2.2, MOSS, 2, MUSTARD)


func _sofa_rust() -> void:
	_soft(2.2, Color(0.50, 0.20, 0.13), 3, Color(0.80, 0.72, 0.58), BRASS)


func _sofa_navy() -> void:
	_soft(2.2, NAVY, 2, MUSTARD, BRASS)
	for i in 6:
		for y: float in [0.66, 0.8]:
			_box(Vector3(-0.8 + i * 0.31, y, -0.35), Vector3(-0.77 + i * 0.31, y + 0.03, -0.34), BRASS, 11, 32)


func _chair_wicker() -> void:
	_wall(Vector3(-0.38, 0, -0.78), Vector3(0.38, 0.75, 0))
	_drum(Vector3(0, 0, -0.4), 0.27, 0.36, WICKER.darkened(0.15), 14, 0.33)
	_drum(Vector3(0, 0.36, -0.4), 0.34, 0.08, CREAM, 14)
	for i in 9:
		var a := PI * i / 8.0
		_rod(Vector3(cos(a) * 0.34, 0.36, -0.4 + sin(a) * 0.34), Vector3(cos(a) * 0.4, 0.62 + sin(a) * 0.4, -0.4 + sin(a) * 0.38), 0.022, WICKER, 5)
		if i < 8:
			var b := PI * (i + 1) / 8.0
			_rod(Vector3(cos(a) * 0.4, 0.62 + sin(a) * 0.4, -0.4 + sin(a) * 0.38), Vector3(cos(b) * 0.4, 0.62 + sin(b) * 0.4, -0.4 + sin(b) * 0.38), 0.026, WICKER, 6)


func _chair_teal() -> void:
	_soft(0.86, Color(0.18, 0.38, 0.40), 1, CREAM)


func _chair_hide() -> void:
	_soft(0.9, Color(0.32, 0.17, 0.09), 1, CREAM, BRASS)
	for i in 4:
		_box(Vector3(-0.21 + i * 0.13, 0.76, -0.35), Vector3(-0.18 + i * 0.13, 0.79, -0.34), BRASS, 11, 32)


# ---- rugs: they lie before the sofa, which has its back at z = 0 -----------------------------------------------------

func _mat(inset: float, colour: Color, y: float) -> void:
	_box(Vector3(-1.4 + inset, 0.013, -1.1 + inset), Vector3(1.4 - inset, y, 1.1 - inset), colour, 11, 63 - 8)


func _rug_rag() -> void:
	for i in 14:
		_box(Vector3(-1.4, 0.013, -1.1 + i * 0.157), Vector3(1.4, 0.024 + 0.003 * (i % 2), -0.95 + i * 0.157), Interiors.CLOTH[i * 5 % 8], 11, 63 - 8)


func _rug_red() -> void:
	_mat(0.0, Color(0.42, 0.13, 0.11), 0.024)
	_mat(0.16, Color(0.72, 0.58, 0.38), 0.027)
	_mat(0.28, Color(0.36, 0.10, 0.10), 0.030)
	for i in 5:
		_box(Vector3(-0.9 + i * 0.4, 0.03, -0.12), Vector3(-0.7 + i * 0.4, 0.033, 0.12), Color(0.72, 0.58, 0.38), 11, 4)


func _rug_sea() -> void:
	_mat(0.0, CREAM, 0.024)
	_mat(0.1, Color(0.24, 0.42, 0.48), 0.027)
	for i in 22:
		var at := Vector2(_random.randf_range(-1.15, 1.15), _random.randf_range(-0.85, 0.85))
		var size := _random.randf_range(0.04, 0.17)
		_box(Vector3(at.x - size, 0.027, at.y - size * 0.6), Vector3(at.x + size, 0.029 + i * 0.0001, at.y + size * 0.6), Color(0.70, 0.66, 0.50) if i % 3 else Color(0.36, 0.56, 0.60), 11, 4)


func _rug_checks() -> void:
	for i in 7:
		for k in 5:
			_box(Vector3(-1.4 + i * 0.4, 0.013, -1.1 + k * 0.44), Vector3(-1.0 + i * 0.4, 0.026, -0.66 + k * 0.44), Color(0.10, 0.11, 0.12) if (i + k) % 2 else CREAM, 11, 63 - 8)


# ---- shelves and desks: 1.8 along the wall ---------------------------------------------------------------------------

func _shelf_planks() -> void:
	_wall(Vector3(-0.85, 0, -0.3), Vector3(0.85, 0.95, 0))
	for i in 3:
		var y := 0.2 + i * 0.36
		_box(Vector3(-0.85, y, -0.28), Vector3(0.85, y + 0.035, -0.02), PINE.darkened(0.1 * i))
		for x: float in [-0.7, 0.5]:
			_box(Vector3(x, y - (0.2 if i == 0 else 0.325), -0.25), Vector3(x + 0.2, y, -0.05), RUST)
	for i in 5:
		_box(Vector3(-0.4 + i * 0.07, 0.595, -0.24), Vector3(-0.34 + i * 0.07, 0.8 + 0.02 * (i % 3), -0.06), Interiors.CLOTH[i])
	_drum(Vector3(0.2, 0.955, -0.15), 0.06, 0.14, TEAL, 10, 0.04)


func _books(y: float, x0: float, x1: float, depth: float) -> void:
	var x := x0
	while x < x1 - 0.06:
		if _random.randf() < 0.16:
			x += 0.14
			continue
		var wide := _random.randf_range(0.025, 0.055)
		_box(Vector3(x, y, -depth + 0.05), Vector3(x + wide - 0.003, y + _random.randf_range(0.17, 0.27), -0.05), Interiors.CLOTH[_random.randi_range(0, 7)])
		x += wide


func _shelf_pine() -> void:
	_shelving(Vector3.ZERO, 0.0, 1.8, 1.9, 0.32, 5, PINE, _books)
	_box(Vector3(-0.5, 1.9, -0.26), Vector3(0.0, 2.14, -0.06), RUST)
	_round(Vector3(-0.35, 2.02, -0.26), 0.07, CREAM)
	_drum(Vector3(0.5, 1.9, -0.16), 0.07, 0.18, Color(0.40, 0.62, 0.52), 12, 0.05)


func _shelf_oak() -> void:
	_block(Vector3(-0.9, 0, -0.42), Vector3(0.9, 0.8, 0), DARK_OAK)
	for i in 3:
		_box(Vector3(-0.86 + i * 0.58, 0.08, -0.435), Vector3(-0.32 + i * 0.58, 0.72, -0.42), OAK.darkened(0.15))
		_box(Vector3(-0.63 + i * 0.58, 0.6, -0.45), Vector3(-0.55 + i * 0.58, 0.63, -0.435), BRASS)
	_shelving(Vector3(0, 0.8, 0), 0.0, 1.8, 1.4, 0.32, 4, DARK_OAK, _books)
	for i in 4:
		_box(Vector3(-0.9 + i * 0.585, 0.8, -0.35), Vector3(-0.855 + i * 0.585, 2.2, -0.32), DARK_OAK)
	_box(Vector3(-0.95, 2.2, -0.38), Vector3(0.95, 2.28, 0), DARK_OAK)


func _desk_plain() -> void:
	_wall(Vector3(-0.6, 0, -0.58), Vector3(0.6, 0.76, 0))
	_box(Vector3(-0.6, 0.72, -0.58), Vector3(0.6, 0.76, 0), PINE)
	_legs(Vector3(-0.58, 0, -0.55), Vector3(0.58, 0.72, -0.03), 0.06, PINE.darkened(0.15))
	_box(Vector3(-0.25, 0.6, -0.57), Vector3(0.25, 0.72, -0.1), PINE.darkened(0.1))
	_book(Vector3(-0.3, 0.76, -0.4), 1)
	_seat_at(Vector3(0, 0, -0.75), 180.0, TEAL)


func _desk_chart() -> void:
	_block(Vector3(-0.68, 0, -0.62), Vector3(0.68, 0.84, 0), OAK.darkened(0.1))
	for i in 6:
		_box(Vector3(-0.64, 0.06 + i * 0.13, -0.635), Vector3(0.64, 0.17 + i * 0.13, -0.62), OAK)
		for x: float in [-0.36, 0.28]:
			_box(Vector3(x, 0.1 + i * 0.13, -0.65), Vector3(x + 0.08, 0.125 + i * 0.13, -0.635), BRASS)
	_box(Vector3(-0.72, 0.84, -0.66), Vector3(0.72, 0.88, 0), DARK_OAK)
	_box(Vector3(-0.5, 0.88, -0.55), Vector3(0.4, 0.886, -0.1), Color(0.76, 0.78, 0.68))
	_box(Vector3(-0.3, 0.886, -0.45), Vector3(0.0, 0.889, -0.25), Color(0.46, 0.62, 0.64), 11, 4)
	_lamp_stand(Vector3(0.55, 0.88, -0.2))


func _desk_bench() -> void:
	_wall(Vector3(-0.7, 0, -0.62), Vector3(0.7, 0.86, 0))
	_box(Vector3(-0.7, 0.8, -0.62), Vector3(0.7, 0.86, 0), OAK)
	_legs(Vector3(-0.68, 0, -0.6), Vector3(0.68, 0.8, -0.03), 0.09, DARK_OAK)
	_box(Vector3(-0.6, 0.2, -0.55), Vector3(0.6, 0.23, -0.05), OAK)
	_box(Vector3(-0.55, 0.86, -0.6), Vector3(-0.35, 1.0, -0.42), IRON)
	_box(Vector3(-0.62, 0.92, -0.66), Vector3(-0.28, 0.98, -0.6), STEEL)
	_drum(Vector3(0.25, 0.86, -0.3), 0.13, 0.2, Color(0.70, 0.72, 0.70), 10, 0.11)
	_drum(Vector3(0.25, 1.06, -0.3), 0.15, 0.09, RUST, 10, 0.08)
	_box(Vector3(-0.65, 1.2, -0.03), Vector3(0.65, 1.8, 0), PINE.darkened(0.1))
	for i in 7:
		_box(Vector3(-0.55 + i * 0.17, 1.7 - 0.2 - 0.05 * (i % 3), -0.05), Vector3(-0.525 + i * 0.17, 1.7, -0.03), STEEL)


# ---- a plant by the window -------------------------------------------------------------------------------------------

func _pot(radius: float, tall: float, colour: Color) -> void:
	_wall(Vector3(-radius, 0, -0.25 - radius), Vector3(radius, tall, -0.25 + radius))
	_drum(Vector3(0, 0, -0.25), radius * 0.75, tall, colour, 14, radius)
	_drum(Vector3(0, tall - 0.03, -0.25), radius * 0.9, 0.032, Color(0.16, 0.11, 0.08), 14)


func _leaf(from: Vector3, to: Vector3, wide: float, colour: Color) -> void:
	var u := Vector2(5, 1)
	var side := (to - from).cross(Vector3.UP).normalized() * wide
	var bend := from.lerp(to, 0.55) + Vector3.UP * from.distance_to(to) * 0.16
	for way: float in [1.0, -1.0]:
		_solid.quad(_xf * from, _xf * (bend + side * way), _xf * to, _xf * (bend - side * way), paint(colour), u, u, u, u)


func _plant_geranium() -> void:
	_pot(0.17, 0.3, Color(0.62, 0.34, 0.22))
	for i in 16:
		var a := i * 2.4
		var r := 0.08 + 0.012 * i
		_drum(Vector3(cos(a) * r, 0.36 + 0.02 * (i % 5), -0.25 + sin(a) * r), 0.05, 0.05, Color(0.24, 0.42, 0.20), 7, 0.03)
		if i % 2:
			_drum(Vector3(cos(a) * r, 0.47 + 0.02 * (i % 4), -0.25 + sin(a) * r), 0.035, 0.045, Color(0.74, 0.14, 0.12), 7, 0.02)


func _plant_palm() -> void:
	_pot(0.2, 0.36, TEAL)
	_drum(Vector3(0, 0.36, -0.25), 0.035, 0.5, Color(0.42, 0.32, 0.20), 7, 0.025)
	for i in 11:
		var a := i * 2.4
		var top := Vector3(0, 0.86, -0.25)
		_leaf(top, top + Vector3(cos(a) * 0.36, 0.42 - 0.05 * i, sin(a) * 0.24), 0.06, Color(0.20, 0.42, 0.20).lightened(0.02 * (i % 4)))


func _plant_lemon() -> void:
	_pot(0.21, 0.38, Color(0.76, 0.72, 0.62))
	_drum(Vector3(0, 0.38, -0.25), 0.03, 0.75, Color(0.36, 0.27, 0.18), 7, 0.02)
	for i in 30:
		var a := i * 2.4
		var y := 1.0 + 0.55 * (i / 30.0)
		var r := 0.26 * sin(PI * (0.15 + 0.8 * i / 30.0))
		_leaf(Vector3(cos(a) * r * 0.3, y, -0.25 + sin(a) * r * 0.3), Vector3(cos(a) * (r + 0.08), y + 0.08, -0.25 + sin(a) * (r * 0.8 + 0.06)), 0.05, Color(0.16, 0.36, 0.16).lightened(0.03 * (i % 4)))
	for at: Vector3 in [Vector3(0.18, 1.12, -0.36), Vector3(-0.2, 1.25, -0.3), Vector3(0.04, 1.36, -0.42)]:
		_drum(at, 0.03, 0.09, Color(0.88, 0.76, 0.16), 9, 0.025)


# ---- by the wall -----------------------------------------------------------------------------------------------------

func _clock_ship() -> void:
	_solid.column(_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.65, 0)), 0.3, 0.3, 0.0, 0.09, 28, paint(BRASS), true, 4.0)
	_round(Vector3(0, 1.65, -0.09), 0.25, CREAM, 0.004)
	for i in 12:
		var a := TAU * i / 12.0
		_box(Vector3(cos(a) * 0.21 - 0.008, 1.65 + sin(a) * 0.21 - 0.008, -0.097), Vector3(cos(a) * 0.21 + 0.008, 1.65 + sin(a) * 0.21 + 0.008, -0.094), IRON)
	_rod(Vector3(0, 1.65, -0.1), Vector3(0.13, 1.78, -0.1), 0.008, RUST, 4)


func _clock_long() -> void:
	_long_clock(Vector3(0, 0, -0.27))


func _clock_stove() -> void:
	var blue := Color(0.22, 0.40, 0.56)
	_block(Vector3(-0.4, 0, -0.42), Vector3(0.4, 1.9, 0), Color(0.82, 0.83, 0.80))
	_box(Vector3(-0.45, 0, -0.47), Vector3(0.45, 0.12, 0), IRON)
	_box(Vector3(-0.44, 1.9, -0.46), Vector3(0.44, 2.0, 0), blue)
	for row in 6:
		for i in 3:
			if row == 1 and i == 1:
				continue
			_box(Vector3(-0.37 + i * 0.25, 0.2 + row * 0.28, -0.425), Vector3(-0.13 + i * 0.25, 0.45 + row * 0.28, -0.42), blue.lightened(0.1 * ((i + row) % 3)), 11, 32)
	_box(Vector3(-0.13, 0.46, -0.44), Vector3(0.13, 0.76, -0.42), IRON)
	_parts.glow.box(_xf, Vector3(-0.09, 0.5, -0.445), Vector3(0.09, 0.58, -0.44), Color(1.0, 0.45, 0.15), 32)
	for i in range(_parts.glow.points.size() - 4, _parts.glow.points.size()):
		_parts.glow.uvs[i] = Vector2(1.6, 1.6)


func _clock_lens() -> void:
	_wall(Vector3(-0.35, 0, -0.62), Vector3(0.35, 1.6, 0))
	_drum(Vector3(0, 0, -0.32), 0.3, 0.55, DARK_OAK, 8, 0.24)
	_drum(Vector3(0, 0.55, -0.32), 0.26, 0.05, BRASS, 20)
	var from := _parts.glow.points.size()
	for i in 7:  # rings of prisms, widest in the middle
		var r := 0.13 + 0.12 * sin(PI * (i + 1) / 8.0)
		_parts.glow.column(Transform3D(_xf.basis, _xf * Vector3(0, 0.62 + i * 0.125, -0.32)), r, r * 0.86, 0.0, 0.1, 18, Color(0.72, 0.92, 0.86), true)
		_drum(Vector3(0, 0.605 + i * 0.125, -0.32), r + 0.012, 0.015, BRASS, 18)
	for i in range(from, _parts.glow.points.size()):
		_parts.glow.uvs[i] = Vector2(0.28, 0.28)
	_drum(Vector3(0, 1.49, -0.32), 0.15, 0.06, BRASS, 18, 0.05)


# ---- pictures, over the sofa -----------------------------------------------------------------------------------------

func _picture_ferry() -> void:
	_framed(0.0, 1.35, 0.95, 0.68, DARK_OAK, func(low: Vector3, wide: float, high: float) -> void:
		_sea_view(low, wide, high, Color(0.78, 0.76, 0.62), Color(0.28, 0.46, 0.50))
		_patch(low + Vector3(0.22, high * 0.36, 0), 0.42, 0.07, Color(0.14, 0.18, 0.22), 0.004)
		_patch(low + Vector3(0.28, high * 0.36 + 0.07, 0), 0.3, 0.06, WHITE, 0.004)
		_patch(low + Vector3(0.4, high * 0.36 + 0.13, 0), 0.06, 0.09, RUST, 0.004))


func _picture_peak() -> void:
	for i in 3:
		_framed(-0.72 + i * 0.72, 1.35, 0.6, 0.72, IRON, func(low: Vector3, wide: float, high: float) -> void:
			_sea_view(low, wide, high, [Color(0.86, 0.72, 0.60), Color(0.56, 0.72, 0.80), Color(0.52, 0.22, 0.20)][i], [Color(0.40, 0.50, 0.52), Color(0.22, 0.44, 0.52), Color(0.16, 0.14, 0.24)][i])
			_peak(low + Vector3(0.05, high * 0.36, 0), wide - 0.1, high * 0.4, [Color(0.34, 0.32, 0.36), Color(0.26, 0.34, 0.26), Color(0.12, 0.10, 0.14)][i]))


func _picture_net() -> void:
	for i in 9:
		_rod(Vector3(-0.95 + i * 0.24, 2.1 - 0.06 * absf(i - 4.0), -0.02), Vector3(-0.8 + i * 0.2, 1.3 + 0.05 * absf(i - 4.0), -0.03), 0.005, Color(0.62, 0.54, 0.40), 3)
		_rod(Vector3(-0.71 + i * 0.18, 2.1 - 0.05 * absf(i - 4.0), -0.02), Vector3(-0.95 + i * 0.22, 1.3 + 0.04 * absf(i - 4.0), -0.03), 0.005, Color(0.62, 0.54, 0.40), 3)
	for i in 6:
		_drum(Vector3(-0.75 + i * 0.3, 1.36 + 0.17 * (i * 3 % 4), -0.09), 0.04, 0.12, [Color(0.22, 0.48, 0.36), Color(0.26, 0.50, 0.54), MUSTARD][i % 3], 10, 0.05)


func _picture_lamplight() -> void:
	_framed(0.0, 1.2, 1.0, 1.15, BRASS, func(low: Vector3, wide: float, high: float) -> void:
		_patch(low, wide, high, Color(0.12, 0.10, 0.17), 0.0)
		_patch(low + Vector3(0.08, high * 0.86, 0), wide - 0.16, high * 0.09, Color(0.92, 0.66, 0.30), 0.003)
		for i in 4:
			var at := low + Vector3(0.08 + (i % 2) * (wide * 0.5 - 0.04), high * (0.50 - 0.34 * (i / 2)), 0)
			var one := wide * 0.5 - 0.12
			_patch(at, one, high * 0.3, [Color(0.16, 0.24, 0.34), Color(0.78, 0.62, 0.34), Color(0.20, 0.22, 0.24), Color(0.24, 0.46, 0.46)][i], 0.003)
			_patch(at + Vector3(one * [0.42, 0.3, 0.32, 0.45][i], high * 0.05, 0), one * [0.16, 0.4, 0.36, 0.3][i], high * [0.2, 0.18, 0.21, 0.16][i], [CREAM, WHITE, Color(0.05, 0.05, 0.06), CREAM][i], 0.005)
			_patch(low + Vector3(0.1 + i * (wide - 0.2) * 0.25, high * 0.03, 0), wide * 0.17, high * 0.07, [CREAM, RUST][i % 2], 0.004))


func _picture_town() -> void:
	_framed(0.0, 1.25, 1.6, 0.95, DARK_OAK, func(low: Vector3, wide: float, high: float) -> void:
		_patch(low, wide, high, Color(0.84, 0.78, 0.62), 0.0)
		for row in 2:
			var x := 0.08
			for i in 8:
				var one := 0.12 + 0.045 * ((i * 3 + row) % 3)
				var tall := high * (0.18 + 0.05 * ((i * 5 + row * 2) % 4))
				var at := low + Vector3(x, high * (0.52 - row * 0.40), 0)
				_patch(at, one, tall, [Color(0.52, 0.40, 0.28), Color(0.40, 0.44, 0.42), Color(0.60, 0.34, 0.22), Color(0.66, 0.56, 0.38)][(i + row) % 4], 0.003)
				_patch(at + Vector3(one * 0.36, 0, 0), one * 0.28, tall * 0.42, Color(0.24, 0.18, 0.13), 0.005)
				_patch(at + Vector3(-0.01, tall, 0), one + 0.02, 0.025, Color(0.30, 0.22, 0.17), 0.004)
				x += one + 0.035
			_patch(low + Vector3(0.06, high * (0.50 - row * 0.40), 0), wide - 0.12, 0.012, Color(0.34, 0.26, 0.18), 0.004))


func _picture_storm() -> void:
	_framed(0.0, 1.25, 1.7, 1.0, BRASS, func(low: Vector3, wide: float, high: float) -> void:
		_sea_view(low, wide, high, Color(0.34, 0.38, 0.42), Color(0.12, 0.24, 0.28))
		_patch(low + Vector3(0.5, high * 0.72, 0), 0.7, 0.12, Color(0.78, 0.68, 0.46), 0.002)
		for i in 9:
			_patch(low + Vector3(0.02 + i * 0.175, high * (0.1 + 0.09 * (i * 5 % 4)), 0), 0.16, 0.025, Color(0.74, 0.80, 0.78), 0.003)
		_peak(low + Vector3(1.1, high * 0.36, 0), 0.4, high * 0.26, Color(0.08, 0.09, 0.10))
		_patch(low + Vector3(0.55, high * 0.38, 0), 0.26, 0.06, Color(0.44, 0.16, 0.10), 0.005)
		_patch(low + Vector3(0.67, high * 0.38 + 0.06, 0), 0.015, 0.2, DARK_OAK, 0.005)
		_patch(low + Vector3(0.69, high * 0.38 + 0.1, 0), 0.1, 0.12, CREAM, 0.005))
