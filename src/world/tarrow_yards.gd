class_name TarrowYards
extends RefCounted
## The working ground of Tarrowmouth: container stacks, tank farm, lorry park, sheds, grain silos and the light on the mole.


static func plan(_map: SkelmarMap, _site: WorldMap.Site) -> void:
	pass


static func rooms(_site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {}


static func draw(_kit: SiteKit) -> void:
	pass
