extends LongCase
## The articulated lorry on a flat plate: does it stand, pull, stop, turn and fold without ever shaking or being flung?


func test_it_stands_still() -> void:
	ground()
	pair()
	await hold(3.0, 0.0, 0.0, 0.0, true)
	var from := trailer.global_position
	var mine := tractor.global_position
	var shake := 0.0
	for i in 5 * TICKS:
		await hold(1.0 / TICKS, 0.0, 0.0, 0.0, true)
		shake = maxf(shake, maxf(tractor.linear_velocity.length(), trailer.linear_velocity.length()))
	print("     coupled: moves %.4f m/s at most, crept %.4f m, gap %.4f m; tractor %.3f, trailer %.3f high" % [shake, trailer.global_position.distance_to(from), worst_gap, tractor.global_position.y, trailer.global_position.y])
	check(shake < 0.02, "it shakes with %.3f m/s" % shake)
	check(trailer.global_position.distance_to(from) < 0.01 and tractor.global_position.distance_to(mine) < 0.01, "it creeps")
	check(worst_gap < 0.03, "the joint opens by %.3f m" % worst_gap)
	check(absf(trailer.global_position.y) < 0.06 and absf(tractor.global_position.y) < 0.06, "it rides at the wrong height")


func test_a_trailer_stands_on_its_legs() -> void:
	ground(0.06)
	var lone := Car.create(&"trailer") as Trailer
	lone.transform = Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(0, 0.1, 0))
	add_child(lone)
	await physics_frames(3 * TICKS)
	var from := lone.global_position
	await physics_frames(20 * TICKS)
	print("     alone on a slope of 6 in 100: crept %.4f m in 20 s, %.4f m/s, legs carry %.0f kN" % [lone.global_position.distance_to(from), lone.linear_velocity.length(), lone.on_legs / 1000.0])
	check(lone.global_position.distance_to(from) < 0.02, "it creeps down the hill")
	check(lone.global_basis.y.angle_to(Vector3.UP) < 0.075, "it does not stand level")
	check(not lone.is_in_group("cars") and lone.is_in_group("vehicles"), "it counts as a car")


func test_pulls_and_stops() -> void:
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	var to_50 := await reach_speed(50.0 / 3.6)
	var to_80 := to_50 + await reach_speed(80.0 / 3.6)
	var from := tractor.global_position
	await brakes_until_still()
	var stop := tractor.global_position.distance_to(from)
	print("     50 km/h in %.1f s, 80 km/h in %.1f s, stops from there in %.1f m; gap %.3f m, folded %.1f degrees" % [to_50, to_80, stop, worst_gap, rad_to_deg(tractor.fold())])
	check(to_50 > 9.0 and to_50 < 30.0, "50 km/h after %.1f s" % to_50)
	check(stop > 40.0 and stop < 75.0, "stops in %.1f m" % stop)
	check(worst_gap < 0.05, "the joint opens by %.3f m" % worst_gap)
	check(absf(tractor.fold()) < 0.05, "it folds when it brakes in a straight line")
	await reach_speed(100.0 / 3.6, 60.0)
	print("     fastest %.0f km/h" % (tractor.speed * 3.6))


func test_turns_with_the_trailer_cutting_in() -> void:
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	await reach_speed(5.0)
	var outer := 0.0
	var tail := 0.0
	var turned := 0.0
	var was := tractor.global_rotation.y
	var track: Array[Vector3] = []
	var rear: Array[Vector3] = []
	while turned < TAU * 1.5:
		await hold(1.0 / TICKS, 0.35 if tractor.speed < 5.0 else 0.0, 0.0, 1.0)
		turned += absf(angle_difference(was, tractor.global_rotation.y))
		was = tractor.global_rotation.y
		if turned > TAU * 0.5:
			track.append(tractor.global_transform * Vector3(0, 0, -1.66))
			rear.append(trailer.global_transform * Vector3(0, 0, 2.95))
	outer = _radius(track)
	tail = _radius(rear)
	print("     circle at 5 m/s: front axle %.1f m, trailer's axles %.1f m, folded %.0f degrees, leans %.1f" % [outer, tail, rad_to_deg(tractor.fold()), steepest])
	check(outer < 10.0, "it needs %.1f m to turn" % outer)
	check(tail < outer - 1.5, "the trailer does not cut in")
	check(steepest < 8.0, "it leans %.0f degrees in a slow turn" % steepest)


func _radius(track: Array[Vector3]) -> float:
	var low := track[0]
	var high := track[0]
	for p in track:
		low = low.min(p)
		high = high.max(p)
	return ((high.x - low.x) + (high.z - low.z)) * 0.25


func test_folds_and_comes_straight_again() -> void:
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	await reach_speed(16.0)
	await hold(1.2, 0.0, 0.0, 1.0)
	await hold(4.0, 0.0, 1.0, 1.0, true)  # full lock, brakes and handbrake: as bad as it gets
	var fold := absf(rad_to_deg(tractor.fold()))
	print("     thrown about at 58 km/h: folded %.0f degrees, leaned %.0f, fastest %.1f m/s, gap %.3f" % [fold, steepest, fastest, worst_gap])
	check(fastest < 18.0, "it was flung at %.0f m/s" % fastest)
	await clear()
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	# In reverse with the assistance off: it runs away to one side until it stands folded.
	for i in 14 * TICKS:
		tractor.brake = 0.6 if tractor.speed > -3.0 else 0.0
		tractor.steer = 0.0
		tractor._reversing = false
		tractor.trailer.steer = 0.0
		tractor.steer_angle = 0.5
		await get_tree().physics_frame
		watch()
	fold = absf(rad_to_deg(tractor.fold()))
	print("     folded in reverse: %.0f degrees, gap %.3f, fastest %.1f" % [fold, worst_gap, fastest])
	check(fold > 60.0 and fold < 115.0, "folded %.0f degrees" % fold)
	check(fastest < 8.0 and steepest < 12.0, "folding flung it")
	await hold(16.0, 0.5, 0.0)
	print("     after pulling on: %.0f degrees at %.1f m/s" % [rad_to_deg(tractor.fold()), tractor.speed])
	check(absf(rad_to_deg(tractor.fold())) < 12.0, "it does not come straight again")


func test_tips_only_when_thrown_about() -> void:
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	await reach_speed(60.0 / 3.6)
	await hold(5.0, 0.3, 0.0, 1.0)
	print("     a key held at 60 km/h: leaned %.1f degrees" % steepest)
	check(tractor.trailer != null and steepest < 12.0, "it tips in an ordinary bend, %.0f degrees" % steepest)
	await clear()
	ground()
	pair()
	await hold(1.0, 0.0, 0.0)
	await reach_speed(85.0 / 3.6)
	tractor.steer = 1.0
	for i in 3 * TICKS:
		tractor.throttle = 1.0
		tractor.brake = 0.0
		tractor.steer = 1.0
		await get_tree().physics_frame
		watch()
	for i in 4 * TICKS:
		tractor.steer = -1.0
		await get_tree().physics_frame
		watch()
	print("     full lock both ways at 85 km/h: leaned %.0f degrees, torn off: %s, tipped: %s, fastest %.0f m/s" % [steepest, tractor.trailer == null, trailer.is_tipped(), fastest])
	check(trailer.is_tipped(), "nothing tips it")
	check(fastest < 27.0, "it was flung at %.0f m/s" % fastest)
