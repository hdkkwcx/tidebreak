class_name LongCase
extends TestCase
## A flat plate, or a slope, and an articulated lorry that is driven as with keys.

const TICKS := 120
const HASTE := 10  ## Runs the same 1/120 s steps this many times faster than real time.

var tractor: Tractor
var trailer: Trailer
var hands := SteeringHand.new()
var worst_gap := 0.0  # metres between the plate and the pin
var fastest := 0.0
var steepest := 0.0  # degrees either of them leaned


func _enter_tree() -> void:
	Engine.physics_ticks_per_second = TICKS * HASTE
	Engine.time_scale = HASTE
	Engine.max_physics_steps_per_frame = HASTE * 4


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = TICKS
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8
	Weather.wetness = 0.0


func clear() -> void:
	for child in get_children():
		child.queue_free()
	await physics_frames(3)


func ground(slope := 0.0) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4000, 2, 4000)
	collider.shape = shape
	collider.position.y = -1.0
	body.add_child(collider)
	body.rotation.x = slope
	add_child(body)


func pair(at := Transform3D.IDENTITY) -> void:
	tractor = Car.create(&"tractor") as Tractor
	trailer = Car.create(&"trailer") as Trailer
	tractor.transform = at.translated_local(Vector3.UP * 0.05)
	trailer.transform = at.translated_local(Vector3(0, 0.05, 6.0))
	add_child(tractor)
	add_child(trailer)
	tractor.couple(trailer, true)
	hands = SteeringHand.new()
	worst_gap = 0.0
	fastest = 0.0
	steepest = 0.0


## Holds keys for a time. `wish` is -1, 0 or 1.
func hold(seconds: float, gas: float, brake: float, wish := 0.0, handbrake := false) -> void:
	for i in roundi(seconds * TICKS):
		tractor.throttle = gas
		tractor.brake = brake
		tractor.handbrake = handbrake
		tractor.steer = hands.turn(tractor, wish, 1.0 / TICKS)
		await get_tree().physics_frame
		watch()


func watch() -> void:
	fastest = maxf(fastest, maxf(tractor.linear_velocity.length(), trailer.linear_velocity.length()))
	steepest = maxf(steepest, rad_to_deg(maxf(tractor.global_basis.y.angle_to(Vector3.UP), trailer.global_basis.y.angle_to(Vector3.UP))))
	if tractor.trailer and tractor._drawn >= 1.0:
		worst_gap = maxf(worst_gap, tractor.plate().distance_to(trailer.pin()))


func brakes_until_still(most := 20.0) -> void:
	for i in roundi(most * TICKS):
		tractor.throttle = 0.0
		tractor.brake = 1.0 if tractor.speed > 0.7 else 0.0
		tractor.handbrake = tractor.speed <= 0.7
		tractor.steer = hands.turn(tractor, 0.0, 1.0 / TICKS)
		await get_tree().physics_frame
		watch()
		if tractor.linear_velocity.length() < 0.05 and trailer.linear_velocity.length() < 0.05:
			return


func reach_speed(speed: float, most := 60.0) -> float:
	var seconds := 0.0
	while tractor.speed < speed and seconds < most:
		await hold(0.1, 1.0, 0.0)
		seconds += 0.1
	return seconds
