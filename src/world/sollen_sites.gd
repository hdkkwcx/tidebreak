class_name SollenSites
extends RefCounted
## The buildings of the air base: where each stands, and who draws it. Hangars, tower and stores are in FieldSites, the houses
## of the garrison in GarrisonSites. Same space as all sites, see SiteKit.

## [name, kind, middle of its front in metres from the middle of the island, the way it lies from there, width, depth]
const TABLE: Array[Array] = [
	[&"gatehouse", &"gatehouse", Vector2(-416, -28.5), Vector2(0, -1), 20.0, 12.0],
	[&"hangar_one", &"hangar", Vector2(-84, -340), Vector2(-1, 0), 56.0, 44.0],
	[&"hangar_two", &"hangar", Vector2(-84, -272), Vector2(-1, 0), 56.0, 44.0],
	[&"hangar_three", &"hangar", Vector2(-84, -204), Vector2(-1, 0), 56.0, 44.0],
	[&"field_tower", &"tower", Vector2(-84, -128), Vector2(-1, 0), 40.0, 30.0],
	[&"field_office", &"office", Vector2(-202, -100), Vector2(-1, 0), 48.0, 24.0],
	[&"armoury", &"armoury", Vector2(-202, -200), Vector2(-1, 0), 26.0, 22.0],
	[&"barracks_one", &"barracks", Vector2(-202, 62), Vector2(-1, 0), 44.0, 18.0],
	[&"barracks_two", &"barracks", Vector2(-202, 122), Vector2(-1, 0), 44.0, 18.0],
	[&"barracks_three", &"barracks", Vector2(-202, 182), Vector2(-1, 0), 44.0, 18.0],
	[&"fuel_store", &"fuel_store", Vector2(-202, -470), Vector2(-1, 0), 70.0, 50.0],
	[&"motor_pool", &"motor_pool", Vector2(-177, 180), Vector2(1, 0), 90.0, 60.0],
	[&"radar", &"radar", Vector2(-322, 884), Vector2(0, 1), 26.0, 26.0],
	[&"sollen_quay", &"quay", Vector2(-398, 640), Vector2(-1, 0), 146.0, 19.0],
	[&"lookout_north", &"lookout", Vector2(-60, -1060), Vector2(0, -1), 8.0, 8.0],
	[&"lookout_east", &"lookout", Vector2(374, -420), Vector2(1, 0), 8.0, 8.0],
	[&"lookout_south", &"lookout", Vector2(374, 440), Vector2(1, 0), 8.0, 8.0],
	[&"lookout_harbour", &"lookout", Vector2(-404, 540), Vector2(-1, 0), 8.0, 8.0],
]


static func plan(map: SollenMap) -> void:
	for row in TABLE:
		var site := WorldMap.Site.new()
		site.id = row[0]
		site.kind = row[1]
		var at := SollenMap.at(row[2])
		var into := Vector3(row[3].x, 0, row[3].y)
		var high := map.height(at.x, at.y)
		site.front = Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), Vector3(at.x, high + 0.05 if site.kind in [&"radar", &"lookout"] else SollenMap.LEVEL + 0.02, at.y))
		site.width = row[4]
		site.depth = row[5]
		if site.kind != &"quay":
			var made := site.front
			made.origin.y += WorldMap.PAVEMENT_RISE - 0.06
			map.level_area(made, site.width, site.depth)
		map.sites.append(site)
		builder_of(site.kind).outline(site)
		if site.kind != &"lookout":
			CourtSites.clear(site, -site.width * 0.5, -4.0, site.width * 0.5, site.depth)


static func reserve(map: SollenMap, lots: LotPlan) -> void:
	for site in map.sites:
		var middle := site.middle()
		lots._reserve(Vector2(middle.x, middle.z), Vector2(site.front.basis.x.x, site.front.basis.x.z), Vector2(site.width, site.depth) * 0.5)


static func builder_of(kind: StringName) -> GDScript:
	return GarrisonSites if kind in [&"gatehouse", &"office", &"armoury", &"barracks", &"lookout"] else FieldSites


static func rooms(map: WorldMap) -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for site in map.sites:
		out.merge(builder_of(site.kind).rooms(site))
	return out


static func draw(parts: CityParts, site: WorldMap.Site) -> void:
	builder_of(site.kind).draw(CivicKit.new(SiteKit.new(parts, site)))


static func find(map: WorldMap, id: StringName) -> WorldMap.Site:
	for site in map.sites:
		if site.id == id:
			return site
	return null
