class_name TarrowControl
extends PortKit
## The control tower at the end of the second pier: a slender shaft with a room of glass on top from which one sees every basin, and a gallery round it.
## A lift goes up inside. Site space; the tower stands round AXIS.

const PLACE := &"tarrow_control"
const CROWN := &"tarrow_crown"
const AXIS := Vector3(0, 0, 13)
const FLOOR := 0.36
const RISE := 46.0
const TOP := FLOOR + RISE  # the floor up there
const LOBBY := 8.6  # its radius
const LOBBY_TALL := 4.4
const GLASS := 8.4  # radius of the room up there
const RAIL := 10.9
const TALL := 4.0
const SIDES := 16
const CORE := 11.6
const CAB := AABB(Vector3(-1.2, 0.0, 11.95), Vector3(2.4, 2.5, 2.1))
const HEAD := 2.3
const LIFT := {"cab": CAB, "core": CORE, "door": 1.0, "head": HEAD, "foot": FLOOR, "rise": RISE, "floors": 14, "names": ["DOOR", "WATCH"], "offers": ["Up to the watch room", "Down to the pier"]}
const TELESCOPE := Vector3(-2.6, TOP, 22.6)
const WOOD_DARK := Color(0.27, 0.17, 0.10)
const PANEL := Color(0.16, 0.20, 0.21)
const SCREEN := Color(0.35, 0.95, 0.75)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	var half := Vector3(LOBBY, 0, LOBBY) * 0.94
	var up := Vector3(GLASS, 0, GLASS)
	return {
		PLACE: SiteKit.describe(site, AXIS - half + Vector3.UP * FLOOR, AXIS + half + Vector3.UP * (FLOOR + LOBBY_TALL), Vector3(0, FLOOR, AXIS.z - LOBBY), Vector3(4.6, FLOOR, 9.6), 225.0, Vector3(5.7, FLOOR, 8.5), 45.0),
		CROWN: SiteKit.describe(site, AXIS - up + Vector3.UP * TOP, AXIS + up + Vector3.UP * (TOP + TALL), Vector3(0, TOP, CORE), Vector3(0, TOP, 18.0), 180.0, Vector3(4.0, TOP, 16.0), 180.0),
	}


static func outline(_map: WorldMap, site: WorldMap.Site) -> void:
	var stone := Color(0.60, 0.56, 0.50)
	var dark := Color(0.28, 0.29, 0.30)
	var copper := Color(0.30, 0.52, 0.45)
	far_band(site, AXIS, LOBBY + 0.3, 0.0, LOBBY + 0.3, 1.3, SIDES, dark)
	far_band(site, AXIS, LOBBY, 1.3, LOBBY, 4.6, SIDES, LIGHT, 1.3)
	far_band(site, AXIS, LOBBY + 0.9, 4.6, 4.3, 6.4, SIDES, copper)
	far_band(site, AXIS, 4.3, 6.0, 3.3, 41.0, 12, stone)
	far_band(site, AXIS, 3.3, 41.0, RAIL, TOP - 0.3, SIDES, dark)
	far_band(site, AXIS, RAIL + 0.1, TOP - 0.35, RAIL + 0.1, TOP, 24, LIGHT, 2.6)
	far_band(site, AXIS, GLASS, TOP + 0.9, GLASS, TOP + TALL, SIDES, LIGHT, 1.7)
	far_band(site, AXIS, RAIL + 0.3, TOP + TALL, RAIL + 0.3, TOP + TALL + 0.5, 24, stone)
	far_band(site, AXIS, RAIL, TOP + TALL + 0.5, 3.0, TOP + TALL + 3.2, 24, copper)
	far_band(site, AXIS, 0.3, TOP + TALL + 3.0, 0.1, 66.0, 5, dark)
	far_pane(site, AXIS + Vector3(-0.25, 58.0, -0.3), AXIS + Vector3(0.25, 58.0, -0.3), AXIS + Vector3(0.25, 58.5, -0.3), AXIS + Vector3(-0.25, 58.5, -0.3), 4.0, Color(1.0, 0.1, 0.06))


