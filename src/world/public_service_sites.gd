class_name PublicServiceSites
extends RefCounted
## Southside Infirmary, the fire station and Skelmar Constabulary: newer than the old city, in render, brick and dark metal.
## In the space of the site: z away from the road, +x to the left of whoever looks at it.

const RENDER := Color(0.94, 0.93, 0.89)
const TEAL := Color(0.10, 0.34, 0.36)
const RED := Color(0.56, 0.09, 0.07)
const BRICK := Color(0.95, 0.86, 0.80)  # on layer 4
const ASPHALT := 18
const TARMAC := Color(0.76, 0.86, 0.98)  # on that layer
const FLOOR := Color(0.78, 0.80, 0.76)
const CREAM := Color(0.88, 0.87, 0.80)
const WARD := Vector2(8.0, 20.0)
const FAR_RENDER := Color(0.70, 0.70, 0.67)
const FAR_ROOF := Color(0.32, 0.33, 0.34)


static func plan(map: WorldMap, site: WorldMap.Site) -> void:
	var w := site.width * 0.5
	match site.kind:
		&"hospital":
			CourtSites.clear(site, -w, -0.5, w, 36.5)
			CourtSites.clear_path(site, HOSPITAL_WALK, 1.8)
			site.mouths.append_array([Vector2(-29, -22), Vector2(21, 28)])
			CivicKit.far_mass(site, Vector3(-22, 0, 20), Vector3(12, 18.6, 34), FAR_RENDER, 3.7, 3.4, 0.6)
			CivicKit.far_mass(site, Vector3(12, 0, 13), Vector3(31, 11.2, 36), FAR_RENDER, 3.7, 3.2, 0.6)
			for i in 5:
				CourtSites.park_car(map, site, -31.0 + i * 2.8, 15.4, 0.0)
			for i in 2:
				CourtSites.park_car(map, site, 17.6 + i * 4.4, 9.8, 180.0, &"ambulance")
			for at: Array in [[&"fig", -28.0, 41.0, 0.9], [&"fig", -10.0, 45.0, 0.8], [&"parasol", 8.0, 43.0, 0.7], [&"fig", 24.0, 45.0, 0.95], [&"shrub", -18.0, 39.0, 1.2],
					[&"shrub", 1.0, 48.0, 1.1], [&"shrub", 17.0, 40.0, 1.2], [&"fig", -14.0, 4.6, 0.6], [&"fig", 9.0, 4.6, 0.6]]:
				CourtSites.tree(map, site, at[0], at[1], at[2], at[3])
			CourtSites.walk(map, site, HOSPITAL_WALK)
		&"fire_station":
			CourtSites.clear(site, -w, -0.5, w, site.depth)
			site.mouths.append(Vector2(-3.5, 14.5))
			CivicKit.far_mass(site, Vector3(-3.4, 0, 11), Vector3(15.4, 7.0, 26), Color(0.42, 0.24, 0.19), 7.0, 4.0, 0.2)
			CivicKit.far_mass(site, Vector3(-17, 0, 12), Vector3(-3.4, 7.6, 25), Color(0.42, 0.24, 0.19), 3.8, 3.4)
			CivicKit.far_mass(site, Vector3(-17, 0, 21), Vector3(-12.6, 19.0, 25.4), Color(0.42, 0.24, 0.19), 19.0, 4.4, 0.0)
			CourtSites.park_car(map, site, 17.0, 22.0, 0.0)
		&"police":
			CourtSites.clear(site, -w, -0.5, w, site.depth)
			site.mouths.append(Vector2(9.5, 17.5))
			CivicKit.far_mass(site, Vector3(-17, 0, 10), Vector3(8, 11.2, 22), Color(0.62, 0.58, 0.50), 3.7, 3.2)
			for i in 4:
				CourtSites.park_car(map, site, 16.4, 11.6 + i * 3.6, 90.0, &"patrol")
			CourtSites.park_car(map, site, 9.6, 26.6, 90.0, &"van")
			CourtSites.tree(map, site, &"fig", -15.0, 5.0, 0.6)
			CourtSites.tree(map, site, &"fig", 4.0, 5.0, 0.6)


const HOSPITAL_WALK: PackedVector2Array = [Vector2(-30, 38), Vector2(-22, 43), Vector2(-8, 40), Vector2(4, 46), Vector2(16, 44), Vector2(28, 39.5)]
const LOBBY_LOW := Vector3(-12.0, 0.05, 10.5)
const LOBBY_HIGH := Vector3(4.0, 4.05, 20.0)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	match site.kind:
		&"hospital":
			return {site.id: SiteKit.describe(site, LOBBY_LOW + Vector3(0.3, 0, 0.3), LOBBY_HIGH - Vector3(0.3, 0, 0.3), Vector3(-4, 0.05, 10.5),
				Vector3(-4, 0.05, 15.1), 180.0, Vector3(-4, 0.05, 17.3), 0.0)}
		&"fire_station":
			return {site.id: SiteKit.describe(site, Vector3(-3.0, 0.05, 11.4), Vector3(15.0, 6.0, 25.6), Vector3(0.0, 0.05, 11.0),
				Vector3(-1.4, 0.05, 20.4), 180.0, Vector3(-1.4, 0.05, 22.6), 0.0)}
	return {}


static func draw(kit: CivicKit) -> void:
	match kit.site.kind:
		&"hospital": hospital(kit)
		&"fire_station": fire_station(kit)
		&"police": constabulary(kit)


## Flat roof with a parapet and what stands on it.
static func _flat_roof(kit: CivicKit, x0: float, x1: float, z0: float, z1: float, y: float, colour: Color) -> void:
	kit.box(Vector3(x0, y, z0), Vector3(x1, y + 0.13, z1), Color(0.44, 0.45, 0.45), 12, 4)
	for run: Array in [[x0, x1, z0, z0 + 0.25], [x0, x1, z1 - 0.25, z1], [x0, x0 + 0.25, z0 + 0.25, z1 - 0.25], [x1 - 0.25, x1, z0 + 0.25, z1 - 0.25]]:
		kit.block(Vector3(run[0], y, run[2]), Vector3(run[1], y + 0.7, run[3]), colour)
		kit.box(Vector3(run[0] - 0.05, y + 0.7, run[2] - 0.05), Vector3(run[1] + 0.05, y + 0.78, run[3] + 0.05), SiteKit.DARK)


static func _roof_plant(kit: CivicKit, at: Vector3) -> void:
	kit.box(at, at + Vector3(2.4, 1.5, 1.7), SiteKit.STEEL, 8)
	kit.box(at + Vector3(0.2, 1.5, 0.2), at + Vector3(1.0, 1.65, 1.0), SiteKit.DARK)
	kit.column(at + Vector3(3.4, 0, 0.8), 0.28, 0.28, 1.3, SiteKit.STEEL, 10, 11, false)
	kit.column(at + Vector3(3.4, 1.3, 0.8), 0.42, 0.3, 0.2, SiteKit.STEEL, 10, 11, false)


## White lines for cars side by side along x.
static func _bays(kit: CivicKit, x0: float, count: int, wide: float, z0: float, z1: float, high := 0.055) -> void:
	for i in count + 1:
		kit.stripe(x0 + i * wide - 0.05, z0, x0 + i * wide + 0.05, z1, Color(0.90, 0.90, 0.86), high)


# --- Southside Infirmary -------------------------------------------------------------------------------------------

