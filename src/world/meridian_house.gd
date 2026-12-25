class_name MeridianHouse
extends MerceryKit
## The tallest tower on either island: its lobby at street level and the terrace on its roof. The floors between are drawn by
## Tower, the lift that joins them moves in Lift. Site space throughout: the terrace is DECK metres above the lobby, straight up.

const PLACE := &"meridian_house"
const DECK := Tower.DECK
const FLOOR := 0.05  # of the lobby, over the pavement; the terrace lies as much above the roof
const WIDE := 14.7  # half the lobby
const FRONT := 4.7
const CORE := 24.0  # the wall with the lift doors, down here and up there
const TALL := 7.2
const CAB := AABB(Vector3(-1.2, 0.0, 24.35), Vector3(2.4, 2.6, 2.3))
const DOOR := 1.0  # half the width of the lift's doors
const HEAD := 2.3
const FIRMS := ["35-36   HARROW STRAIT CAPITAL", "31-34   MERROW & DAUGHTERS, SHIPBROKERS", "27-30   THE SKELMAR UNDERWRITING ROOM", "23-26   OSTLER VANCE, SOLICITORS",
	"19-22   NORTHING SURVEY AND CHART", "15-18   PELL ARDEN ARCHITECTS", "11-14   COPPERGATE PAYMENTS", "7-10   LANTERN & TILL, AUDITORS", "3-6   TIDEWAY FREIGHT", "2   MEETING ROOMS"]


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {PLACE: SiteKit.describe(site, Vector3(-WIDE, FLOOR, FRONT), Vector3(WIDE, TALL, CAB.end.z + 0.2), Vector3(0, FLOOR, FRONT), Vector3(8.0, FLOOR, 13.2), 180.0,
			Vector3(8.0, FLOOR, 15.6), 0.0)}


func draw() -> void:
	_forecourt()
	_outside()
	into_room()
	_lobby()
	_cab(0.0)
	leave_room(PLACE, Vector3(-WIDE, FLOOR, FRONT), Vector3(WIDE, TALL, CAB.end.z + 0.2))
	_deck()
	_pavilion()
	_cab(DECK)
	_garden()
	_cafe()
	_people()


# --- The street --------------------------------------------------------------------------------------------------

func _forecourt() -> void:
	var w := kit.site.width * 0.5
	kit.paving(-w, 0.0, w, FRONT - 0.2, Color(0.70, 0.68, 0.63))
	kit.paving(-w, FRONT - 0.2, -WIDE - 0.3, 40.0, Color(0.66, 0.65, 0.62))
	kit.paving(WIDE + 0.3, FRONT - 0.2, w, 40.0, Color(0.66, 0.65, 0.62))
	kit.paving(-WIDE - 0.3, 36.0, WIDE + 0.3, 40.0, Color(0.6, 0.6, 0.58))
	for i in 9:  # joints of dark stone
		var x := lerpf(-w + 2.5, w - 2.5, i / 8.0)
		if absf(x) > 1.0:
			kit.stripe(x - 0.06, 0.05, x + 0.06, FRONT - 0.25, SLATE, 0.05)
	kit.stripe(-0.14, 0.0, 0.14, FRONT, Color(0.86, 0.64, 0.28), 0.052)  # the meridian, which starts across the road
	for x: float in [-3.4, -1.7, 1.7, 3.4]:
		kit.prop(&"bollard", Vector3(x, 0.04, 0.7))
	for side: float in [-1.0, 1.0]:
		bed(minf(side * 6.0, side * 13.6), 2.2, maxf(side * 6.0, side * 13.6), 3.3, 0.0, 0.5)
		kit.prop(&"bench", Vector3(side * 9.8, 0.04, 1.5), 0.0)
		kit.prop(&"planter", Vector3(side * 20.6, 0.04, 1.2))


