class_name TarrowTerminal
extends PortKit
## The passenger terminal on the third pier. A round hall under the Great Lens, a dome of glass steps between copper hoops like the lamp of a
## lighthouse, stands in a square house with four turrets. The wing to the west leads to the quay of the liners, the one to the east holds a cafe.
## Site space: the front faces north, the hall's middle is HUB.

const HALL := &"tarrow_terminal"
const QUAY_WING := &"tarrow_gates"
const CAFE := &"tarrow_cafe"

const F := 1.8  # the floor, over the ground: the podium's height
const HUB := Vector3(0, F, 66)
const SIDE := 28.0  # half the house from east to west
const DEEP := 30.0  # and from north to south
const TOP := 12.0  # its cornice, over the floor
const CEILING := 10.5
const INNER := 20.4  # the ring of columns
const DRUM := 22.0
const DOME := Vector2(22.0, 18.5)  # its radius and its height
const SPRING := TOP + 6.4  # where the dome begins, over the floor
const HOOPS := 9
const TURRET := Rect2(21.0, 22.6, 7.6, 8.0)  # one corner, counted from the hub
const TALL := 19.0  # of the turrets
const WING := Vector2(28.0, 60.0)
const WING_Z := Vector2(55.0, 77.0)
const WING_WALL := 7.5
const WING_RISE := 4.2
const NORTH := 19.4  # edges of the podium
const SOUTH := 112.0
const EDGE := 62.0
const BOARD := Vector3(0, F + 7.5, 85.2)  # the middle of the departure board, which looks north
const CLOCK := Vector3(0, F + 15.7, 35.55)
const CLOCK_SIZE := 2.5
const TICKETS := -PI * 0.25  # where on the circle the counters stand
const LUGGAGE := -PI * 0.75
const PAPERS := PI * 0.25
const LOCKERS := PI * 0.75
const DESK := 23.2  # how far from the hub

const DEEP_SEA := Color(0.05, 0.17, 0.24)
const SHALLOWS := Color(0.24, 0.52, 0.52)
const SAND := Color(0.64, 0.54, 0.37)
const OILED := Color(0.44, 0.28, 0.16)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	var counter := polar(HUB, TICKETS, DESK - 1.15)
	var clerk := polar(HUB, TICKETS, DESK + 1.5)
	var hall := SiteKit.describe(site, Vector3(-27, F, 38), Vector3(27, F + SPRING + DOME.y, 94), Vector3(0, F, 36.0), counter, 225.0, clerk, 45.0)
	var gates := SiteKit.describe(site, Vector3(-WING.y + 0.6, F, WING_Z.x + 0.6), Vector3(-SIDE, F + WING_WALL + WING_RISE, WING_Z.y - 0.6), Vector3(-WING.y, F, 66), Vector3(-37.6, F, 61.4), 0.0, Vector3(-37.6, F, 58.6), 180.0)
	var cafe := SiteKit.describe(site, Vector3(SIDE, F, WING_Z.x + 0.6), Vector3(WING.y - 0.6, F + WING_WALL + WING_RISE, WING_Z.y - 0.6), Vector3(SIDE, F, 66), Vector3(41.0, F, 61.2), 0.0, Vector3(41.0, F, 58.4), 180.0)
	for room: Dictionary in [gates, cafe]:  # one comes into both from the west
		room.door = (room.door as Transform3D) * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
	return {HALL: hall, QUAY_WING: gates, CAFE: cafe}


func draw() -> void:
	_ground()
	_podium()
	_house()
	for side: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		_turret(side)
	_gable()
	_drum_of_windows()
	_lens()
	_crown()
	for side: float in [-1.0, 1.0]:
		_wing(side)
		_colonnade(side)
	_hall()
	_gates()
	_cafe()
	_terrace()
	_prospect()


# --- Seen from afar -----------------------------------------------------------------------------------------------

static func outline(_map: WorldMap, site: WorldMap.Site) -> void:
	var stone := Color(0.74, 0.70, 0.62)
	var dark := Color(0.30, 0.30, 0.31)
	var copper := Color(0.32, 0.52, 0.45)
	far_box(site, Vector3(-EDGE, -1, NORTH), Vector3(EDGE, F, SOUTH), dark)
	far_box(site, Vector3(-SIDE, F, 36), Vector3(SIDE, F + TOP, 96), stone)
	far_box(site, Vector3(-13, F + TOP, 36), Vector3(13, F + TOP + 2.5, 38), stone)
	for row: Array in [[36.0, -1.0, 21.0], [96.0, 1.0, 21.0]]:  # the five arches on either side, as tall panes
		for i in 5:
			var x := -16.08 + i * 8.04
			var z: float = row[0] + row[1] * 0.1
			var half: float = 2.9 * -row[1]
			far_pane(site, Vector3(x - half, F + 0.3, z), Vector3(x + half, F + 0.3, z), Vector3(x + half * 0.86, F + 7.6, z), Vector3(x - half * 0.86, F + 7.6, z), 1.3)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var middle := HUB + Vector3(x * (TURRET.position.x + TURRET.size.x * 0.5), 0, z * (TURRET.position.y + TURRET.size.y * 0.5))
			far_box(site, middle + Vector3(-3.8, 0, -4.0), middle + Vector3(3.8, TALL, 4.0), stone)
			far_band(site, middle, 3.0, TALL, 3.0, TALL + 2.6, 8, LIGHT, 1.4)
			far_band(site, middle, 3.5, TALL + 2.6, 2.4, TALL + 5.0, 10, copper)
			far_band(site, middle, 2.4, TALL + 5.0, 0.1, TALL + 7.4, 10, copper)
		var near := minf(x * WING.x, x * WING.y)
		var far := maxf(x * WING.x, x * WING.y)
		far_box(site, Vector3(near, F, WING_Z.x), Vector3(far, F + WING_WALL, WING_Z.y), stone)
		for i in 6:
			var at := lerpf(near, far, (i + 0.5) / 6.0)
			for z: float in [WING_Z.x - 0.1, WING_Z.y + 0.1]:
				var half := 1.5 * (1.0 if z > 66.0 else -1.0)
				far_pane(site, Vector3(at - half, F + 1.0, z), Vector3(at + half, F + 1.0, z), Vector3(at + half, F + 6.2, z), Vector3(at - half, F + 6.2, z), 1.2)
		for i in 10:
			var p := _vault(i / 10.0)
			var q := _vault((i + 1) / 10.0)
			var four: Array[Vector3] = [Vector3(near, p.y, p.x), Vector3(near, q.y, q.x), Vector3(far, q.y, q.x), Vector3(far, p.y, p.x)]
			if i in [3, 4, 5, 6]:
				far_pane(site, four[0], four[1], four[2], four[3], 1.3)
			else:
				CivicKit.far_face(site, four[0], four[1], four[2], four[3], copper)
		far_box(site, Vector3(near, F + 6.2, 46.6), Vector3(far, F + 7.5, WING_Z.x), stone)
	# The drum, the lens and its crown, in the same hoops as from near by.
	var at := HUB
	far_band(site, at, 23.2, TOP, 23.2, TOP + 0.8, 32, stone)
	far_band(site, at, DRUM, TOP + 0.8, DRUM, TOP + 5.6, 32, LIGHT, 1.0)
	for i in 16:
		var post := polar(at, TAU * i / 16.0, DRUM, TOP + 0.8)
		far_box(site, post - Vector3(0.7, 0, 0.7), post + Vector3(0.7, 4.8, 0.7), stone)
	far_band(site, at, 23.4, TOP + 5.6, 23.4, TOP + 6.4, 32, stone)
	for k in HOOPS:
		var span := _hoop_at(k)
		var a := _profile(span[0], 0.35)
		var b := _profile(span[1], 0.35)
		var c := _profile(span[2], -0.1)
		far_band(site, at, a.x, a.y, b.x, b.y, 32, copper)
		far_band(site, at, b.x, b.y, c.x, c.y, 32, LIGHT, 1.5)
	var tip := _profile(_hoop_at(HOOPS - 1)[2], 0.0)
	far_band(site, at, 3.0, tip.y, 3.0, tip.y + 4.4, 12, LIGHT, 2.4)
	far_band(site, at, 4.2, tip.y + 4.4, 2.6, tip.y + 6.8, 12, copper)
	far_band(site, at, 2.6, tip.y + 6.8, 0.1, tip.y + 8.4, 12, copper)
	far_band(site, at, 0.14, tip.y + 8.4, 0.05, tip.y + 15.5, 5, Color(0.7, 0.52, 0.25))
	site.far.box(Transform3D.IDENTITY, CLOCK + Vector3(-1.9, -1.9, 0.0), CLOCK + Vector3(1.9, 1.9, 0.1), Color(1.0, 0.92, 0.74), 32)
	for i in 4:
		site.far.uv2s.append(Vector2(-2, 1.2))


## Where the vault of a wing passes, from its north wall at 0 to the south one at 1: [z, y].
static func _vault(t: float) -> Vector2:
	var half := (WING_Z.y - WING_Z.x) * 0.5
	return Vector2((WING_Z.x + WING_Z.y) * 0.5 - cos(PI * t) * half, F + WING_WALL + sin(PI * t) * WING_RISE)


## The dome's outline at `u` (0 at its foot, PI / 2 at the top), moved outward by some metres: [radius, height over the floor].
static func _profile(u: float, out: float) -> Vector2:
	return Vector2(DOME.x * pow(cos(u), 0.9), SPRING + DOME.y * sin(u)) + Vector2(cos(u), sin(u)) * out


## Hoop number k: where its copper begins, where the glass above it begins, and where that ends.
static func _hoop_at(k: int) -> Array[float]:
	const LAST := 1.44
	# Narrower towards the top, as the steps of a lens are.
	var edge := func(i: int) -> float: return LAST * (1.0 - pow(1.0 - float(i) / HOOPS, 1.18))
	var a: float = edge.call(k)
	var b: float = edge.call(k + 1)
	return [a, lerpf(a, b, 0.4), b]


# --- The plot -----------------------------------------------------------------------------------------------------

func _ground() -> void:
	kit.paving(-54.0, 0.0, EDGE, NORTH, Color(1.32, 1.28, 1.2), 13, 0.07)
	kit.paving(-EDGE, 0.0, -54.0, NORTH, Color(1.32, 1.28, 1.2), 13, 0.075)
	for x: float in [-30.0, -18.0, 18.0, 30.0]:
		civic.flag(Vector3(x, 0.07, 5.0), 13.0, [Color(0.16, 0.28, 0.38), Color(0.90, 0.88, 0.80), Color(0.72, 0.52, 0.28)] if absf(x) > 20.0 else [Color(0.13, 0.36, 0.33), Color(0.93, 0.90, 0.80), Color(0.13, 0.36, 0.33)])
	for side: float in [-1.0, 1.0]:
		for i in 2:
			bed(minf(side * (39.0 + i * 11.0), side * (48.0 + i * 11.0)), 14.6, maxf(side * (39.0 + i * 11.0), side * (48.0 + i * 11.0)), 17.0, 0.07, 0.55)
		standard(Vector3(side * 37.0, 0.07, 12.6))
		standard(Vector3(side * 12.0, 0.07, 5.0))
		kit.prop(&"bench", Vector3(side * 43.5, 0.07, 13.6), 0.0)
		kit.prop(&"bin", Vector3(side * 47.4, 0.07, 13.4))


