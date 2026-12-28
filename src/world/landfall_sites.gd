class_name LandfallSites
extends RefCounted
## What the lorries need: parks, filling stations, a container depot, and the neon of the hotels beside them.

const TARMAC := Color(0.30, 0.30, 0.31)
const HOTELS: Array[String] = ["LOW BEAM", "THE SLIP ROAD", "NIGHT TIDE", "LAST TOLL", "GULL & BARREL", "SEVEN KEYS", "THE LONG HAUL", "PORTLIGHT"]
const NEON: Array[Color] = [Color(1.0, 0.10, 0.07), Color(0.06, 0.70, 1.0), Color(1.0, 0.45, 0.06), Color(0.95, 0.12, 0.60), Color(0.15, 1.0, 0.35)]
const BAY := 5.0


static func plan(map: WorldMap, site: WorldMap.Site) -> void:
	match site.kind:
		&"lorry_park", &"lorry_rest": plan_lorries(map, site)
		&"fuel": plan_fuel(map, site)


static func draw(kit: SiteKit) -> void:
	match kit.site.kind:
		&"lorry_park", &"lorry_rest": lorry_park(kit)
		&"fuel": fuel(kit)
		&"containers": containers(kit)


static func _bays(site: WorldMap.Site) -> int:
	return int((site.width - 24.0) / BAY)


static func plan_lorries(map: WorldMap, site: WorldMap.Site) -> void:
	for i in _bays(site):
		if i % 5 == 4:
			continue
		map.parking.append(site.front * Transform3D(Basis(Vector3.UP, PI), Vector3(-site.width * 0.5 + 5.5 + i * BAY, 0.05, site.depth - 9.0)))
		map.parking_mix[map.parking.size() - 1] = &"lorry"


static func plan_fuel(map: WorldMap, site: WorldMap.Site) -> void:
	for x: float in [-6.4, 6.4]:
		map.parking.append(site.front * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.05, 8.2)))
		map.parking_mix[map.parking.size() - 1] = &"docks"