static func hospital(kit: CivicKit) -> void:
	kit.drape(-33.0, 0.0, 33.0, 8.0, TARMAC, ASPHALT)
	kit.paving(-34.0, 8.0, 32.0, 20.0, TARMAC, ASPHALT)
	kit.paving(-34.0, 20.0, 34.0, 36.0, CivicKit.FLAGS, 13)
	kit.dropped_kerb(-29.0, -22.0)
	kit.dropped_kerb(21.0, 28.0)
	# An island of green between the drive and the street, and the raised walk before the doors.
	kit.block(Vector3(-19.0, -0.5, 2.6), Vector3(17.0, 0.24, 5.6), CivicKit.TRIM_STONE, 11, &"stone")
	kit.box(Vector3(-18.8, 0.2, 2.8), Vector3(16.8, 0.3, 5.4), Color(0.55, 0.7, 0.42), 23, 4)
	for x: float in [-16.0, -8.0, 3.0, 12.0]:
		kit.flowers(Vector3(x - 1.8, 0.26, 4.0), Vector3(x + 1.8, 0.26, 4.0))
	kit.block(Vector3(-15.0, -0.4, 8.6), Vector3(12.4, 0.05, 20.2), CivicKit.FLAGS, 13, &"stone")
	# The tall ward block, with a stair tower of glass at its end.
	kit.wall_paint(RENDER, 11, Color(0.80, 0.80, 0.76), TEAL)
	kit.mass(Vector3(-22, 0.04, 20.0), Vector3(12, 18.54, 34.0), 5, 3.4, [&"window_wide"], [&"window"], [&"window_wide", &"window_wide", &"window"])
	for level in 5:
		kit.slab(-22, 12, 20.0, 34.0, 0.04 + 3.7 * level, 0.22, 0.06, TEAL if level == 0 else Color(0.80, 0.80, 0.76))
	_flat_roof(kit, -22, 12, 20, 34, 18.54, RENDER)
	_roof_plant(kit, Vector3(-18, 18.6, 27))
	_roof_plant(kit, Vector3(-8, 18.6, 28))
	kit.block(Vector3(3.5, 18.54, 24.0), Vector3(8.5, 21.3, 30.0), RENDER)
	kit.slab(3.5, 8.5, 24.0, 30.0, 21.3, 0.15, 0.1, SiteKit.DARK)
	kit.block(Vector3(-25.4, 0.04, 21.4), Vector3(-22.0, 19.8, 27.0), TEAL)
	kit.wall_paint(TEAL, 11, TEAL, SiteKit.DARK)
	kit.facade(Vector3(-22.3, 0.04, 21.37), Vector3(-25.1, 0.04, 21.37), 5, 3.8, 2.8, [&"curtain"])
	kit.facade(Vector3(-25.43, 0.04, 21.7), Vector3(-25.43, 0.04, 26.7), 5, 3.8, 2.5, [&"curtain"])
	kit.box(Vector3(-25.5, 19.8, 21.3), Vector3(-21.9, 19.95, 27.1), SiteKit.DARK)
	# The name in lit letters over the wards.
	for x: float in [-13.0, -4.0, 5.0]:
		kit.rod(Vector3(x, 19.2, 20.3), Vector3(x, 21.4, 20.3), 0.05, SiteKit.DARK)
	for y: float in [19.75, 21.2]:
		kit.rod(Vector3(-15.5, y, 20.25), Vector3(7.5, y, 20.25), 0.04, SiteKit.DARK)
	kit.words("SOUTHSIDE INFIRMARY", Vector3(-4.0, 20.45, 20.15), 1.5, Color(0.72, 0.95, 0.92), 2.4)
	# The emergency wing with its canopy, three floors, and the helicopter deck on its roof.
	kit.wall_paint(RENDER, 11, Color(0.80, 0.80, 0.76), TEAL)
	kit.facade(Vector3(31, 0.04, 13), Vector3(12, 0.04, 13), 1, 3.7, 3.8, [&"window_wide", &"roller", &"door_double", &"roller", &"window_wide"])
	kit.facade(Vector3(31, 3.74, 13), Vector3(12, 3.74, 13), 2, 3.7, 3.8, [&"window_wide"])
	kit.facade(Vector3(31, 0.04, 36), Vector3(31, 0.04, 13), 3, 3.7, 3.3, [&"window"])
	kit.facade(Vector3(12, 0.04, 36), Vector3(31, 0.04, 36), 3, 3.7, 3.8, [&"window"])
	kit.facade(Vector3(12, 0.04, 13), Vector3(12, 0.04, 20), 3, 3.7, 3.5, [&"window"])
	kit.facade(Vector3(12, 0.04, 34), Vector3(12, 0.04, 36), 3, 3.7, 2.0, [&"blank"])
	kit.wall(Vector3(12, 0.04, 13), Vector3(31, 11.2, 36), &"stone")
	for level in 3:
		kit.slab(12, 31, 13, 36, 0.04 + 3.7 * level, 0.22, 0.06, RED if level == 0 else Color(0.80, 0.80, 0.76))
	_flat_roof(kit, 12, 31, 13, 36, 11.14, RENDER)
	_helipad(kit, Vector3(21.5, 12.7, 24.5))
	kit.box(Vector3(12.6, 4.1, 5.8), Vector3(30.4, 4.5, 13.0), RENDER)
	kit.box(Vector3(12.5, 4.0, 5.7), Vector3(30.5, 4.6, 5.86), RED)
	kit.wall(Vector3(12.6, 4.1, 5.8), Vector3(30.4, 4.5, 13.0))
	for x: float in [13.4, 29.6]:
		kit.column(Vector3(x, 0.0, 6.6), 0.16, 0.16, 4.1, SiteKit.STEEL, 12)
		kit.column(Vector3(x, 0.0, 6.6), 0.24, 0.24, 0.9, Color(0.86, 0.68, 0.12), 12, 11, false)
	kit.words("EMERGENCY", Vector3(21.5, 4.85 + 0.25, 5.75), 0.75, Color(1.0, 0.35, 0.28), 3.0)
	for x: float in [17.0, 26.0]:
		kit.light(Vector3(x - 1.2, 4.06, 8.8), Vector3(x + 1.2, 4.1, 9.2), Color(0.9, 0.96, 1.0), 0.6, 4.0)
	kit.stripe(15.2, 7.0, 15.35, 12.4, Color(0.86, 0.68, 0.12))
	for i in 3:
		kit.stripe(15.35 + i * 4.4, 7.0, 15.45 + i * 4.4, 12.4, Color(0.86, 0.68, 0.12))
	# The glazed hall with the reception in front of the wards.
	_lobby(kit)
	# Car park, disabled bays, signs.
	_bays(kit, -32.4, 5, 2.8, 12.8, 17.8)
	for i in 5:
		kit.block(Vector3(-31.9 + i * 2.8, 0.04, 18.2), Vector3(-30.1 + i * 2.8, 0.15, 18.4), Color(0.75, 0.75, 0.72))
	kit.hedge(Vector3(-33.6, 0.0, 19.4), Vector3(-18.0, 0.0, 19.4), 1.1)
	_sign_post(kit, Vector3(-20.6, kit.ground(-20.6, 1.6) + 0.18, 1.6), ["Main entrance", "Visitors' cars", "Emergency"], TEAL)
	_sign_post(kit, Vector3(19.4, kit.ground(19.4, 1.6) + 0.18, 1.6), ["Emergency", "Ambulances only"], RED)
	kit.lamp(Vector3(-20.0, 0.04, 9.6))
	kit.lamp(Vector3(-1.0, 0.24, 3.0))
	kit.lamp(Vector3(12.0, 0.04, 7.4))
	kit.bikes(Vector3(8.4, 0.05, 11.2), 0.0, 6)
	kit.bench(Vector3(-13.4, 0.05, 11.4), 0.0, WARD, 0.45)
	kit.bench(Vector3(6.0, 0.05, 16.0), 270.0, WARD, 0.4, 0, &"nurse")
	kit.prop(&"bin", Vector3(-14.4, 0.05, 9.4))
	kit.prop(&"bin", Vector3(5.2, 0.05, 9.4))
	for x: float in [-11.2, 3.2]:
		kit.prop(&"planter", Vector3(x, 0.05, 9.4))
	# Behind: the garden for patients and their visitors.
	kit.path(HOSPITAL_WALK, 1.8)
	kit.path(PackedVector2Array([Vector2(-4, 36), Vector2(-4, 41.0)]), 1.8)
	for at: Array in [[-26.0, 38.8, 0.0], [-13.0, 39.6, 0.0], [-2.0, 45.6, 0.0], [11.0, 42.6, 0.0]]:
		kit.bench(Vector3(at[0], kit.ground(at[0], at[1]), at[1]), 180.0, Vector2(9.0, 19.0), 0.4)
	kit.flowers(Vector3(-18.0, -0.12, 46.0), Vector3(-12.0, -0.12, 46.4))
	kit.flowers(Vector3(6.0, -0.12, 40.0), Vector3(12.0, -0.12, 39.6))
	kit.fence(Vector3(-34.8, -0.14, 51.8), Vector3(34.8, -0.14, 51.8), 1.5, SiteKit.DARK)
	kit.prop(&"cabinet", Vector3(20.0, 0.04, 36.6))
	kit.prop(&"gas", Vector3(26.0, 0.04, 36.7))
	kit.prop(&"skip", Vector3(32.6, 0.04, 28.0))
	kit.box(Vector3(-5.0, 0.04, 34.04), Vector3(-3.0, 2.5, 34.1), TEAL)  # the door to the garden
	kit.box(Vector3(-5.6, 2.6, 34.04), Vector3(-2.4, 2.75, 35.4), SiteKit.DARK)
	# Those who work here and those who come to see someone.
	kit.spot(Vector3(19.4, 0.05, 11.9), 320.0, &"Idle_Talking", &"nurse", Vector2(0, 24), 0.6, 0, false)
	kit.spot(Vector3(18.6, 0.05, 12.2), 120.0, &"Idle_FoldArms", &"nurse", Vector2(6, 23), 0.6, 0, false)
	kit.spot(Vector3(9.8, 0.05, 19.0), 0.0, &"Idle_TalkingPhone", &"nurse", Vector2(6, 22), 0.6)
	kit.spot(Vector3(-13.0, 0.05, 9.6), 200.0, &"Idle_TalkingPhone", &"civilian", WARD, 0.4)
	kit.spot(Vector3(1.6, 0.05, 9.5), 60.0, &"Idle_Talking", &"civilian", WARD, 0.5)
	kit.spot(Vector3(0.6, 0.05, 9.9), 245.0, &"Stand", &"office", WARD, 0.5)
	CourtSites.beat(kit, [Vector2(-24, 41.6), Vector2(-9, 40.2), Vector2(4, 46), Vector2(-9, 40.4)], 0.8, 0.5, &"civilian", Vector2(9.0, 18.0), 0.7)
	CourtSites.beat(kit, [Vector2(12.0, 9.9), Vector2(-3.0, 9.9), Vector2(-4.0, 9.4), Vector2(12.0, 9.4)], 1.6, 0.3, &"nurse", Vector2(6.0, 22.0), 0.8)