func draw() -> void:
	_foot()
	_shaft()
	_head()
	into_room()
	_lobby()
	_lift_cab(0.0)
	var half := Vector3(LOBBY, 0, LOBBY) * 0.94
	leave_room(PLACE, AXIS - half + Vector3.UP * FLOOR, AXIS + half + Vector3.UP * (FLOOR + LOBBY_TALL))
	_parts.rooms[-1].merge({"dim": 0.7, "fill": 0.9})
	into_room()
	_watch_room()
	_lift_cab(RISE)
	leave_room(CROWN, AXIS + Vector3(-GLASS, TOP, -GLASS), AXIS + Vector3(GLASS, TOP + TALL, GLASS))
	_parts.rooms[-1].merge({"dim": 0.34, "fill": 0.45})
	_people()


## The middle of side i, from the axis; side 4 looks north to the door, 12 south.
static func _side(i: int, radius: float, y := 0.0) -> Transform3D:
	return on_ring(AXIS, TAU * i / SIDES, radius, y)


static func half_at(radius: float) -> float:
	return radius * tan(PI / SIDES)


# --- On the ground ------------------------------------------------------------------------------------------------

func _foot() -> void:
	kit.paving(-16.0, 0.0, 16.0, 26.0, Color(1.32, 1.28, 1.2), 13, 0.06)
	kit.column(AXIS, LOBBY + 1.6, LOBBY + 1.6, 0.18, BASALT, 32, 16, false)
	slab(AXIS, LOBBY + 1.6, -0.4, 0.18)
	kit.column(AXIS, LOBBY + 1.1, LOBBY + 1.1, FLOOR, BASALT, 32, 16, false)
	slab(AXIS, LOBBY + 1.1, -0.4, FLOOR)
	var w := half_at(LOBBY)
	for i in SIDES:
		var side := _side(i, LOBBY)
		if i == 4:
			for s: float in [-1.0, 1.0]:
				_tilted(side, Vector3(minf(s * 1.25, s * w), FLOOR, -0.4), Vector3(maxf(s * 1.25, s * w), 4.6, 0.0), ASHLAR, 13)
				_stop(side, Vector3(minf(s * 1.25, s * w), FLOOR, -0.4), Vector3(maxf(s * 1.25, s * w), 4.6, 0.0))
			_tilted(side, Vector3(-1.25, 3.0, -0.4), Vector3(1.25, 4.6, 0.0), ASHLAR, 13)
			continue
		_tilted(side, Vector3(-w, FLOOR, -0.4), Vector3(w, 1.35, 0.0), BASALT, 16)
		_tilted(side, Vector3(-w, 4.1, -0.4), Vector3(w, 4.6, 0.0), ASHLAR, 13)
		lantern(side * Vector3(-w, 1.35, -0.2), side * Vector3(w, 1.35, -0.2), side * Vector3(w, 4.1, -0.2), side * Vector3(-w, 4.1, -0.2), 1.3)
		for x: float in [-w / 3.0, w / 3.0]:
			_rod(side * Vector3(x, 1.35, -0.2), side * Vector3(x, 4.1, -0.2), 0.035, IRONWORK, 4)
		_stop(side, Vector3(-w, FLOOR, -0.4), Vector3(w, 4.6, 0.0))
	for i in SIDES:
		var post := on_ring(AXIS, TAU * (i + 0.5) / SIDES, LOBBY / cos(PI / SIDES))
		_tilted(post, Vector3(-0.28, 0.0, -0.45), Vector3(0.28, 4.6, 0.22), TRIM)
	hoop(AXIS, LOBBY - 0.6, LOBBY + 0.9, 4.6, 5.0, 32, TRIM)
	band(AXIS, LOBBY + 0.8, 5.0, 4.25, 6.6, 32, COPPER, SHEET)
	_rim(Vector2(LOBBY + 0.9, 5.0), 0.1, GOLD)
	kit.box(Vector3(-2.3, 3.05, AXIS.z - LOBBY - 1.5), Vector3(2.3, 3.25, AXIS.z - LOBBY + 0.1), COPPER_DARK)
	kit.light(Vector3(-2.0, 3.0, AXIS.z - LOBBY - 1.3), Vector3(2.0, 3.05, AXIS.z - LOBBY - 1.2), LIGHT, 0.6, 3.0)
	kit.box(Vector3(-3.0, 3.25, AXIS.z - LOBBY - 1.42), Vector3(3.0, 4.15, AXIS.z - LOBBY - 1.34), Color(0.10, 0.25, 0.24))
	kit.words("PORT CONTROL", Vector3(0, 3.7, AXIS.z - LOBBY - 1.45), 0.5, GOLD, 1.5, 0.0, &"title")
	for side: float in [-1.0, 1.0]:
		standard(Vector3(side * 6.0, 0.06, 1.8), 4.0)
		civic.flag(Vector3(side * 11.5, 0.06, 2.0), 11.0, [Color(0.13, 0.36, 0.33), Color(0.93, 0.90, 0.80), Color(0.13, 0.36, 0.33)])
		bed(minf(side * 8.2, side * 15.0), 23.0, maxf(side * 8.2, side * 15.0), 24.4, 0.06)
		kit.prop(&"bench", Vector3(side * 12.6, 0.06, 7.4), 0.0)
		for z: float in [3.6, 22.4]:
			uplight(Vector3(side * 8.8, 0.06, z), AXIS + Vector3.UP * 30.0)