## Walls of glass between pillars, the way in, and the canopy over it.
func _outside() -> void:
	var z := FRONT - 0.2
	kit.wall(Vector3(-WIDE - 0.3, -1.0, z), Vector3(WIDE + 0.3, FLOOR, 36.0), &"stone")
	kit.box(Vector3(-WIDE - 0.3, -1.0, z), Vector3(WIDE + 0.3, FLOOR - 0.012, 36.0), STONE.darkened(0.3), 11, 63 - 8)
	# Head and frame of the glass hall.
	for part: Array in [[Vector3(-WIDE - 0.3, TALL - 0.1, z - 0.1), Vector3(WIDE + 0.3, 7.6, z + 0.3)], [Vector3(-WIDE - 0.3, TALL - 0.1, z + 0.3), Vector3(-WIDE, 7.6, 36.0)],
			[Vector3(WIDE, TALL - 0.1, z + 0.3), Vector3(WIDE + 0.3, 7.6, 36.0)]]:
		kit.box(part[0], part[1], BRONZE)
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDE + 0.05)
		for i in 4:
			var from := Vector3(side * (2.0 + i * 3.21), FLOOR, z + 0.05)
			var to := Vector3(side * (2.0 + (i + 1) * 3.21), FLOOR, z + 0.05)
			screen(from if side < 0.0 else to, to if side < 0.0 else from, TALL - 0.15)
			_rod(from + Vector3.UP * 3.0, to + Vector3.UP * 3.0, 0.03, BRONZE, 4)
		for i in 5:
			var a := Vector3(x, FLOOR, z + 0.05 + i * 3.85)
			var b := Vector3(x, FLOOR, z + 0.05 + (i + 1) * 3.85)
			screen(a, b, TALL - 0.15)
			_rod(a + Vector3.UP * 3.0, b + Vector3.UP * 3.0, 0.03, BRONZE, 4)
		# The core behind the hall.
		kit.block(Vector3(minf(side * 1.45, x), 0.0, CORE + 0.3), Vector3(maxf(side * 1.45, x), TALL + 0.8, 36.0), BASALT, 16)
		# Leaves of the door, standing open against the glass.
		screen(Vector3(side * 1.95, FLOOR, z - 0.95), Vector3(side * 1.95, FLOOR, z), 2.7)
	kit.box(Vector3(-1.45, 0.0, CAB.end.z + 0.25), Vector3(1.45, TALL + 0.8, 36.0), BASALT, 16)
	kit.box(Vector3(-WIDE, TALL + 0.75, z), Vector3(WIDE, TALL + 0.8, 36.0), SLATE)
	screen(Vector3(-2.0, 2.95, z + 0.05), Vector3(2.0, 2.95, z + 0.05), TALL - 3.0, BRONZE, 2)
	kit.box(Vector3(-2.05, 2.75, z - 0.1), Vector3(2.05, 2.97, z + 0.3), BRONZE)
	kit.block(Vector3(-5.2, 3.0, 0.5), Vector3(5.2, 3.22, z + 0.1), BRONZE, 11, &"metal")
	kit.box(Vector3(-5.35, 3.22, 0.35), Vector3(5.35, 3.34, z + 0.1), STONE)
	for i in 5:
		kit.light(Vector3(-4.2 + i * 2.1 - 0.5, 2.97, 1.4), Vector3(-4.2 + i * 2.1 + 0.5, 3.0, 1.55), WARM, 0.6, 5.0)
	for x: float in [-4.8, 4.8]:
		kit.column(Vector3(x, 0, 0.85), 0.11, 0.11, 3.0, BRONZE, 10)
	kit.words("MERIDIAN HOUSE", Vector3(0, 3.78, 0.42), 0.72, Color(0.95, 0.74, 0.36), 1.4, 0.0, &"title")
	kit.box(Vector3(-4.6, 3.34, 0.46), Vector3(4.6, 3.44, 0.56), BRONZE)
	# Hours of the lobby beside the door.
	kit.block(Vector3(2.5, 0.0, 3.0), Vector3(3.5, 1.75, 3.14), SLATE, 11, &"metal")
	kit.words("ROOF TERRACE", Vector3(3.0, 1.5, 2.98), 0.12, Color(0.95, 0.9, 0.8), 0.6)
	kit.words("Lift at the end of the hall\nLobby attended 7 to 22\nCoffee, telescopes, wind", Vector3(3.0, 1.08, 2.98), 0.075, Color(0.88, 0.86, 0.8), 0.4)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(0, -3.2, 3.9)))


# --- The lobby ---------------------------------------------------------------------------------------------------