## A board on two legs, lit from within, read from the road.
static func _sign_post(kit: CivicKit, at: Vector3, lines: Array, colour: Color) -> void:
	var high := 0.5 * lines.size() + 0.2
	for x: float in [-1.1, 1.1]:
		kit.rod(at + Vector3(x, -0.2, 0), at + Vector3(x, 1.0 + high, 0), 0.05, SiteKit.STEEL, 6)
	kit.block(at + Vector3(-1.3, 1.0, -0.07), at + Vector3(1.3, 1.0 + high, 0.07), colour, 11, &"metal")
	for i in lines.size():
		var y := 1.0 + high - 0.35 - i * 0.5
		kit.words(lines[i], at + Vector3(0.0, y, -0.085), minf(0.25, 3.3 / (lines[i] as String).length()), Color(0.95, 0.96, 0.94), 0.9)


static func _helipad(kit: CivicKit, at: Vector3) -> void:
	for x: float in [-6.0, 6.0]:
		for z: float in [-6.0, 6.0]:
			kit.rod(at + Vector3(x, -1.6, z), at + Vector3(x, 0, z), 0.12, SiteKit.STEEL, 6)
	kit.box(at + Vector3(-7.6, -0.3, -7.6), at + Vector3(7.6, 0, 7.6), Color(0.34, 0.36, 0.37), 12)
	kit.wall(at + Vector3(-7.6, -0.3, -7.6), at + Vector3(7.6, 0, 7.6))
	for i in 32:
		var a := TAU * i / 32.0
		var b := TAU * (i + 1) / 32.0
		var p := Vector3(cos(a), 0, -sin(a))
		var q := Vector3(cos(b), 0, -sin(b))
		var up := at + Vector3.UP * 0.02
		kit.face(up + p * 5.4, up + p * 5.9, up + q * 5.9, up + q * 5.4, Color(0.95, 0.95, 0.90))
	for bar: Array in [[-1.5, -1.05, -2.0, 2.0], [1.05, 1.5, -2.0, 2.0], [-1.05, 1.05, -0.24, 0.24]]:
		kit.box(at + Vector3(bar[0], 0.0, bar[2]), at + Vector3(bar[1], 0.025, bar[3]), Color(0.95, 0.95, 0.90), 11, 4)
	for i in 8:
		var a := TAU * i / 8.0
		var p := at + Vector3(cos(a) * 6.6, 0, sin(a) * 6.6)
		kit.light(p + Vector3(-0.12, 0, -0.12), p + Vector3(0.12, 0.16, 0.12), Color(0.35, 1.0, 0.5), 0.3, 5.0)
	for run: Array in [[Vector3(-7.6, 0, -7.6), Vector3(7.6, 0, -7.6)], [Vector3(7.6, 0, -7.6), Vector3(7.6, 0, 7.6)], [Vector3(7.6, 0, 7.6), Vector3(-7.6, 0, 7.6)], [Vector3(-7.6, 0, 7.6), Vector3(-7.6, 0, -7.6)]]:
		kit.fence(at + run[0], at + run[1], 1.0, SiteKit.STEEL)
	kit.rod(at + Vector3(7.4, 0, 7.4), at + Vector3(7.4, 3.0, 7.4), 0.04, SiteKit.STEEL)
	kit.tilted(CivicKit.turned(at + Vector3(7.4, 2.8, 7.4), 30.0), Vector3(-1.3, -0.16, -0.16), Vector3(0, 0.16, 0.16), Color(0.86, 0.40, 0.12))