func _podium() -> void:
	kit.wall(Vector3(-EDGE, -1.0, NORTH), Vector3(EDGE, F, SOUTH), &"stone")
	kit.box(Vector3(-EDGE, -1.0, NORTH), Vector3(EDGE, F - 0.012, SOUTH), BASALT, 16, 63 - 8 - 4)
	# Flags outdoors only: inside the rooms lay their own floors.
	for part: Array in [[-EDGE, NORTH, EDGE, 38.0], [-EDGE, 94.0, EDGE, SOUTH], [-EDGE, 38.0, -SIDE, WING_Z.x], [SIDE, 38.0, EDGE, WING_Z.x], [-EDGE, WING_Z.y, -SIDE, 94.0], [SIDE, WING_Z.y, EDGE, 94.0],
			[-EDGE, WING_Z.x, -WING.y, WING_Z.y], [WING.y, WING_Z.x, EDGE, WING_Z.y]]:
		kit.box(Vector3(part[0], F - 0.2, part[1]), Vector3(part[2], F, part[3]), Color(1.28, 1.24, 1.16), 13, 4)
	for z: float in [NORTH, SOUTH]:
		var s := -1.0 if z == NORTH else 1.0
		kit.box(Vector3(-EDGE - 0.12, F - 0.26, minf(z, z + s * 0.12)), Vector3(EDGE + 0.12, F + 0.01, maxf(z, z + s * 0.12)), TRIM)
	for x: float in [-EDGE, EDGE]:
		var s := signf(x)
		kit.box(Vector3(minf(x, x + s * 0.12), F - 0.26, NORTH), Vector3(maxf(x, x + s * 0.12), F + 0.01, SOUTH), TRIM)
	# The great stair to the north, its cheeks with lamps, and a ramp beside it.
	flight(Vector3(0, 0.07, NORTH - 5.4), Vector3(0, F, NORTH), 68.0)
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(side * 35.0 - 1.0, 0, NORTH - 5.8), Vector3(side * 35.0 + 1.0, F + 0.35, NORTH + 1.0), BASALT, 16, &"stone")
		kit.box(Vector3(side * 35.0 - 1.1, F + 0.35, NORTH - 5.9), Vector3(side * 35.0 + 1.1, F + 0.5, NORTH + 1.1), TRIM)
		standard(Vector3(side * 35.0, F + 0.5, NORTH - 4.4), 3.6)
		_handrail(Vector3(side * 12.0, 0.07, NORTH - 5.4), Vector3(side * 12.0, F, NORTH))
		civic.balustrade(Vector3(side * 36.2, F, NORTH + 0.3), Vector3(side * (EDGE - 0.4), F, NORTH + 0.3))
		civic.balustrade(Vector3(side * (EDGE - 0.3), F, NORTH + 0.4), Vector3(side * (EDGE - 0.3), F, 46.0))
	civic.ramp(-57.0, -37.0, NORTH - 2.0, NORTH - 0.1, 0.07, F)
	# To the quay in the west, where the gangway of the liner comes down.
	flight(Vector3(-EDGE - 5.4, 0.07, 66.0), Vector3(-EDGE, F, 66.0), 22.0)
	for z: float in [54.2, 77.8]:
		kit.block(Vector3(-EDGE - 5.8, 0, z - 0.8), Vector3(-EDGE + 1.0, F + 0.35, z + 0.8), BASALT, 16, &"stone")
		kit.box(Vector3(-EDGE - 5.9, F + 0.35, z - 0.9), Vector3(-EDGE + 1.1, F + 0.5, z + 0.9), TRIM)
		standard(Vector3(-EDGE - 4.4, F + 0.5, z), 3.4)
	for z: float in [61.5, 70.5]:
		_handrail(Vector3(-EDGE - 5.4, 0.07, z), Vector3(-EDGE, F, z))


func _handrail(low: Vector3, high: Vector3) -> void:
	for p: Vector3 in [low, low.lerp(high, 0.5), high]:
		kit.rod(p, p + Vector3.UP * 0.95, 0.03, GOLD, 6)
	kit.rod(low + Vector3.UP * 0.95, high + Vector3.UP * 0.95, 0.04, GOLD, 6)
	civic.barrier(low, high, 0.95, 0.08)


# --- The house ----------------------------------------------------------------------------------------------------

func _house() -> void:
	# Five arches to the north and as many to the south; three of them are ways in.
	for face: Array in [[Vector3(21, F, 36), Vector3(-21, F, 36), Vector3.FORWARD], [Vector3(-21, F, 96), Vector3(21, F, 96), Vector3.BACK]]:
		civic.arcade(face[0], face[1], 5, 1.8, 5.6, TOP - 0.5, 2.0, ASHLAR, 13)
		var out: Vector3 = face[2]
		for i in 5:
			_bay(Vector3(-16.08 + i * 8.04, F, 66.0 + out.z * 28.8), out, 3.12, 5.6, i in [1, 2, 3])
		for i in 6:  # half-columns of basalt on the piers
			var at: Vector3 = (face[0] as Vector3).lerp(face[1], (0.9 + i * 8.04) / 42.0) + out * 0.25
			_half_column(at, 0.5, 8.95)
			uplight(at + out * 2.6, at + Vector3.UP * 9.0 - out * 0.5)
	# The sides, with a window either side of the wing.
	for side: float in [-1.0, 1.0]:
		var x := 27.0 if side > 0.0 else -28.0
		civic.wall_run(Vector3(x, F, 42.0), Vector3(x, F, 90.0), 1.0, TOP - 0.5, [[3.2, 8.2, 1.6, 8.2], [19.0, 29.0, 0.0, 6.6], [39.8, 44.8, 1.6, 8.2]], ASHLAR, 13)
		for z: float in [47.7, 84.3]:
			var right := Vector3(0, 0, -side)
			var at := Vector3(side * 27.8, F + 1.6, z)
			panes(at - right * 2.5, at + right * 2.5, 6.6, 4, 5)
		for z: float in [60.6, 71.4]:
			_box_out(Vector3(x - 0.14, F, z - 0.45), Vector3(x + 1.14, F + 6.7, z + 0.45), BASALT, 16)
		kit.box(Vector3(x - 0.14, F + 6.6, 60.2), Vector3(x + 1.14, F + 7.3, 71.8), TRIM)
	# Cornice, roof, and a balustrade that hides the gutter.
	for part: Array in [[-SIDE, 35.9, SIDE, 38.2], [-SIDE, 93.8, SIDE, 96.1], [-SIDE, 38.2, -26.8, 93.8], [26.8, 38.2, SIDE, 93.8]]:
		kit.box(Vector3(part[0], F + TOP - 0.5, part[1]), Vector3(part[2], F + TOP, part[3]), TRIM)
	for face: Array in [[35.9, 35.3], [96.1, 96.7]]:
		kit.box(Vector3(-21.0, F + TOP - 0.1, minf(face[0], face[1])), Vector3(21.0, F + TOP + 0.25, maxf(face[0], face[1])), TRIM)
		for i in 52:  # teeth under it
			kit.box(Vector3(-20.8 + i * 0.8, F + TOP - 0.36, minf(face[0], face[1]) + 0.12), Vector3(-20.4 + i * 0.8, F + TOP - 0.1, maxf(face[0], face[1]) - 0.12), TRIM)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(minf(side * 28.0, side * 28.5), F + TOP - 0.1, 43.0), Vector3(maxf(side * 28.0, side * 28.5), F + TOP + 0.25, 89.0), TRIM)
		civic.balustrade(Vector3(side * 27.8, F + TOP + 0.02, 43.4), Vector3(side * 27.8, F + TOP + 0.02, 88.6))
		civic.balustrade(Vector3(side * 13.6, F + TOP + 0.25, 36.0), Vector3(side * 20.6, F + TOP + 0.25, 36.0))
	civic.balustrade(Vector3(-20.6, F + TOP + 0.25, 96.0), Vector3(20.6, F + TOP + 0.25, 96.0))
	spandrel(HUB, 21.6, Vector2(SIDE, DEEP), TOP + 0.01, COPPER_DARK)
	for side: float in [-1.0, 1.0]:  # so that nothing that lands there falls through
		kit.wall(Vector3(minf(side * 22.0, side * 28.0), F + TOP - 1.4, 36.0), Vector3(maxf(side * 22.0, side * 28.0), F + TOP, 96.0), &"stone")
		kit.wall(Vector3(-22.0, F + TOP - 1.4, 66.0 + minf(side * 22.0, side * 30.0)), Vector3(22.0, F + TOP, 66.0 + maxf(side * 22.0, side * 30.0)), &"stone")
	for z: float in [35.9, 96.1]:
		kit.box(Vector3(-21.0, F + 9.2, minf(z, 66.0 + signf(z - 66.0) * 29.9)), Vector3(21.0, F + 11.3, maxf(z, 66.0 + signf(z - 66.0) * 29.9)), Color(0.10, 0.25, 0.24))
		for y: float in [9.2, 11.3]:
			_rod(Vector3(-21.0, F + y, z), Vector3(21.0, F + y, z), 0.09, GOLD, 4)
	kit.words("TARROWMOUTH TERMINAL", Vector3(0, F + 10.25, 35.84), 1.55, GOLD, 1.3, 0.0, &"title")
	kit.words("TARROWMOUTH", Vector3(0, F + 10.25, 96.16), 1.8, GOLD, 1.3, 180.0, &"title")


func _box_out(low: Vector3, high: Vector3, colour: Color, layer := 11) -> void:
	kit.box(low, high, colour, layer)


## One arch of the house: a half-moon of glass, and below it panes, with a way through them or without. middle lies on the floor.
func _bay(middle: Vector3, out: Vector3, half: float, spring: float, open: bool) -> void:
	var x := Vector3.UP.cross(out)
	fan(middle + Vector3.UP * spring, out, half, 1.5, 8)
	if not open:
		kit.box(middle - x.abs() * half - Vector3(0, 0.1, 0.16), middle + x.abs() * half + Vector3(0, 0.9, 0.16), BASALT, 16)
		panes(middle - x * half + Vector3.UP * 0.9, middle + x * half + Vector3.UP * 0.9, spring - 0.9, 4, 3)
		kit.wall(middle - x.abs() * half - Vector3(0, 0, 0.16), middle + x.abs() * half + Vector3(0, 0.9, 0.16), &"stone")
		return
	const DOOR := 1.9
	const HEAD := 3.5
	panes(middle - x * half, middle - x * DOOR, spring, 1, 4)
	panes(middle + x * DOOR, middle + x * half, spring, 1, 4)
	panes(middle - x * DOOR + Vector3.UP * HEAD, middle + x * DOOR + Vector3.UP * HEAD, spring - HEAD, 2, 1)
	for side: float in [-1.0, 1.0]:  # brass leaves that stand open all day and all night
		var hinge := middle + x * side * DOOR
		var edge := hinge - out * 1.55 + x * side * 0.35
		screen(hinge, edge, HEAD - 0.25, GOLD, 1)
		_rod(hinge.lerp(edge, 0.86) + Vector3(0, 0.9, 0), hinge.lerp(edge, 0.86) + Vector3(0, 1.5, 0), 0.05, GOLD, 6)
		kit.box(hinge - Vector3(0.1, 0, 0.1), hinge + Vector3(0.1, HEAD, 0.1), GOLD)


func _half_column(at: Vector3, radius: float, tall: float) -> void:
	kit.box(at + Vector3(-radius * 1.4, 0, -radius * 1.4), at + Vector3(radius * 1.4, 0.9, radius * 1.4), BASALT, 16)
	kit.column(at + Vector3.UP * 0.9, radius, radius * 0.86, tall - 1.5, PALE, 14, 11, false)
	band(at, radius * 0.9, tall - 0.6, radius * 1.5, tall - 0.1, 14, GOLD)
	kit.box(at + Vector3(-radius * 1.5, tall - 0.1, -radius * 1.5), at + Vector3(radius * 1.5, tall + 0.2, radius * 1.5), TRIM)


## A tower at a corner: stone below, a room of glass above it, a small copper dome. side: which corner, by its signs in x and z.
func _turret(side: Vector2) -> void:
	var middle := HUB + Vector3(side.x * (TURRET.position.x + TURRET.size.x * 0.5), 0, side.y * (TURRET.position.y + TURRET.size.y * 0.5))
	var half := Vector3(TURRET.size.x * 0.5, 0, TURRET.size.y * 0.5)
	kit.wall(middle - half, middle + half + Vector3.UP * TALL, &"stone")
	kit.box(middle - half * 1.04, middle + half * 1.04 + Vector3.UP * 1.5, BASALT, 16, 63 - 8)
	kit.box(middle - half, middle + half + Vector3.UP * TALL, ASHLAR, 13, 63 - 12)
	for band_at: Array in [[1.5, 0.18, 0.14], [TOP - 0.5, 0.75, 0.32], [TALL - 0.5, 0.6, 0.4]]:
		var out := Vector3(band_at[2], 0, band_at[2])
		kit.box(middle - half - out + Vector3.UP * float(band_at[0]), middle + half + out + Vector3.UP * (band_at[0] + band_at[1]), TRIM)
	# Pilasters at the edges, and a tall window on the two outer faces.
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := middle + Vector3(half.x * x, 0, half.z * z)
			kit.box(at - Vector3(0.5, -1.68, 0.5), at + Vector3(0.5, TOP - 0.5, 0.5), TRIM, 11, 63 - 12)
			kit.box(at - Vector3(0.45, -TOP - 0.25, 0.45), at + Vector3(0.45, TALL - 0.5, 0.45), TRIM, 11, 63 - 12)
	for out: Vector3 in [Vector3(side.x, 0, 0), Vector3(0, 0, side.y)]:
		var wall_at := middle + Vector3(half.x * out.x, 0, half.z * out.z) + out * 0.04
		var x := Vector3.UP.cross(out)
		for level: Array in [[2.6, 3.6], [TOP + 1.2, 3.2]]:
			var sill := wall_at + Vector3.UP * float(level[0])
			panes(sill - x * 1.1, sill + x * 1.1, level[1], 2, 3, 1.5, IRONWORK, false)
			fan(sill + Vector3.UP * float(level[1]), out, 1.1, 1.5, 4)
			for s: float in [-1.0, 1.0]:
				var post := sill + x * s * 1.32
				kit.box((post - x.abs() * 0.2 - out.abs() * 0.12), (post + x.abs() * 0.2 + out.abs() * 0.12) + Vector3.UP * float(level[1]), TRIM)
			kit.box(sill - x.abs() * 1.7 - out.abs() * 0.25 - Vector3.UP * 0.25, sill + x.abs() * 1.7 + out.abs() * 0.25, TRIM)
			_arch(sill + Vector3.UP * float(level[1]), out, 1.15, 1.55, 0.16)
	# The lantern on top of it.
	var head := middle + Vector3.UP * TALL
	hoop(head, 2.2, 3.5, 0.1, 0.5, 16, TRIM)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		lantern(polar(head, a, 2.7, 0.5), polar(head, b, 2.7, 0.5), polar(head, b, 2.7, 3.0), polar(head, a, 2.7, 3.0), 1.6)
		kit.column(polar(head, a, 3.0, 0.5), 0.2, 0.18, 2.5, TRIM, 8, 11, false)
	cupola(head + Vector3.UP * 3.25, 3.2, 3.6, 20, 2.6)