func _lobby() -> void:
	var y := FLOOR
	tiles(-WIDE, FRONT - 0.2, WIDE, CORE, y, 1.4, Color(0.62, 0.59, 0.53), Color(0.54, 0.52, 0.47))
	_box(Vector3(-0.14, y, FRONT - 0.2), Vector3(0.14, y + 0.006, CORE + 0.3), Color(0.86, 0.64, 0.28), 11, 4)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 1.6 - 0.05, y, FRONT + 2.0), Vector3(side * 1.6 + 0.05, y + 0.005, CORE), SLATE, 11, 4)
	_box(Vector3(-1.9, y, FRONT + 0.1), Vector3(1.9, y + 0.008, FRONT + 1.8), Color(0.12, 0.13, 0.14), 11, 4)
	# Ceiling: dark, with a grid of ribs and rows of light.
	_box(Vector3(-WIDE, TALL, FRONT), Vector3(WIDE, TALL + 0.05, CORE + 0.3), Color(0.30, 0.25, 0.19), 11, 8)
	for i in 9:
		var x := lerpf(-WIDE, WIDE, i / 8.0)
		_box(Vector3(x - 0.09, TALL - 0.35, FRONT), Vector3(x + 0.09, TALL, CORE), Color(0.44, 0.33, 0.21))
	for i in 6:
		var z := FRONT + 1.6 + i * 3.4
		_box(Vector3(-WIDE, TALL - 0.2, z - 0.06), Vector3(WIDE, TALL, z + 0.06), Color(0.36, 0.27, 0.18))
	for x: float in [-9.2, 0.0, 9.2]:
		for z: float in [9.0, 17.5]:
			strip(Vector3(x - 1.4, TALL - 0.06, z - 0.12), Vector3(x + 1.4, TALL - 0.03, z + 0.12), 2.4)
			_lamps.append(Vector3(x, TALL - 0.1, z))
	# The wall of the lifts: slabs of dark stone, five pairs of doors, bronze between them.
	for part: Array in [[-WIDE, -DOOR, 0.0], [DOOR, WIDE, 0.0], [-DOOR, DOOR, HEAD]]:
		_block(Vector3(part[0], part[2], CORE), Vector3(part[1], TALL, CORE + 0.3), STONE)
	for i in 12:
		var x := -WIDE + 0.9 + i * 2.53
		if absf(x) > 1.4:
			_box(Vector3(x - 0.03, 2.9, CORE - 0.03), Vector3(x + 0.03, TALL, CORE), BRONZE)
	_box(Vector3(-WIDE, 2.72, CORE - 0.06), Vector3(WIDE, 2.82, CORE), BRONZE)
	strip(Vector3(-WIDE, 2.82, CORE - 0.05), Vector3(WIDE, 2.85, CORE - 0.02), 2.0)
	for x: float in [-8.4, -4.2, 0.0, 4.2, 8.4]:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(x + side * 1.1 - 0.1, y, CORE - 0.07), Vector3(x + side * 1.1 + 0.1, 2.5, CORE), BRONZE)
		_box(Vector3(x - 1.2, HEAD, CORE - 0.07), Vector3(x + 1.2, 2.5, CORE), BRONZE)
		if x != 0.0:
			_box(Vector3(x - 1.0, y, CORE - 0.02), Vector3(x - 0.01, HEAD, CORE), Color(0.62, 0.50, 0.32))
			_box(Vector3(x + 0.01, y, CORE - 0.02), Vector3(x + 1.0, HEAD, CORE), Color(0.62, 0.50, 0.32))
			_words(["2 - 12", "13 - 24", "", "25 - 36", "GOODS"][roundi(x / 4.2) + 2], Vector3(x, 2.62, CORE - 0.08), 0.13, Color(0.30, 0.20, 0.10))
	_words("ROOF TERRACE", Vector3(0, 2.62, CORE - 0.08), 0.13, Color(0.30, 0.20, 0.10))
	# A disc for the sun at noon, high on the wall above the lift that goes to the roof.
	_turned(Vector3(0, 5.0, CORE - 0.04), 0.0, func() -> void:
		_drum_flat(Vector3.ZERO, 1.35, BRONZE)
		_drum_flat(Vector3(0, 0, -0.03), 1.15, Color(0.88, 0.66, 0.30))
		for i in 24:
			var a := TAU * i / 24.0
			var far := 1.95 if i % 2 else 1.7
			_rod(Vector3(cos(a) * 1.42, sin(a) * 1.42, -0.02), Vector3(cos(a) * far, sin(a) * far, -0.02), 0.022, BRONZE, 4))
	_desk()
	_directory()
	_seats()
	_gates()
	_mobile()
	for at: Vector3 in [Vector3(-13.6, y, 6.0), Vector3(13.6, y, 6.0), Vector3(-13.6, y, 22.8), Vector3(13.6, y, 22.8), Vector3(-2.9, y, 5.6), Vector3(2.9, y, 5.6)]:
		_plant(at)


func _words(text: String, at: Vector3, high: float, colour := Color(0.96, 0.84, 0.58), degrees := 0.0, face := &"strong") -> void:
	if text != "":
		kit.words(text, at, high, colour, 0.3, degrees, face)


func _desk() -> void:
	var y := FLOOR
	_block(Vector3(5.2, y, 14.0), Vector3(10.8, 1.12, 14.4), SLATE)
	_box(Vector3(5.1, 1.12, 13.92), Vector3(10.9, 1.18, 14.5), Color(0.62, 0.44, 0.26))
	strip(Vector3(5.25, 0.1, 13.98), Vector3(10.75, 0.14, 13.995), 2.2)
	_box(Vector3(5.2, 0.72, 14.4), Vector3(10.8, 0.76, 15.0), OAK)
	for x: float in [5.2, 10.6]:
		_block(Vector3(x, y, 14.4), Vector3(x + 0.2, 1.12, 16.0), SLATE)
	for x: float in [6.6, 9.4]:
		_screen(Vector3(x, 0.76, 14.75), 0.0)
	_box(Vector3(7.6, 1.18, 14.05), Vector3(8.4, 1.36, 14.1), BRONZE)
	_words("RECEPTION", Vector3(8.0, 1.27, 14.04), 0.09)
	_lamp_stand(Vector3(5.6, 1.18, 14.2))
	_lamp_stand(Vector3(10.4, 1.18, 14.2))
	# A wall of slats behind it.
	for i in 23:
		_box(Vector3(5.0 + i * 0.26, y, 18.3), Vector3(5.12 + i * 0.26, 4.2, 18.4), Color(0.50, 0.36, 0.22))
	_block(Vector3(4.9, y, 18.4), Vector3(11.1, 4.2, 18.5), SLATE)