static func _lobby(kit: CivicKit) -> void:
	var low := LOBBY_LOW
	var high := LOBBY_HIGH
	var f := low.y
	var tall := high.y - f
	var frame := Color(0.12, 0.20, 0.21)
	kit.box(Vector3(low.x - 0.5, high.y, low.z - 1.8), Vector3(high.x + 0.5, high.y + 0.45, high.z), RENDER)
	kit.box(Vector3(low.x - 0.55, high.y - 0.06, low.z - 1.88), Vector3(high.x + 0.55, high.y + 0.5, low.z - 1.78), TEAL)
	kit.wall(Vector3(low.x - 0.5, high.y, low.z - 1.8), Vector3(high.x + 0.5, high.y + 0.45, high.z))
	for x: float in [low.x + 0.2, high.x - 0.2]:
		kit.column(Vector3(x, f, low.z - 1.4), 0.12, 0.12, tall, SiteKit.STEEL, 10)
	kit.words("MAIN ENTRANCE", Vector3(-4, high.y + 0.22, low.z - 1.9), 0.36, Color(0.95, 0.96, 0.92), 1.6)
	# Glass all along the front but for the way in, and at the sides as far as the corner.
	kit.glazing(Vector3(high.x, f, low.z + 0.1), Vector3(-2.7, f, low.z + 0.1), tall, 4, 2, frame)
	kit.glazing(Vector3(-5.3, f, low.z + 0.1), Vector3(low.x, f, low.z + 0.1), tall, 4, 2, frame)
	kit.box(Vector3(-5.3, f + 2.6, low.z), Vector3(-2.7, f + 2.8, low.z + 0.2), frame)
	kit.glazing(Vector3(-2.7, f + 2.8, low.z + 0.1), Vector3(-5.3, f + 2.8, low.z + 0.1), tall - 2.8, 2, 1, frame)
	kit.glazing(Vector3(high.x, f, 15.0), Vector3(high.x, f, low.z + 0.1), tall, 3, 2, frame)
	kit.glazing(Vector3(low.x, f, low.z + 0.1), Vector3(low.x, f, 15.0), tall, 3, 2, frame)
	kit.wall_run(Vector3(high.x - 0.2, f, 15.0), Vector3(high.x - 0.2, f, high.z), 0.25, tall, [], RENDER)
	kit.wall_run(Vector3(low.x - 0.05, f, 15.0), Vector3(low.x - 0.05, f, high.z), 0.25, tall, [], RENDER)
	kit.indoors()
	kit.box(Vector3(low.x, f - 0.03, low.z), Vector3(high.x, f + 0.015, high.z), FLOOR, 11, 4)
	for i in 9:
		kit.box(Vector3(low.x + i * 2.0 - 0.012, f, low.z), Vector3(low.x + i * 2.0 + 0.012, f + 0.018, high.z), Color(0.55, 0.58, 0.55), 11, 4)
	kit.box(Vector3(-4.9, f, low.z + 0.3), Vector3(-3.1, f + 0.024, low.z + 1.9), Color(0.16, 0.18, 0.19), 11, 4)
	kit.face(Vector3(low.x, high.y, low.z), Vector3(high.x, high.y, low.z), Vector3(high.x, high.y, high.z), Vector3(low.x, high.y, high.z), Color(0.92, 0.92, 0.88))
	kit.box(Vector3(low.x + 0.2, f, 19.8), Vector3(high.x - 0.2, high.y, 19.95), CREAM)
	kit.wall(Vector3(low.x, f, 19.75), Vector3(high.x, high.y, 20.0), &"stone")
	kit.box(Vector3(low.x + 0.2, f, 19.76), Vector3(high.x - 0.2, f + 1.1, 19.8), Color(0.40, 0.58, 0.55))
	for x: float in [low.x + 0.2, high.x - 0.26]:
		kit.box(Vector3(x, f, 15.0), Vector3(x + 0.06, high.y, 19.8), CREAM)
	# Reception, and behind it the board that says where everything is.
	kit.block(Vector3(-6.2, f, 15.8), Vector3(-1.8, f + 1.05, 16.4), Color(0.86, 0.86, 0.82), 11, &"wood")
	kit.box(Vector3(-6.3, f + 1.05, 15.7), Vector3(-1.7, f + 1.11, 16.5), SiteKit.WOOD)
	kit.box(Vector3(-6.2, f + 0.05, 15.76), Vector3(-1.8, f + 0.3, 15.8), TEAL)
	kit.block(Vector3(-6.2, f, 16.4), Vector3(-5.8, f + 1.05, 18.0), Color(0.86, 0.86, 0.82), 11, &"wood")
	for x: float in [-5.2, -2.8]:
		kit.box(Vector3(x - 0.27, f + 1.2, 16.1), Vector3(x + 0.27, f + 1.52, 16.14), SiteKit.DARK)
		kit.rod(Vector3(x, f + 1.1, 16.16), Vector3(x, f + 1.3, 16.14), 0.02, SiteKit.DARK)
	kit.words("RECEPTION", Vector3(-4, f + 0.68, 15.77), 0.26, TEAL)
	kit.box(Vector3(-6.6, f + 1.5, 19.7), Vector3(-1.4, f + 3.4, 19.77), TEAL)
	kit.words("Southside Infirmary", Vector3(-4, f + 3.08, 19.68), 0.28, Color(0.95, 0.96, 0.92), 0.3)
	for i in 4:
		kit.words(["1   Children, X-ray", "2   Surgery", "3   Wards Tern and Plover", "4   Wards Heron and Teal"][i], Vector3(-4, f + 2.66 - i * 0.29, 19.68), 0.17, Color(0.95, 0.96, 0.92), 0.2)
	# Two doors to the wards, seats, a plant, a drinks machine.
	for x: float in [-9.6, 1.8]:
		kit.box(Vector3(x - 1.05, f, 19.68), Vector3(x + 1.05, f + 2.4, 19.78), Color(0.62, 0.68, 0.66))
		for side: float in [-0.5, 0.5]:
			kit.box(Vector3(x + side - 0.46, f + 0.05, 19.64), Vector3(x + side + 0.46, f + 2.3, 19.69), Color(0.28, 0.48, 0.48))
			kit.box(Vector3(x + side - 0.12, f + 1.35, 19.62), Vector3(x + side + 0.12, f + 1.9, 19.65), Color(0.10, 0.14, 0.15))
		kit.words("Wards" if x < 0.0 else "Emergency", Vector3(x, f + 2.62, 19.7), 0.2, TEAL if x < 0.0 else RED)
	for side: float in [-1.0, 1.0]:
		var x := -4.0 + side * 6.6
		for z: float in [12.2, 13.1, 14.0, 14.9]:
			kit.box(Vector3(x - 0.24, f + 0.42, z - 0.24), Vector3(x + 0.24, f + 0.47, z + 0.24), TEAL)
			kit.box(Vector3(x + side * 0.24 - 0.025, f + 0.47, z - 0.24), Vector3(x + side * 0.24 + 0.025, f + 0.95, z + 0.24), TEAL)
			kit.spot(Vector3(x, f, z), 90.0 * side, &"Sitting_Idle" if int(z) % 2 else &"Sitting_Talking", &"civilian", Vector2(7.0, 23.0), 0.45, 0, false)
		kit.rod(Vector3(x, f + 0.38, 11.9), Vector3(x, f + 0.38, 15.2), 0.03, SiteKit.STEEL)
		for z: float in [12.0, 15.1]:
			kit.rod(Vector3(x, f, z), Vector3(x, f + 0.38, z), 0.03, SiteKit.STEEL)
		kit.wall(Vector3(x - 0.24, f, 11.9), Vector3(x + 0.24, f + 0.6, 15.2), &"wood")
	kit.block(Vector3(-11.6, f, 17.4), Vector3(-10.9, f + 1.9, 18.4), TEAL, 11, &"metal")
	kit.box(Vector3(-10.9, f + 0.8, 17.5), Vector3(-10.87, f + 1.75, 18.1), Color(0.75, 0.85, 0.85))
	kit.column(Vector3(3.0, f, 16.2), 0.28, 0.34, 0.5, Color(0.72, 0.70, 0.64), 10)
	for i in 14:
		var a := i * 2.399
		var tip := Vector3(3.0 + cos(a) * 0.42, f + 1.0 + 0.05 * (i % 7), 16.2 + sin(a) * 0.42)
		kit.face(Vector3(3.0 - 0.02, f + 0.5, 16.2), Vector3(3.02, f + 0.5, 16.2), tip + Vector3(0.05, 0.1, 0.05), tip - Vector3(0.05, 0, 0.05), Color(0.20, 0.38, 0.17))
		kit.face(Vector3(3.02, f + 0.5, 16.2), Vector3(3.0 - 0.02, f + 0.5, 16.2), tip - Vector3(0.05, 0, 0.05), tip + Vector3(0.05, 0.1, 0.05), Color(0.17, 0.33, 0.15))
	var lamps: Array[Vector3] = []
	for x: float in [-9.0, -4.0, 1.0]:
		for z: float in [12.8, 17.2]:
			kit.light(Vector3(x - 0.9, high.y - 0.06, z - 0.16), Vector3(x + 0.9, high.y - 0.02, z + 0.16), Color(0.95, 0.98, 1.0), 2.4, 2.4)
		lamps.append(Vector3(x, high.y - 0.4, 14.6))
	kit.outdoors()
	kit.room(kit.site.id, kit.lining, Vector3(low.x + 0.2, f, low.z), Vector3(high.x - 0.2, high.y, 19.8), lamps)
	kit.spot(Vector3(-8.2, f + 0.02, 18.4), 120.0, &"Idle_Talking", &"nurse", Vector2(6, 23), 0.8, 0, false)
	kit.spot(Vector3(-9.2, f + 0.02, 18.1), 290.0, &"Stand", &"office", Vector2(8, 20), 0.6, 0, false)