func _rim(where: Vector2, radius: float, colour: Color) -> void:
	for i in 32:
		_rod(polar(AXIS, TAU * i / 32.0, where.x, where.y), polar(AXIS, TAU * (i + 1) / 32.0, where.x, where.y), radius, colour, 4)


func _shaft() -> void:
	band(AXIS, 4.2, 6.2, 3.3, 41.2, 24, ASHLAR, 13)
	for i in 4:
		kit.wall(AXIS + Vector3(-3.0, 5.0 + i * 9.4, -3.0), AXIS + Vector3(3.0, 5.0 + (i + 1) * 9.4, 3.0), &"stone")
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		_rod(polar(AXIS, a, 4.25, 5.6), polar(AXIS, a, 3.35, 41.4), 0.34, TRIM, 6)
	for i in 4:  # a line of light between two ribs, from foot to head
		var a := TAU * i / 4.0
		var low := polar(AXIS, a, 4.24, 7.0)
		var high := polar(AXIS, a, 3.36, 40.6)
		var out := on_ring(Vector3.ZERO, a, 1.0).basis
		var right := out.x * 0.16
		_rod(low - right * 2.0, high - right * 2.0, 0.07, IRONWORK, 4)
		_rod(low + right * 2.0, high + right * 2.0, 0.07, IRONWORK, 4)
		const PIECES := 12
		for k in PIECES:
			var p := low.lerp(high, (k + 0.08) / PIECES)
			var q := low.lerp(high, (k + 0.92) / PIECES)
			lantern(p - right * 1.6 + out.z * 0.05, p + right * 1.6 + out.z * 0.05, q + right * 1.6 + out.z * 0.05, q - right * 1.6 + out.z * 0.05, 2.6)
	for y: float in [15.0, 24.0, 33.0]:
		var r := lerpf(4.2, 3.3, (y - 6.2) / 35.0)
		hoop(AXIS, r - 0.2, r + 0.34, y, y + 0.35, 24, BASALT, 16)
	# It opens like a flower under the room.
	band(AXIS, 3.3, 41.2, 4.6, 43.4, 32, BASALT, 16)
	band(AXIS, 4.6, 43.4, RAIL - 0.3, TOP - 0.4, 32, BASALT, 16)
	for i in SIDES:
		var a := TAU * (i + 0.5) / SIDES
		_rod(polar(AXIS, a, 3.4, 41.2), polar(AXIS, a, 4.75, 43.4), 0.16, GOLD, 5)
		_rod(polar(AXIS, a, 4.75, 43.4), polar(AXIS, a, RAIL - 0.2, TOP - 0.45), 0.16, GOLD, 5)


# --- The crown, from outside --------------------------------------------------------------------------------------

