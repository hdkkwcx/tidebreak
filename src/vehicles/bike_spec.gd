class_name BikeSpec
extends CarSpec
## What makes one motorcycle itself, on top of what every vehicle has. `wheel_positions` names each of the two wheels twice
## (front, front, rear, rear), so that whatever reads axles from it goes on working. Points are in the bike's own space, upright.
## `seat` is the rider's hip joint and `recline` below 0 leans the rider forward. The figures of the model are in tools/blender/build_bikes.py.

const KINDS: Array[StringName] = [&"scooter", &"road_bike"]

## Their share of all that drives, by the mix of the cars there (see CarSpec.MIXES).
const TRAFFIC := {
	&"town": {&"scooter": 0.07, &"road_bike": 0.02},
	&"docks": {&"scooter": 0.03, &"road_bike": 0.01},
	&"farm": {&"scooter": 0.01, &"road_bike": 0.03},
	&"city": {&"scooter": 0.08, &"road_bike": 0.025},
}

static var in_traffic := 1.0  ## Tests and measurements have more of them, or none.

@export_group("Two wheels")
@export var lean_limit := 42.0  ## Degrees. The grip of the tyres and the road may allow less.
@export var lean_speed := 1.0  ## How quickly it tips into a bend.
@export var tyre_round := 0.05  ## Radius of the tyre's own cross-section: how far a leaning wheel stands beside its middle.
@export var wheelie := 8.0  ## Degrees either wheel may come off the road under power or the brakes.
@export var automatic := false  ## One gear, and an engine that turns as the throttle asks.
@export_group("Fork and rider")
@export var steering_head := Vector3(0, 0.875, -0.44)  ## Where the fork turns.
@export var rake := 24.5  ## Degrees the steering axis leans back.
@export var bar := Vector3(0.335, 0.955, -0.345)  ## Middle of the right grip.
@export var pegs := Vector3(0.20, 0.44, 0.30)  ## The rider's right ankle.
@export var swing := Vector3(0, 0.425, 0.195)  ## Pivot of the rear arm.
@export var stand_lean := 9.0  ## Degrees it leans to the left on its stand.


func noun() -> String:
	return "bike"


## What drives here next: a motorcycle now and then, else a car from the mix.
static func or_car(rng: RandomNumberGenerator, mix: StringName) -> StringName:
	var roll := rng.randf()
	for which: StringName in TRAFFIC[mix]:
		roll -= TRAFFIC[mix][which] * in_traffic
		if roll < 0.0:
			return which
	return CarSpec.random(rng, mix).id