# --- The fire station ------------------------------------------------------------------------------------------------

static func fire_station(kit: CivicKit) -> void:
	kit.drape(-19.0, 0.0, 19.0, 9.0, TARMAC, ASPHALT)
	kit.paving(-19.0, 9.0, 19.0, 30.0, TARMAC, ASPHALT)
	kit.dropped_kerb(-3.5, 14.5)
	var f := 0.05
	var z0 := 11.0
	# The hall: three doors four and a half metres wide under a deep white beam.
	kit.wall_run(Vector3(-3.4, f, z0), Vector3(15.4, f, z0), 0.5, 7.0, [[0.7, 5.3, 0.0, 4.4], [7.1, 11.7, 0.0, 4.4], [13.5, 18.1, 0.0, 4.4]], BRICK, 4)
	kit.box(Vector3(-3.5, f + 4.4, z0 - 0.12), Vector3(15.5, f + 5.9, z0), RENDER)
	kit.box(Vector3(-3.5, f + 4.3, z0 - 0.14), Vector3(15.5, f + 4.42, z0), RED)
	kit.words("SKELMAR FIRE BRIGADE", Vector3(6.0, f + 5.16, z0 - 0.15), 0.85, RED, 0.9)
	for i in 3:
		var middle := -0.4 + i * 6.4
		kit.words(str(3 - i), Vector3(middle + 2.85, f + 3.4, z0 - 0.03), 0.6, RENDER)
		for side: float in [-1.0, 1.0]:
			kit.box(Vector3(middle + side * 2.3 - 0.08, f, z0 - 0.06), Vector3(middle + side * 2.3 + 0.08, f + 1.2, z0 + 0.3), Color(0.86, 0.68, 0.12))
		# Doors that have run up under the beam; the third hangs half way.
		var drop := 2.6 if i == 2 else 0.35
		for k in int(drop / 0.35):
			kit.box(Vector3(middle - 2.3, f + 4.4 - (k + 1) * 0.35, z0 + 0.2), Vector3(middle + 2.3, f + 4.4 - k * 0.35 - 0.02, z0 + 0.27), RED)
		if i == 2:
			kit.wall(Vector3(middle - 2.3, f + 1.8, z0 + 0.2), Vector3(middle + 2.3, f + 4.4, z0 + 0.3))
		kit.stripe(middle - 1.7, 9.1, middle - 1.55, 10.9, Color(0.92, 0.92, 0.88))
		kit.stripe(middle + 1.55, 9.1, middle + 1.7, 10.9, Color(0.92, 0.92, 0.88))
	for x: float in [-3.4, 15.0]:
		kit.wall_run(Vector3(x, f, z0 + 0.5), Vector3(x, f, 26.0), 0.4, 7.0, [], BRICK, 4)
	kit.wall_run(Vector3(-3.4, f, 25.6), Vector3(15.4, f, 25.6), 0.4, 7.0, [[8.6, 10.2, 0.0, 2.4]], BRICK, 4)
	kit.wall_paint(BRICK, 4, RENDER, RED)
	for i in 4:
		kit.window_on(Vector3(15.4, f + 3.8, 13.4 + i * 3.4), Vector3.RIGHT, 2.2, 1.4, 1.0)
	kit.box(Vector3(-3.4, f + 6.6, z0), Vector3(15.4, f + 7.0, 26.0), Color(0.40, 0.41, 0.42))
	kit.wall(Vector3(-3.4, f + 6.6, z0), Vector3(15.4, f + 7.0, 26.0))
	_flat_roof(kit, -3.4, 15.4, z0, 26.0, f + 7.0, BRICK)
	_roof_plant(kit, Vector3(4, f + 7.05, 20))
	_hall(kit, f)
	# Two floors of rooms beside it, and the tower where the hoses hang to dry.
	kit.mass(Vector3(-17.0, f, 12.0), Vector3(-3.4, f + 7.6, 25.0), 2, 3.4, [&"window"], [&"window"], [&"window"])
	kit.box(Vector3(-16.3, f, 11.84), Vector3(-14.3, f + 2.6, 12.0), RENDER)  # the way in, over one of the windows
	kit.box(Vector3(-15.85, f, 11.78), Vector3(-14.75, f + 2.3, 11.84), RED)
	kit.box(Vector3(-15.55, f + 1.3, 11.76), Vector3(-15.05, f + 1.95, 11.78), Color(0.10, 0.14, 0.15))
	kit.slab(-17.0, -3.41, 12.0, 25.0, f + 3.7, 0.22, 0.07, RENDER)
	_flat_roof(kit, -17.0, -3.4, 12.0, 25.0, f + 7.6, BRICK)
	kit.box(Vector3(-16.8, f + 2.6, 10.8), Vector3(-13.4, f + 2.78, 12.0), RED)
	kit.words("Fire station office", Vector3(-9.6, f + 3.35, 11.96), 0.26, RENDER, 0.6)
	kit.block(Vector3(-17.0, f, 21.0), Vector3(-12.6, 18.4, 25.4), BRICK, 4, &"stone")
	for side: Array in [[Vector3(-14.8, 0, 21.0), Vector3.FORWARD], [Vector3(-14.8, 0, 25.4), Vector3.BACK], [Vector3(-12.6, 0, 23.2), Vector3.RIGHT], [Vector3(-17.0, 0, 23.2), Vector3.LEFT]]:
		var here := CivicKit.on_wall(side[0], side[1])
		kit.tilted(here, Vector3(-0.8, 9.0, 0.0), Vector3(0.8, 16.6, 0.05), SiteKit.DARK)
		for i in 21:
			kit.tilted(here, Vector3(-0.8, 9.1 + i * 0.36, 0.05), Vector3(0.8, 9.28 + i * 0.36, 0.14), SiteKit.STEEL)
		kit.tilted(here, Vector3(-2.25, 17.0, 0.0), Vector3(2.25, 17.5, 0.12), RENDER)
	kit.slab(-17.0, -12.6, 21.0, 25.4, 18.4, 0.3, 0.4, RENDER)
	kit.rod(Vector3(-14.8, 18.7, 23.2), Vector3(-14.8, 23.0, 23.2), 0.05, SiteKit.STEEL)
	kit.light(Vector3(-14.9, 23.0, 23.1), Vector3(-14.7, 23.2, 23.3), Color(1.0, 0.2, 0.14), 0.5, 5.0)
	# In the yard an engine is being washed; hydrant, hoses on a rack, a wall with hooks.
	_engine(kit, CivicKit.turned(Vector3(12.4, 0.05, 18.4), 0.0))
	_engine(kit, CivicKit.turned(Vector3(6.0, 0.04, 6.2) + Vector3.UP * (kit.ground(6.0, 6.2) + 0.16), 0.0))
	kit.prop(&"hydrant", Vector3(-4.6, kit.ground(-4.6, 7.0) + 0.18, 7.0))
	kit.lamp(Vector3(-8.0, 0.04, 9.6))
	kit.lamp(Vector3(17.4, 0.04, 10.4))
	kit.flag(Vector3(-17.6, 0.04, 10.4), 8.0)
	kit.notice(Vector3(-11.8, 0.04, 10.4), 0.0, "FROM THE STATION", ["Sweep chimneys before winter", "Open day: first of May", "Volunteers, ask for the watch officer", "Keep these doors clear"])
	kit.bench(Vector3(-8.6, 0.04, 11.2), 0.0, Vector2(8.0, 20.0), 0.6, 0, &"firefighter")
	kit.bikes(Vector3(-6.0, 0.04, 11.0), 0.0, 3)
	kit.prop(&"bin", Vector3(-10.4, 0.04, 11.4))
	kit.prop(&"pallets", Vector3(4.0, 0.04, 28.4))
	kit.prop(&"drum", Vector3(6.0, 0.04, 28.4))
	kit.fence(Vector3(-19.0, 0.0, 29.8), Vector3(19.0, 0.0, 29.8), 2.0, SiteKit.STEEL, true)
	var watch := Vector2(7.0, 21.0)
	var g := func(x: float, z: float) -> Vector3: return Vector3(x, kit.ground(x, z) + 0.19, z)
	kit.spot(g.call(8.3, 5.2), 95.0, &"Farm_Watering", &"firefighter", Vector2(8.0, 18.0), 0.9)
	kit.spot(g.call(3.8, 7.6), 270.0, &"Fixing_Kneeling", &"firefighter", Vector2(8.0, 18.0), 0.7)
	kit.spot(g.call(1.4, 8.4), 110.0, &"Idle_FoldArms", &"firefighter", watch, 0.7)
	kit.spot(g.call(0.3, 8.1), 280.0, &"Idle_Talking", &"firefighter", watch, 0.7)
	kit.spot(Vector3(3.2, 0.06, 21.8), 110.0, &"Idle_Talking", &"firefighter", watch, 0.8, 0, false)
	kit.spot(Vector3(2.0, 0.06, 21.5), 285.0, &"Idle_FoldArms", &"firefighter", watch, 0.8, 0, false)
	kit.spot(Vector3(-2.1, 0.06, 15.4), 90.0, &"Stand", &"firefighter", watch, 0.7, 0, false)
	CourtSites.beat(kit, [Vector2(-5.4, 9.4), Vector2(6.0, 13.0), Vector2(6.0, 23.6), Vector2(8.6, 14.0)], 1.5, 0.6, &"firefighter", watch, 0.9)
	kit.spot(Vector3(10.7, 0.06, 18.0), 270.0, &"Fixing_Kneeling", &"firefighter", watch, 0.6, 0, false)


