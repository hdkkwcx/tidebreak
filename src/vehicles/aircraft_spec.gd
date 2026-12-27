class_name AircraftSpec
extends CarSpec
## What makes one aircraft itself, on top of what every vehicle has. `wheel_positions` are the points it stands on.

const KINDS: Array[StringName] = [&"dipper", &"bustard"]

@export_group("In the air")
@export var lift := &"rotor"  ## What carries it. Aircraft.make() picks the class by this, so wings can join later.
@export var top_speed := 66.0  ## Metres per second.
@export var climb := 11.0
@export var sink := 9.0
@export var lean_limit := 27.0  ## Degrees it tilts at most.
@export var agility := 1.0  ## How quickly it takes up a new attitude.
@export var ceiling := 520.0  ## Metres above the sea where it climbs no more.
@export var spool_time := 4.5  ## Seconds from a cold start until it can lift off.
@export var rolls := false  ## Stands on wheels rather than skids.
@export_group("Rotor")
@export var rotor_radius := 4.9
@export var rotor_hub := Vector3(0, 3.0, 0.1)
@export var rotor_blades := 4
@export var rotor_turns := 6.4  ## A second, at full speed.
@export_group("Fittings")
## Named places on the airframe, in its own space: engine, searchlight, door, and later whatever may be hung on it.
@export var points: Dictionary[StringName, Vector3] = {}
## What each slot takes, by slot. The hangar offers these, and a saved aircraft remembers its choice in `Aircraft.fittings`.
@export var slots: Dictionary[StringName, PackedStringArray] = {}


func point(which: StringName) -> Vector3:
	return points.get(which, centre_of_mass)