## A band of stone round the head of an arch.
func _arch(middle: Vector3, out: Vector3, inner: float, outer: float, thick: float) -> void:
	var x := Vector3.UP.cross(out)
	const STEPS := 10
	for i in STEPS:
		var a := PI * i / STEPS
		var b := PI * (i + 1) / STEPS
		var at := func(angle: float, r: float) -> Vector3: return middle + (x * cos(angle) + Vector3.UP * sin(angle)) * r
		var lift := out * thick
		_four(at.call(a, outer) + lift, at.call(b, outer) + lift, at.call(b, inner) + lift, at.call(a, inner) + lift, TRIM)
		_four(at.call(a, outer), at.call(b, outer), at.call(b, outer) + lift, at.call(a, outer) + lift, TRIM)


## The clock over the middle arch, in a half-round gable of its own.
func _gable() -> void:
	var y := F + TOP
	kit.box(Vector3(-13.0, y, 35.9), Vector3(13.0, y + 2.3, 38.0), ASHLAR, 13)
	kit.box(Vector3(-13.3, y + 2.3, 35.6), Vector3(13.3, y + 2.6, 38.3), TRIM)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 12.0 - 0.9, y + 2.6, 36.0), Vector3(side * 12.0 + 0.9, y + 3.5, 38.0), TRIM)
		civic.ball(Vector3(side * 12.0, y + 4.1, 37.0), 0.65, GOLD, 12)
		kit.box(Vector3(side * 8.0 - 1.9, y + 2.6, 36.1), Vector3(side * 8.0 + 1.9, y + 3.9, 37.9), ASHLAR, 13)
	var middle := Vector3(0, y + 2.6, 0)
	const R := 6.4
	const STEPS := 20
	for i in STEPS:
		var a := PI * i / STEPS
		var b := PI * (i + 1) / STEPS
		var p := middle + Vector3(cos(a), sin(a), 0) * R
		var q := middle + Vector3(cos(b), sin(b), 0) * R
		var near := Vector3(0, 0, 36.0)
		var back := Vector3(0, 0, 38.0)
		_four(q + near, p + near, middle + near, middle + near, ASHLAR, 13)
		_four(p + back, q + back, middle + back, middle + back, ASHLAR, 13)
		var p2 := middle + Vector3(cos(a), sin(a), 0) * (R + 0.5)
		var q2 := middle + Vector3(cos(b), sin(b), 0) * (R + 0.5)
		near.z = 35.6
		back.z = 38.3
		_four(p2 + back, p2 + near, q2 + near, q2 + back, COPPER, SHEET)
		_four(q2 + near, p2 + near, p + near, q + near, TRIM)
		_four(p2 + back, q2 + back, q + back, p + back, TRIM)
		_four(q + near, p + near, p + Vector3(0, 0, 36.0), q + Vector3(0, 0, 36.0), TRIM)
	for side: float in [-1.0, 1.0]:
		_rod(CLOCK + Vector3(side * 3.0, 0, 0.3), CLOCK + Vector3(side * 5.6, -1.6, 0.3), 0.1, GOLD, 6)
		_rod(CLOCK + Vector3(side * 2.9, -0.7, 0.3), CLOCK + Vector3(side * 5.4, -1.9, 0.3), 0.08, GOLD, 6)
	# Face and marks of the clock; its hands go round in PortHouses, by the hour of the game.
	var lie := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), CLOCK + Vector3(0, 0, 0.45))
	_solid.column(_xf * lie, CLOCK_SIZE * 1.14, CLOCK_SIZE * 1.14, 0.0, 0.4, 32, paint(GOLD), true, 20.0)
	var from := _parts.glow.points.size()
	_parts.glow.column(_xf * lie, CLOCK_SIZE, CLOCK_SIZE, 0.38, 0.44, 32, Color(1.0, 0.94, 0.80), true)
	for i in range(from, _parts.glow.points.size()):
		_parts.glow.uvs[i] = Vector2(0.62, 1.35)
	for i in 60:
		var long := 0.16 if i % 5 == 0 else 0.06
		var mark := Transform3D(Basis(Vector3.BACK, TAU * i / 60.0), CLOCK)
		_tilted(mark, Vector3(-0.03 - long * 0.25, CLOCK_SIZE * (0.94 - long), -0.02), Vector3(0.03 + long * 0.25, CLOCK_SIZE * 0.94, 0.02), IRONWORK, 11, 32)
	_finial(Vector3(0, y + 2.6 + R + 0.5, 37.0), 0.4, 3.6)


# --- The Great Lens -----------------------------------------------------------------------------------------------

func _drum_of_windows() -> void:
	var at := HUB
	hoop(at, 20.3, 23.2, TOP - 0.3, TOP + 0.8, 64, TRIM)
	const SIDES := 32
	var wide := DRUM * tan(PI / SIDES) * 2.0
	for i in SIDES:
		var facet := on_ring(at, TAU * (i + 0.5) / SIDES, DRUM)
		_tilted(facet, Vector3(-wide * 0.5, TOP + 0.8, -0.9), Vector3(wide * 0.5, TOP + 1.3, 0.0), ASHLAR, 13, 63 - 3)
		_tilted(facet, Vector3(-wide * 0.5, TOP + 4.9, -0.9), Vector3(wide * 0.5, TOP + 5.6, 0.0), ASHLAR, 13, 63 - 3)
		var post := on_ring(at, TAU * i / SIDES, DRUM / cos(PI / SIDES))
		_tilted(post, Vector3(-0.72, TOP + 1.3, -0.95), Vector3(0.72, TOP + 4.9, 0.04), ASHLAR, 13, 63 - 12)
		kit.column(post * Vector3(0, TOP + 0.8, 0.3), 0.3, 0.26, 4.8, TRIM if i % 2 else BASALT, 8, 11 if i % 2 else 16, false)
		var half := wide * 0.5 - 0.6
		lantern(facet * Vector3(-half, TOP + 1.3, -0.35), facet * Vector3(half, TOP + 1.3, -0.35), facet * Vector3(half, TOP + 4.9, -0.35), facet * Vector3(-half, TOP + 4.9, -0.35), 1.5)
		for x: float in [-half * 0.5, 0.0, half * 0.5]:
			_rod(facet * Vector3(x, TOP + 1.3, -0.35), facet * Vector3(x, TOP + 4.9, -0.35), 0.035, IRONWORK, 3)
		_rod(facet * Vector3(-half, TOP + 3.9, -0.35), facet * Vector3(half, TOP + 3.9, -0.35), 0.045, IRONWORK, 3)
		if i % 2 == 0:
			_stop(facet, Vector3(-wide, TOP, -0.9), Vector3(wide, TOP + 6.4, 0.0))
	hoop(at, 20.9, 23.5, TOP + 5.6, TOP + 6.4, 64, TRIM)
	band(at, 23.5, TOP + 6.05, 23.9, TOP + 6.4, 64, TRIM)
	ring(at, 22.0, 23.9, TOP + 6.4, 64, COPPER_DARK)


func _lens() -> void:
	const SIDES := 64
	var at := HUB
	for k in HOOPS:
		var span := _hoop_at(k)
		var low := _profile(span[0], 0.38)
		var high := _profile(span[1], 0.38)
		band(at, low.x, low.y, high.x, high.y, SIDES, COPPER, SHEET)
		var low_in := _profile(span[0], -0.25)
		var high_in := _profile(span[1], -0.25)
		band(at, low_in.x, low_in.y, high_in.x, high_in.y, SIDES, Color(0.86, 0.72, 0.50), 11, true)
		band(at, low_in.x, low_in.y, low.x, low.y, SIDES, COPPER_DARK, 11, true)  # under its lip
		band(at, high.x, high.y, high_in.x, high_in.y, SIDES, COPPER_DARK)
		_rim(at, low, SIDES, 0.07, GOLD)
		var tip := _profile(span[2], -0.05)
		var foot := _profile(span[1], 0.3)
		var panes_round := 32 if k < 6 else 16
		for i in panes_round:
			var a := TAU * i / panes_round
			var b := TAU * (i + 1) / panes_round
			lantern(polar(at, a, foot.x, foot.y), polar(at, b, foot.x, foot.y), polar(at, b, tip.x, tip.y), polar(at, a, tip.x, tip.y), 1.7, LIGHT, 0.1, 0.9)
			_rod(polar(at, a, foot.x, foot.y), polar(at, a, tip.x, tip.y), 0.05, COPPER_DARK, 3)
		if k < 7:  # lamps along the hoops, which are all one sees of it from a ship at night before the walls come up
			var count := [32, 32, 32, 32, 16, 16, 16][k] as int
			for i in count:
				var bulb := polar(at, TAU * (i + 0.5) / count, lerpf(low_in.x, high_in.x, 0.5) - 0.12, lerpf(low_in.y, high_in.y, 0.5))
				strip(bulb - Vector3.ONE * 0.085, bulb + Vector3.ONE * 0.085, 2.6, Color(1.0, 0.72, 0.42))
	# Sixteen ribs, from the cornice to the crown.
	for i in 16:
		var a := TAU * i / 16.0
		for k in HOOPS:
			for half in 2:
				var span := _hoop_at(k)
				var u0 := lerpf(span[0], span[2], half * 0.5)
				var u1 := lerpf(span[0], span[2], (half + 1) * 0.5)
				var p := _profile(u0, 0.5)
				var q := _profile(u1, 0.5)
				_rod(polar(at, a, p.x, p.y), polar(at, a, q.x, q.y), 0.2, COPPER_DARK, 5)
				p = _profile(u0, -0.35)
				q = _profile(u1, -0.35)
				_rod(polar(at, a, p.x, p.y), polar(at, a, q.x, q.y), 0.13, Color(0.80, 0.62, 0.36), 4)
		var foot := polar(at, a, 23.0, SPRING)
		kit.box(foot - Vector3(0.45, 0, 0.45), foot + Vector3(0.45, 0.9, 0.45), TRIM)
		civic.ball(foot + Vector3.UP * 1.25, 0.4, GOLD, 8)
	# Something for a helicopter to hit: the same shape, coarser.
	const COARSE := 16
	for k in 6:
		var p := _profile(1.44 * k / 6.0, 0.3)
		var q := _profile(1.44 * (k + 1) / 6.0, 0.3)
		for i in COARSE:
			var a := TAU * i / COARSE
			var b := TAU * (i + 1) / COARSE
			var c: Array[Vector3] = [_xf * polar(at, a, p.x, p.y), _xf * polar(at, b, p.x, p.y), _xf * polar(at, b, q.x, q.y), _xf * polar(at, a, q.x, q.y)]
			_parts.faces.append_array([c[0], c[2], c[1], c[0], c[3], c[2]])


func _rim(at: Vector3, where: Vector2, sides: int, radius: float, colour: Color) -> void:
	for i in sides:
		_rod(polar(at, TAU * i / sides, where.x, where.y), polar(at, TAU * (i + 1) / sides, where.x, where.y), radius, colour, 3)


## The lantern on the dome, its cap and its spire.
func _crown() -> void:
	var at := HUB
	var y := _profile(_hoop_at(HOOPS - 1)[2], 0.0).y
	hoop(at, 2.4, 4.4, y - 0.7, y + 0.2, 32, TRIM)
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		lantern(polar(at, a, 2.7, y + 0.2), polar(at, b, 2.7, y + 0.2), polar(at, b, 2.7, y + 4.2), polar(at, a, 2.7, y + 4.2), 2.8)
		kit.column(polar(at, a, 3.5, y + 0.2), 0.3, 0.25, 3.9, TRIM, 10, 11, false)
		kit.box(polar(at, a, 3.5, y + 3.9) - Vector3(0.4, 0, 0.4), polar(at, a, 3.5, y + 4.2) + Vector3(0.4, 0, 0.4), GOLD)
	strip(at + Vector3(-0.7, y + 1.0, -0.7), at + Vector3(0.7, y + 3.4, 0.7), 3.0, Color(1.0, 0.9, 0.7))
	cupola(at + Vector3.UP * (y + 4.45), 3.9, 3.6, 28, 7.0)


# --- The wings ----------------------------------------------------------------------------------------------------