static func lorry_park(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.paving(-w, 0.0, w, d, TARMAC, 12)
	for i in _bays(kit.site) + 1:
		kit.stripe(-w + 3.0 + i * BAY - 0.07, d - 16.0, -w + 3.0 + i * BAY + 0.07, d - 2.5)
	kit.fence(Vector3(-w, 0, d), Vector3(w, 0, d), 2.2, SiteKit.STEEL, true)
	kit.fence(Vector3(-w, 0, 0.4), Vector3(-w, 0, d), 2.2, SiteKit.STEEL, true)
	kit.fence(Vector3(w, 0, 0.4), Vector3(w, 0, d), 2.2, SiteKit.STEEL, true)
	kit.fence(Vector3(-w, 0, 0.3), Vector3(-7.0, 0, 0.3), 1.1)
	kit.fence(Vector3(7.0, 0, 0.3), Vector3(w, 0, 0.3), 1.1)
	for x: float in [-w * 0.5, w * 0.5]:
		mast(kit, Vector3(x, 0, d - 17.5))
	# The canteen: a long low hut with its hatch and door to the yard, and tables under an awning.
	var x0 := w - 14.0
	kit.block(Vector3(x0, 0, 8.0), Vector3(w - 1.5, 3.3, 24.0), Color(0.72, 0.62, 0.44), 11, &"wood")
	kit.box(Vector3(x0 - 0.4, 3.3, 7.6), Vector3(w - 1.2, 3.55, 24.4), Color(0.30, 0.33, 0.34))
	kit.pane(Vector3(x0 - 0.03, 1.75, 12.0), 5.0, 1.3, Vector3.LEFT)
	kit.pane(Vector3(x0 + 6.0, 1.75, 7.97), 8.0, 1.3, Vector3.FORWARD)
	kit.box(Vector3(x0 - 0.06, 0.05, 17.0), Vector3(x0, 2.2, 18.1), Color(0.20, 0.34, 0.36))
	kit.box(Vector3(x0 - 0.9, 0.95, 20.0), Vector3(x0, 1.02, 23.0), SiteKit.WOOD)
	kit.light(Vector3(x0 - 0.05, 1.05, 20.1), Vector3(x0 - 0.01, 2.1, 22.9), Color(1.0, 0.82, 0.55), 0.3, 2.2)
	kit.box(Vector3(x0 - 2.6, 2.6, 9.0), Vector3(x0, 2.68, 23.5), Color(0.62, 0.24, 0.18))
	kit.words("CANTEEN", Vector3(x0 + 6.0, 4.25, 7.9), 0.75, NEON[2], 0.9)
	kit.words("CANTEEN", Vector3(x0 - 0.45, 4.25, 16.0), 0.75, NEON[2], 0.9, 90.0)
	kit.box(Vector3(x0 - 0.35, 3.55, 13.0), Vector3(x0 - 0.2, 4.0, 19.0), SiteKit.DARK)
	kit.spot(Vector3(x0 - 1.5, 0.04, 21.5), 270.0, &"Idle_Talking", &"dockworker", Vector2(5.0, 23.0), 0.7, 0, false)
	for i in 3:
		kit.table(Vector3(x0 - 4.2, 0.04, 10.0 + i * 4.0), 20.0 * i, Vector2(5.5, 23.5), 0.55)
	for i in 4:
		var x := -w + 12.0 + i * 13.0
		kit.spot(Vector3(x, 0.04, d - 19.5), 200.0 + i * 40.0, [&"Idle_FoldArms", &"Idle_TalkingPhone", &"Idle_Talking", &"Fixing_Kneeling"][i], &"dockworker", Vector2(4.5, 23.5), 0.4, 0, false)
	kit.prop(&"skip", Vector3(-w + 5.0, 0.04, 5.0), 90.0)
	for x: float in [-w + 9.0, -w + 10.3]:
		kit.prop(&"pallets", Vector3(x, 0.04, 3.0), 4.0)
	sign_board(kit, Vector3(-9.0, 0, 1.6), "LORRY PARK", "24 HOURS")


## A tall post with floodlights.
static func mast(kit: SiteKit, at: Vector3) -> void:
	kit.column(at, 0.16, 0.10, 11.0, SiteKit.STEEL, 8)
	kit.box(at + Vector3(-1.3, 10.9, -0.1), at + Vector3(1.3, 11.05, 0.1), SiteKit.STEEL)
	for x: float in [-1.0, 0.0, 1.0]:
		kit.box(at + Vector3(x - 0.3, 10.6, -0.35), at + Vector3(x + 0.3, 11.0, 0.35), SiteKit.DARK)
		kit.light(at + Vector3(x - 0.26, 10.55, -0.3), at + Vector3(x + 0.26, 10.6, 0.3), Color(1.0, 0.93, 0.8), 0.1, 9.0)
	kit.parts.lamps.append(kit.in_world(at + Vector3(0, 5.0, 0)))


static func sign_board(kit: SiteKit, at: Vector3, title: String, line: String) -> void:
	for x: float in [-1.5, 1.5]:
		kit.rod(at + Vector3(x, 0, 0), at + Vector3(x, 4.4, 0), 0.07, SiteKit.STEEL)
	kit.box(at + Vector3(-1.9, 2.6, -0.06), at + Vector3(1.9, 4.5, 0.06), Color(0.12, 0.24, 0.27))
	for degrees: float in [0.0, 180.0]:
		var out := Vector3(0, 0, -0.08 if degrees == 0.0 else 0.08)
		kit.words(title, at + Vector3(0, 3.85, 0) + out, 0.42, Color(0.95, 0.93, 0.85), 0.8, degrees)
		kit.words(line, at + Vector3(0, 3.1, 0) + out, 0.26, Color(0.95, 0.76, 0.40), 0.8, degrees)


static func fuel(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.paving(-w, 0.0, w, d, TARMAC, 12)
	# Canopy over two islands of pumps.
	for x: float in [-7.0, 7.0]:
		kit.column(Vector3(x, 0, 11.5), 0.22, 0.22, 5.0, SiteKit.PALE, 8)
	kit.box(Vector3(-13.0, 5.0, 4.5), Vector3(13.0, 5.9, 18.0), Color(0.16, 0.34, 0.36))
	kit.box(Vector3(-13.05, 5.3, 4.45), Vector3(13.05, 5.55, 18.05), Color(0.93, 0.66, 0.26))
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		kit.light(Vector3(x - 1.6, 4.96, 9.0), Vector3(x + 1.6, 5.0, 14.0), Color(1.0, 0.97, 0.9), 0.4, 3.4)
	kit.parts.lamps.append(kit.in_world(Vector3(0, 0, 11.5)))
	for x: float in [-7.0, 7.0]:
		kit.block(Vector3(x - 4.0, 0.0, 10.9), Vector3(x + 4.0, 0.2, 12.1), SiteKit.CONCRETE)
		for px: float in [-2.2, 2.2]:
			kit.block(Vector3(x + px - 0.45, 0.2, 11.15), Vector3(x + px + 0.45, 1.75, 11.85), Color(0.88, 0.87, 0.83), 11, &"metal")
			kit.light(Vector3(x + px - 0.32, 1.25, 11.13), Vector3(x + px + 0.32, 1.6, 11.15), Color(0.6, 1.0, 0.85), 0.5, 1.2)
			kit.rod(Vector3(x + px + 0.5, 1.4, 11.5), Vector3(x + px + 0.62, 0.7, 11.5), 0.03, SiteKit.DARK)
	# The shop at the back.
	kit.block(Vector3(-8.0, 0, d - 8.0), Vector3(8.0, 3.9, d - 0.6), SiteKit.PALE)
	kit.box(Vector3(-8.4, 3.9, d - 8.5), Vector3(8.4, 4.5, d - 0.4), Color(0.16, 0.34, 0.36))
	kit.pane(Vector3(-2.4, 1.75, d - 8.04), 9.6, 2.3, Vector3.FORWARD)
	kit.box(Vector3(3.6, 0.05, d - 8.06), Vector3(5.2, 2.5, d - 8.0), Color(0.16, 0.20, 0.21))
	kit.words("OSPREY FUELS", Vector3(0, 5.42, 4.4), 0.6, Color(0.98, 0.95, 0.86), 1.4)
	kit.words("SHOP", Vector3(0, 4.2, d - 8.6), 0.42, Color(0.98, 0.95, 0.86), 1.4)
	var post := Vector3(-w + 2.4, 0, 1.6)
	kit.column(post, 0.12, 0.12, 6.6, SiteKit.STEEL, 6)
	kit.box(post + Vector3(-1.1, 4.0, -0.16), post + Vector3(1.1, 6.8, 0.16), Color(0.16, 0.34, 0.36))
	for degrees: float in [90.0, 270.0, 0.0, 180.0]:
		if degrees in [0.0, 180.0]:
			var out := Vector3(0, 0, -0.18 if degrees == 0.0 else 0.18)
			kit.words("OSPREY", post + Vector3(0, 6.3, 0) + out, 0.36, Color(0.98, 0.95, 0.86), 1.4, degrees)
			kit.words("PETROL 1.62", post + Vector3(0, 5.5, 0) + out, 0.24, Color(1.0, 0.72, 0.3), 1.8, degrees)
			kit.words("DIESEL 1.48", post + Vector3(0, 4.9, 0) + out, 0.24, Color(1.0, 0.72, 0.3), 1.8, degrees)
	for i in 2:
		kit.prop(&"gas", Vector3(6.6 + i * 1.3, 0.04, d - 8.8), 0.0)
	kit.prop(&"bin", Vector3(2.9, 0.04, d - 8.6))
	kit.spot(Vector3(-4.2, 0.04, 10.0), 160.0, &"Idle_FoldArms", &"dockworker", Vector2(5.0, 23.5), 0.5, 0, false)
	kit.spot(Vector3(4.4, 0.04, d - 9.2), 20.0, &"Idle_TalkingPhone", &"civilian", Vector2(6.0, 23.0), 0.4, 0, false)


static func containers(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	var d := kit.site.depth
	kit.paving(-w, 0.0, w, d, SiteKit.CONCRETE, 12)
	kit.fence(Vector3(-w, 0, d), Vector3(w, 0, d), 2.4, SiteKit.STEEL, true)
	kit.fence(Vector3(-w, 0, 0.4), Vector3(-w, 0, d), 2.4, SiteKit.STEEL, true)
	kit.fence(Vector3(w, 0, 0.4), Vector3(w, 0, d), 2.4, SiteKit.STEEL, true)
	kit.fence(Vector3(-w, 0, 0.3), Vector3(-6.0, 0, 0.3), 2.4, SiteKit.STEEL, true)
	kit.fence(Vector3(6.0, 0, 0.3), Vector3(w, 0, 0.3), 2.4, SiteKit.STEEL, true)
	for row in 3:
		for i in 4:
			var x := -w + 8.0 + i * 12.4
			var z := 16.0 + row * 12.0
			for level in kit.random.randi_range(1, 3):
				kit.prop(&"container", Vector3(x, 0.04 + level * 2.6, z), 90.0 if kit.site.id == &"" else 0.0)
				kit.wall(Vector3(x - 3.0, level * 2.6, z - 1.2), Vector3(x + 3.0, level * 2.6 + 2.6, z + 1.2), &"metal")
	# A rail crane that stands over the rows.
	for x: float in [-w + 2.0, w - 14.0]:
		for z: float in [11.0, d - 5.0]:
			kit.block(Vector3(x - 0.35, 0, z - 0.35), Vector3(x + 0.35, 11.0, z + 0.35), Color(0.80, 0.55, 0.18), 11, &"metal")
	for z: float in [11.0, d - 5.0]:
		kit.box(Vector3(-w + 1.6, 11.0, z - 0.5), Vector3(w - 13.6, 12.0, z + 0.5), Color(0.80, 0.55, 0.18))
	kit.box(Vector3(-6.0, 11.1, 10.6), Vector3(-3.6, 12.4, d - 4.6), Color(0.80, 0.55, 0.18))
	kit.box(Vector3(-6.4, 9.4, 25.0), Vector3(-3.2, 11.2, 28.0), SiteKit.DARK)
	for x: float in [-5.6, -4.0]:
		kit.rod(Vector3(x, 9.4, 26.5), Vector3(x, 6.6, 26.5), 0.03, SiteKit.DARK, 3)
	kit.block(Vector3(w - 10.0, 0, 4.0), Vector3(w - 3.0, 2.9, 9.0), Color(0.50, 0.60, 0.61), 8, &"metal")
	kit.pane(Vector3(w - 6.5, 1.7, 3.96), 4.0, 1.1, Vector3.FORWARD, 0.33)
	for x: float in [13.0, 17.0, 21.0, 25.0, 29.0, 33.0]:  # bays for trailers, see TrailerYard
		kit.stripe(x - 0.07, d - 12.0, x + 0.07, d - 1.0)
	mast(kit, Vector3(w - 11.0, 0, 11.0))
	mast(kit, Vector3(-w + 4.0, 0, 9.0))
	for i in 5:
		kit.spot(Vector3(-w + 9.0 + i * 11.0, 0.04, 9.0 + (i % 2) * 3.0), i * 77.0, [&"Idle_FoldArms", &"Idle_Talking", &"Fixing_Kneeling", &"Idle_TalkingPhone", &"Walk_Formal"][i % 4], &"dockworker", Vector2(6.0, 21.0), 0.55, 0, false)
	sign_board(kit, Vector3(9.5, 0, 1.6), "SOUND FREIGHT", "DELIVERIES 6 TO 22")


## The sign on a tall post in front of a hotel by the road. In the space of the building.
static func hotel_sign(parts: CityParts, building: Building) -> void:
	var lot := building.lot
	var xf := Transform3D(lot.transform.basis, lot.transform.origin - parts.origin)
	var x := -lot.width * 0.5 + 1.5
	var name := HOTELS[lot.id % HOTELS.size()]
	var colour := NEON[lot.id % NEON.size()]
	var other := NEON[(lot.id + 2) % NEON.size()]
	var steel := SiteKit.paint(SiteKit.STEEL)
	var dark := SiteKit.paint(Color(0.10, 0.11, 0.13))
	for post: float in [-0.7, 0.7]:
		parts.solid.rod(xf * Vector3(x + post, -1.0, -1.8), xf * Vector3(x + post, 9.6, -1.8), 0.09, steel, 6)
	parts.solid.box(xf, Vector3(x - 0.22, 5.0, -4.4), Vector3(x + 0.22, 9.4, 0.8), dark)
	parts.boxes.append([xf * Transform3D(Basis.IDENTITY, Vector3(x, 2.0, -1.8)), Vector3(1.7, 6.0, 0.3), &"metal"])
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, PI * 0.5 * side)
		var put := func(text: String, y: float, high: float, tint: Color, face: StringName) -> void:
			parts.words.append([text, xf * Transform3D(turn, Vector3(x + side * 0.24, y, -1.8)), high, tint, 0.9, face])
		put.call(name, 8.5, 0.56 if name.length() < 11 else 0.44, colour, &"title")
		put.call("HOTEL", 7.3, 0.85, other, &"strong")
		put.call("VACANCIES" if lot.id % 3 else "NO VACANCIES", 5.8, 0.36, Color(1.0, 0.3, 0.2) if lot.id % 3 == 0 else Color(0.4, 1.0, 0.5), &"strong")
	for y: float in [5.05, 9.3]:
		for side: float in [-1.0, 1.0]:
			parts.light(xf, Vector3(x + side * 0.24 - 0.02, y, -4.3), Vector3(x + side * 0.24 + 0.02, y + 0.06, 0.7), colour, 0.5, 5.0)