func _directory() -> void:
	var y := FLOOR
	_block(Vector3(-4.6, y, 20.0), Vector3(-2.2, 2.75, 20.18), SLATE)
	_box(Vector3(-4.66, 2.75, 19.96), Vector3(-2.14, 2.82, 20.22), BRONZE)
	strip(Vector3(-4.5, 2.70, 19.96), Vector3(-2.3, 2.735, 19.985), 1.6)
	_words("MERIDIAN HOUSE", Vector3(-3.4, 2.5, 19.98), 0.15, Color(0.96, 0.84, 0.58), 0.0, &"title")
	_words("ROOF   TERRACE, COFFEE", Vector3(-3.4, 2.24, 19.98), 0.085)
	_words("\n".join(FIRMS), Vector3(-3.4, 1.38, 19.98), 0.062, Color(0.92, 0.91, 0.88))


func _seats() -> void:
	var y := FLOOR
	_box(Vector3(-12.6, y, 9.4), Vector3(-5.0, y + 0.012, 16.2), Color(0.26, 0.36, 0.36), 11, 63 - 8)
	_box(Vector3(-12.3, y + 0.012, 9.7), Vector3(-5.3, y + 0.016, 15.9), Color(0.58, 0.54, 0.46), 11, 4)
	for row: Array in [[Vector3(-10.4, y, 10.4), 180.0], [Vector3(-10.4, y, 13.0), 0.0], [Vector3(-6.8, y, 10.4), 180.0], [Vector3(-6.8, y, 13.0), 0.0]]:
		sofa(row[0], row[1], 3, [Color(0.60, 0.34, 0.20), GREEN][int(row[0].x > -8.0)])
	low_table(Vector3(-10.4, y, 11.7), 0.5)
	low_table(Vector3(-6.8, y, 11.7), 0.5)
	sofa(Vector3(-8.6, y, 15.4), 0.0, 4, SLATE.lightened(0.1))


## Gates of glass before the lifts the firms use. The way to the roof is open to everybody.
func _gates() -> void:
	for side: float in [-1.0, 1.0]:
		for i in 5:
			var x := side * (2.6 + i * 1.25)
			if side < 0.0:
				x -= 2.4  # clear of the directory
			_block(Vector3(x - 0.1, FLOOR, 21.2), Vector3(x + 0.1, 1.0, 22.5), STEEL)
			_box(Vector3(x - 0.11, 1.0, 21.18), Vector3(x + 0.11, 1.03, 22.52), IRON)
			_parts.light(_xf, Vector3(x - 0.05, 1.03, 21.3), Vector3(x + 0.05, 1.035, 21.42), Color(0.3, 1.0, 0.5), 1.2, 1.6)
			if i < 4:
				screen(Vector3(x + 0.1, 0.25, 21.85), Vector3(x + 1.15, 0.25, 21.85), 0.7, STEEL)


## Rings of bronze that hang in the hall and turn with the light.
func _mobile() -> void:
	var middle := Vector3(0, 4.9, 13.0)
	for i in 5:
		var r := 0.8 + i * 0.42
		var tilt := Basis(Vector3(1, 0, 0.35 * i).normalized(), 0.35 + 0.28 * i)
		for k in 20:
			var a := TAU * k / 20.0
			var b := TAU * (k + 1) / 20.0
			_rod(middle + tilt * (Vector3(cos(a), 0, sin(a)) * r), middle + tilt * (Vector3(cos(b), 0, sin(b)) * r), 0.035, Color(0.78, 0.58, 0.28), 5)
	for a: float in [0.4, 2.5, 4.6]:
		_rod(middle + Vector3(cos(a), 0, sin(a)) * 1.2, Vector3(cos(a) * 0.6, TALL, 13.0 + sin(a) * 0.6), 0.008, IRON, 3)
	strip(middle - Vector3.ONE * 0.2, middle + Vector3.ONE * 0.2, 2.6)