## side: -1 to the quay in the west, 1 towards the open sound.
func _wing(side: float) -> void:
	var x0 := minf(side * WING.x, side * WING.y)
	var x1 := maxf(side * WING.x, side * WING.y)
	var gaps := []
	for i in 6:
		gaps.append([2.0 + i * 5.0, 5.2 + i * 5.0, 0.9, 6.4])
	civic.wall_run(Vector3(x0, F, WING_Z.x), Vector3(x1, F, WING_Z.x), 0.8, WING_WALL, gaps, ASHLAR, 13)
	civic.wall_run(Vector3(x0, F, WING_Z.y - 0.8), Vector3(x1, F, WING_Z.y - 0.8), 0.8, WING_WALL, gaps, ASHLAR, 13)
	for i in 6:
		var x := x0 + 3.6 + i * 5.0
		panes(Vector3(x + 1.6, F + 0.9, WING_Z.x + 0.25), Vector3(x - 1.6, F + 0.9, WING_Z.x + 0.25), 5.5, 3, 4)
		panes(Vector3(x - 1.6, F + 0.9, WING_Z.y - 0.25), Vector3(x + 1.6, F + 0.9, WING_Z.y - 0.25), 5.5, 3, 4)
		for z: float in [WING_Z.x - 0.14, WING_Z.y + 0.14]:
			kit.box(Vector3(x - 1.9, F + 6.4, z - 0.14), Vector3(x + 1.9, F + 6.75, z + 0.14), TRIM)
			kit.box(Vector3(x - 1.8, F + 0.7, z - 0.16), Vector3(x + 1.8, F + 0.9, z + 0.16), TRIM)
	for i in 7:
		var x := x0 + 1.1 + i * 5.0
		if absf(x) < 59.5:
			kit.box(Vector3(x - 0.5, F, WING_Z.y), Vector3(x + 0.5, F + WING_WALL, WING_Z.y + 0.3), TRIM, 11, 63 - 8)
	for z: float in [WING_Z.x, WING_Z.y]:
		kit.box(Vector3(x0, F + WING_WALL - 0.25, z - 0.45), Vector3(x1, F + WING_WALL + 0.25, z + 0.45), TRIM)
		kit.box(Vector3(x0, F, z - 0.1), Vector3(x1, F + 0.7, z + 0.1), BASALT, 16)
	# Its end: three arches, open to the quay, glazed towards the sound.
	var end := side * WING.y
	var from := Vector3(end, F, WING_Z.x if side < 0.0 else WING_Z.y)
	var to := Vector3(end, F, WING_Z.y if side < 0.0 else WING_Z.x)
	civic.arcade(from, to, 3, 1.4, 4.0, WING_WALL, 1.0, ASHLAR, 13)
	var out := Vector3(side, 0, 0)
	for i in 3:
		var middle := Vector3(end - side * 0.5, F, 66.0 + (i - 1) * 6.867)
		_bay(middle, out, 2.73, 4.0, side < 0.0)
	fan(Vector3(end - side * 0.3, F + WING_WALL + 0.1, 66.0), out, 10.9, 1.5, 12, IRONWORK, WING_RISE)
	for i in 20:  # the edge of the vault
		var p := _vault(i / 20.0)
		var q := _vault((i + 1) / 20.0)
		_rod(Vector3(end, p.y, p.x), Vector3(end, q.y, q.x), 0.34, TRIM, 6)
	_finial(Vector3(end, F + WING_WALL + WING_RISE + 0.3, 66.0), 0.35, 2.2)
	# The vault: copper up from the walls, glass along the top.
	const FACETS := 20
	for i in FACETS:
		var p := _vault(float(i) / FACETS)
		var q := _vault((i + 1.0) / FACETS)
		if i < 6 or i >= 14:
			_four(Vector3(x0, p.y, p.x), Vector3(x0, q.y, q.x), Vector3(x1, q.y, q.x), Vector3(x1, p.y, p.x), COPPER, SHEET)
			_four(Vector3(x1, p.y - 0.25, p.x), Vector3(x1, q.y - 0.25, q.x), Vector3(x0, q.y - 0.25, q.x), Vector3(x0, p.y - 0.25, p.x), Color(0.80, 0.66, 0.46))
		else:
			for k in 8:
				var a := lerpf(x0, x1, k / 8.0)
				var b := lerpf(x0, x1, (k + 1) / 8.0)
				lantern(Vector3(a, p.y, p.x), Vector3(a, q.y, q.x), Vector3(b, q.y, q.x), Vector3(b, p.y, p.x), 1.3)
	for k in 9:
		var x := lerpf(x0, x1, k / 8.0)
		for i in 10:
			var p := _vault(i / 10.0)
			var q := _vault((i + 1) / 10.0)
			_rod(Vector3(x, p.y + 0.08, p.x), Vector3(x, q.y + 0.08, q.x), 0.12, COPPER_DARK, 4)
			_rod(Vector3(x, p.y - 0.35, p.x), Vector3(x, q.y - 0.35, q.x), 0.13, OILED, 4)
	for t: float in [0.3, 0.7]:
		var p := _vault(t)
		_rod(Vector3(x0, p.y + 0.06, p.x), Vector3(x1, p.y + 0.06, p.x), 0.14, COPPER_DARK, 4)
	kit.wall(Vector3(x0, F + WING_WALL, 59.0), Vector3(x1, F + WING_WALL + WING_RISE, 73.0), &"metal")


## Columns along the front of a wing, and a flat roof on them.
func _colonnade(side: float) -> void:
	var a := side * 29.4
	var b := side * 59.6
	for i in 8:
		var at := Vector3(lerpf(a, b, i / 7.0), F, 47.4)
		civic.pillar(at, 0.46, 6.2, TRIM)
		kit.box(at - Vector3(0.66, 0, 0.66), at + Vector3(0.66, 0.5, 0.66), BASALT, 16)
		if i % 2 == 1:
			uplight(at + Vector3(0, 0, -1.6), at + Vector3(0, 7.0, 0.6))
	var low := minf(side * 28.4, side * 60.4)
	var high := maxf(side * 28.4, side * 60.4)
	kit.box(Vector3(low, F + 6.2, 46.6), Vector3(high, F + 7.2, 48.2), PALE)
	kit.box(Vector3(low - 0.2, F + 7.2, 46.3), Vector3(high + 0.2, F + 7.5, 55.0), TRIM)
	kit.box(Vector3(low, F + 6.6, 48.2), Vector3(high, F + 7.2, 55.0), Color(0.74, 0.62, 0.46))
	kit.wall(Vector3(low, F + 6.2, 46.6), Vector3(high, F + 7.5, 55.0), &"stone")
	civic.balustrade(Vector3(low + 0.3, F + 7.5, 46.7), Vector3(high - 0.3, F + 7.5, 46.7))
	kit.words("TO THE QUAY" if side < 0.0 else "THE SLACK WATER", Vector3(side * 44.5, F + 6.7, 46.55), 0.66, GOLD, 1.2, 0.0, &"title")
	for i in 7:
		var x := lerpf(a, b, (i + 0.5) / 7.0)
		_rod(Vector3(x, F + 5.5, 51.2), Vector3(x, F + 6.6, 51.2), 0.025, GOLD, 4)
		_globe(Vector3(x, F + 5.25, 51.2), 0.24)
		if i % 3 == 0:
			_parts.lamps.append(kit.site.front * Transform3D(Basis.IDENTITY, Vector3(x, F + 5.4 - 6.1, 52.8)))
	for i in 3:
		var x := lerpf(a, b, (i * 2 + 1.5) / 7.0)
		kit.prop(&"bench", Vector3(x, F, 53.9), 0.0)
		kit.spot(Vector3(x - 0.45, F, 53.95), 0.0, [&"Sitting_Idle", &"Sitting_Talking"][i % 2], &"civilian", Vector2(7, 21), 0.5, 0, false)


# --- Inside -------------------------------------------------------------------------------------------------------

func _hall() -> void:
	into_room()
	tiles(-27.2, 37.2, 27.2, 94.8, F, 1.8, Color(0.56, 0.52, 0.45), Color(0.50, 0.46, 0.40), 1)
	_mosaic()
	# Sixteen columns of basalt with brass at head and foot, and the ring of stone they carry.
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		var at := polar(HUB, a, INNER)
		_drum(at, 1.0, 0.35, PALE, 16, 0.95)
		_drum(at + Vector3.UP * 0.35, 0.82, 0.3, GOLD, 16, 0.68)
		_solid.column(Transform3D(_xf.basis, _xf * at), 0.64, 0.55, 0.65, 8.3, 16, paint(Color(0.21, 0.235, 0.25), 1), false, 4.0)
		_drum(at + Vector3.UP * 8.3, 0.56, 0.75, GOLD, 16, 1.0)
		_drum(at + Vector3.UP * 9.05, 1.05, 0.2, PALE, 16)
		_wall(at - Vector3(0.62, 0, 0.62), at + Vector3(0.62, 9.2, 0.62))
		_globe(polar(HUB, a, INNER - 0.95, 5.4), 0.17, 1.6, 3.0)
		_rod(polar(HUB, a, INNER - 0.6, 5.1), polar(HUB, a, INNER - 0.95, 5.2), 0.04, GOLD, 5)
	hoop(HUB, INNER - 0.9, INNER + 0.9, 9.2, 10.55, 64, PALE)
	band(HUB, INNER - 0.9, 10.55, INNER - 0.9, TOP - 0.3, 64, Color(0.20, 0.34, 0.33), 11, true)
	for row: Array in [[9.25, 0.10], [10.5, 0.12], [TOP - 0.35, 0.16]]:
		_rim(HUB, Vector2(INNER - 0.95, row[0]), 64, row[1], GOLD)
	for i in 8:  # what was carved there by those who paid for it, word by word round the curve
		var line: PackedStringArray = ["EAST", "OUT WITH THE EBB", "NORTH", "AND NOBODY LATE", "WEST", "HOME WITH THE FLOOD", "SOUTH", "AND NOBODY LOST"][i].split(" ")
		var long := (line.size() - 1) * 0.75
		for word in line:
			long += word.length() * 0.56
		var at := -long * 0.5
		for word in line:
			var a := TAU * i / 8.0 - (at + word.length() * 0.28) / (INNER - 1.0)
			kit.words(word, polar(HUB, a, INNER - 1.05, 11.12), 0.66, GOLD, 0.8, rad_to_deg(a) + 90.0, &"title")
			at += word.length() * 0.56 + 0.75
	spandrel(HUB, INNER + 0.9, Vector2(27.5, 28.5), CEILING, Color(0.72, 0.60, 0.44), 11, true)
	for i in 32:  # beams out to the walls
		var a := TAU * (i + 0.5) / 32.0
		var far := minf(27.0 / maxf(absf(cos(a)), 0.0001), 28.0 / maxf(absf(sin(a)), 0.0001))
		_rod(polar(HUB, a, INNER + 0.9, CEILING - 0.1), polar(HUB, a, far, CEILING - 0.1), 0.16, OILED, 4)
	# Stone to the height of a hand round the walls, and brass over it.
	for side: float in [-1.0, 1.0]:
		for run: Array in [[43.0, 60.2], [71.8, 89.0]]:
			_box(Vector3(minf(side * 27.0, side * 26.9), F, run[0]), Vector3(maxf(side * 27.0, side * 26.9), F + 1.5, run[1]), Color(0.17, 0.18, 0.19), 1)
			_box(Vector3(minf(side * 27.0, side * 26.86), F + 1.5, run[0]), Vector3(maxf(side * 27.0, side * 26.86), F + 1.58, run[1]), GOLD)
	_chandelier_of_hours()
	_votive_ship(HUB + Vector3.UP * 13.6)
	_board()
	_tickets()
	_luggage_desk()
	_paper_stand()
	_lockers()
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_ring_bench(a)
	for at: Array in [[Vector3(-12.0, F, 39.6), 0.0], [Vector3(12.0, F, 39.6), 0.0], [Vector3(-12.0, F, 92.4), 0.0], [Vector3(12.0, F, 92.4), 0.0], [Vector3(-25.6, F, 59.4), 0.0], [Vector3(25.6, F, 59.4), 0.0], [Vector3(-25.6, F, 72.6), 0.0], [Vector3(25.6, F, 72.6), 0.0]]:
		_palm_tub(at[0])
	_people_of_the_hall()
	leave_room(HALL, Vector3(-27, F, 38), Vector3(27, F + SPRING + DOME.y, 94))
	_parts.rooms[-1].merge({"dim": 0.62, "fill": 0.9, "reach": 34.0})


