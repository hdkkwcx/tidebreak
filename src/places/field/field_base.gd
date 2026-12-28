class_name FieldBase
extends Node3D
## Everything that happens on Sollen Field, once the island is there: the machines on the flight line, the things she can use, the garrison.

const VISITOR := Vector2(26, 225)  # beside the taxiway

var game: Game
var is_solid: Callable
var island: SollenCity
var lights: FieldLights
var line := FlightLine.new()
var desks := FieldDesks.new()
var garrison := Garrison.new()
var gate := FieldGate.new()
var timetable := FieldTimetable.new()
var visitor := ParkedPlane.new()  ## On open days somebody comes by air.


static func open(game_: Game, island_: SollenCity, solid: Callable) -> FieldBase:
	var base := FieldBase.new()
	base.game = game_
	base.island = island_
	base.is_solid = solid
	return base


func _ready() -> void:
	game.field = self
	lights = FieldLights.new()
	add_child(lights)
	line.game = game
	line.is_solid = is_solid
	for row: Array in [[0, &"troop_lorry"], [1, &"troop_lorry"], [3, &"armoured_car"], [4, &"field_car"], [5, &"field_car"]]:
		var bay := SollenSites.find(island.map, &"motor_pool").front
		line.motor.append([bay * Transform3D(Basis.IDENTITY, Vector3(-30.0 + row[0] * 12.0, 0.04, 47.5)), row[1]])
	add_child(line)
	visitor.game = game
	visitor.is_solid = is_solid
	visitor.is_field = true
	visitor.livery = &"regatta"
	var stand := SollenMap.at(VISITOR)
	visitor.where = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(stand.x, SollenMap.LEVEL + Airfield.TOP, stand.y))
	visitor.wanted = garrison.is_open_day
	add_child(visitor)
	desks.base = self
	add_child(desks)
	game.counters.others[&"field"] = desks
	garrison.base = self
	add_child(garrison)
	gate.base = self
	add_child(gate)
	timetable.base = self
	add_child(timetable)


func _exit_tree() -> void:
	game.field = null
	game.counters.others.erase(&"field")


## A place in the space of one of the sites, in the world.
func spot(site: StringName, at: Vector3) -> Vector3:
	return SollenSites.find(island.map, site).front * at