## The inside of the lift, the same at both ends of its way, so that nobody sees the jump.
func _cab(up: float) -> void:
	var low := CAB.position + Vector3(0, up + FLOOR, 0)
	var high := CAB.end + Vector3(0, up, 0)
	_box(Vector3(low.x, low.y - 0.04, CORE), Vector3(high.x, low.y, high.z), SLATE, 11, 63 - 8)
	_box(Vector3(low.x, high.y, CORE), Vector3(high.x, high.y + 0.05, high.z), CREAM, 11, 63)
	strip(Vector3(-0.8, high.y - 0.03, low.z + 0.3), Vector3(0.8, high.y - 0.01, high.z - 0.3), 1.8)
	var wood := Color(0.48, 0.31, 0.18)
	for side: float in [-1.0, 1.0]:
		var x := side * 1.2
		_box(Vector3(minf(x, x + side * 0.06), low.y, CORE + 0.05), Vector3(maxf(x, x + side * 0.06), high.y, high.z), wood)
		_wall(Vector3(minf(x, x + side * 0.25), low.y, CORE), Vector3(maxf(x, x + side * 0.25), high.y, high.z + 0.2))
		_rod(Vector3(x - side * 0.06, low.y + 0.95, low.z + 0.2), Vector3(x - side * 0.06, low.y + 0.95, high.z - 0.1), 0.02, BRASS, 6)
		_box(Vector3(minf(x, x - side * 0.01), low.y + 0.02, low.z), Vector3(maxf(x, x - side * 0.01), low.y + 0.14, high.z), BRONZE)
		for piece: Array in [[CORE + 0.0, CORE + 0.08], [CORE + 0.16, low.z]]:  # the leaves slide between
			_box(Vector3(minf(side * 0.985, side * 1.26), low.y, piece[0]), Vector3(maxf(side * 0.985, side * 1.26), low.y + HEAD, piece[1]), BRONZE)
	_box(Vector3(-1.26, low.y + HEAD - 0.05, CORE + 0.04), Vector3(1.26, high.y, low.z), BRONZE)
	_box(Vector3(low.x, low.y, high.z), Vector3(high.x, high.y, high.z + 0.06), wood)
	_box(Vector3(-0.9, low.y + 1.0, high.z - 0.012), Vector3(0.9, low.y + 2.2, high.z), Color(0.74, 0.78, 0.78))
	_rod(Vector3(-1.1, low.y + 0.95, high.z - 0.07), Vector3(1.1, low.y + 0.95, high.z - 0.07), 0.02, BRASS, 6)
	_wall(Vector3(low.x, low.y, high.z), Vector3(high.x, high.y, high.z + 0.2))
	_wall(Vector3(low.x, high.y, CORE), Vector3(high.x, high.y + 0.2, high.z))
	# Buttons, of which only two still have a number one can read.
	_box(Vector3(1.17, low.y + 0.9, low.z + 0.25), Vector3(1.2, low.y + 1.5, low.z + 0.55), STEEL)
	for i in 2:
		_parts.light(_xf, Vector3(1.16, low.y + 1.05 + i * 0.22, low.z + 0.35), Vector3(1.172, low.y + 1.13 + i * 0.22, low.z + 0.43), WARM, 2.0, 2.0)


# --- The terrace -------------------------------------------------------------------------------------------------

## The outline of the roof, pulled in by some metres. Anticlockwise from above.
static func edge(inset: float) -> PackedVector2Array:
	return Tower.octagon(-19.0 + inset, 19.0 - inset, 5.0 + inset, 36.0 - inset, 7.0 - inset * 0.586)


func _deck() -> void:
	var y := DECK + FLOOR
	var ring := edge(0.35)
	var u := Vector2(20, 1)
	for i in range(1, ring.size() - 1, 2):
		var four: Array[Vector3] = []
		for k: int in [0, i, i + 1, mini(i + 2, ring.size() - 1)]:
			four.append(_xf * Vector3(ring[k].x, y - 0.01, ring[k].y))
		_solid.quad(four[0], four[1], four[2], four[3], paint(Color(0.72, 0.69, 0.63)), u, u, u, u)
	kit.wall(Vector3(-18.6, DECK - 0.4, 12.0), Vector3(18.6, y, 29.0), &"stone")
	kit.wall(Vector3(-12.0, DECK - 0.4, 5.3), Vector3(12.0, y, 35.7), &"stone")
	for side: float in [-1.0, 1.0]:  # the corners, near enough
		kit.wall(Vector3(minf(side * 12.0, side * 15.2), DECK - 0.4, 8.6), Vector3(maxf(side * 12.0, side * 15.2), y, 32.4), &"stone")
	# Boards laid along the building, in fields between bands of stone.
	for field: Array in [[-11.6, 6.6, 11.6, 14.6], [-11.6, 15.0, 11.6, 23.2], [-17.6, 13.0, -12.0, 28.0], [12.0, 13.0, 17.6, 28.0]]:
		var x: float = field[0]
		while x < field[2] - 0.05:
			var tone := Color(0.60, 0.46, 0.32) * _random.randf_range(0.86, 1.1)
			kit.box(Vector3(x, y - 0.01, field[1]), Vector3(minf(x + 0.28, field[2]), y + 0.012, field[3]), tone, 11, 63 - 8)
			x += 0.3
	kit.box(Vector3(-0.12, y, 5.4), Vector3(0.12, y + 0.018, CORE), Color(0.86, 0.64, 0.28), 11, 4)
	# A railing of glass all round, 1.2 m high.
	var rail := edge(0.55)
	for i in rail.size():
		var a := Vector3(rail[i].x, y, rail[i].y)
		var b := Vector3(rail[(i + 1) % rail.size()].x, y, rail[(i + 1) % rail.size()].y)
		screen(b, a, 1.2, STEEL, maxi(roundi(a.distance_to(b) / 2.4), 1))
		_rod(a + Vector3.UP * 1.2, b + Vector3.UP * 1.2, 0.045, Color(0.60, 0.44, 0.28), 6)
		var out := edge(0.0)[i]
		_wall(Vector3(out.x - 0.6, y, out.y - 0.6), Vector3(out.x + 0.6, y + 4.4, out.y + 0.6))


