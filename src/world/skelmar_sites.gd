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
	map.level_area(front, site.width, site.depth)
	map.sites.append(site)
	map.places[site.id] = front
	var middle := site.middle()
	lots._reserve(Vector2(middle.x, middle.z), Vector2(front.basis.x.x, front.basis.x.z), Vector2(site.width, site.depth) * 0.5)
	match site.kind:
		&"lorry_park", &"lorry_rest": LandfallSites.plan_lorries(map, site)
		&"fuel": LandfallSites.plan_fuel(map, site)


static func draw(kit: SiteKit) -> void:
	match kit.site.kind:
		&"lorry_park", &"lorry_rest": LandfallSites.lorry_park(kit)
		&"fuel": LandfallSites.fuel(kit)
		&"containers": LandfallSites.containers(kit)