func _head() -> void:
	kit.column(AXIS + Vector3.UP * (TOP - 0.4), RAIL, RAIL, 0.38, TRIM, 32, 11, false)
	slab(AXIS, RAIL, TOP - 0.4, TOP)
	halo(AXIS, RAIL + 0.03, TOP - 0.34, TOP - 0.1, 48, Color(1.0, 0.66, 0.32), 0.5, 4.0)
	var w := half_at(GLASS)
	for i in SIDES:
		var side := _side(i, GLASS, TOP)
		var rail := _side(i, RAIL - 0.15, TOP)
		var r := half_at(RAIL - 0.15)
		for k in 7:
			_rod(rail * Vector3(lerpf(-r, r, k / 7.0), 0, 0), rail * Vector3(lerpf(-r, r, k / 7.0), 1.1, 0), 0.025, IRONWORK, 4)
		_rod(rail * Vector3(-r, 1.12, 0), rail * Vector3(r, 1.12, 0), 0.05, GOLD, 6)
		_rod(rail * Vector3(-r, 0.1, 0), rail * Vector3(r, 0.1, 0), 0.03, IRONWORK, 4)
		_stop(rail, Vector3(-r, 0, -0.08), Vector3(r, 1.2, 0.08), &"metal")
		if i == 12:  # the way out on to the gallery
			for s: float in [-1.0, 1.0]:
				_rod(side * Vector3(s * 0.95, 0, -0.1), side * Vector3(s * 0.95, TALL, -0.1), 0.08, GOLD, 6)
				_pane(side * Vector3(s * 0.95, 0, -0.1), side * Vector3(s * w, 0, -0.1), Vector3.UP * TALL)
				_stop(side, Vector3(minf(s * 0.95, s * w), 0, -0.2), Vector3(maxf(s * 0.95, s * w), TALL, 0.0), &"glass")
			_rod(side * Vector3(-0.95, 2.5, -0.1), side * Vector3(0.95, 2.5, -0.1), 0.06, GOLD, 6)
			lantern(side * Vector3(-0.95, 2.5, -0.1), side * Vector3(0.95, 2.5, -0.1), side * Vector3(0.95, TALL, -0.1), side * Vector3(-0.95, TALL, -0.1), 1.2, LIGHT, 0.5, 1.0)
			continue
		_tilted(side, Vector3(-w, 0, -0.25), Vector3(w, 0.8, 0.0), PANEL)
		_tilted(side, Vector3(-w, 0.8, -0.28), Vector3(w, 0.86, 0.04), GOLD)
		lantern(side * Vector3(-w, 0.86, -0.1), side * Vector3(w, 0.86, -0.1), side * Vector3(w, TALL, -0.1), side * Vector3(-w, TALL, -0.1), 1.0)
		_stop(side, Vector3(-w, 0, -0.25), Vector3(w, TALL, 0.0), &"glass")
	for i in SIDES:
		var post := on_ring(AXIS, TAU * (i + 0.5) / SIDES, GLASS / cos(PI / SIDES), TOP)
		_rod(post * Vector3(0, 0, -0.1), post * Vector3(0, TALL, -0.1), 0.07, TRIM, 6)
		_rod(post * Vector3(0, TALL - 0.5, 0), polar(AXIS, TAU * (i + 0.5) / SIDES, RAIL, TOP + TALL), 0.05, GOLD, 5)
	var eave := TOP + TALL
	hoop(AXIS, 3.0, RAIL + 0.3, eave, eave + 0.45, 32, TRIM)
	halo(AXIS, GLASS + 0.6, eave - 0.05, eave + 0.02, 32, LIGHT, 0.5, 3.0)
	band(AXIS, RAIL, eave + 0.45, 7.0, eave + 1.6, 32, COPPER, SHEET)
	band(AXIS, 7.0, eave + 1.6, 2.6, eave + 3.1, 32, COPPER, SHEET)
	_rim(Vector2(RAIL + 0.3, eave + 0.45), 0.09, GOLD)
	for i in SIDES:
		var a := TAU * (i + 0.5) / SIDES
		_rod(polar(AXIS, a, RAIL, eave + 0.5), polar(AXIS, a, 7.0, eave + 1.65), 0.1, COPPER_DARK, 4)
		_rod(polar(AXIS, a, 7.0, eave + 1.65), polar(AXIS, a, 2.6, eave + 3.15), 0.1, COPPER_DARK, 4)
	ring(AXIS, 0.0, 2.7, eave + 3.1, 24, COPPER_DARK)
	kit.wall(AXIS + Vector3(-7.0, eave, -7.0), AXIS + Vector3(7.0, eave + 1.5, 7.0), &"metal")
	kit.wall(AXIS + Vector3(-2.6, eave + 1.5, -2.6), AXIS + Vector3(2.6, eave + 3.1, 2.6), &"metal")
	_parts.movers.append([&"radar", kit.site.front * Transform3D(Basis.IDENTITY, AXIS + Vector3.UP * (eave + 3.1))])
	var mast := AXIS + Vector3(0, eave + 3.1, 1.9)
	_rod(mast, mast + Vector3.UP * 12.0, 0.13, IRONWORK, 6)
	for y: float in [7.0, 9.0]:
		_rod(mast + Vector3(-1.5, y, 0), mast + Vector3(1.5, y, 0), 0.05, IRONWORK, 5)
	for at: Vector3 in [Vector3(0, 12.1, 0), Vector3(-1.5, 7.15, 0), Vector3(1.5, 7.15, 0)]:
		_globe(mast + at, 0.2, 1.5, 5.0, Color(1.0, 0.10, 0.06))


