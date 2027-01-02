class_name SkelmarSites
extends RefCounted
## Every plot on Skelmar with something of its own on it: where it lies and who builds it. See SiteKit for what a builder gets.

## [name, kind, junctions of the road, how far along it, side (1, -1, or 0 for whichever fits), width, depth]
const TABLE: Array[Array] = [
	[&"lorry_park", &"lorry_park", "T1", "S1", 0.55, 0.0, 84.0, 58.0],
	[&"landfall_fuel", &"fuel", "T1", "T2", 0.55, 0.0, 44.0, 30.0],
	[&"container_depot", &"containers", "S2", "S4", 0.5, 0.0, 74.0, 54.0],
	[&"south_fuel", &"fuel", "M2", "M3", 0.3, 0.0, 40.0, 28.0],
	[&"hollin_lorry_rest", &"lorry_rest", "S1", "S6", 0.4, 0.0, 60.0, 34.0],
	[&"high_school", &"school", "M3", "A1", 0.5, 0.0, 200.0, 180.0],
	[&"law_courts", &"law_courts", "H0:0", "H0:90", 0.5, 0.0, 50.0, 38.0],
	[&"town_hall", &"town_hall", "H1:0", "H1:60", 0.4, 0.0, 46.0, 30.0],
	[&"library", &"library", "H1:180", "H1:240", 0.5, 0.0, 40.0, 28.0],
	[&"market_hall", &"market_hall", "H1:60", "H1:120", 0.5, 0.0, 46.0, 34.0],
	[&"court_gardens", &"park", "H1:240", "H1:300", 0.5, 0.0, 80.0, 46.0],
	[&"skelmar_hospital", &"hospital", "C2", "C3", 0.5, 0.0, 70.0, 52.0],
	[&"fire_station", &"fire_station", "G32", "C1", 0.35, 0.0, 38.0, 30.0],
	[&"skelmar_police", &"police", "M1", "M2", 0.6, 0.0, 40.0, 30.0],
	[&"ferrymans_green", &"park", "M2", "C3", 0.5, 0.0, 120.0, 90.0],
	[&"sports_ground", &"sports_ground", "C3", "C4", 0.5, 0.0, 116.0, 84.0],
	[&"cemetery", &"cemetery", "H2:320", "K5", 0.25, 0.0, 110.0, 80.0],
	[&"tram_depot", &"tram_depot", "G03", "D0", 0.5, 0.0, 90.0, 60.0],
	[&"meridian_house", &"meridian", "G11", "G21", 0.5, -1.0, 46.0, 40.0],
	[&"mercery_plaza", &"plaza", "G11", "G21", 0.5, 1.0, 100.0, 62.0],
	[&"bank", &"bank", "G21", "G31", 0.4, 0.0, 34.0, 26.0],
	[&"grand_hotel", &"grand_hotel", "G01", "G11", 0.5, 0.0, 46.0, 32.0],
	[&"car_park", &"car_park", "G12", "G22", 0.5, 0.0, 60.0, 40.0],
	[&"airstrip", &"airstrip", "A2", "F3", 0.5, 0.0, 300.0, 70.0],
	[&"substation", &"substation", "F1", "F2", 0.3, 0.0, 44.0, 32.0],
	[&"water_tower", &"water_tower", "F5", "F6", 0.3, 0.0, 22.0, 22.0],
	[&"water_works", &"water_works", "Y0", "Z5", 0.4, 0.0, 70.0, 46.0],
	[&"acre_fuel", &"fuel", "A1", "A2", 0.5, 0.0, 40.0, 28.0],
	[&"wind_pump_1", &"wind_pump", "A2", "F3", 0.12, 0.0, 16.0, 16.0],
	[&"wind_pump_2", &"wind_pump", "F3", "F4", 0.5, 0.0, 16.0, 16.0],
	[&"wind_pump_3", &"wind_pump", "F1", "F2", 0.7, 0.0, 16.0, 16.0],
	[&"wind_pump_4", &"wind_pump", "A2", "F5", 0.6, 0.0, 16.0, 16.0],
	[&"wind_pump_5", &"wind_pump", "F5", "F6", 0.7, 0.0, 16.0, 16.0],
	[&"stilts_west", &"stilts", "X6", "X1", 0.55, 0.0, 90.0, 40.0],
	[&"stilts_middle", &"stilts", "X6", "X2", 0.5, 0.0, 90.0, 40.0],
	[&"stilts_east", &"stilts", "X5", "X3", 0.5, 0.0, 90.0, 40.0],
	[&"stilts_shore", &"stilts", "X2", "X3", 0.5, 0.0, 110.0, 44.0],
]
## Ordinary houses that Ines can use: [place, junctions, along, style, width, depth, floors].
const HOUSES: Array[Array] = [
	[&"landfall_garage", "T2", "T3", 0.35, &"warehouse", 24.0, 17.0, 1],
	[&"landfall_home", "L1", "L2", 0.6, &"terrace", 11.0, 11.0, 3],
]


static func plan(map: SkelmarMap, lots: SkelmarLots) -> void:
	for house in HOUSES:
		lots._building(house[0], house[1], house[2], house[3], house[4], house[5], house[6], house[7])
	for row in TABLE:
		var road := map.road_between(row[2], row[3])
		var placed := false
		for slide: float in [0.0, 0.08, -0.08, 0.16, -0.16, 0.24, -0.24, 0.32, -0.32]:
			for side: float in ([1.0, -1.0] if row[5] == 0.0 else [row[5]]):
				var front := map.frontage(road, side, map.graph.roads[road].length * clampf(row[4] + slide, 0.05, 0.95))
				if placed or not lots._fits(front, row[6], row[7], true):
					continue
				placed = true
				_add(map, lots, row, road, front)
			if placed:
				break
		if not placed:
			push_error("No room for " + String(row[0]))


static func _add(map: SkelmarMap, lots: SkelmarLots, row: Array, road: int, front: Transform3D) -> void:
	var site := WorldMap.Site.new()
	site.id = row[0]
	site.kind = row[1]
	site.front = front
	site.width = row[6]
	site.depth = row[7]
	site.road = road
	if site.kind != &"stilts":  # those stand over the mud
		map.level_area(front, site.width, site.depth)
	map.sites.append(site)
	map.places[site.id] = front
	var middle := site.middle()
	lots._reserve(Vector2(middle.x, middle.z), Vector2(front.basis.x.x, front.basis.x.z), Vector2(site.width, site.depth) * 0.5)
	if builder_of(site.kind) == LandfallSites:
		LandfallSites.plan(map, site)
	else:
		builder_of(site.kind).plan(map, site, lots)


static func builder_of(kind: StringName) -> GDScript:
	match kind:
		&"lorry_park", &"lorry_rest", &"fuel", &"containers": return LandfallSites
		&"school": return SchoolSite
		&"tram_depot": return TramDepot
		&"meridian", &"plaza", &"bank", &"grand_hotel", &"car_park": return MercerySites
		&"mast": return MastSites
		&"airstrip", &"substation", &"water_tower", &"water_works", &"wind_pump", &"stilts": return CountrySites
	return CourtSites


## The rooms of every site, for Interiors.plan().
static func rooms(map: WorldMap) -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for site in map.sites:
		if TarrowSites.is_one(site.kind):
			out.merge(TarrowSites.rooms(site))
		elif builder_of(site.kind) != LandfallSites:
			out.merge(builder_of(site.kind).rooms(map, site))
	return out


static func draw(kit: SiteKit) -> void:
	if TarrowSites.is_one(kit.site.kind):
		TarrowSites.draw(kit)
		return
	builder_of(kit.site.kind).draw(kit)