static func _hall(kit: CivicKit, f: float) -> void:
	kit.indoors()
	kit.box(Vector3(-3.0, f - 0.03, 11.0), Vector3(15.0, f + 0.012, 25.6), Color(0.56, 0.57, 0.56), 12, 4)
	for x: float in [-3.0, 14.94]:
		kit.box(Vector3(x, f, 11.5), Vector3(x + 0.06, f + 6.6, 25.6), CREAM)
		kit.box(Vector3(x - 0.005, f, 11.5), Vector3(x + 0.065, f + 1.4, 25.6), RED)
	for run: Array in [[-3.0, 5.2], [6.8, 15.0]]:
		kit.box(Vector3(run[0], f, 25.54), Vector3(run[1], f + 6.6, 25.6), CREAM)
		kit.box(Vector3(run[0], f, 25.53), Vector3(run[1], f + 1.4, 25.6), RED)
	kit.box(Vector3(5.2, f + 2.4, 25.54), Vector3(6.8, f + 6.6, 25.6), CREAM)
	for i in 6:
		kit.box(Vector3(-3.0, f + 6.2, 12.6 + i * 2.4), Vector3(15.0, f + 6.6, 12.8 + i * 2.4), Color(0.45, 0.46, 0.47))
	for i in 2:
		for side: float in [-1.0, 1.0]:
			var x := 6.0 + (i * 6.4) + side * 1.75
			kit.box(Vector3(x - 0.06, f, 12.0), Vector3(x + 0.06, f + 0.018, 24.0), Color(0.88, 0.72, 0.14), 11, 4)
	# Coats and helmets on their hooks along the wall, a desk for the watch, a pole down from the floor above.
	for i in 9:
		var z := 13.0 + i * 0.8
		kit.box(Vector3(-2.94, f + 1.95, z - 0.36), Vector3(-2.5, f + 2.0, z + 0.36), SiteKit.WOOD)
		kit.box(Vector3(-2.9, f + 0.75, z - 0.24), Vector3(-2.72, f + 1.8, z + 0.24), Color(0.30, 0.27, 0.23))
		kit.box(Vector3(-2.905, f + 1.0, z - 0.245), Vector3(-2.712, f + 1.08, z + 0.245), Color(0.85, 0.80, 0.30))
		kit.dome(Vector3(-2.7, f + 2.0, z), 0.17, 0.17, 8, 3, Color(0.80, 0.62, 0.14))
		kit.box(Vector3(-2.9, f, z - 0.2), Vector3(-2.62, f + 0.32, z + 0.2), Color(0.10, 0.10, 0.10))
	kit.wall(Vector3(-3.0, f, 12.6), Vector3(-2.55, f + 2.0, 19.8), &"wood")
	kit.block(Vector3(-2.8, f, 21.0), Vector3(-0.2, f + 1.0, 21.6), SiteKit.WOOD, 11, &"wood")
	kit.box(Vector3(-2.9, f + 1.0, 20.9), Vector3(-0.1, f + 1.05, 21.7), Color(0.27, 0.18, 0.12))
	kit.box(Vector3(-2.2, f + 1.05, 21.2), Vector3(-1.8, f + 1.3, 21.5), SiteKit.DARK)
	kit.words("WATCH", Vector3(-1.5, f + 0.55, 20.97), 0.22, CivicKit.GOLD)
	kit.box(Vector3(-2.6, f + 1.4, 25.48), Vector3(1.6, f + 3.4, 25.54), Color(0.80, 0.84, 0.78))
	for i in 9:  # a chart of the city's streets
		kit.box(Vector3(-2.4 + i * 0.45, f + 1.5, 25.46), Vector3(-2.37 + i * 0.45, f + 3.3, 25.48), Color(0.45, 0.50, 0.48))
		if i < 5:
			kit.box(Vector3(-2.5, f + 1.65 + i * 0.36, 25.46), Vector3(1.5, f + 1.68 + i * 0.36, 25.48), Color(0.45, 0.50, 0.48))
	kit.column(Vector3(2.6, f, 23.6), 0.05, 0.05, 6.6, CivicKit.GOLD, 10)
	kit.column(Vector3(2.6, f, 23.6), 0.7, 0.7, 0.08, Color(0.14, 0.15, 0.16), 14, 11, false)
	kit.column(Vector3(2.6, f + 6.5, 23.6), 0.75, 0.75, 0.1, SiteKit.DARK, 14, 11, false)
	for i in 5:  # rolled hoses on a rack
		for k in 2:
			var at := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(9.2 + i * 0.7, f + 0.55 + k * 0.75, 25.3))
			kit.lining.column(at, 0.29, 0.29, 0.0, 0.14, 12, SiteKit.paint(Color(0.80, 0.74, 0.62)), true, 3.0)
	for y: float in [0.22, 0.97, 1.72]:
		kit.box(Vector3(8.8, f + y, 24.9), Vector3(12.4, f + y + 0.04, 25.5), SiteKit.STEEL)
	kit.wall(Vector3(8.8, f, 24.9), Vector3(12.4, f + 1.8, 25.5), &"metal")
	var lamps: Array[Vector3] = []
	for x: float in [-0.4, 6.0, 12.4]:
		for z: float in [14.4, 21.6]:
			kit.light(Vector3(x - 0.14, f + 6.0, z - 1.2), Vector3(x + 0.14, f + 6.08, z + 1.2), Color(0.96, 0.97, 1.0), 2.0, 2.6)
			lamps.append(Vector3(x, f + 5.6, z))
	kit.outdoors()
	kit.room(kit.site.id, kit.lining, Vector3(-3.0, f, 11.4), Vector3(15.0, f + 6.6, 25.6), lamps)


