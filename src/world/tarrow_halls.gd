class_name TarrowHalls
extends RefCounted
## The houses of Tarrowmouth that Ines can enter: the passenger terminal, the customs house, the control tower, the seamen's bar and the fish hall.

const KINDS: Array[StringName] = [&"port_terminal", &"port_forecourt", &"port_customs", &"port_control", &"port_bar", &"port_fish"]


## On a thread, after the island is planned: trees, footpaths, the outline from afar (CivicKit.far_mass).
static func plan(map: SkelmarMap, site: WorldMap.Site) -> void:
	match site.kind:
		&"port_terminal": TarrowTerminal.outline(map, site)
		&"port_forecourt": TarrowForecourt.outline(map, site)


static func rooms(site: WorldMap.Site) -> Dictionary[StringName, Dictionary]:
	match site.kind:
		&"port_terminal": return TarrowTerminal.rooms(site)
	return {}


static func draw(kit: SiteKit) -> void:
	match kit.site.kind:
		&"port_terminal": TarrowTerminal.new(kit).draw()
		&"port_forecourt": TarrowForecourt.new(kit).draw()