## The tide chart: a day runs once round, the water stands high twice, and a rose in the middle shows the way out.
func _mosaic() -> void:
	const SECTORS := 120
	const STEP := 0.5
	const EDGE_AT := 18.0
	var y := 0.012
	var u := CivicKit.PLAIN
	for j in int(EDGE_AT / STEP):
		var r := j * STEP
		if r < 5.0:
			continue
		for i in SECTORS:
			var a := TAU * i / SECTORS
			var b := TAU * (i + 1) / SECTORS
			var middle := (a + b) * 0.5
			var water := 11.4 + 2.5 * sin(middle * 2.0 + 0.9) + 0.6 * sin(middle + 2.0)
			var tone: Color
			if r < 5.5 or r >= EDGE_AT - 0.5:
				tone = Color(0.14, 0.15, 0.16)
			elif r < 7.0:
				tone = Color(0.60, 0.55, 0.45)
			elif r >= 16.0:
				tone = Color(0.15, 0.17, 0.18) if (i / 2 + j) % 2 else Color(0.60, 0.55, 0.46)
			elif r + 0.25 < water - 0.3:
				tone = DEEP_SEA.lerp(SHALLOWS, pow(clampf((r - 7.0) / (water - 7.0), 0.0, 1.0), 1.5))
				if (j + i / 3) % 4 == 0:
					tone = tone.lightened(0.10)
			elif r + 0.25 < water + 0.3:
				tone = Color(0.74, 0.76, 0.72)
			else:
				tone = SAND.lerp(Color(0.46, 0.29, 0.18), clampf((r - water) / 5.0, 0.0, 1.0))
			var c := paint(tone * _random.randf_range(0.86, 1.12), 1)
			_solid.quad(_xf * polar(HUB, b, r + 0.02, y), _xf * polar(HUB, a, r + 0.02, y), _xf * polar(HUB, a, r + STEP, y), _xf * polar(HUB, b, r + STEP, y), c, u, u, u, u)
	ring(HUB, 0.0, EDGE_AT + 0.6, y - 0.005, 64, Color(0.30, 0.27, 0.22))
	ring(HUB, EDGE_AT, EDGE_AT + 0.25, y + 0.004, 96, GOLD)
	for r: float in [5.5, 7.0, 16.0]:
		ring(HUB, r - 0.06, r + 0.06, y + 0.004, 96, GOLD)
	ring(HUB, 0.0, 5.0, y, 48, Color(0.60, 0.55, 0.46), 1)
	for i in 16:  # the rose
		var a := PI * 0.5 - TAU * i / 16.0
		var long: float = 4.9 if i % 4 == 0 else 3.7 if i % 2 == 0 else 2.6
		var waist := 0.42 * long * 0.5
		var tip := polar(HUB, a, long, y + 0.006 + 0.002 * (2 - i % 2))
		for side: float in [-1.0, 1.0]:
			var flank := polar(HUB, a + side * 0.26, waist, tip.y - F)
			var hub := Vector3(HUB.x, tip.y, HUB.z)
			var colour := GOLD if side > 0.0 else (Color(0.13, 0.15, 0.17) if i % 4 == 0 else Color(0.30, 0.48, 0.45))
			if side > 0.0:
				_four(hub, tip, flank, flank, colour, 1)
			else:
				_four(hub, flank, tip, tip, colour, 1)
	for i in 8:  # the hours, read from the middle
		var a := PI * 0.5 - TAU * i / 8.0
		var turn := Basis(Vector3.UP, a - PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5)
		_parts.words.append([str(i * 3) if i else "24", _xf * Transform3D(turn, polar(HUB, a, 6.25, y + 0.012)), 0.85, Color(0.16, 0.18, 0.19), 0.0, &"title"])


## A hoop of brass with a lamp for every half hour, hung where the drum begins.
func _chandelier_of_hours() -> void:
	const R := 8.6
	const Y := 11.2
	hoop(HUB, R - 0.14, R + 0.14, Y, Y + 0.34, 48, GOLD)
	for i in 48:
		var at := polar(HUB, TAU * i / 48.0, R, Y)
		_rod(at - Vector3.UP * 0.25, at, 0.05, GOLD, 4)
		strip(at - Vector3(0.1, 0.5, 0.1), at + Vector3(0.1, -0.25, 0.1), 2.6, Color(1.0, 0.72, 0.42))
	for i in 8:
		var a := TAU * i / 8.0
		_rod(polar(HUB, a, R, Y + 0.3), polar(HUB, a, INNER - 0.7, TOP + 5.6), 0.035, GOLD, 4)
	for i in 4:
		_lamps.append(polar(HUB, TAU * (i + 0.5) / 4.0, R, Y - 0.6))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var at := polar(HUB, a, INNER + 4.4, 6.6)
		_rod(at, polar(HUB, a, INNER + 4.4, CEILING), 0.03, GOLD, 4)
		_drum(at + Vector3.UP * 0.1, 0.55, 0.45, GOLD, 16, 0.12)
		strip(at - Vector3(0.28, 0.02, 0.28), at + Vector3(0.28, 0.08, 0.28), 3.2)
		_lamps.append(at - Vector3.UP * 0.1)


## The ferry that made the first crossing, in copper and canvas. Harbour towns hang such a ship up where others hang a saint.
func _votive_ship(at: Vector3) -> void:
	var turn := Transform3D(Basis(Vector3.UP, 0.6), at)
	var station := func(i: int) -> float: return lerpf(-5.2, 5.2, i / 10.0)
	var breadth := func(i: int) -> float: return 1.45 * pow(sin(PI * clampf((i + 0.35) / 10.9, 0.0, 1.0)), 0.55)
	var sheer := func(i: int) -> float: return 1.25 + 0.55 * pow(absf(i - 5) / 5.0, 2.0)
	var keel := func(i: int) -> float: return 0.0 + 0.9 * pow(absf(i - 5.0) / 5.0, 4.0)
	for i in 10:
		for side: float in [-1.0, 1.0]:
			var rows: Array = []
			for k in [i, i + 1]:
				var b: float = breadth.call(k)
				var line: Array[Vector3] = []
				for p: Vector2 in [Vector2(0.0, 0.0), Vector2(0.55, 0.16), Vector2(0.92, 0.5), Vector2(1.0, 1.0)]:
					line.append(turn * Vector3(side * b * p.x, lerpf(keel.call(k), sheer.call(k), p.y), station.call(k)))
				rows.append(line)
			for p in 3:
				var tone: Color = [Color(0.50, 0.26, 0.15), Color(0.62, 0.34, 0.20), GOLD.darkened(0.1)][p]
				if side > 0.0:
					_four(rows[1][p], rows[0][p], rows[0][p + 1], rows[1][p + 1], tone)
				else:
					_four(rows[0][p], rows[1][p], rows[1][p + 1], rows[0][p + 1], tone)
		var b0: float = breadth.call(i)
		var b1: float = breadth.call(i + 1)
		var y0: float = sheer.call(i) - 0.12
		var y1: float = sheer.call(i + 1) - 0.12
		_four(turn * Vector3(-b1, y1, station.call(i + 1)), turn * Vector3(b1, y1, station.call(i + 1)), turn * Vector3(b0, y0, station.call(i)), turn * Vector3(-b0, y0, station.call(i)), OILED.lightened(0.2))
	_rod(turn * Vector3(0, 1.7, -5.0), turn * Vector3(0, 2.7, -7.6), 0.07, OILED, 6)
	for mast: Array in [[-2.3, 7.0], [1.6, 7.6]]:
		var foot := turn * Vector3(0, 1.1, mast[0])
		var head := turn * Vector3(0, mast[1], mast[0])
		_rod(foot, head, 0.08, OILED, 6)
		for s in 3:
			var low := 1.9 + s * 1.75
			var wide := 2.5 - s * 0.55
			_rod(turn * Vector3(-wide, low + 1.55, mast[0]), turn * Vector3(wide, low + 1.55, mast[0]), 0.04, OILED, 4)
			for k in 4:  # sails with the wind in them
				var x0 := lerpf(-wide, wide, k / 4.0)
				var x1 := lerpf(-wide, wide, (k + 1) / 4.0)
				var z0: float = mast[0] - 0.1
				var deep := func(x: float) -> float: return z0 - 0.75 * (1.0 - pow(x / wide, 2.0))
				var four: Array[Vector3] = [turn * Vector3(x0, low, deep.call(x0)), turn * Vector3(x1, low, deep.call(x1)), turn * Vector3(x1 * 0.93, low + 1.5, z0), turn * Vector3(x0 * 0.93, low + 1.5, z0)]
				_four(four[0], four[1], four[2], four[3], Color(0.92, 0.88, 0.76))
				_four(four[1], four[0], four[3], four[2], Color(0.92, 0.88, 0.76))
		_rod(head, turn * Vector3(0, 2.5, -7.3 if mast[0] < 0.0 else -2.3), 0.015, IRON, 3)
		for side: float in [-1.0, 1.0]:
			_rod(head, turn * Vector3(side * 1.35, 1.35, mast[0] + 0.5), 0.015, IRON, 3)
	for i in 3:
		var a := TAU * i / 3.0
		_rod(turn * Vector3(0, [7.0, 7.6, 7.6][i], [-2.3, 1.6, 1.6][i]), polar(HUB, a, 6.0, SPRING + DOME.y - 1.6), 0.014, IRON, 3)


## The frame of the board. What stands on it is written by PortHouses, from the timetable.
func _board() -> void:
	var at := BOARD
	_box(at + Vector3(-3.35, -1.5, 0.0), at + Vector3(3.35, 1.5, 0.3), Color(0.07, 0.085, 0.09))
	for part: Array in [[Vector3(-3.5, 1.5, -0.1), Vector3(3.5, 1.72, 0.4)], [Vector3(-3.5, -1.66, -0.1), Vector3(3.5, -1.5, 0.4)], [Vector3(-3.5, -1.5, -0.1), Vector3(-3.35, 1.5, 0.4)], [Vector3(3.35, -1.5, -0.1), Vector3(3.5, 1.5, 0.4)]]:
		_box(at + part[0], at + part[1], GOLD.darkened(0.25))
	for i in 7:
		_box(at + Vector3(-3.3, 0.72 - i * 0.31, -0.012), at + Vector3(3.3, 0.985 - i * 0.31, 0.0), Color(0.11, 0.13, 0.135), 11, 32)
	for x: float in [-2.6, 2.6]:
		_rod(at + Vector3(x, 1.7, 0.15), Vector3(at.x + x, F + 9.3, at.z + 0.15), 0.05, GOLD, 5)
	strip(at + Vector3(-3.2, 1.42, -0.09), at + Vector3(3.2, 1.47, -0.05), 1.8)


## A counter on the circle. The space within has its customers at -z and its clerks at +z.
func _desk(angle: float, wide: float, build: Callable) -> void:
	_turned(polar(HUB, angle, DESK), rad_to_deg(angle) + 90.0, func() -> void:
		var half := wide * 0.5
		_block(Vector3(-half, 0, -0.35), Vector3(half, 1.06, 0.15), Color(0.30, 0.19, 0.11))
		_box(Vector3(-half - 0.06, 1.06, -0.45), Vector3(half + 0.06, 1.12, 0.3), Color(0.13, 0.14, 0.15), 1)
		_box(Vector3(-half, 0, -0.39), Vector3(half, 0.14, -0.35), GOLD)
		for i in int(wide / 0.9):
			_box(Vector3(-half + 0.12 + i * 0.9, 0.24, -0.38), Vector3(-half + 0.8 + i * 0.9, 0.94, -0.35), OILED)
		_box(Vector3(-half, 0.74, 0.15), Vector3(half, 0.78, 0.75), OAK)
		build.call())


func _tickets() -> void:
	var degrees := rad_to_deg(TICKETS) + 90.0
	_desk(TICKETS, 9.0, func() -> void:
		for i in 4:  # four windows of brass bars, one of them always open
			var x := -3.4 + i * 2.27
			for k in 9:
				if i != 1 and (i != 2 or absf(k - 4.0) > 2.0):
					_rod(Vector3(x - 0.72 + k * 0.18, 1.12, -0.1), Vector3(x - 0.72 + k * 0.18, 2.3, -0.1), 0.012, GOLD, 4)
			for s: float in [-1.0, 1.0]:
				_box(Vector3(x + s * 0.95 - 0.09, 1.12, -0.2), Vector3(x + s * 0.95 + 0.09, 2.9, 0.02), Color(0.30, 0.19, 0.11))
			_box(Vector3(x - 1.0, 2.3, -0.16), Vector3(x + 1.0, 2.36, -0.04), GOLD)
			_screen(Vector3(x - 0.45, 0.78, 0.5), 0.0)
			strip(Vector3(x - 0.5, 2.28, -0.12), Vector3(x + 0.5, 2.3, -0.08), 2.4)
		_box(Vector3(-4.6, 2.75, -0.26), Vector3(4.6, 3.55, 0.08), Color(0.24, 0.15, 0.09))
		_box(Vector3(-4.75, 3.55, -0.36), Vector3(4.75, 3.7, 0.18), GOLD)
		# Racks with folded sheets behind those who sell them.
		_block(Vector3(-4.4, 0, 2.6), Vector3(4.4, 2.5, 2.95), Color(0.30, 0.19, 0.11))
		for i in 3:
			for k in 26:
				_box(Vector3(-4.25 + k * 0.33, 0.9 + i * 0.52, 2.54), Vector3(-3.98 + k * 0.33, 1.28 + i * 0.52, 2.6), [CREAM, TEAL, RUST, GOLD, Color(0.3, 0.42, 0.5)][(k * 3 + i * 2) % 5]))
	var frame := on_ring(HUB, TICKETS, DESK)
	kit.words("TICKETS AND BERTHS", frame * Vector3(0, 3.15, -0.28), 0.46, GOLD, 1.0, degrees, &"title")
	for i in 4:
		kit.words(["SOUND", "OCEAN", "OCEAN", "CLOSED"][i], frame * Vector3(-3.4 + i * 2.27, 2.52, -0.22), 0.15, CREAM, 0.6, degrees)
	# Brass posts and cord for the queue, so that it knows where to stand.
	for x: float in [-2.2, 0.2]:
		for i in 3:
			var at := frame * Vector3(x, 0, -2.0 - i * 1.6)
			_drum(at, 0.16, 0.03, GOLD, 10)
			_rod(at, at + Vector3.UP * 0.95, 0.025, GOLD, 6)
			_wall(at - Vector3(0.05, 0, 0.05), at + Vector3(0.05, 0.95, 0.05))
			if i < 2:
				var next := frame * Vector3(x, 0, -3.6 - i * 1.6)
				var sag := at.lerp(next, 0.5) + Vector3.UP * 0.68
				_rod(at + Vector3.UP * 0.9, sag, 0.02, Color(0.45, 0.10, 0.10), 5)
				_rod(sag, next + Vector3.UP * 0.9, 0.02, Color(0.45, 0.10, 0.10), 5)