## A pump with a ladder on it, 7.4 m long, its nose to the road when turned by 0 degrees. Stands still for good.
static func _engine(kit: CivicKit, at: Transform3D) -> void:
	var paint := Color(0.62, 0.07, 0.05)
	var pale := Color(0.92, 0.90, 0.82)
	var glass := Color(0.05, 0.07, 0.08)
	var piece := func(low: Vector3, high: Vector3, colour: Color) -> void: kit.tilted(at, low, high, colour)
	piece.call(Vector3(-1.05, 0.38, -3.7), Vector3(1.05, 0.62, 3.7), Color(0.12, 0.12, 0.13))
	piece.call(Vector3(-1.2, 0.6, -3.7), Vector3(1.2, 1.55, -1.3), paint)  # cab
	piece.call(Vector3(-1.14, 1.55, -3.55), Vector3(1.14, 2.45, -1.3), paint)
	piece.call(Vector3(-1.2, 2.45, -3.6), Vector3(1.2, 2.62, -1.25), pale)
	piece.call(Vector3(-1.02, 1.6, -3.6), Vector3(1.02, 2.36, -3.54), glass)
	for x: float in [-1.0, 1.0]:
		piece.call(Vector3(x * 1.15 - 0.03, 1.62, -3.3), Vector3(x * 1.15 + 0.03, 2.34, -2.5), glass)
		piece.call(Vector3(x * 1.15 - 0.03, 1.62, -2.35), Vector3(x * 1.15 + 0.03, 2.34, -1.5), glass)
		piece.call(Vector3(x * 1.3 - 0.12, 1.75, -3.75), Vector3(x * 1.3 + 0.12, 2.15, -3.65), Color(0.12, 0.12, 0.13))
		piece.call(Vector3(x * 0.85 - 0.2, 0.85, -3.74), Vector3(x * 0.85 + 0.2, 1.1, -3.69), Color(0.95, 0.95, 0.88))
		piece.call(Vector3(x * 1.215 - 0.012, 1.05, -3.7), Vector3(x * 1.215 + 0.012, 1.3, 3.72), pale)
		for i in 4:  # lockers with shutters
			piece.call(Vector3(x * 1.21 - 0.02, 1.36, -1.0 + i * 1.18), Vector3(x * 1.21 + 0.02, 2.3, 0.06 + i * 1.18), SiteKit.STEEL)
		for z: float in [-2.5, 2.2]:
			kit.parts.solid.column(kit.xf * at * Transform3D(Basis(Vector3.BACK, -PI * 0.5 * x), Vector3(x * 0.87, 0.5, z)), 0.5, 0.5, 0.0, 0.3, 16, SiteKit.paint(Color(0.07, 0.07, 0.07)), true, 3.0)
			kit.parts.solid.column(kit.xf * at * Transform3D(Basis(Vector3.BACK, -PI * 0.5 * x), Vector3(x * 0.87, 0.5, z)), 0.27, 0.27, 0.0, 0.32, 12, SiteKit.paint(pale), true, 3.0)
	piece.call(Vector3(-1.2, 0.6, -1.15), Vector3(1.2, 2.5, 3.7), paint)
	piece.call(Vector3(-0.7, 0.8, 3.68), Vector3(0.7, 1.9, 3.74), SiteKit.STEEL)
	for x: float in [-0.42, 0.42]:
		kit.rod(at * Vector3(x, 2.86, -3.2), at * Vector3(x, 2.86, 3.9), 0.045, SiteKit.STEEL)
	for i in 18:
		kit.rod(at * Vector3(-0.42, 2.86, -3.0 + i * 0.39), at * Vector3(0.42, 2.86, -3.0 + i * 0.39), 0.022, SiteKit.STEEL, 4)
	for z: float in [-0.6, 3.0]:
		piece.call(Vector3(-0.6, 2.5, z), Vector3(0.6, 2.82, z + 0.12), SiteKit.DARK)
	for x: float in [-0.75, 0.75]:
		kit.parts.light(kit.xf * at, Vector3(x - 0.3, 2.62, -3.3), Vector3(x + 0.3, 2.8, -3.05), Color(0.2, 0.45, 1.0), 0.25, 0.5)
	kit.words("FIRE", at * Vector3(0, 1.32, -3.73), 0.3, pale, 0.0, rad_to_deg(at.basis.get_euler().y))
	kit.parts.boxes.append([kit.xf * at * Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)), Vector3(2.4, 2.9, 7.4), &"metal"])


# --- Skelmar Constabulary ----------------------------------------------------------------------------------------------

