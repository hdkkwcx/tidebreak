class_name FieldBase
extends Node3D
## Everything that happens on Sollen Field, once the island is there: the machines on the flight line, the things she can use, the garrison.

var game: Game
var is_solid: Callable
var island: SollenCity
var lights: FieldLights
var line := FlightLine.new()
var desks := FieldDesks.new()
var garrison := Garrison.new()
var gate := FieldGate.new()


static func open(game_: Game, island_: SollenCity, solid: Callable) -> FieldBase:
	var base := FieldBase.new()
	base.game = game_
	base.island = island_
	base.is_solid = solid
	return base


func _ready() -> void:
	lights = FieldLights.new()
	add_child(lights)
	line.game = game
	line.is_solid = is_solid
	add_child(line)
	desks.base = self
	add_child(desks)
	game.counters.others[&"field"] = desks
	garrison.base = self
	add_child(garrison)
	gate.base = self
	add_child(gate)


func _exit_tree() -> void:
	game.counters.others.erase(&"field")


## A place in the space of one of the sites, in the world.
func spot(site: StringName, at: Vector3) -> Vector3:
	return SollenSites.find(island.map, site).front * at
