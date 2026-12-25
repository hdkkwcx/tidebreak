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
		&"grand_hotel":
			building.call(&"grand_hotel", 14)
			MerceryHouses.lay_out(map, site)
		&"plaza": MerceryCross.lay_out(map, site, lots)
		&"car_park":
			MerceryGarage.lay_out(map, site)
			Tower.plan(map, lots)


## The rooms Ines can walk into: place -> what Interiors.plan() describes. The builder draws them with SiteKit.room().
static func rooms(_map: WorldMap, site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	match site.kind:
		&"meridian": return MeridianHouse.rooms(site)
		&"plaza": return MerceryCross.rooms(site).merged(MerceryGarage.passage_rooms(site))
		&"car_park": return MerceryGarage.rooms(site)
		&"bank", &"grand_hotel": return MerceryHouses.rooms(site)
	return {}


## Runs on a worker thread.
static func draw(kit: SiteKit) -> void:
	match kit.site.kind:
		&"meridian": MeridianHouse.new(kit).draw()
		&"plaza":
			MerceryCross.new(kit).draw()
			MerceryGarage.new(kit).draw_passage()
		&"car_park": MerceryGarage.new(kit).draw()
		&"bank", &"grand_hotel": MerceryHouses.new(kit).draw()
