class_name MercerySites
extends RefCounted
## The business district: plaza, bank, hotel, the tower one can go up.


## Before any house is placed: car parks, extra buildings, footpaths. The plot is level and reserved.
static func plan(map: SkelmarMap, site: WorldMap.Site, lots: SkelmarLots) -> void:
	var building := func(style: StringName, floors: int) -> void:
		lots._add(site.road, site.front, site.width, site.depth, floors, style, site.id)
	match site.kind:
		&"meridian": building.call(&"meridian", Tower.MERIDIAN_FLOORS + 2)
		&"bank": building.call(&"bank", 4)
		&"grand_hotel": building.call(&"grand_hotel", 14)
		&"car_park": Tower.plan(map, lots)


## The rooms Ines can walk into: place -> what Interiors.plan() describes. The builder draws them with SiteKit.room().
static func rooms(_map: WorldMap, site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	match site.kind:
		&"meridian": return MeridianHouse.rooms(site)
	return {}


## Runs on a worker thread.
static func draw(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	match kit.site.kind:
		&"meridian": MeridianHouse.new(kit).draw()
		_: kit.paving(-w, 0.0, w, kit.site.depth, SiteKit.CONCRETE)
