class_name CarSpec
extends Resource
## Everything that makes one vehicle type itself. Instances live in assets/vehicles/<id>.tres.

const FOLDER := "res://assets/vehicles/"
const IDS: Array[StringName] = [&"hatch", &"saloon", &"coupe", &"sports", &"pickup", &"van", &"taxi", &"patrol"]
const BOATS: Array[StringName] = [&"tern", &"auk", &"gannet", &"warden"]

@export var id: StringName
@export var display_name := ""
@export var model: PackedScene
@export var price := 0
@export var traffic_weight := 1.0  ## Relative chance of appearing in ordinary traffic.
@export var health := 1000.0
@export var paints: Array[Color] = []  ## Alpha is the strength of the metallic flake.
@export_group("Layout")
@export var body_size := Vector3(1.84, 0.62, 4.45)
@export var wheel_positions: Array[Vector3] = []  ## Hubs at rest: front left, front right, rear left, rear right.
@export var wheel_radius := 0.34
@export var wheel_width := 0.22
@export var seat := Vector3(-0.38, 0.55, 0.2)  ## The driver's hip joint.
@export var recline := 16.0  ## Degrees the driver leans back.
@export var steering := Vector3(-0.38, 0.93, -0.28)  ## Centre of the steering wheel.
@export var column := -24.0  ## Degrees the steering wheel is tilted.
@export var pedals := Vector2(0.38, -0.62)  ## Height and z of the driver's ankles.
@export var headlamp := Vector3(0.7, 0.65, -2.2)  ## Right lamp; the left mirrors it.
@export var beacons := false
@export_group("Weight")
@export var mass := 1420.0
@export var centre_of_mass := Vector3(0, 0.34, 0.05)
@export var drag_area := 0.72
@export_group("Drivetrain")
@export var engine_power := 165000.0
@export var max_drive_force := 8200.0
@export var gear_ratios: Array[float] = [3.6, 2.2, 1.5, 1.12, 0.88]
@export var final_drive := 3.7
@export var idle_rpm := 850.0
@export var redline_rpm := 6800.0
@export var front_drive_share := 0.0
@export_group("Suspension")
@export var ride_frequency := 1.6  ## Hz. Higher is stiffer.
@export var damping := 0.42  ## Share of critical damping.
@export var travel := 0.30
@export var anti_roll := 9000.0
@export_group("Tyres")
@export var grip := 1.05
@export var rear_grip := 1.0  ## Rear grip relative to the front. Below 1 the tail steps out sooner.
@export var brake_force := 15500.0
@export var max_steer := 0.62
@export_group("Afloat")
@export var draft := 0.0  ## How deep a boat sits. 0 for everything with wheels.
@export var hull_drag := Vector2(60.0, 13.0)  ## Newtons per m/s and per (m/s)^2 ahead; sets the top speed.
@export var turn_rate := 0.95  ## Radians a second at full helm.


func is_boat() -> bool:
	return draft > 0.0


static func named(which: StringName) -> CarSpec:
	return load(FOLDER + which + ".tres")


## A type picked by traffic weight.
static func random(rng: RandomNumberGenerator) -> CarSpec:
	var total := 0.0
	for which in IDS:
		total += named(which).traffic_weight
	var roll := rng.randf() * total
	for which in IDS:
		roll -= named(which).traffic_weight
		if roll <= 0.0:
			return named(which)
	return named(IDS[0])