## The lift house: the doors one comes out of, and words over them.
func _pavilion() -> void:
	var y := DECK
	for part: Array in [[-7.0, -DOOR, 0.0], [DOOR, 7.0, 0.0], [-DOOR, DOOR, HEAD + FLOOR]]:
		_box(Vector3(part[0], y + part[2], CORE), Vector3(part[1], y + 4.4, CORE + 0.3), STONE)
	for part: Array in [[Vector3(-7.0, y, CORE), Vector3(-1.45, y + 4.4, 33.0)], [Vector3(1.45, y, CORE), Vector3(7.0, y + 4.4, 33.0)], [Vector3(-1.45, y, CAB.end.z + 0.2), Vector3(1.45, y + 4.4, 33.0)],
			[Vector3(-1.45, y + HEAD + FLOOR, CORE), Vector3(1.45, y + 4.4, CORE + 0.3)]]:
		_wall(part[0], part[1])
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(minf(side * DOOR, side * 1.45), y, CORE), Vector3(maxf(side * DOOR, side * 1.45), y + 2.6, CORE + 0.3))
		_box(Vector3(side * 1.12 - 0.12, y + FLOOR, CORE - 0.08), Vector3(side * 1.12 + 0.12, y + 2.6, CORE), BRONZE)
	_box(Vector3(-1.24, y + HEAD + FLOOR, CORE - 0.08), Vector3(1.24, y + 2.6, CORE), BRONZE)
	kit.words("LIFT TO THE STREET", Vector3(0, y + 2.9, CORE - 0.03), 0.2, Color(0.35, 0.25, 0.14), 0.0)
	kit.block(Vector3(-7.4, y + 3.2, CORE - 2.6), Vector3(7.4, y + 3.36, CORE), Color(0.44, 0.33, 0.21))
	for x: float in [-7.0, 7.0]:
		kit.column(Vector3(x, y, CORE - 2.4), 0.07, 0.07, 3.2, BRONZE, 8)
	for x: float in [-4.6, 0.0, 4.6]:
		kit.light(Vector3(x - 0.7, y + 3.17, CORE - 1.4), Vector3(x + 0.7, y + 3.2, CORE - 1.2), WARM, 0.5, 4.0)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(0, y - 3.0, CORE + 0.2)))


func _garden() -> void:
	var y := DECK + FLOOR
	# Beds along the way from the lift to the south rail, with seats let into them.
	for side: float in [-1.0, 1.0]:
		bed(minf(side * 3.4, side * 9.4), 15.2, maxf(side * 3.4, side * 9.4), 16.6, y, 0.5, &"shrub", 1.1)
		_bench(Vector3(side * 6.4, y, 14.5), 0.0, 4.4)
		bed(minf(side * 8.0, side * 11.4), 33.0, maxf(side * 8.0, side * 11.4), 34.6, y, 0.6, &"shrub", 1.0)
		kit.prop(&"fig", Vector3(side * 13.6, y + 0.38, 12.6), side * 40.0, 0.5)
		bed(minf(side * 12.6, side * 14.6), 11.6, maxf(side * 12.6, side * 14.6), 13.6, y, 0.5, &"tuft", 0.7)
		_bench(Vector3(side * 13.6, y, 10.9), 0.0, 1.8)
		_bench(Vector3(side * 15.6, y, 18.0), side * 90.0, 3.0)
		_bench(Vector3(side * 15.6, y, 23.4), side * 90.0, 3.0)
		bed(minf(side * 14.4, side * 15.2), 16.2, maxf(side * 14.4, side * 15.2), 25.2, y, 0.55, &"shrub", 1.0)
	# Telescopes at the rail on all four sides, and plates that say what one looks at. Seen from here the south is ahead of the lift.
	for look: Array in [[Vector3(-4.0, y, 6.2), 0.0], [Vector3(4.0, y, 6.2), 0.0], [Vector3(17.7, y, 15.6), -90.0], [Vector3(17.7, y, 21.0), -90.0], [Vector3(-17.7, y, 18.0), 90.0], [Vector3(0.0, y, 34.8), 180.0]]:
		_telescope(look[0], look[1])
	for plate: Array in [["MERCERY CROSS\nSOUTHSIDE   SALTMARSH", Vector3(-6.6, y + 1.0, 5.66), 180.0], ["THE CUT   LANDFALL\nTHE GREAT BRIDGE   PORT MAREN", Vector3(18.34, y + 1.0, 18.3), 90.0],
			["HOLLIN GREEN   LONG ACRE", Vector3(-18.34, y + 1.0, 21.0), -90.0], ["COURT HILL   THE GLASSBACK", Vector3(0.0, y + 1.0, 35.34), 0.0]]:
		_turned(plate[1], plate[2], func() -> void:
			_box(Vector3(-0.95, -0.15, -0.03), Vector3(0.95, 0.15, 0.02), SLATE)
			_parts.words.append([plate[0], _xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.04)), 0.07, Color(0.98, 0.93, 0.82), 0.4, &"strong"]))
	# Low lights along the edge.
	var inner := edge(1.0)
	for i in inner.size():
		for t: float in [0.2, 0.5, 0.8]:
			var at := inner[i].lerp(inner[(i + 1) % inner.size()], t)
			kit.box(Vector3(at.x - 0.05, y, at.y - 0.05), Vector3(at.x + 0.05, y + 0.32, at.y + 0.05), SLATE)
			kit.light(Vector3(at.x - 0.055, y + 0.22, at.y - 0.055), Vector3(at.x + 0.055, y + 0.29, at.y + 0.055), WARM, 0.3, 4.5)
	for x: float in [-13.4, 13.4]:
		_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(x, DECK - 1.6, 14.0)))


