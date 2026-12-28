class_name BikeSpec
extends CarSpec
## What makes one motorcycle itself, on top of what every vehicle has. `wheel_positions` names each of the two wheels twice
## (front, front, rear, rear), so that whatever reads axles from it goes on working. Points are in the bike's own space, upright.
## `seat` is the rider's hip joint and `recline` below 0 leans the rider forward. The figures of the model are in tools/blender/build_bikes.py.

const KINDS: Array[StringName] = [&"scooter", &"road_bike"]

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