# --- The room at its foot -----------------------------------------------------------------------------------------

func _lobby() -> void:
	const DARK_STONE := Color(0.15, 0.17, 0.18)
	ring(AXIS, 0.0, LOBBY + 0.3, FLOOR + 0.012, 32, Color(0.52, 0.48, 0.41), 1)
	ring(AXIS, 5.4, 5.6, FLOOR + 0.02, 48, GOLD)
	ring(AXIS, 7.2, 7.7, FLOOR + 0.018, 48, DARK_STONE, 1)
	ring(AXIS, 1.3, LOBBY + 0.3, FLOOR + LOBBY_TALL - 0.1, 32, Color(0.70, 0.60, 0.45), 11, true)
	for i in SIDES:
		var a := TAU * (i + 0.5) / SIDES
		_rod(polar(AXIS, a, 2.4, FLOOR + LOBBY_TALL - 0.2), polar(AXIS, a, LOBBY - 0.2, FLOOR + LOBBY_TALL - 0.2), 0.11, WOOD_DARK, 4)
	_core(FLOOR, FLOOR + LOBBY_TALL, Color(0.52, 0.47, 0.38))
	# The guard's desk.
	_turned(Vector3(5.1, FLOOR, 9.1), 225.0, func() -> void:
		_block(Vector3(-1.5, 0, -0.35), Vector3(1.5, 1.05, 0.2), WOOD_DARK)
		_box(Vector3(-1.6, 1.05, -0.45), Vector3(1.6, 1.11, 0.35), Color(0.13, 0.14, 0.15), 1)
		_screen(Vector3(-0.8, 1.11, 0.1), 180.0)
		_lamp_stand(Vector3(1.1, 1.11, 0.0)))
	# The port as a model on a table: piers, water, and ships as long as a finger.
	var at := Vector3(-5.0, FLOOR, 14.2)
	_block(at + Vector3(-1.1, 0, -2.0), at + Vector3(1.1, 0.8, 2.0), WOOD_DARK)
	_box(at + Vector3(-1.15, 0.8, -2.05), at + Vector3(1.15, 0.84, 2.05), GOLD)
	_box(at + Vector3(-1.08, 0.84, -1.98), at + Vector3(1.08, 0.86, 1.98), Color(0.06, 0.22, 0.27))
	_box(at + Vector3(-1.08, 0.86, -1.98), at + Vector3(1.08, 0.91, -1.1), Color(0.42, 0.50, 0.32))
	for i in 3:
		var x: float = [-0.62, 0.05, 0.68][i]
		_box(at + Vector3(x - 0.2, 0.86, -1.2), at + Vector3(x + 0.2, 0.92, [0.6, 1.1, 0.9][i]), Color(0.60, 0.58, 0.53))
		for k in 4:
			_box(at + Vector3(x - 0.13, 0.92, -0.9 + k * 0.4), at + Vector3(x + 0.1, 0.97 + 0.03 * ((i + k) % 3), -0.7 + k * 0.4), [RUST, TEAL, CREAM, GOLD][(i + k) % 4])
		_box(at + Vector3(x + 0.24, 0.86, -0.5 + i * 0.2), at + Vector3(x + 0.31, 0.92, 0.3 + i * 0.25), [Color(0.5, 0.14, 0.1), CREAM, Color(0.12, 0.2, 0.3)][i])
	_drum(at + Vector3(0.05, 0.92, 1.0), 0.03, 0.34, CREAM, 8)
	_drum(at + Vector3(0.05, 1.24, 1.0), 0.07, 0.05, TEAL, 10)
	screen(at + Vector3(-1.1, 0.84, -2.0), at + Vector3(1.1, 0.84, -2.0), 0.35, GOLD, 1, false)
	screen(at + Vector3(-1.1, 0.84, 2.0), at + Vector3(1.1, 0.84, 2.0), 0.35, GOLD, 1, false)
	_lamps.append(at + Vector3(0, 3.6, 0))
	_bench_of(Vector3(4.9, FLOOR, 17.6), -40.0)
	kit.words("THE BASINS OF TARROWMOUTH", at + Vector3(1.17, 0.62, 0), 0.14, GOLD, 0.8, -90.0, &"title")
	_lamps.append(Vector3(0, FLOOR + 3.9, 8.2))
	_lamps.append(Vector3(4.8, FLOOR + 3.9, 11.0))
	_lamps.append(Vector3(2.0, FLOOR + 3.9, 18.6))
	halo(AXIS, 2.95, FLOOR + LOBBY_TALL - 0.35, FLOOR + LOBBY_TALL - 0.2, 24, WARM, 1.6, 1.6)