## A bench of slats without a back, along x before turning.
func _bench(at: Vector3, degrees: float, long: float) -> void:
	_turned(at, degrees, func() -> void:
		for i in 4:
			_box(Vector3(-long * 0.5, 0.41, -0.24 + i * 0.125), Vector3(long * 0.5, 0.45, -0.14 + i * 0.125), Color(0.55, 0.41, 0.27))
		for x: float in [-long * 0.5 + 0.2, long * 0.5 - 0.2]:
			_box(Vector3(x - 0.04, 0, -0.2), Vector3(x + 0.04, 0.41, 0.2), SLATE)
		_wall(Vector3(-long * 0.5, 0, -0.24), Vector3(long * 0.5, 0.45, 0.24)))


## It points towards -z before turning.
func _telescope(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_drum(Vector3.ZERO, 0.24, 0.05, SLATE, 14)
		_drum(Vector3.ZERO, 0.075, 1.18, TEAL, 10, 0.055)
		_box(Vector3(-0.1, 1.16, -0.1), Vector3(0.1, 1.24, 0.1), SLATE)
		_rod(Vector3(0, 1.40, 0.3), Vector3(0, 1.34, -0.42), 0.095, Color(0.24, 0.42, 0.42), 12)
		_rod(Vector3(0, 1.342, -0.40), Vector3(0, 1.336, -0.48), 0.115, BRASS, 12)
		_rod(Vector3(0, 1.41, 0.42), Vector3(0, 1.40, 0.3), 0.06, BRASS, 10)
		_box(Vector3(-0.13, 1.22, -0.05), Vector3(0.13, 1.40, 0.07), Color(0.24, 0.42, 0.42))
		for side: float in [-1.0, 1.0]:
			_rod(Vector3(side * 0.12, 1.3, 0.05), Vector3(side * 0.3, 1.22, 0.3), 0.018, STEEL, 5)
		_wall(Vector3(-0.15, 0, -0.15), Vector3(0.15, 1.45, 0.15)))


## The Noon Bar: a counter against the west wall of the lift house, with tables before it.
func _cafe() -> void:
	var y := DECK + FLOOR
	var x := 7.0
	kit.block(Vector3(x + 2.4, y, 24.6), Vector3(x + 2.95, y + 1.05, 30.0), Color(0.20, 0.36, 0.35))
	kit.box(Vector3(x + 2.3, y + 1.05, 24.5), Vector3(x + 3.05, y + 1.11, 30.1), Color(0.62, 0.44, 0.26))
	for i in 9:
		kit.box(Vector3(x + 2.95, y + 0.12, 24.7 + i * 0.6), Vector3(x + 2.97, y + 0.95, 25.2 + i * 0.6), Color(0.26, 0.44, 0.42))
	kit.block(Vector3(x, y, 30.0), Vector3(x + 2.95, y + 2.9, 30.15), Color(0.44, 0.33, 0.21))
	kit.box(Vector3(x, y + 2.9, 24.2), Vector3(x + 3.7, y + 3.05, 30.4), Color(0.44, 0.33, 0.21))
	for z: float in [24.4, 30.2]:
		kit.rod(Vector3(x + 3.4, y, z), Vector3(x + 3.4, y + 2.9, z), 0.05, BRONZE, 8)
	for i in 3:  # shelves with cups and tins
		var level := y + 1.1 + i * 0.5
		kit.box(Vector3(x, level, 25.0), Vector3(x + 0.35, level + 0.04, 29.6), OAK)
		for k in 14:
			kit.column(Vector3(x + 0.2, level + 0.04, 25.25 + k * 0.32), 0.06, 0.07, 0.12 + 0.07 * ((k * 3 + i) % 3), [CREAM, RUST, TEAL, BRASS][(k + i) % 4], 8, 11, false)
	kit.box(Vector3(x, y, 25.0), Vector3(x + 0.6, y + 0.92, 29.6), SLATE)
	# The machine, a till and a glass case of cakes.
	kit.box(Vector3(x + 2.42, y + 1.11, 25.2), Vector3(x + 2.85, y + 1.55, 26.1), Color(0.70, 0.70, 0.68), 8)
	kit.column(Vector3(x + 2.62, y + 1.55, 25.65), 0.16, 0.05, 0.16, BRASS, 10, 11, false)
	kit.box(Vector3(x + 2.5, y + 1.11, 27.0), Vector3(x + 2.8, y + 1.32, 27.35), SLATE)
	for level: float in [1.12, 1.30]:
		kit.box(Vector3(x + 2.42, y + level, 28.0), Vector3(x + 2.92, y + level + 0.02, 29.6), STEEL)
		for k in 6:
			kit.column(Vector3(x + 2.68, y + level + 0.02, 28.2 + k * 0.24), 0.08, 0.06, 0.07, [Color(0.72, 0.46, 0.22), Color(0.36, 0.20, 0.12), Color(0.88, 0.76, 0.52)][k % 3], 8, 11, false)
	screen(Vector3(x + 2.94, y + 1.11, 28.0), Vector3(x + 2.94, y + 1.11, 29.6), 0.4, STEEL, 1, false)
	kit.words("THE NOON BAR", Vector3(x + 3.72, y + 2.62, 27.3), 0.34, Color(1.0, 0.80, 0.46), 1.6, -90.0, &"title")
	kit.box(Vector3(x + 3.62, y + 2.4, 24.3), Vector3(x + 3.7, y + 2.9, 30.3), SLATE)
	for z: float in [25.6, 28.4]:
		kit.light(Vector3(x + 1.2, y + 2.86, z - 0.6), Vector3(x + 1.4, y + 2.89, z + 0.6), WARM, 1.0, 5.0)
	_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(x + 2.6, DECK - 3.4, 29.0)))
	for at: Array in [[Vector3(-9.6, y, 19.2), 20.0], [Vector3(-5.4, y, 20.2), 80.0], [Vector3(5.4, y, 20.0), 100.0], [Vector3(9.6, y, 19.0), -20.0], [Vector3(12.9, y, 26.4), 60.0]]:
		kit.table(at[0], at[1], Vector2(9, 21.5), 0.42, true)


