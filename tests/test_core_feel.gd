extends TestCase
## Measures how the car and player behave, in real units.

const TICKS := 120


func _floor() -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4000, 2, 4000)
	collider.shape = shape
	collider.position.y = -1
	body.add_child(collider)
	add_child(body)


func _car() -> Car:
	_floor()
	var car := Car.new()
	car.position.y = 0.3
	add_child(car)
	await physics_frames(TICKS * 2)
	return car


func test_car_settles_level() -> void:
	var car: Car = await _car()
	check(car.grounded_wheels == 4, "only %d wheels on the ground" % car.grounded_wheels)
	check(car.linear_velocity.length() < 0.05, "still moving at %.3f m/s" % car.linear_velocity.length())
	check(car.global_basis.y.y > 0.999, "not level")


func test_car_accelerates_and_brakes() -> void:
	var car: Car = await _car()
	car.throttle = 1.0
	var ticks := 0
	while car.speed < 27.78 and ticks < TICKS * 20:
		await physics_frames(1)
		ticks += 1
	var seconds := float(ticks) / TICKS
	check(seconds > 4.0 and seconds < 10.0, "0-100 km/h took %.1f s" % seconds)
	car.throttle = 0.0
	car.brake = 1.0
	var start := car.global_position
	ticks = 0
	while car.speed > 1.0 and ticks < TICKS * 10:
		await physics_frames(1)
		ticks += 1
	var distance := start.distance_to(car.global_position)
	check(distance > 28.0 and distance < 60.0, "100-0 km/h took %.1f m" % distance)
	check(absf(car.global_position.x) < 1.5, "pulled %.2f m sideways" % car.global_position.x)
	print("     0-100 in %.1f s, 100-0 in %.1f m" % [seconds, distance])


func test_car_corners_without_rolling() -> void:
	var car: Car = await _car()
	car.throttle = 1.0
	await physics_frames(TICKS * 5)
	car.steer = 1.0
	car.throttle = 0.4
	var yaw := car.global_rotation.y
	var lowest := 1.0
	for i in TICKS * 3:
		await physics_frames(1)
		lowest = minf(lowest, car.global_basis.y.y)
	check(lowest > 0.95, "leaned to %.2f" % lowest)
	check(angle_difference(yaw, car.global_rotation.y) < -0.3, "steering right did not turn right")


func test_handbrake_starts_a_slide() -> void:
	var car: Car = await _car()
	car.throttle = 1.0
	await physics_frames(TICKS * 4)
	car.throttle = 0.0
	car.steer = 1.0
	car.handbrake = true
	var most := 0.0
	for i in TICKS * 2:
		await physics_frames(1)
		if car.linear_velocity.length() > 4.0:
			most = maxf(most, (-car.global_basis.z).angle_to(car.linear_velocity))
	check(most > 0.35, "largest slide angle was %.2f rad" % most)


func test_player_moves_and_uses_car() -> void:
	var car: Car = await _car()
	var player := Player.new()
	player.position = Vector3(-2.2, 0.05, 0)
	add_child(player)
	await physics_frames(30)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await physics_frames(TICKS)
	var pace := Vector3(player.velocity.x, 0, player.velocity.z).length()
	Input.action_release("move_forward")
	Input.action_release("sprint")
	check(absf(pace - Player.SPRINT) < 0.3, "sprint pace was %.1f" % pace)
	await physics_frames(TICKS)
	check(player.velocity.length() < 0.1, "did not stop")
	check(player.nearest_car() == null, "car reachable from %.1f m" % player.global_position.distance_to(car.global_position))
	player.global_position = Vector3(-2.2, 0.05, 0)
	check(player.nearest_car() == car, "car not found next to the player")
	player.enter_car(car)
	Input.action_press("accelerate")
	await physics_frames(TICKS)
	Input.action_release("accelerate")
	check(car.speed > 3.0, "car did not drive, %.1f m/s" % car.speed)
	player.leave_car()
	await physics_frames(TICKS)
	check(player.car == null and car.driver == null, "still in the car")
	check(player.is_on_floor(), "not standing after getting out")