func _bench_of(at: Vector3, degrees: float) -> void:
	_turned(at, degrees, func() -> void:
		_block(Vector3(-1.1, 0, -0.24), Vector3(1.1, 0.45, 0.24), WOOD_DARK)
		_box(Vector3(-1.1, 0.45, -0.24), Vector3(1.1, 0.5, 0.24), Color(0.13, 0.30, 0.28)))


## The block with the lift in it, open to the front where the doors are.
func _core(low: float, high: float, colour: Color) -> void:
	for side: float in [-1.0, 1.0]:
		_block(Vector3(minf(side * 1.2, side * 2.3), low, CORE), Vector3(maxf(side * 1.2, side * 2.3), high, CAB.end.z + 0.4), colour)
		_box(Vector3(minf(side * 1.02, side * 1.22), low, CORE - 0.06), Vector3(maxf(side * 1.02, side * 1.22), low + HEAD, CORE), GOLD)
	_box(Vector3(-1.2, low + HEAD, CORE), Vector3(1.2, high, CAB.end.z + 0.4), colour)
	_wall(Vector3(-1.2, low + HEAD + 0.05, CORE), Vector3(1.2, high, CORE + 0.3))
	_block(Vector3(-1.2, low, CAB.end.z + 0.08), Vector3(1.2, low + HEAD, CAB.end.z + 0.4), colour)
	_box(Vector3(-1.22, low + HEAD, CORE - 0.06), Vector3(1.22, low + HEAD + 0.14, CORE), GOLD)


func _lift_cab(up: float) -> void:
	var low := CAB.position + Vector3(0, up + FLOOR, 0)
	var high := CAB.end + Vector3(0, up + FLOOR, 0)
	_box(Vector3(low.x, low.y - 0.04, CORE), Vector3(high.x, low.y + 0.014, high.z), Color(0.13, 0.28, 0.27), 11, 63 - 8)
	_box(Vector3(low.x, high.y, CORE + 0.01), Vector3(high.x, high.y + 0.05, high.z), CREAM)
	strip(Vector3(-0.8, high.y - 0.03, low.z + 0.3), Vector3(0.8, high.y - 0.01, high.z - 0.3), 1.8)
	for side: float in [-1.0, 1.0]:
		var x := side * 1.2
		_box(Vector3(minf(x, x - side * 0.03), low.y, CORE + 0.2), Vector3(maxf(x, x - side * 0.03), high.y, high.z), OAK)
		_rod(Vector3(x - side * 0.08, low.y + 0.95, low.z + 0.2), Vector3(x - side * 0.08, low.y + 0.95, high.z - 0.1), 0.02, GOLD, 6)
	_box(Vector3(low.x, low.y, high.z - 0.02), Vector3(high.x, high.y, high.z + 0.06), OAK)
	_wall(Vector3(low.x, high.y, CORE), Vector3(high.x, high.y + 0.2, high.z))
	for i in 2:
		strip(Vector3(1.155, low.y + 1.05 + i * 0.22, low.z + 0.35), Vector3(1.168, low.y + 1.13 + i * 0.22, low.z + 0.43), 2.0)