# --- Who is there ------------------------------------------------------------------------------------------------

func _people() -> void:
	var y := FLOOR
	kit.spot(Vector3(6.7, y, 15.5), 0.0, &"Stand", &"office", Vector2(7, 22), 1.0, 0, false)
	kit.spot(Vector3(9.4, y, 15.5), 10.0, &"Idle_TalkingPhone", &"office", Vector2(8, 18), 0.9, 1, false)
	kit.spot(Vector3(8.2, y, 12.9), 180.0, &"Idle_Talking", &"office", Vector2(8, 18), 0.6, 1, false)
	for seat: Array in [[-11.1, 10.35, 180.0], [-10.4, 13.0, 0.0], [-6.1, 10.35, 180.0], [-7.4, 13.0, 0.0], [-9.2, 15.35, 0.0]]:
		kit.spot(Vector3(seat[0], y, seat[1]), seat[2], &"Sitting_Talking" if seat[0] < -9.5 else &"Sitting_Idle", &"office", Vector2(8, 18.5), 0.5, 1, false)
	kit.spot(Vector3(-3.4, y, 18.9), 180.0, &"Idle", &"civilian", Vector2(9, 17), 0.4, 1, false)
	kit.spot(Vector3(4.4, y, 22.9), 180.0, &"Idle", &"office", Vector2(7.5, 18), 0.5, 1, false)
	kit.spot(Vector3(-3.6, y, 7.6), 40.0, &"Farm_Harvest", &"shopkeeper", Vector2(5, 7), 1.0, 0, false)  # wipes the leaves of the plants
	# Outside the door.
	kit.spot(Vector3(5.8, 0.05, 1.2), -30.0, &"Idle_TalkingPhone", &"office", Vector2(7.5, 18.5), 0.7, 1)
	kit.spot(Vector3(-6.4, 0.05, 1.4), 60.0, &"Idle_Talking", &"office", Vector2(11.5, 14), 0.8, 1)
	kit.spot(Vector3(-7.1, 0.05, 0.9), 240.0, &"Consume", &"office", Vector2(11.5, 14), 0.8, 1)
	# Up on the roof.
	y = DECK + FLOOR
	kit.spot(Vector3(8.9, y, 26.6), -90.0, &"Stand", &"shopkeeper", Vector2(8, 22), 1.0)
	kit.spot(Vector3(10.9, y, 27.2), 90.0, &"Idle", &"office", Vector2(10, 18), 0.5)
	kit.spot(Vector3(-4.0, y, 6.95), 0.0, &"Idle", &"civilian", Vector2(9, 20), 0.5)
	kit.spot(Vector3(17.0, y, 15.6), -90.0, &"Idle", &"civilian", Vector2(9, 21), 0.5)
	kit.spot(Vector3(2.0, y, 6.05), 0.0, &"Idle_Rail", &"civilian", Vector2(8, 23), 0.6)
	kit.spot(Vector3(7.2, y, 6.05), 0.0, &"Idle_Rail_Call", &"office", Vector2(11, 20), 0.5)
	kit.spot(Vector3(-17.85, y, 21.6), 90.0, &"Idle_Rail", &"civilian", Vector2(8, 23), 0.5)
	for seat: Array in [[6.4, 14.45, 0.0], [-5.6, 14.45, 0.0], [-7.2, 14.45, 0.0], [15.6, 18.4, -90.0], [-15.6, 23.0, 90.0]]:
		kit.spot(Vector3(seat[0], y, seat[1]), seat[2], &"Sitting_Idle", &"civilian", Vector2(9, 21), 0.4)
