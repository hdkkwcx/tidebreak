class_name TarrowHalls
extends RefCounted
## The houses of Tarrowmouth that Ines can enter: the passenger terminal, the customs house, the control tower, the seamen's bar and the fish hall.

const KINDS: Array[StringName] = [&"port_terminal", &"port_customs", &"port_control", &"port_bar", &"port_fish"]


## On a thread, after the island is planned: trees, footpaths, the outline from afar (CivicKit.far_mass).
static func plan(_map: SkelmarMap, _site: WorldMap.Site) -> void:
	pass


static func rooms(_site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	return {}


static func draw(_kit: SiteKit) -> void:
	pass
