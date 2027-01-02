class_name CarSpec
extends Resource
## Everything that makes one vehicle type itself. Instances live in assets/vehicles/<id>.tres.

const FOLDER := "res://assets/vehicles/"
const IDS: Array[StringName] = [&"hatch", &"saloon", &"coupe", &"sports", &"pickup", &"van", &"taxi", &"patrol",
	&"lorry", &"farm_truck", &"tourer", &"ambulance", &"fire_engine", &"school_bus", &"estate", &"supercar", &"rocket_truck",
	&"field_car", &"troop_lorry", &"armoured_car", &"box_van", &"trail_car", &"refuse_lorry", &"delivery_cart",
	&"city_bus", &"tractor", &"straddle_carrier", &"forklift"]
## Only the phone brings these, for a fee each time. They belong in nobody's traffic and in no garage.
const ON_CALL: Array[StringName] = [&"supercar", &"rocket_truck"]
## Traffic by the kind of place, as relative chances. "town" is Port Maren's and uses each type's own traffic_weight.
const MIXES := {
	&"docks": {&"lorry": 3.0, &"van": 1.8, &"pickup": 1.2, &"saloon": 0.7, &"hatch": 0.6, &"estate": 0.5, &"taxi": 0.3, &"farm_truck": 0.15, &"box_van": 1.0, &"delivery_cart": 0.4},
	&"farm": {&"farm_truck": 2.6, &"pickup": 1.7, &"hatch": 0.9, &"estate": 0.7, &"saloon": 0.7, &"lorry": 0.6, &"van": 0.6, &"coupe": 0.2, &"trail_car": 0.6, &"box_van": 0.2},
	&"city": {&"saloon": 1.8, &"hatch": 1.5, &"estate": 1.2, &"taxi": 1.2, &"van": 0.9, &"pickup": 0.45, &"coupe": 0.4, &"lorry": 0.35, &"tourer": 0.35, &"sports": 0.15, &"box_van": 0.5, &"delivery_cart": 0.15, &"trail_car": 0.12},
}
## Taking one of these is a crime even when nobody sits in it.
const SERVICES: Array[StringName] = [&"patrol", &"ambulance", &"fire_engine"]
const BOATS: Array[StringName] = [&"tern", &"auk", &"gannet", &"dunlin", &"warden"]

static var _kept: Dictionary[StringName, CarSpec] = {}  # held on to, or every draw from a mix reads models from the disk

@export var id: StringName
@export var display_name := ""
@export var model: PackedScene
@export var price := 0
@export var traffic_weight := 1.0  ## Relative chance of appearing in Port Maren's traffic.
@export var health := 1000.0
@export_range(0.05, 1.0) var frailty := 1.0  ## Share of every hit that gets through its armour. 1 is a car without any.
@export var paints: Array[Color] = []  ## Alpha is the strength of the metallic flake.
@export var grime := 0.0  ## 0 clean to 1 filthy, when it is new to the street.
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
@export var get_in := Vector3.ZERO  ## Where one gets in at the wheel, if passengers have doors of their own. Zero: near its middle or its cab.
@export var headlamp := Vector3(0.7, 0.65, -2.2)  ## Right lamp; the left mirrors it.
@export var cab_lamp := Vector3.ZERO  ## A dim lamp over the driver by night, in a cab too deep for the street lamps. Zero: none.
@export var beacons := false
@export var beacon_z := 0.0  ## Where along the roof they are.
@export var beacon_light := Color(0.20, 0.42, 1.0)
@export_group("Coupling")
@export var fifth_wheel := Vector3.ZERO  ## Middle of the plate a trailer rides on. Zero for all that pull none.
@export var kingpin := Vector3.ZERO  ## What a trailer hangs on. Zero for all that drive by themselves.
@export var legs := Vector3.ZERO  ## Where the right one of its legs meets the ground.
@export_group("Lifting")
@export var lifts := &""  ## What a Lifter carries: &"box" or &"pallet". Nothing for all others.
@export var axles := Vector2(1, 0)  ## Share of the steering angle that the front and the rear wheels take. Below 0 they turn the other way.
@export var more_axles: Array[float] = []  ## Between the front (0) and the rear one (1), for the eye only.
@export_group("Weight")
@export var mass := 1420.0
@export var centre_of_mass := Vector3(0, 0.34, 0.05)
@export var drag_area := 0.72
@export var steady := 0.0  ## How hard it pulls itself level after a knock. 0 leaves that to the springs, 1 is firm.
@export var downforce := 0.0  ## Newtons per (m/s)^2 that press it on the road.
@export_group("Drivetrain")
@export var engine_power := 165000.0
@export var max_drive_force := 8200.0
@export var gear_ratios: Array[float] = [3.6, 2.2, 1.5, 1.12, 0.88]
@export var final_drive := 3.7
@export var idle_rpm := 850.0
@export var redline_rpm := 6800.0
@export var front_drive_share := 0.0
@export_group("Rocket")
@export var thrust := 0.0  ## Newtons at full burn. 0 for everything without a rocket.
@export var thrust_until := 70.0  ## Metres per second at which it pushes no more.
@export var nozzle := Vector3(0, 1.4, 3.9)  ## Where the flame leaves it, pointing back.
@export var rams := false  ## Throws other vehicles out of its way.
@export_group("Suspension")
@export var ride_frequency := 1.6  ## Hz. Higher is stiffer.
@export var damping := 0.42  ## Share of critical damping.
@export var travel := 0.30
@export var anti_roll := 9000.0
@export_group("Tyres")
@export var grip := 1.05
@export var rear_grip := 1.0  ## Rear grip relative to the front. Below 1 the tail steps out sooner.
@export var rear_hold := 1.12  ## How much better the rear tyres hold sideways than `rear_grip` says. Not on the handbrake.
@export var brake_force := 15500.0
@export var max_steer := 0.62
@export_group("Afloat")
@export var draft := 0.0  ## How deep a boat sits. 0 for everything with wheels.
@export var hull_drag := Vector2(60.0, 13.0)  ## Newtons per m/s and per (m/s)^2 ahead; sets the top speed.
@export var turn_rate := 0.95  ## Radians a second at full helm.
@export var helm := 3.6  ## How soon she answers it. Less for heavy ones, which take their time to turn and to stop turning.


func is_boat() -> bool:
	return draft > 0.0


## What one calls it when the kind does not matter.
func noun() -> String:
	return "car"


static func named(which: StringName) -> CarSpec:
	if not _kept.has(which):
		_kept[which] = load(FOLDER + which + ".tres")
	return _kept[which]


## How often a type turns up in a mix, compared with the others in it.
static func weight(which: StringName, mix := &"town") -> float:
	return named(which).traffic_weight if mix == &"town" else float(MIXES[mix].get(which, 0.0))


## A type picked by chance from a mix: town, docks, farm or city.
static func random(rng: RandomNumberGenerator, mix := &"town") -> CarSpec:
	var total := 0.0
	for which in IDS:
		total += weight(which, mix)
	var roll := rng.randf() * total
	for which in IDS:
		roll -= weight(which, mix)
		if roll <= 0.0:
			return named(which)
	return named(IDS[0])