func _luggage_desk() -> void:
	var degrees := rad_to_deg(LUGGAGE) + 90.0
	var frame := on_ring(HUB, LUGGAGE, DESK)
	_desk(LUGGAGE, 8.0, func() -> void:
		_box(Vector3(-4.1, 2.75, -0.26), Vector3(4.1, 3.55, 0.08), Color(0.24, 0.15, 0.09))
		_box(Vector3(-4.25, 3.55, -0.36), Vector3(4.25, 3.7, 0.18), GOLD)
		for x: float in [-3.9, 3.9]:
			_block(Vector3(x - 0.12, 0, -0.3), Vector3(x + 0.12, 2.75, 0.1), Color(0.30, 0.19, 0.11))
		# Shelves of other people's trunks.
		_block(Vector3(-4.0, 0, 2.3), Vector3(4.0, 0.1, 3.2), OILED)
		for level in 3:
			_box(Vector3(-4.0, 0.95 + level * 0.9, 2.3), Vector3(4.0, 1.0 + level * 0.9, 3.2), OILED)
			for k in 7:
				if (k * 5 + level) % 6 != 4:
					_case(Vector3(-3.5 + k * 1.14, 0.1 + level * 0.9, 2.75), (k * 7 + level * 3) % 5, 4.0 * ((k + level) % 3 - 1))
		for x: float in [-4.0, 0.0, 3.92]:
			_box(Vector3(x, 0, 2.3), Vector3(x + 0.08, 2.9, 3.2), OILED)
		_wall(Vector3(-4.0, 0, 2.3), Vector3(4.0, 2.9, 3.2))
		_case(Vector3(-1.6, 1.12, -0.05), 2, 12.0))
	kit.words("LUGGAGE", frame * Vector3(0, 3.15, -0.28), 0.5, GOLD, 1.0, degrees, &"title")
	_trolley(frame * Vector3(-3.4, 0, -2.6), degrees + 24.0)
	_trolley(frame * Vector3(3.0, 0, -2.2), degrees - 35.0)


func _case(at: Vector3, kind: int, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		var size: Vector3 = [Vector3(0.9, 0.52, 0.5), Vector3(0.66, 0.44, 0.26), Vector3(0.8, 0.36, 0.5), Vector3(0.5, 0.6, 0.42), Vector3(0.95, 0.62, 0.55)][kind]
		var colour: Color = [Color(0.42, 0.25, 0.14), Color(0.16, 0.30, 0.30), Color(0.58, 0.42, 0.24), Color(0.46, 0.14, 0.12), Color(0.20, 0.21, 0.24)][kind]
		_box(Vector3(-size.x * 0.5, 0, -size.z * 0.5), Vector3(size.x * 0.5, size.y, size.z * 0.5), colour)
		for x: float in [-0.3, 0.3]:
			_box(Vector3(size.x * x - 0.03, -0.0, -size.z * 0.5 - 0.008), Vector3(size.x * x + 0.03, size.y + 0.008, size.z * 0.5 + 0.008), colour.darkened(0.45))
		_box(Vector3(-0.08, size.y * 0.55, -size.z * 0.5 - 0.02), Vector3(0.08, size.y * 0.72, -size.z * 0.5), GOLD))


func _trolley(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_box(Vector3(-0.5, 0.2, -0.85), Vector3(0.5, 0.26, 0.85), GOLD.darkened(0.2))
		for x: float in [-0.42, 0.42]:
			for z: float in [-0.68, 0.68]:
				_drum_flat(Vector3(x, 0.1, z), 0.1, IRON)
			_rod(Vector3(x, 0.26, 0.82), Vector3(x, 1.55, 0.82), 0.022, GOLD, 5)
		_rod(Vector3(-0.42, 1.55, 0.82), Vector3(0.42, 1.55, 0.82), 0.022, GOLD, 5)
		_wall(Vector3(-0.5, 0, -0.85), Vector3(0.5, 0.9, 0.85)))
	var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), at)
	_case(turn * Vector3(0.0, 0.26, -0.45), 4, degrees + 3.0)
	_case(turn * Vector3(-0.05, 0.26, 0.3), 0, degrees - 4.0)
	_case(turn * Vector3(0.05, 0.78, 0.28), 1, degrees + 9.0)


## Papers, sweets and flowers.
func _paper_stand() -> void:
	var degrees := rad_to_deg(PAPERS) + 90.0
	var frame := on_ring(HUB, PAPERS, DESK)
	_desk(PAPERS, 6.4, func() -> void:
		for x: float in [-3.1, 3.1]:
			_block(Vector3(x - 0.1, 0, -0.35), Vector3(x + 0.1, 2.7, 1.9), Color(0.13, 0.28, 0.26))
		_box(Vector3(-3.4, 2.7, -1.0), Vector3(3.4, 2.82, 2.0), Color(0.13, 0.28, 0.26))
		for i in 11:  # a striped awning
			_box(Vector3(-3.4 + i * 0.62, 2.4, -1.06), Vector3(-2.79 + i * 0.62, 2.84, -1.0), CREAM if i % 2 else Color(0.13, 0.28, 0.26))
		_block(Vector3(-3.0, 0, 1.75), Vector3(3.0, 2.6, 1.95), Color(0.13, 0.28, 0.26).darkened(0.3))
		for level in 4:
			for k in 15:
				_box(Vector3(-2.86 + k * 0.38, 0.75 + level * 0.46, 1.66), Vector3(-2.56 + k * 0.38, 1.13 + level * 0.46, 1.75), [CREAM, Color(0.62, 0.20, 0.15), Color(0.2, 0.36, 0.46), Color(0.85, 0.65, 0.28), Color(0.28, 0.44, 0.32)][(k * 2 + level * 3) % 5])
		for k in 8:
			_box(Vector3(-2.9 + k * 0.5, 1.12, -0.38), Vector3(-2.5 + k * 0.5, 1.12 + 0.05 * (1 + k % 3), 0.1), CREAM.darkened(0.06 * (k % 3)))
		for k in 5:  # flowers in buckets
			var at := Vector3(-2.6 + k * 0.62, 0, -0.95)
			_drum(at, 0.16, 0.34, STEEL, 10, 0.2)
			for m in 7:
				var a := TAU * m / 7.0
				var head := at + Vector3(cos(a) * 0.16, 0.66 + 0.06 * (m % 3), sin(a) * 0.16)
				_rod(at + Vector3.UP * 0.3, head, 0.01, Color(0.2, 0.4, 0.2), 3)
				_drum(head, 0.07, 0.05, [Color(0.86, 0.34, 0.24), Color(0.95, 0.86, 0.5), Color(0.9, 0.9, 0.86), Color(0.62, 0.36, 0.62), Color(0.92, 0.56, 0.30)][k], 6)
		_wall(Vector3(-2.85, 0, -1.15), Vector3(0.1, 0.7, -0.75))
		strip(Vector3(-2.6, 2.66, 0.4), Vector3(2.6, 2.69, 0.6), 2.4))
	_tilted(frame, Vector3(-2.6, 2.82, -0.98), Vector3(2.6, 3.42, -0.9), Color(0.10, 0.22, 0.20))
	kit.words("PAPERS AND STRING", frame * Vector3(0, 3.12, -1.0), 0.36, GOLD, 1.0, degrees, &"title")


func _lockers() -> void:
	var degrees := rad_to_deg(LOCKERS) + 90.0
	var frame := on_ring(HUB, LOCKERS, DESK)
	_turned(polar(HUB, LOCKERS, DESK), degrees, func() -> void:
		_block(Vector3(-3.6, 0, 0.3), Vector3(3.6, 2.3, 0.95), Color(0.12, 0.25, 0.26))
		_box(Vector3(-3.7, 2.3, 0.22), Vector3(3.7, 2.42, 1.0), GOLD)
		for i in 9:
			for k in 4:
				var x := -3.55 + i * 0.79
				_box(Vector3(x, 0.08 + k * 0.55, 0.27), Vector3(x + 0.75, 0.59 + k * 0.55, 0.3), Color(0.20, 0.38, 0.38))
				_box(Vector3(x + 0.6, 0.28 + k * 0.55, 0.245), Vector3(x + 0.66, 0.40 + k * 0.55, 0.27), GOLD)
		_bench(Vector3(0, 0, -1.2), 0.0, 3.4))
	_tilted(frame, Vector3(-2.2, 2.45, 0.32), Vector3(2.2, 3.05, 0.4), Color(0.10, 0.22, 0.20))
	kit.words("LEFT FOR NOW", frame * Vector3(0, 2.75, 0.3), 0.36, GOLD, 1.0, degrees, &"title")


func _bench(at: Vector3, degrees: float, long: float) -> void:
	_turned(at, degrees, func() -> void:
		for i in 4:
			_box(Vector3(-long * 0.5, 0.41, -0.24 + i * 0.125), Vector3(long * 0.5, 0.45, -0.14 + i * 0.125), OAK)
		for x: float in [-long * 0.5 + 0.2, long * 0.5 - 0.2]:
			_box(Vector3(x - 0.04, 0, -0.2), Vector3(x + 0.04, 0.41, 0.2), IRON)
		_wall(Vector3(-long * 0.5, 0, -0.24), Vector3(long * 0.5, 0.45, 0.24)))


const BENCH_AT := 15.2


## A double bench of oak round the chart, with a lamp on its back.
func _ring_bench(angle: float) -> void:
	_turned(polar(HUB, angle, BENCH_AT), rad_to_deg(angle) + 90.0, func() -> void:
		const HALF := 2.3
		for side: float in [-1.0, 1.0]:
			for i in 4:
				_box(Vector3(-HALF, 0.42, side * (0.10 + i * 0.13) - 0.055), Vector3(HALF, 0.46, side * (0.10 + i * 0.13) + 0.055), OAK)
			for i in 3:
				_box(Vector3(-HALF, 0.58 + i * 0.16, minf(side * 0.05, side * 0.09)), Vector3(HALF, 0.70 + i * 0.16, maxf(side * 0.05, side * 0.09)), OAK)
		_box(Vector3(-HALF, 1.04, -0.13), Vector3(HALF, 1.10, 0.13), GOLD)
		for x: float in [-HALF, 0.0, HALF]:
			_box(Vector3(x - 0.05, 0, -0.5), Vector3(x + 0.05, 0.42, 0.5), IRON)
			_box(Vector3(x - 0.05, 0.42, -0.05), Vector3(x + 0.05, 1.04, 0.05), IRON)
		_rod(Vector3(0, 1.1, 0), Vector3(0, 1.85, 0), 0.03, GOLD, 6)
		_globe(Vector3(0, 2.0, 0), 0.17, 1.8, 3.0)
		_wall(Vector3(-HALF, 0, -0.5), Vector3(HALF, 0.45, 0.5))
		_wall(Vector3(-HALF, 0.45, -0.12), Vector3(HALF, 1.1, 0.12)))


func _palm_tub(at: Vector3) -> void:
	_drum(at, 0.5, 0.62, GOLD.darkened(0.35), 16, 0.66)
	_drum(at + Vector3.UP * 0.6, 0.58, 0.03, Color(0.13, 0.10, 0.07), 16)
	_wall(at - Vector3(0.5, 0, 0.5), at + Vector3(0.5, 0.65, 0.5))
	kit.prop(&"palm", at + Vector3.UP * 0.5, at.x * 31.0 + at.z * 17.0, 0.42)