# --- The watch room -----------------------------------------------------------------------------------------------

func _watch_room() -> void:
	ring(AXIS, 0.0, GLASS + 0.2, TOP + 0.012, 32, Color(0.10, 0.21, 0.21))
	ring(AXIS, 5.0, 5.12, TOP + 0.02, 48, GOLD)
	ring(AXIS, 1.3, GLASS + 0.3, TOP + TALL - 0.02, 32, Color(0.22, 0.24, 0.24), 11, true)
	_core(TOP, TOP + TALL, Color(0.20, 0.24, 0.24))
	for i in SIDES:
		var a := TAU * (i + 0.5) / SIDES
		_rod(polar(AXIS, a, 2.6, TOP + TALL - 0.1), polar(AXIS, a, GLASS, TOP + TALL - 0.1), 0.08, GOLD, 4)
	halo(AXIS, 3.3, TOP + TALL - 0.16, TOP + TALL - 0.08, 32, WARM, 1.3, 1.3)
	# Desks along the glass, save before the two ways through.
	for i in SIDES:
		if i in [3, 4, 5, 11, 12, 13]:
			continue
		var side := _side(i, GLASS - 0.3, TOP)
		var w := half_at(GLASS - 1.1)
		_tilted(side, Vector3(-w, 0.0, -0.85), Vector3(w, 0.7, -0.05), PANEL)
		_tilted(side, Vector3(-w, 0.7, -0.95), Vector3(w, 0.75, 0.0), WOOD_DARK)
		_stop(side, Vector3(-w, 0, -0.9), Vector3(w, 0.9, 0.0), &"metal")
		var lean := side * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.78, -0.35))
		for x: float in [-0.72, 0.0, 0.72]:
			_tilted(lean, Vector3(x - 0.33, 0.0, -0.03), Vector3(x + 0.33, 0.42, 0.03), Color(0.06, 0.07, 0.07))
			_plot(lean * Transform3D(Basis(Vector3.UP, PI), Vector3(x, 0.21, -0.035)), (i * 3 + int(x * 2.0)) % 4)
		for k in 12:  # keys and lamps
			var key := side * Vector3(-0.9 + k * 0.16, 0.755, -0.75)
			if k % 3 == 0:
				_parts.light(_xf, key - Vector3(0.02, 0, 0.02), key + Vector3(0.02, 0.015, 0.02), [Color(1, 0.3, 0.15), SCREEN, Color(1, 0.75, 0.3)][(k + i) % 3], 2.0, 2.4)
			else:
				_box(key - Vector3(0.035, 0, 0.035), key + Vector3(0.035, 0.012, 0.035), CREAM)
	# The great round plan behind the lift, with every basin on it.
	var at := Vector3(0, TOP, 17.6)
	_drum(at, 1.15, 0.85, PANEL, 24)
	_drum(at + Vector3.UP * 0.85, 1.2, 0.05, GOLD, 24)
	_drum(at + Vector3.UP * 0.9, 1.1, 0.012, Color(0.02, 0.08, 0.08), 24)
	_wall(at + Vector3(-0.9, 0, -0.9), at + Vector3(0.9, 0.9, 0.9))
	for r: float in [0.3, 0.6, 0.9]:
		for k in 24:
			if k % 2 == 0:
				var p := polar(at, TAU * k / 24.0, r, 0.913)
				_parts.light(_xf, p - Vector3(0.015, 0, 0.015), p + Vector3(0.015, 0.006, 0.015), SCREEN, 1.6, 1.6)
	for k in 9:
		var p := polar(at, k * 2.4, 0.2 + 0.09 * k, 0.913)
		_parts.light(_xf, p - Vector3(0.03, 0, 0.05), p + Vector3(0.03, 0.012, 0.05), Color(1.0, 0.7, 0.3), 2.0, 2.0)
	# The frames of the ships' boards, one on either side of the lift.
	for side: float in [-1.0, 1.0]:
		_box(Vector3(minf(side * 2.3, side * 2.36), TOP + 1.05, 11.75), Vector3(maxf(side * 2.3, side * 2.36), TOP + 2.55, 14.35), Color(0.07, 0.085, 0.09))
		for y: float in [1.0, 2.55]:
			_box(Vector3(minf(side * 2.3, side * 2.39), TOP + y, 11.7), Vector3(maxf(side * 2.3, side * 2.39), TOP + y + 0.06, 14.4), GOLD)
	for i in [1, 7, 9, 15]:
		_lamps.append(polar(AXIS, TAU * i / SIDES, 5.6, TOP + TALL - 0.2))
	_big_telescope(TELESCOPE)


