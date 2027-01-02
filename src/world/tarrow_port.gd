class_name TarrowPort
extends Node3D
## What stands or moves at Tarrowmouth and is seen from far beyond the chunk it belongs to: cranes, ships, the far lights. There as soon as Skelmar is.

var game: Game
var map: SkelmarMap
var materials: CityMaterials
var hour := func() -> float: return 12.0
var day := func() -> int: return 0
var is_loaded := func(_at: Vector3) -> bool: return true

var fleet: TarrowFleet
var cranes: TarrowCranes
var ships: TarrowShips


static func of(city: SkelmarCity, for_game: Game) -> TarrowPort:
	var port := TarrowPort.new()
	port.game = for_game
	port.map = city.map
	port.materials = city.materials
	return port


func _ready() -> void:
	fleet = TarrowFleet.of(self)
	game.fleet = fleet
	add_child(fleet)
	ships = TarrowShips.new()
	ships.port = self
	add_child(ships)
	cranes = TarrowCranes.new()
	cranes.port = self
	add_child(cranes)


## Metres from a place to the nearest ground of the port.
static func away(at: Vector3) -> float:
	return Tarrow.off(SkelmarMap.local(at.x, at.z))