func _people_of_the_hall() -> void:
	var day := Vector2(6, 22.5)
	var liner := Vector2(6.5, 20.0)  # she is in from 8 to 20, and nobody waits until the last minute
	var sit := [&"Sitting_Idle", &"Sitting_Talking"]
	for i in 8:
		var frame := on_ring(HUB, TAU * (i + 0.5) / 8.0, BENCH_AT)
		var turn := rad_to_deg(TAU * (i + 0.5) / 8.0) + 90.0
		kit.spot(frame * Vector3(-1.4, 0, -0.3), turn, sit[i % 2], &"civilian", day, 0.45, 0, false)
		kit.spot(frame * Vector3(0.9, 0, -0.3), turn, sit[(i + 1) % 2], [&"civilian", &"office"][i % 2], liner, 0.85, DailyLife.LINER, false)
		kit.spot(frame * Vector3(1.3, 0, 0.3), turn + 180.0, sit[i % 2], &"civilian", liner, 0.6, DailyLife.LINER, false)
	var queue := on_ring(HUB, TICKETS, DESK)
	for i in 4:  # between the cords
		kit.spot(queue * Vector3(-1.0 + 0.1 * (i % 2), 0, -2.6 - i * 1.05), 225.0 + 8.0 * (i % 3 - 1), [&"Stand", &"Idle_FoldArms", &"Idle_TalkingPhone", &"Idle"][i], [&"civilian", &"office"][i % 2], liner, 0.9, DailyLife.LINER, false)
	kit.spot(queue * Vector3(1.15, 0, 0.95), 45.0, &"Idle", &"office", day, 1.0, 0, false)
	var luggage := on_ring(HUB, LUGGAGE, DESK)
	kit.spot(luggage * Vector3(0.6, 0, 1.0), rad_to_deg(LUGGAGE) + 90.0, &"Stand", &"dockworker", day, 1.0, 0, false)
	kit.spot(luggage * Vector3(-1.2, 0, -1.3), rad_to_deg(LUGGAGE) + 270.0, &"Idle_Talking", &"civilian", liner, 0.9, DailyLife.LINER, false)
	var papers := on_ring(HUB, PAPERS, DESK)
	kit.spot(papers * Vector3(0.8, 0, 0.95), rad_to_deg(PAPERS) + 90.0, &"Idle", &"shopkeeper", Vector2(5.5, 21), 1.0, 0, false)
	kit.spot(papers * Vector3(1.6, 0, -1.4), rad_to_deg(PAPERS) + 270.0, &"Idle_FoldArms", &"office", day, 0.5, 0, false)
	# Those who look up: at the board, at the ship.
	for look: Array in [[Vector3(-1.8, F, 78.4), 190.0], [Vector3(1.3, F, 79.2), 172.0], [Vector3(3.0, F, 62.0), 120.0], [Vector3(-3.6, F, 70.4), 300.0]]:
		kit.spot(look[0], look[1], &"Stand", &"civilian", day, 0.6, 0, false)
	# And those who cross the floor, in from the street and out to the ship, or only round.
	_walker([Vector3(-2, F, 24), Vector3(-1.5, F, 40), Vector3(-5, F, 56), Vector3(-24, F, 64), Vector3(-45, F, 65), Vector3(-61, F, 65)], liner, 0.9, DailyLife.LINER)
	_walker([Vector3(-61, F, 67), Vector3(-40, F, 66.8), Vector3(-22, F, 67), Vector3(4, F, 58), Vector3(2, F, 40), Vector3(3, F, 24)], liner, 0.9, DailyLife.LINER)
	_walker([Vector3(7, F, 24), Vector3(7.5, F, 40), Vector3(6, F, 52), Vector3(20, F, 66), Vector3(36, F, 67)], day, 0.7)
	_walker([Vector3(0, F, 104), Vector3(0, F, 94), Vector3(-3, F, 80), Vector3(-6, F, 58), Vector3(-7.5, F, 40), Vector3(-8, F, 26)], day, 0.7)


# --- The west wing: to the quay -----------------------------------------------------------------------------------

func _gates() -> void:
	into_room()
	tiles(-WING.y + 0.2, WING_Z.x + 0.6, -27.0, WING_Z.y - 0.6, F, 1.6, Color(0.55, 0.51, 0.44), Color(0.33, 0.35, 0.34), 1)
	_box(Vector3(-WING.y + 0.4, F + 0.001, 64.2), Vector3(-27.0, F + 0.014, 67.8), Color(0.12, 0.28, 0.28), 11, 4)
	for z: float in [64.2, 67.8]:
		_box(Vector3(-WING.y + 0.4, F + 0.001, z - 0.08), Vector3(-27.0, F + 0.016, z + 0.08), GOLD, 11, 4)
	# Two desks for papers and stamps, either side of the way.
	for side: float in [-1.0, 1.0]:
		var z := 66.0 + side * 6.0
		_block(Vector3(-40.0, F, z - 0.5), Vector3(-35.2, F + 1.06, z + 0.1 if side < 0.0 else z + 0.5), Color(0.30, 0.19, 0.11))
		_box(Vector3(-40.1, F + 1.06, z - 0.6), Vector3(-35.1, F + 1.12, z + 0.6), Color(0.13, 0.14, 0.15), 1)
		for x: float in [-38.8, -36.4]:
			_screen(Vector3(x, F + 1.12, z), 0.0 if side < 0.0 else 180.0)
		_rod(Vector3(-40.0, F, z), Vector3(-40.0, F + 2.8, z), 0.04, GOLD, 6)
		_rod(Vector3(-35.2, F, z), Vector3(-35.2, F + 2.8, z), 0.04, GOLD, 6)
		_box(Vector3(-40.1, F + 2.5, z - 0.06), Vector3(-35.1, F + 3.0, z + 0.06), Color(0.10, 0.22, 0.22))
		kit.words(["PAPERS", "STAMPS"][int(side > 0.0)], Vector3(-37.6, F + 2.75, z - side * 0.08), 0.26, GOLD, 0.8, 180.0 if side < 0.0 else 0.0)
		# A weighing table and a belt for what goes into the hold.
		_block(Vector3(-52.0, F, z - 0.5), Vector3(-43.0, F + 0.5, z + 0.5), Color(0.28, 0.31, 0.32))
		_box(Vector3(-51.9, F + 0.5, z - 0.42), Vector3(-43.1, F + 0.54, z + 0.42), Color(0.06, 0.06, 0.065))
		for i in 5:
			if (i + int(side > 0.0)) % 3:
				_case(Vector3(-50.8 + i * 1.7, F + 0.54, z), (i * 2 + int(side > 0.0)) % 5, 90.0 + 7.0 * (i - 2))
		for i in 3:
			var x := -56.0 + i * 11.2
			_bench(Vector3(x, F, 66.0 + side * 9.3), 0.0 if side > 0.0 else 180.0, 2.8)
	# Gates of brass rails that lead to the three doors.
	for z: float in [62.4, 69.6]:
		for i in 4:
			var x := -57.0 + i * 1.3
			_rod(Vector3(x, F, z), Vector3(x, F + 1.0, z), 0.03, GOLD, 6)
		for y: float in [0.5, 1.0]:
			_rod(Vector3(-57.0, F + y, z), Vector3(-53.1, F + y, z), 0.03, GOLD, 6)
		civic.barrier(Vector3(-57.0, F, z), Vector3(-53.1, F, z), 1.0)
	_box(Vector3(-50.4, F + 5.0, 62.4), Vector3(-50.2, F + 6.0, 69.6), Color(0.10, 0.22, 0.22))
	for z: float in [62.8, 69.2]:
		_rod(Vector3(-50.3, F + 6.0, z), Vector3(-50.3, _vault((z - WING_Z.x) / 22.0).y, z), 0.03, GOLD, 4)
	kit.words("GANGWAY", Vector3(-50.18, F + 5.5, 66.0), 0.62, GOLD, 1.0, -90.0, &"title")
	kit.words("WELCOME TO SKELMAR", Vector3(-50.42, F + 5.5, 66.0), 0.48, GOLD, 1.0, 90.0, &"title")
	_wing_lamps(-1.0)
	var liner := Vector2(6.5, 20.5)
	kit.spot(Vector3(-37.0, F, 58.9), 180.0, &"Idle", &"office", liner, 1.0, DailyLife.LINER, false)
	kit.spot(Vector3(-37.8, F, 73.1), 0.0, &"Stand", &"office", liner, 1.0, DailyLife.LINER, false)
	for i in 5:
		kit.spot(Vector3(-36.6 - 0.2 * (i % 2), F, 61.4 + i * 0.95) if i < 2 else Vector3(-40.0 - i * 0.95, F, 70.6), 0.0 if i < 2 else 180.0, [&"Stand", &"Idle_FoldArms", &"Idle_Talking", &"Idle_TalkingPhone", &"Idle"][i], [&"civilian", &"office"][i % 2], liner, 0.8, DailyLife.LINER, false)
	kit.spot(Vector3(-46.0, F, 61.3), 0.0, &"Idle", &"dockworker", liner, 1.0, DailyLife.LINER, false)
	for x: float in [-56.4, -45.3, -44.4, -33.6]:
		kit.spot(Vector3(x, F, 75.25), 0.0, &"Sitting_Idle", &"civilian", liner, 0.6, DailyLife.LINER, false)
		kit.spot(Vector3(x + 0.6, F, 56.75), 180.0, &"Sitting_Talking", &"civilian", liner, 0.5, DailyLife.LINER, false)
	leave_room(QUAY_WING, Vector3(-WING.y + 0.6, F, WING_Z.x + 0.6), Vector3(-SIDE, F + WING_WALL + WING_RISE, WING_Z.y - 0.6))
	_parts.rooms[-1].merge({"dim": 0.6, "fill": 0.8, "reach": 18.0})


## Rows of globes down a wing, four of them real.
func _wing_lamps(side: float) -> void:
	for i in 8:
		for z: float in [61.5, 70.5]:
			var x := side * (30.0 + i * 4.0)
			var top := _vault((z - WING_Z.x) / 22.0).y - 0.4
			_rod(Vector3(x, F + 6.4, z), Vector3(x, top, z), 0.02, GOLD, 4)
			_globe(Vector3(x, F + 6.15, z), 0.26, 1.7, 3.0)
			if i % 4 == 1:
				_lamps.append(Vector3(x + side * 2.0, F + 6.0, z))


# --- The east wing: The Slack Water -------------------------------------------------------------------------------