## A screen with something on it: an echo, a list, a curve, a chart. at: its middle, looking along -z.
func _plot(at: Transform3D, kind: int) -> void:
	var dot := func(x: float, y: float, w: float, h: float, colour: Color) -> void:
		_parts.light(_xf * at, Vector3(x - w, y - h, -0.004), Vector3(x + w, y + h, 0.0), colour, 1.1, 1.2)
	match kind:
		0:
			for k in 14:
				var a := TAU * k / 14.0
				dot.call(cos(a) * 0.15, sin(a) * 0.15, 0.008, 0.008, SCREEN)
			dot.call(0.05, 0.07, 0.012, 0.012, Color(1.0, 0.7, 0.3))
			dot.call(-0.07, -0.03, 0.012, 0.012, Color(1.0, 0.7, 0.3))
		1:
			for k in 6:
				dot.call(-0.05 + 0.02 * (k % 3), 0.15 - k * 0.055, 0.2 - 0.03 * (k % 3), 0.009, Color(1.0, 0.78, 0.4))
		2:
			for k in 16:
				dot.call(-0.27 + k * 0.036, 0.1 * sin(k * 0.55), 0.016, 0.01, SCREEN)
		_:
			for k in 5:
				dot.call(-0.2 + k * 0.1, -0.13 + 0.03 * ((k * 2) % 5), 0.03, 0.05 + 0.02 * (k % 3), Color(0.35, 0.65, 0.95))


func _big_telescope(at: Vector3) -> void:
	kit.column(at, 0.3, 0.22, 0.16, IRONWORK, 12, 11, false)
	kit.column(at, 0.07, 0.06, 1.25, IRONWORK, 10, 11, false)
	kit.wall(at - Vector3(0.2, 0, 0.2), at + Vector3(0.2, 1.3, 0.2), &"metal")
	var back := at + Vector3(0, 1.38, -0.55)
	var tip := at + Vector3(0, 1.30, 0.75)
	for piece: Array in [[0.0, 0.16, 0.05], [0.12, 0.55, 0.075], [0.5, 1.0, 0.1]]:
		_rod(back.lerp(tip, piece[0]), back.lerp(tip, piece[1]), piece[2], GOLD, 12)
	_rod(back.lerp(tip, 0.97), back.lerp(tip, 1.02), 0.115, IRONWORK, 12)


func _people() -> void:
	for i: int in [0, 2, 7, 8, 9, 14]:
		var chair := _side(i, GLASS - 1.95, TOP)
		_turned(chair.origin, rad_to_deg(TAU * i / SIDES) - 90.0, func() -> void:
			_drum(Vector3.ZERO, 0.26, 0.04, IRON, 10)
			_rod(Vector3.ZERO, Vector3(0, 0.44, 0), 0.03, IRON, 6)
			_box(Vector3(-0.22, 0.44, -0.22), Vector3(0.22, 0.5, 0.22), Color(0.14, 0.24, 0.24))
			_box(Vector3(-0.2, 0.62, 0.2), Vector3(0.2, 1.0, 0.25), Color(0.14, 0.24, 0.24)))
		kit.spot(chair.origin, rad_to_deg(TAU * i / SIDES) - 90.0, [&"Sitting_Idle", &"Sitting_Talking"][i % 2], &"office", Vector2(0, 24), 0.85 if i % 3 else 0.6, 0, false)
	kit.spot(Vector3(1.8, TOP, 18.4), 65.0, &"Idle_FoldArms", &"office", Vector2(0, 24), 0.9, 0, false)
	kit.spot(Vector3(3.3, TOP, 22.9), 180.0, &"Idle_Rail", &"office", Vector2(7, 22), 0.6)
	kit.spot(Vector3(4.9, FLOOR, 17.6), -40.0, &"Sitting_Idle", &"dockworker", Vector2(7, 20), 0.5, 0, false)
