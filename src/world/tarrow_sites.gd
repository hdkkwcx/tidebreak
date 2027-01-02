class_name TarrowSites
extends RefCounted
## Every plot of Tarrowmouth with something on it: where it lies and who builds it. They are placed by hand, after the whole island is planned,
## and are ordinary sites of SkelmarMap from then on. In the space of a site z runs away from its front, as everywhere: see SiteKit.

## [name, kind, middle of its front in the island's metres, turn in degrees (0: the front faces north, 180: south), width, depth]
const TABLE: Array[Array] = [
	[&"tarrow_yard", &"port_yard", Vector2(-1649, 1196), 0.0, 280.0, 654.0],
	[&"tarrow_tanks", &"port_tanks", Vector2(-1676, 1166), 180.0, 300.0, 330.0],
	[&"tarrow_lorries", &"port_lorries", Vector2(-1470, 1020), 90.0, 100.0, 130.0],
	[&"tarrow_sheds_west", &"port_sheds", Vector2(-1320, 1194), 0.0, 220.0, 84.0],
	[&"tarrow_silos", &"port_silos", Vector2(-1130, 1206), 0.0, 62.0, 190.0],
	[&"tarrow_sheds_pier", &"port_sheds", Vector2(-1130, 1420), 0.0, 62.0, 300.0],
	[&"tarrow_light", &"port_light", Vector2(-1171, 2044), 0.0, 14.0, 16.0],
	[&"tarrow_customs", &"port_customs", Vector2(-1350, 1164), 180.0, 64.0, 44.0],
	[&"tarrow_control", &"port_control", Vector2(-1130, 1750), 0.0, 32.0, 26.0],
	[&"tarrow_bar", &"port_bar", Vector2(-1020, 1194), 0.0, 24.0, 18.0],
	[&"tarrow_fish", &"port_fish", Vector2(-960, 1312), 180.0, 96.0, 46.0],
	[&"tarrow_terminal", &"port_terminal", Vector2(-780, 1420), 0.0, 124.0, 132.0],
	[&"tarrow_forecourt", &"port_forecourt", Vector2(-780, 1194), 0.0, 56.0, 194.0],
]


static func builder_of(kind: StringName) -> GDScript:
	return TarrowHalls if kind in TarrowHalls.KINDS else TarrowYards


## Called by Tarrow.settle(), on a thread.
static func plan(map: SkelmarMap, lots: SkelmarLots) -> void:
	for row in TABLE:
		var site := WorldMap.Site.new()
		site.id = row[0]
		site.kind = row[1]
		var at := SkelmarMap.at(row[2])
		site.front = Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])), Vector3(at.x, Tarrow.LEVEL, at.y))
		site.width = row[4]
		site.depth = row[5]
		map.sites.append(site)
		map.places[site.id] = site.front
		var middle := site.middle()
		lots._reserve(Vector2(middle.x, middle.z), Vector2(site.front.basis.x.x, site.front.basis.x.z), Vector2(site.width, site.depth) * 0.5)
		builder_of(site.kind).plan(map, site)


static func is_one(kind: StringName) -> bool:
	return String(kind).begins_with("port_")


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return builder_of(site.kind).rooms(site)


static func draw(kit: SiteKit) -> void:
	builder_of(kit.site.kind).draw(kit)