func _cafe() -> void:
	into_room()
	tiles(27.0, WING_Z.x + 0.6, WING.y - 0.4, WING_Z.y - 0.6, F, 1.1, Color(0.56, 0.52, 0.44), Color(0.10, 0.20, 0.20), 1)
	var green := Color(0.11, 0.25, 0.23)
	# The counter on the landward side, so that those who sit have the sea.
	_block(Vector3(35.0, F, 59.5), Vector3(47.0, F + 1.06, 60.2), green)
	_box(Vector3(34.9, F + 1.06, 59.3), Vector3(47.1, F + 1.12, 60.35), Color(0.86, 0.82, 0.74), 1)
	_box(Vector3(35.0, F, 60.2), Vector3(47.0, F + 0.14, 60.26), GOLD)
	for i in 10:
		_box(Vector3(35.15 + i * 1.19, F + 0.26, 60.2), Vector3(36.1 + i * 1.19, F + 0.94, 60.24), green.lightened(0.12))
	_rod(Vector3(35.0, F + 0.22, 60.5), Vector3(47.0, F + 0.22, 60.5), 0.03, GOLD, 6)
	_block(Vector3(35.0, F, 56.2), Vector3(47.0, F + 0.95, 56.9), green)
	for level in 3:
		_box(Vector3(35.2, F + 1.5 + level * 0.55, 56.2), Vector3(46.8, F + 1.55 + level * 0.55, 56.6), OAK)
		for k in 30:
			if (k * 7 + level) % 5:
				_drum(Vector3(35.5 + k * 0.38, F + 1.55 + level * 0.55, 56.4), 0.07, 0.14 + 0.09 * ((k + level) % 3), [CREAM, TEAL, RUST, Color(0.75, 0.80, 0.78), GOLD][(k + level * 2) % 5], 8)
	_box(Vector3(35.0, F + 1.0, 56.15), Vector3(47.0, F + 3.3, 56.2), green.darkened(0.3))
	# The copper boiler that hisses all day, plates under glass, and a slate with what there is.
	_drum(Vector3(37.0, F + 1.12, 59.7), 0.34, 0.9, Color(0.72, 0.40, 0.24), 16)
	_drum(Vector3(37.0, F + 2.02, 59.7), 0.34, 0.22, Color(0.72, 0.40, 0.24), 16, 0.05)
	_drum(Vector3(37.0, F + 2.24, 59.7), 0.05, 0.16, GOLD, 8)
	for x: float in [-0.2, 0.2]:
		_rod(Vector3(37.0 + x, F + 1.35, 60.0), Vector3(37.0 + x, F + 1.35, 60.16), 0.025, GOLD, 5)
	for level: float in [1.13, 1.38]:
		_box(Vector3(43.2, F + level, 59.5), Vector3(46.6, F + level + 0.02, 60.1), STEEL)
		for k in 10:
			_drum(Vector3(43.45 + k * 0.33, F + level + 0.02, 59.8), 0.11, 0.08, [Color(0.72, 0.46, 0.22), Color(0.36, 0.20, 0.12), Color(0.88, 0.76, 0.52), Color(0.70, 0.26, 0.20)][(k + int(level > 1.3)) % 4], 9, 0.08)
	screen(Vector3(43.2, F + 1.12, 60.15), Vector3(46.6, F + 1.12, 60.15), 0.55, GOLD, 2, false)
	_box(Vector3(48.0, F + 1.0, 56.2), Vector3(51.0, F + 3.2, 56.28), OILED)
	_box(Vector3(48.1, F + 1.1, 56.28), Vector3(50.9, F + 3.1, 56.3), Color(0.08, 0.095, 0.095))
	kit.words("THE SLACK WATER", Vector3(49.5, F + 2.85, 56.34), 0.2, CREAM, 0.3, 180.0, &"title")
	kit.words("Smoked fish soup     22\nBlack bread, butter     9\nTide pie     28\nCoffee, as long as it lasts     8\n\nThe ship does not wait.\nWe do.", Vector3(49.5, F + 1.95, 56.34), 0.125, CREAM, 0.2, 180.0)
	_box(Vector3(35.0, F + 3.35, 55.9), Vector3(47.0, F + 4.15, 56.0), green)
	kit.words("THE SLACK WATER", Vector3(41.0, F + 3.75, 56.04), 0.5, GOLD, 1.0, 180.0, &"title")
	# Tables to the windows, and stools at the counter.
	for x: float in [38.6, 40.0, 41.4, 42.8]:
		_drum(Vector3(x, F, 61.15), 0.16, 0.03, IRON, 10)
		_rod(Vector3(x, F, 61.15), Vector3(x, F + 0.74, 61.15), 0.03, GOLD, 6)
		_drum(Vector3(x, F + 0.74, 61.15), 0.19, 0.07, Color(0.45, 0.13, 0.11), 12)
	for i in 5:
		for k in 2:
			_cafe_table(Vector3(31.6 + i * 6.0, F, 74.0 - k * 4.4), i * 2 + k)
	_cafe_table(Vector3(56.6, F, 61.4), 11)
	_cafe_table(Vector3(52.2, F, 62.0), 12)
	for at: Vector3 in [Vector3(29.6, F, 56.9), Vector3(58.4, F, 56.9), Vector3(58.4, F, 75.2)]:
		_palm_tub(at)
	_wing_lamps(1.0)
	kit.spot(Vector3(42.6, F, 58.2), 180.0, &"Idle", &"shopkeeper", Vector2(6, 22), 1.0, 0, false)
	kit.spot(Vector3(40.0, F + 0.33, 61.15), 0.0, &"Sitting_Idle", &"dockworker", Vector2(6, 22), 0.6, 0, false)
	kit.spot(Vector3(42.8, F + 0.33, 61.15), 0.0, &"Sitting_Idle", &"civilian", Vector2(7, 21), 0.4, 0, false)
	leave_room(CAFE, Vector3(SIDE, F, WING_Z.x + 0.6), Vector3(WING.y - 0.6, F + WING_WALL + WING_RISE, WING_Z.y - 0.6))
	_parts.rooms[-1].merge({"dim": 0.6, "fill": 0.8, "reach": 18.0})


const CHAIR := 0.86  # from the middle of a table
const HER_SEAT := Vector3(37.6 + CHAIR, F, 69.6)  # a chair that nobody else takes


func _cafe_table(at: Vector3, number: int) -> void:
	_drum(at, 0.3, 0.03, IRON, 12)
	_rod(at, at + Vector3.UP * 0.72, 0.04, GOLD, 6)
	_drum(at + Vector3.UP * 0.72, 0.52, 0.035, Color(0.86, 0.82, 0.74), 18, -1.0, 1)
	_wall(at - Vector3(0.36, 0, 0.36), at + Vector3(0.36, 0.75, 0.36))
	_drum(at + Vector3(0.15, 0.755, 0.1), 0.045, 0.07, CREAM, 8)
	_drum(at + Vector3(-0.12, 0.755, -0.05), 0.06, 0.05, Color(0.3, 0.45, 0.42), 8)
	for side: float in [-1.0, 1.0]:
		_turned(at + Vector3(side * CHAIR, 0, 0), 90.0 * side, func() -> void:
			for leg: Vector2 in [Vector2(-0.19, -0.19), Vector2(0.19, -0.19), Vector2(-0.19, 0.19), Vector2(0.19, 0.19)]:
				_rod(Vector3(leg.x, 0, leg.y), Vector3(leg.x, 0.88 if leg.y > 0.0 else 0.44, leg.y), 0.018, OILED, 4)
			_box(Vector3(-0.21, 0.44, -0.21), Vector3(0.21, 0.475, 0.21), Color(0.45, 0.13, 0.11))
			_box(Vector3(-0.2, 0.66, 0.18), Vector3(0.2, 0.88, 0.205), OILED))
		if number == 3 and side > 0.0:
			continue  # hers
		kit.spot(at + Vector3(side * CHAIR, 0, 0), 90.0 * side, &"Sitting_Talking" if (number + int(side > 0.0)) % 2 else &"Sitting_Idle", [&"civilian", &"office", &"civilian", &"dockworker"][number % 4],
			Vector2(6.5, 20.5) if number % 2 else Vector2(7, 22), 0.75 if number % 2 else 0.35, DailyLife.LINER if number % 2 else 0, false)


# --- To the sea ---------------------------------------------------------------------------------------------------

func _terrace() -> void:
	flight(Vector3(0, 0.07, SOUTH + 5.4), Vector3(0, F, SOUTH), 48.0)
	for side: float in [-1.0, 1.0]:
		kit.block(Vector3(side * 25.0 - 1.0, 0, SOUTH - 1.0), Vector3(side * 25.0 + 1.0, F + 0.35, SOUTH + 5.8), BASALT, 16, &"stone")
		kit.box(Vector3(side * 25.0 - 1.1, F + 0.35, SOUTH - 1.1), Vector3(side * 25.0 + 1.1, F + 0.5, SOUTH + 5.9), TRIM)
		standard(Vector3(side * 25.0, F + 0.5, SOUTH + 4.4), 3.6)
		_handrail(Vector3(side * 8.0, 0.07, SOUTH + 5.4), Vector3(side * 8.0, F, SOUTH))
		civic.balustrade(Vector3(side * 26.2, F, SOUTH - 0.3), Vector3(side * (EDGE - 0.4), F, SOUTH - 0.3))
		civic.balustrade(Vector3(side * (EDGE - 0.3), F, 79.0), Vector3(side * (EDGE - 0.3), F, SOUTH - 0.4))
		for i in 3:
			var x := side * (33.0 + i * 9.6)
			bed(x - 2.6, 106.6, x + 2.6, 108.4, F, 0.5)
			kit.prop(&"bench", Vector3(x, F, 109.3), 180.0)
			kit.spot(Vector3(x - 0.4, F, 109.25), 180.0, &"Sitting_Idle", &"civilian", Vector2(8, 21), 0.45)
			kit.spot(Vector3(x + 0.45, F, 109.25), 180.0, &"Sitting_Talking", &"civilian", Vector2(8, 20), 0.35, DailyLife.LINER)
		for i in 3:
			kit.table(Vector3(side * (34.0 + i * 8.0), F, 83.0 + 3.0 * (i % 2)), 30.0 * i, Vector2(9, 20.5), 0.5, true)
		standard(Vector3(side * 30.0, F, 103.0))
		standard(Vector3(side * 50.0, F, 103.0))
		kit.spot(Vector3(side * 40.0, F, 111.3), 180.0, &"Idle_Rail", &"civilian", Vector2(8, 22), 0.6)
		kit.spot(Vector3(side * 54.0, F, 111.3), 180.0, &"Idle_Rail", &"office", Vector2(8, 20), 0.5, DailyLife.LINER)


## The walk from the terrace to the head of the pier: lawns and palms, and a stone with the names of the winds at the end.
func _prospect() -> void:
	const END := 244.0
	kit.paving(-54.0, SOUTH, EDGE + 12.0, 138.0, Color(1.32, 1.28, 1.2), 13, 0.07)
	kit.paving(-9.0, 138.0, 9.0, END, Color(1.32, 1.28, 1.2), 13, 0.07)
	for side: float in [-1.0, 1.0]:
		var x0 := minf(side * 9.0, side * 44.0)
		var x1 := maxf(side * 9.0, side * 44.0)
		var rim := -54.0 if side < 0.0 else 50.0
		kit.paving(minf(side * 44.0, rim), 138.0, maxf(side * 44.0, rim), END, Color(1.32, 1.28, 1.2), 13, 0.07)
		for i in 3:
			var z0 := 138.0 + i * 35.4
			var z1 := z0 + 31.0
			kit.box(Vector3(x0, -0.4, z0), Vector3(x1, 0.34, z1), TRIM, 11, 63 - 8 - 4)
			kit.box(Vector3(x0 + 0.35, 0.0, z0 + 0.35), Vector3(x1 - 0.35, 0.30, z1 - 0.35), Color(0.62, 1.25, 0.55), 21, 4)
			for strip_at: Array in [[x0, z0, x1, z0 + 0.35], [x0, z1 - 0.35, x1, z1], [x0, z0 + 0.35, x0 + 0.35, z1 - 0.35], [x1 - 0.35, z0 + 0.35, x1, z1 - 0.35]]:
				kit.box(Vector3(strip_at[0], 0.3, strip_at[1]), Vector3(strip_at[2], 0.34, strip_at[3]), TRIM, 11, 4)
			kit.wall(Vector3(x0, -0.4, z0), Vector3(x1, 0.32, z1), &"dirt")
			if i < 2:
				kit.paving(x0, z1, x1, z1 + 4.4, Color(1.32, 1.28, 1.2), 13, 0.07)
			for k in 3:
				var z := z0 + 5.0 + k * 10.5
				kit.prop(&"palm", Vector3(side * 11.6, 0.28, z), k * 77.0 + i * 31.0, 1.05 + 0.1 * (k % 2))
				kit.prop(&"bench", Vector3(side * 8.1, 0.07, z + 5.0), side * 90.0)
				if k < 2:
					kit.spot(Vector3(side * 8.1, 0.07, z + 4.6), side * 90.0, [&"Sitting_Idle", &"Sitting_Talking"][k], &"civilian", Vector2(8, 21), 0.35)
			for k in 7:
				kit.prop(&"shrub", Vector3(side * (20.0 + 7.0 * (k % 3) + 1.5 * (k % 2)), 0.28, z0 + 4.0 + k * 3.8), k * 53.0, 0.8 + 0.12 * (k % 4))
			kit.prop(&"parasol", Vector3(side * 34.0, 0.25, z0 + 15.0), i * 80.0, 0.9)
		for i in 4:
			standard(Vector3(side * 7.6, 0.07, 139.5 + i * 35.0))
	# The stone of the winds.
	var at := Vector3(0, 0.07, END + 9.0)
	kit.paving(-16.0, END, 16.0, END + 2.0, Color(1.32, 1.28, 1.2), 13, 0.072)
	_solid.column(_xf * Transform3D(Basis.IDENTITY, at), 7.0, 7.0, -0.3, 0.16, 32, paint(BASALT, 16), true, 3.0)
	_solid.column(_xf * Transform3D(Basis.IDENTITY, at), 5.4, 5.4, 0.1, 0.32, 32, paint(TRIM), true, 3.0)
	kit.wall(at - Vector3(3.8, 0.3, 3.8), at + Vector3(3.8, 0.32, 3.8), &"stone")
	kit.column(at + Vector3.UP * 0.32, 1.6, 1.3, 1.0, BASALT, 8, 16)
	kit.column(at + Vector3.UP * 1.32, 1.0, 0.62, 9.0, PALE, 8)
	band(at, 0.62, 10.3, 1.05, 10.8, 16, GOLD)
	# An armillary of brass, as large as a cart.
	var heart := at + Vector3.UP * 12.5
	for i in 4:
		var turn := Basis(Vector3(1, 0, 0), [0.0, PI * 0.5, 0.41, 1.1][i]) * Basis(Vector3.UP, 0.5 * i)
		for k in 28:
			var a := TAU * k / 28.0
			var b := TAU * (k + 1) / 28.0
			_rod(heart + turn * (Vector3(cos(a), 0, sin(a)) * 1.75), heart + turn * (Vector3(cos(b), 0, sin(b)) * 1.75), 0.07, GOLD, 5)
	_rod(heart - Vector3(0.6, 2.0, 0.0), heart + Vector3(0.6, 2.0, 0.0), 0.06, GOLD, 5)
	_globe(heart, 0.42, 1.1, 3.6)
	for i in 4:
		uplight(polar(at, TAU * (i + 0.5) / 4.0, 4.6, 0.32), at + Vector3.UP * 11.0)
		kit.words(["EASTING\nsalt and bad news", "NORTHING\nsnow and letters", "WESTING\nrain and money", "SOUTHING\nfog and whales"][i], polar(at, TAU * i / 4.0, 1.62, 0.95), 0.16, GOLD, 0.3, rad_to_deg(TAU * i / 4.0) - 90.0, &"title")
