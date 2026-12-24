class_name CourtSites
extends RefCounted
## The public buildings of the capital: courts, town hall, library, market hall, hospital, stations, parks.


## Before any house is placed: car parks, extra buildings, footpaths. The plot is level and reserved.
static func plan(_map: SkelmarMap, _site: WorldMap.Site, _lots: SkelmarLots) -> void:
	pass


## The rooms Ines can walk into: place -> what Interiors.plan() describes. The builder draws them with SiteKit.room().
static func rooms(_map: WorldMap, _site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {}


## Runs on a worker thread.
static func draw(kit: SiteKit) -> void:
	var w := kit.site.width * 0.5
	kit.paving(-w, 0.0, w, kit.site.depth, SiteKit.CONCRETE)