static func constabulary(kit: CivicKit) -> void:
	kit.drape(-20.0, 0.0, 20.0, 8.0, CivicKit.FLAGS, 13)
	kit.paving(-20.0, 8.0, 8.6, 30.0, CivicKit.FLAGS, 13)
	kit.paving(8.6, 8.0, 20.0, 30.0, TARMAC, ASPHALT)
	kit.dropped_kerb(9.5, 17.5)
	var stone := Color(0.86, 0.80, 0.68)
	var base := Color(0.40, 0.42, 0.42)
	var f := 0.65
	# A stern block of three floors on a dark base, its corner cut by a glazed stair.
	kit.block(Vector3(-17.0, 0.0, 10.0), Vector3(8.0, f, 22.0), base, 11, &"stone")
	kit.wall_paint(stone, 11, Color(0.62, 0.60, 0.54), Color(0.10, 0.14, 0.17))
	kit.mass(Vector3(-17.0, f, 10.0), Vector3(8.0, f + 11.1, 22.0), 3, 3.125, [&"window", &"window", &"window", &"blank", &"blank", &"window", &"window", &"window"], [&"window"], [&"window", &"window_small"])
	for level in 3:
		kit.slab(-17.0, 8.0, 10.0, 22.0, f + 3.7 * (level + 1) - 0.12, 0.22, 0.07, Color(0.62, 0.60, 0.54))
	_flat_roof(kit, -17.0, 8.0, 10.0, 22.0, f + 11.1, stone)
	_roof_plant(kit, Vector3(-12, f + 11.15, 15))
	kit.rod(Vector3(3.0, f + 11.1, 18.0), Vector3(3.0, f + 18.0, 18.0), 0.07, SiteKit.STEEL)
	for y: float in [14.0, 15.2, 16.6]:
		kit.rod(Vector3(2.2, y, 18.0), Vector3(3.8, y, 18.0), 0.03, SiteKit.STEEL)
	kit.light(Vector3(2.9, f + 18.0, 17.9), Vector3(3.1, f + 18.2, 18.1), Color(1.0, 0.2, 0.14), 0.5, 5.0)
	# The entrance stands forward: dark stone, a pair of doors, steps, a ramp and two lanterns.
	kit.block(Vector3(-7.7, 0.0, 9.0), Vector3(-1.3, f + 7.6, 10.0), base, 11, &"stone")
	kit.box(Vector3(-6.0, f, 8.96), Vector3(-3.0, f + 3.0, 9.0), Color(0.08, 0.11, 0.13))
	for x: float in [-5.85, -4.44]:
		kit.box(Vector3(x, f + 0.06, 8.9), Vector3(x + 1.29, f + 2.5, 8.96), Color(0.13, 0.22, 0.28))
		kit.pane(Vector3(x + 0.645, f + 1.6, 8.88), 0.8, 1.3, Vector3.FORWARD, 0.33)
	kit.pane(Vector3(-4.5, f + 5.4, 8.97), 3.4, 3.0, Vector3.FORWARD, 0.33)
	for x: float in [-6.2, -5.35, -4.5, -3.65, -2.8]:
		kit.box(Vector3(x - 0.05, f + 3.9, 8.85), Vector3(x + 0.05, f + 6.9, 8.97), SiteKit.DARK)
	kit.block(Vector3(-7.0, 0.0, 7.6), Vector3(-2.0, f, 9.0), Color(0.62, 0.60, 0.54), 11, &"stone")
	kit.steps(-7.0, -2.0, 6.4, 7.6, 0.04, f, Color(0.62, 0.60, 0.54))
	kit.ramp(5.6, -2.0, 7.6, 8.9, 0.04, f, Color(0.62, 0.60, 0.54))
	kit.box(Vector3(-7.2, f + 3.1, 7.6), Vector3(-1.8, f + 3.35, 9.0), Color(0.10, 0.14, 0.17))
	kit.words("CONSTABULARY", Vector3(-4.5, f + 3.62, 7.75), 0.42, Color(0.92, 0.94, 0.90), 2.0)
	for x: float in [-7.3, -1.7]:
		kit.column(Vector3(x, 0.04, 6.9), 0.09, 0.07, 2.7, SiteKit.DARK, 8)
		kit.light(Vector3(x - 0.17, 2.74, 6.73), Vector3(x + 0.17, 3.2, 7.07), Color(0.55, 0.92, 0.85), 0.5, 4.5)
		kit.column(Vector3(x, 3.2, 6.9), 0.28, 0.05, 0.18, SiteKit.DARK, 8, 11, false)
	# The cells: one low wing with slits high in the wall and bars before them.
	kit.block(Vector3(-17.0, 0.0, 22.0), Vector3(-3.0, 4.2, 28.0), base, 11, &"stone")
	_flat_roof(kit, -17.0, -3.0, 22.0, 28.0, 4.2, base)
	for i in 6:
		var x := -15.6 + i * 2.2
		_barred(kit, Vector3(x, 2.95, 28.0), Vector3.BACK)
	for z: float in [23.6, 25.8]:
		_barred(kit, Vector3(-17.0, 2.95, z), Vector3.LEFT)
	kit.box(Vector3(-3.0, 0.04, 24.2), Vector3(-2.93, 2.3, 25.4), Color(0.20, 0.24, 0.26))
	kit.box(Vector3(-2.95, 1.4, 24.6), Vector3(-2.9, 1.7, 25.0), SiteKit.DARK)
	# The yard: patrol cars in their bays behind a wall with wire, a boom at the gate.
	for i in 5:
		kit.stripe(14.0, 9.75 + i * 3.6, 19.0, 9.85 + i * 3.6)
	kit.wall_run(Vector3(19.6, 0.0, 9.0), Vector3(19.6, 0.0, 30.0), 0.25, 2.4, [], Color(0.95, 0.88, 0.82), 4)
	kit.wall_run(Vector3(-3.0, 0.0, 29.7), Vector3(19.6, 0.0, 29.7), 0.25, 2.4, [], Color(0.95, 0.88, 0.82), 4)
	for y: float in [2.55, 2.75]:
		kit.rod(Vector3(19.72, y, 9.0), Vector3(19.72, y, 30.0), 0.012, SiteKit.STEEL, 3)
		kit.rod(Vector3(-3.0, y, 29.82), Vector3(19.7, y, 29.82), 0.012, SiteKit.STEEL, 3)
	for z: float in [9.1, 16.0, 23.0, 29.8]:
		kit.rod(Vector3(19.72, 2.3, z), Vector3(19.72, 2.85, z), 0.025, SiteKit.STEEL, 4)
	kit.block(Vector3(8.7, 0.04, 8.6), Vector3(9.2, 1.05, 9.1), Color(0.86, 0.68, 0.12), 11, &"metal")
	for i in 6:  # the boom stands open
		kit.rod(Vector3(8.95, 1.0 + i * 0.8, 8.85), Vector3(8.95, 1.8 + i * 0.8, 8.85), 0.05, Color(0.90, 0.90, 0.86) if i % 2 else RED)
	kit.words("CONSTABLES ONLY", Vector3(14.0, 1.6, 29.68), 0.3, Color(0.92, 0.92, 0.88))
	kit.lamp(Vector3(10.0, 0.04, 23.0), 90.0)
	kit.lamp(Vector3(-13.0, kit.ground(-13.0, 3.0) + 0.18, 3.0))
	kit.lamp(Vector3(6.8, kit.ground(6.8, 3.0) + 0.18, 3.0))
	kit.flag(Vector3(-9.4, 0.04, 7.0), 8.5)
	kit.notice(Vector3(-11.6, 0.04, 8.8), 0.0, "PUBLIC NOTICES", ["Lost property: 10 to 16", "Wanted: witnesses, Tolley's Yard", "Lock it, or someone else will", "Bridge tolls are not negotiable"])
	kit.bench(Vector3(-14.6, 0.04, 9.2), 0.0, Vector2(9.0, 20.0), 0.45)
	kit.bench(Vector3(1.4, 0.04, 6.4), 0.0, Vector2(9.0, 20.0), 0.35)
	kit.prop(&"bin", Vector3(-9.0, 0.04, 9.2))
	for x: float in [-18.6, 7.4]:
		kit.prop(&"planter", Vector3(x, 0.04, 6.4))
	for x: float in [-8.6, -0.4]:
		kit.prop(&"bollard", Vector3(x, kit.ground(x, 4.4) + 0.18, 4.4))
	var any := Vector2(0, 24)
	kit.spot(Vector3(-6.4, f + 0.02, 8.4), 10.0, &"Idle_FoldArms", &"constable", any, 0.8)
	kit.spot(Vector3(11.4, 0.05, 13.2), 90.0, &"Idle_Talking", &"constable", Vector2(6, 23), 0.7)
	kit.spot(Vector3(10.2, 0.05, 13.4), 270.0, &"Idle_FoldArms", &"constable", Vector2(6, 23), 0.7)
	kit.spot(Vector3(12.6, 0.05, 20.8), 270.0, &"Fixing_Kneeling", &"constable", Vector2(9, 17), 0.5, 1)
	kit.spot(Vector3(-11.6, 0.05, 7.4), 180.0, &"Stand", &"civilian", Vector2(9, 19), 0.5)
	kit.spot(Vector3(-0.6, 0.05, 5.6), 70.0, &"Idle_Talking", &"civilian", Vector2(9, 19), 0.7)
	kit.spot(Vector3(-1.8, 0.05, 5.8), 255.0, &"Idle_FoldArms", &"office", Vector2(9, 19), 0.7)
	kit.spot(Vector3(12.4, 0.05, 24.6), 200.0, &"Idle_TalkingPhone", &"constable", Vector2(7, 20), 0.7)
	CourtSites.beat(kit, [Vector2(-17, 4), Vector2(-9, 4.6), Vector2(3, 4.6), Vector2(-9, 3.6)], 1.2, 0.5, &"constable", any, 0.7)


static func _barred(kit: CivicKit, at: Vector3, out: Vector3) -> void:
	var here := CivicKit.on_wall(at, out)
	kit.tilted(here, Vector3(-0.55, -0.3, 0.0), Vector3(0.55, 0.3, 0.03), Color(0.05, 0.06, 0.07))
	kit.tilted(here, Vector3(-0.65, -0.42, 0.0), Vector3(0.65, -0.3, 0.1), Color(0.62, 0.60, 0.54))
	for i in 7:
		kit.rod(here * Vector3(-0.48 + i * 0.16, -0.3, 0.07), here * Vector3(-0.48 + i * 0.16, 0.3, 0.07), 0.016, SiteKit.STEEL, 4)
