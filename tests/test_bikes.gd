extends TestCase
## The motorcycles: do they stay up, hold the road and throw her when they should? Keys are held or not, as on a keyboard.

const TICKS := 120
const HASTE := 10  ## Runs the same 1/120 s steps this many times faster than real time.
const TYPES: Array[StringName] = [&"scooter", &"road_bike"]
## Seconds to 60 km/h for the scooter and to 100 for the road bike, km/h at the top, metres to a stop from 50 km/h: each low and high.
const FIGURES := {
	&"scooter": {"to": 60.0, "seconds": [5.0, 11.0], "top": [80.0, 90.0], "stop": [9.0, 15.0], "stop_wet": [11.0, 19.0]},
	&"road_bike": {"to": 100.0, "seconds": [3.2, 4.0], "top": [222.0, 238.0], "stop": [7.5, 13.0], "stop_wet": [9.0, 16.0]},
}

var _world: Node3D


func _enter_tree() -> void:
	Engine.physics_ticks_per_second = TICKS * HASTE
	Engine.time_scale = HASTE
	Engine.max_physics_steps_per_frame = HASTE * 4


func _exit_tree() -> void:
	Weather.wetness = 0.0
	Engine.physics_ticks_per_second = TICKS
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8


func _fresh() -> void:
	if _world:
		_world.queue_free()
		await get_tree().process_frame
		await physics_frames(2)
	Weather.wetness = 0.0
	_world = Node3D.new()
	add_child(_world)


func _box(at: Vector3, size: Vector3, tilt := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	body.rotation = tilt
	_world.add_child(body)


## A bike on its own, or with somebody in the saddle who has no hands of her own.
func _bike(type: StringName, at := Vector3.ZERO, ridden := true, turned := 0.0) -> Bike:
	var bike := Car.create(type) as Bike
	bike.transform = Transform3D(Basis(Vector3.UP, turned), at + Vector3.UP * 0.05)
	_world.add_child(bike)
	if ridden:
		var rider := Node3D.new()
		_world.add_child(rider)
		bike.driver = rider
	await physics_frames(TICKS)
	return bike


func _plain(size := 6000.0) -> void:
	await _fresh()
	_box(Vector3(0, -1, 0), Vector3(size, 2, size))


func _roll(bike: Bike, kmh: float) -> void:
	bike.linear_velocity = -bike.global_basis.z * kmh / 3.6
	while bike.gear < bike.gear_ratios.size() and kmh / 3.6 / bike.wheel_radius * 9.55 * bike.gear_ratios[bike.gear - 1] * bike.final_drive > bike.redline_rpm * 0.9:
		bike.gear += 1
	await physics_frames(20)


func _until(condition: Callable, seconds: float) -> float:
	var ticks := 0
	while not condition.call() and ticks < seconds * TICKS:
		await physics_frames(1)
		ticks += 1
	return float(ticks) / TICKS


func test_specs_and_models() -> void:
	await _plain(100.0)
	for type in TYPES:
		var spec := CarSpec.named(type) as BikeSpec
		var bike := await _bike(type, Vector3.ZERO, false)
		check(bike != null, "%s is no Bike" % type)
		check(spec.id == type and spec.display_name != "" and not spec.paints.is_empty(), "%s spec is wired wrongly" % type)
		for id in CarSpec.IDS + CarSpec.BOATS + AircraftSpec.KINDS:
			check(id == type or CarSpec.named(id).display_name != spec.display_name, "%s shares its name with %s" % [type, id])
		check(bike.model.wheels.size() == 2 and bike.model.spinners.size() == 2, "%s has %d wheels" % [type, bike.model.wheels.size()])
		check(bike.model.wheels[0].position.z < 0.0 and bike.model.wheels[1].position.z > 0.0, "%s has its wheels the wrong way round" % type)
		for part in ["Body", "Fork", "ForkLow", "Swing", "Stand", "LightsRear", "Far"]:
			check(bike.model.has_node(part), "%s has no %s" % [type, part])
		var tyre: AABB = (bike.model.spinners[0].get_child(0) as MeshInstance3D).get_aabb()
		check(absf(tyre.size.y * 0.5 - spec.wheel_radius) < 0.01, "%s wheel model is %.3f m, spec %.3f" % [type, tyre.size.y * 0.5, spec.wheel_radius])
		var reach := AABB(bike.model.hulls[0][0], Vector3.ZERO)
		for hull in bike.model.hulls:
			for point in hull:
				reach = reach.expand(point)
		check(reach.position.y > 0.2, "%s hull hangs down to %.2f m: a kerb would stop it" % [type, reach.position.y])
		check(absf(reach.size.x - spec.body_size.x) < 0.1 and absf(reach.size.z - spec.body_size.z) < 0.1, "%s hulls measure %v, the spec says %v" % [type, reach.size, spec.body_size])
		bike.queue_free()


func test_stands_on_its_stand() -> void:
	await _plain(100.0)
	for type in TYPES:
		var bike := await _bike(type, Vector3.ZERO, false)
		var before := bike.global_transform
		await physics_frames(TICKS * 20)
		check(not bike.fallen, "%s fell off its stand" % type)
		check(bike.lean < -0.1 and bike.lean > -0.2, "%s leans %.0f degrees on its stand" % [type, rad_to_deg(bike.lean)])
		check(absf(bike.global_position.y) < 0.03, "%s stands %.3f m off its drawn height" % [type, bike.global_position.y])
		check(before.origin.distance_to(bike.global_position) < 0.01, "%s crept %.3f m" % [type, before.origin.distance_to(bike.global_position)])
		bike.queue_free()


func test_sleeps_on_its_stand_and_wakes() -> void:
	for type in TYPES:
		await _plain(200.0)
		var bike := await _bike(type, Vector3.ZERO, false)
		await physics_frames(TICKS * 3)
		check(bike.sleeping, "%s works all the time while it only stands there" % type)
		var car := Car.create(&"hatch")
		car.position = Vector3(8, 0.2, 0)
		car.rotation.y = PI * 0.5
		_world.add_child(car)
		await physics_frames(20)
		car.linear_velocity = Vector3(-6, 0, 0)
		await physics_frames(TICKS * 4)
		check(bike.fallen, "%s sleeps through being run into" % type)
		car.queue_free()  # until then it is pushed along on the bumper
		await physics_frames(TICKS * 3)
		check(bike.global_basis.y.y < 0.5, "%s does not lie down" % type)
		var rider := Node3D.new()
		_world.add_child(rider)
		bike.driver = rider
		await physics_frames(TICKS * 2)
		check(not bike.sleeping and not bike.fallen, "%s does not get up from sleep" % type)
		bike.throttle = 1.0
		await physics_frames(TICKS)
		check(bike.speed > 2.0, "%s does not pull away" % type)


func test_stands_on_a_slope_without_creeping() -> void:
	for type in TYPES:
		for turned: float in [0.0, 90.0, 180.0, 270.0]:
			await _fresh()
			_box(Vector3(0, -1, 0), Vector3(200, 2, 200), Vector3(deg_to_rad(10.0), 0, 0))
			var bike := await _bike(type, Vector3(0, 0.1, 0), false, deg_to_rad(turned))
			await physics_frames(TICKS)
			var before := bike.global_transform
			await physics_frames(TICKS * 20)
			var crept := before.origin.distance_to(bike.global_position)
			check(not bike.fallen and crept < 0.03, "%s facing %.0f on a slope of 10 degrees: crept %.3f m, %s" % [type, turned, crept, "fell" if bike.fallen else "stands"])


func test_pace() -> void:
	for type in TYPES:
		await _plain(12000.0)
		var want: Dictionary = FIGURES[type]
		var bike := await _bike(type, Vector3(0, 0, 5500))
		bike.throttle = 1.0
		var steepest := [0.0]
		var seconds := await _until(func() -> bool:
			steepest[0] = maxf(steepest[0], asin((-bike.global_basis.z).y))
			return bike.speed * 3.6 >= want.to, 30.0)
		await physics_frames(TICKS * 40)
		var top := bike.speed * 3.6
		check(absf(bike.global_position.x) < (5500.0 - bike.global_position.z) * 0.01, "%s strays %.1f m from a straight line" % [type, bike.global_position.x])
		check(absf(bike.angular_velocity.y) < 0.002 and absf(bike.lean) < 0.01, "%s does not run straight" % type)
		check(seconds > want.seconds[0] and seconds < want.seconds[1], "%s takes %.2f s to %.0f km/h" % [type, seconds, want.to])
		check(top > want.top[0] and top < want.top[1], "%s reaches %.0f km/h" % [type, top])
		check(steepest[0] < deg_to_rad(12.0), "%s lifts its nose %.0f degrees" % [type, rad_to_deg(steepest[0])])
		var stops: Array[float] = []
		var askew := [0.0]
		for wet: float in [0.0, 1.0]:
			Weather.wetness = wet
			await _until(func() -> bool:
				askew[0] = maxf(askew[0], absf(bike.slide))
				bike.throttle = 1.0 if bike.speed * 3.6 < 50.0 else 0.0
				bike.brake = 1.0 if bike.speed * 3.6 > 51.0 else 0.0
				return bike.speed * 3.6 > 49.9 and bike.speed * 3.6 < 50.6, 40.0)
			var from := bike.global_position
			bike.throttle = 0.0
			bike.brake = 1.0
			var lowest := [0.0]
			await _until(func() -> bool:
				askew[0] = maxf(askew[0], absf(bike.slide))
				lowest[0] = minf(lowest[0], asin((-bike.global_basis.z).y))
				return bike.speed < 0.3, 10.0)
			stops.append(from.distance_to(bike.global_position))
			check(askew[0] < deg_to_rad(6.0), "%s comes round %.0f degrees under the brakes" % [type, rad_to_deg(askew[0])])
			check(lowest[0] > -deg_to_rad(14.0), "%s stands on its nose, %.0f degrees" % [type, rad_to_deg(lowest[0])])
			bike.brake = 0.0
		print("     %-10s 0-%.0f in %.2f s, top %.0f km/h, 50-0 in %.1f m, wet %.1f m, nose up %.1f degrees" % [type, want.to, seconds, top, stops[0], stops[1], rad_to_deg(steepest[0])])
		check(stops[0] > want.stop[0] and stops[0] < want.stop[1], "%s stops from 50 km/h in %.1f m" % [type, stops[0]])
		check(stops[1] > want.stop_wet[0] and stops[1] < want.stop_wet[1], "%s stops from 50 km/h in %.1f m in the wet" % [type, stops[1]])
		check(not bike.fallen, "%s fell over" % type)


## A key held down in a bend, then let go: it leans, holds the bend, and stands up again.
func test_leans_into_bends() -> void:
	for type in TYPES:
		for wet: float in [0.0, 1.0]:
			for kmh: float in [15.0, 30.0, 60.0, 80.0, 120.0, 180.0]:
				if type == &"scooter" and kmh > 80.0:
					continue
				await _plain()
				Weather.wetness = wet
				var bike := await _bike(type)
				await _roll(bike, kmh)
				var hold := func() -> void:
					bike.throttle = clampf((kmh / 3.6 - bike.speed) * 0.6 + 0.2, 0.0, 1.0)
				bike.steer = 1.0
				var widest := 0.0
				var least := 9.0
				var most := 0.0
				var turned := 0.0
				var from := 0.0
				for i in TICKS * 4:
					hold.call()
					await physics_frames(1)
					widest = maxf(widest, absf(bike.slide))
					turned -= bike.angular_velocity.y / TICKS
					if i == TICKS * 2:
						from = turned
					if i > TICKS * 2:
						least = minf(least, bike.lean)
						most = maxf(most, bike.lean)
				var rate := (turned - from) / 2.0
				var radius := bike.speed / maxf(rate, 0.001)
				var needed := atan(bike.speed * rate / 9.8)
				bike.steer = 0.0
				var after := await _until(func() -> bool:
					hold.call()
					return absf(bike.lean) < 0.035 and absf(bike.angular_velocity.y) < 0.05, 4.0)
				var title := "%s at %.0f km/h, %s" % [type, kmh, "wet" if wet else "dry"]
				print("     %-32s leans %.0f to %.0f degrees, radius %.1f m, slides %.0f, up again in %.1f s" % [title, rad_to_deg(least), rad_to_deg(most), radius, rad_to_deg(widest), after])
				check(not bike.fallen, title + ": fell")
				check(rate > 0.05, title + ": does not turn")
				check(absf((least + most) * 0.5 - needed) < 0.09, "%s: leans %.0f degrees where the bend needs %.0f" % [title, rad_to_deg((least + most) * 0.5), rad_to_deg(needed)])
				check(most - least < 0.09, "%s: wavers between %.0f and %.0f degrees" % [title, rad_to_deg(least), rad_to_deg(most)])
				check(widest < deg_to_rad(10.0), "%s: slides %.0f degrees" % [title, rad_to_deg(widest)])
				check(after < 1.6, "%s: stands up only after %.1f s" % [title, after])


func test_turning_circle() -> void:
	for type in TYPES:
		await _plain()
		var bike := await _bike(type)
		bike.steer = 1.0
		var from := bike.global_position.x
		var most := 0.0
		for i in TICKS * 14:
			bike.throttle = 0.35 if bike.speed < 2.2 else 0.0
			await physics_frames(1)
			most = maxf(most, bike.global_position.x - from)
		print("     %-10s turns round in %.1f m" % [type, most])
		check(not bike.fallen and most > 2.0 and most < 7.5, "%s needs %.1f m to turn round" % [type, most])


## Minutes of full keys at once, as an impatient hand would press them.
func test_full_keys_do_not_throw_her() -> void:
	for type in TYPES:
		for wet: float in [0.0, 1.0]:
			await _plain(20000.0)
			Weather.wetness = wet
			var bike := await _bike(type)
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var worst := 0.0
			var askew := 0.0
			for spell in 90:
				bike.steer = [-1.0, 0.0, 1.0][rng.randi() % 3]
				bike.throttle = 1.0 if rng.randf() < 0.7 else 0.0
				bike.brake = 1.0 if rng.randf() < 0.3 else 0.0
				bike.handbrake = rng.randf() < 0.12
				for i in rng.randi_range(20, 200):
					await physics_frames(1)
					worst = maxf(worst, absf(bike.lean))
					askew = maxf(askew, absf(bike.slide))
				if bike.fallen:
					break
			check(not bike.fallen, "%s fell over under full keys, %s" % [type, "wet" if wet else "dry"])
			print("     %-10s %s: leans up to %.0f degrees, slides up to %.0f" % [type, "wet" if wet else "dry", rad_to_deg(worst), rad_to_deg(askew)])
			check(askew < deg_to_rad(70.0), "%s came round %.0f degrees" % [type, rad_to_deg(askew)])
			check(worst < deg_to_rad(56.0), "%s leaned %.0f degrees" % [type, rad_to_deg(worst)])


func test_handbrake_slides_the_tail() -> void:
	for type in TYPES:
		await _plain()
		var bike := await _bike(type)
		await _roll(bike, 50.0)
		bike.steer = 1.0
		await physics_frames(TICKS / 3)
		bike.handbrake = true
		var widest := 0.0
		for i in TICKS * 3 / 2:
			await physics_frames(1)
			widest = maxf(widest, absf(bike.slide))
		bike.handbrake = false
		bike.steer = 0.0
		bike.throttle = 0.6
		await physics_frames(TICKS * 2)
		print("     %-10s comes round %.0f degrees on the handbrake" % [type, rad_to_deg(widest)])
		check(widest > deg_to_rad(10.0) and widest < deg_to_rad(60.0), "%s slides %.0f degrees on the handbrake" % [type, rad_to_deg(widest)])
		check(not bike.fallen and absf(bike.slide) < 0.06, "%s does not catch its slide" % type)


func test_kerbs_and_hills() -> void:
	for type in TYPES:
		for kmh: float in [6.0, 20.0, 50.0]:
			for turned: float in [0.0, 40.0]:
				await _plain()
				_box(Vector3(0, 0.07, -34), Vector3(400, 0.14, 40))
				var bike := await _bike(type, Vector3.ZERO, true, deg_to_rad(turned))
				await _roll(bike, kmh)
				var highest := 0.0
				for i in int(TICKS * minf(60.0 / (kmh / 3.6), 30.0)):
					bike.throttle = clampf((kmh / 3.6 - bike.speed) * 1.5 + 0.1, 0.0, 1.0)
					await physics_frames(1)
					highest = maxf(highest, bike.global_position.y)
					if bike.global_position.z < -44.0:
						break
				var title := "%s over a kerb at %.0f km/h, %.0f degrees to it" % [type, kmh, turned]
				check(not bike.fallen, title + ": fell")
				check(bike.global_position.z < -15.0 and highest > 0.10, "%s: did not get up it, %v" % [title, bike.global_position])
				check(highest < 0.75, "%s: thrown up %.2f m" % [title, highest])
		await _fresh()
		_box(Vector3(0, -1, 0), Vector3(40, 2, 60))
		_box(Vector3(0, 8.0, -60), Vector3(40, 2, 120), Vector3(deg_to_rad(11.0), 0, 0))
		var climber := await _bike(type, Vector3(0, 0, 20))
		climber.throttle = 1.0
		await _until(func() -> bool: return climber.global_position.y > 12.0, 25.0)
		check(not climber.fallen and climber.global_position.y > 12.0, "%s does not climb a hill, it is at %v" % [type, climber.global_position])


func test_rides_a_ramp_and_lands() -> void:
	for type in TYPES:
		await _plain()
		_box(Vector3(0, 0.35, -40), Vector3(6, 0.4, 10), Vector3(deg_to_rad(10.0), 0, 0))
		var bike := await _bike(type)
		await _roll(bike, 60.0)
		var air := 0.0
		for i in TICKS * 5:
			bike.throttle = 0.4
			await physics_frames(1)
			air += 1.0 / TICKS if bike.grounded_wheels == 0 else 0.0
		print("     %-10s flies %.1f s off a ramp" % [type, air])
		check(air > 0.15, "%s did not leave the ramp" % type)
		check(not bike.fallen, "%s fell at a small jump" % type)


func _with_ines(type: StringName, at := Vector3.ZERO) -> Array:
	var bike := await _bike(type, at, false)
	var ines := Player.new()
	ines.position = at + Vector3(-1.4, 0.05, 0)
	_world.add_child(ines)
	await physics_frames(20)
	return [bike, ines]


func test_getting_on_and_off() -> void:
	for type in TYPES:
		await _plain(200.0)
		var pair := await _with_ines(type)
		var bike: Bike = pair[0]
		var ines: Player = pair[1]
		check(ines.nearest_car() == bike, "she does not find the %s" % type)
		ines.enter_car(bike)
		await physics_frames(TICKS)
		check(ines._model._helmet != null, "no helmet on the %s" % type)
		check(absf(bike.lean) < deg_to_rad(5.0) and bike.foot_down > 0.9, "%s is not held up by her foot" % type)
		ines.leave_car()
		await physics_frames(TICKS)
		var beside := bike.to_local(ines.global_position)
		check(beside.x < -0.5 and absf(ines.global_position.y) < 0.1, "gets off the %s to %v" % [type, beside])
		check(ines._model._helmet == null, "keeps her helmet on")
		check(not bike.fallen and bike.lean < -0.1, "the %s is not on its stand" % type)
		_box(Vector3(-1.2, 1, 0), Vector3(0.6, 2, 6))  # a wall on its left: off to the right
		ines.enter_car(bike)
		await physics_frames(TICKS)
		ines.leave_car()
		await physics_frames(TICKS)
		beside = bike.to_local(ines.global_position)
		check(beside.x > 0.5 and absf(ines.global_position.y) < 0.1, "gets off the %s beside a wall to %v" % [type, beside])


## Straight into a wall: at a walking pace she stays on, at 80 km/h she is thrown, hurt but alive, gets up and can ride on.
func test_a_wall_throws_her() -> void:
	for type in TYPES:
		for kmh: float in [10.0, 40.0, 80.0]:
			await _plain(400.0)
			_box(Vector3(0, 3, -30), Vector3(60, 6, 2))
			var pair := await _with_ines(type)
			var bike: Bike = pair[0]
			var ines: Player = pair[1]
			ines.enter_car(bike)
			await physics_frames(10)
			ines.set_physics_process(true)
			await _roll(bike, kmh)
			var lowest := 9.0
			var fastest := 0.0
			var adrift := 0.0  # of her body from where she gets up: a step, if the wall is too close to stand there
			for i in TICKS * 9:
				if ines.car:  # keep the pace that no key holds
					bike.linear_velocity.z = minf(bike.linear_velocity.z, -kmh / 3.6) if bike.global_position.z > -26.0 else bike.linear_velocity.z
				await physics_frames(1)
				if ines._up_again >= 0.0 and ines._up_again < Player.LAID:
					var bones := ines._model.skeleton
					adrift = maxf(adrift, (bones.global_transform * bones.get_bone_global_pose(bones.find_bone("pelvis")).origin).distance_to(ines.global_position))
				if ines._model.ragdoll and not ines._model.ragdoll._parts.is_empty():
					lowest = minf(lowest, ines._model.ragdoll.position_now().y)
					fastest = maxf(fastest, ines._model.ragdoll.pace())
			var title := "%s into a wall at %.0f km/h" % [type, kmh]
			print("     %-34s %s, health %.0f, %.0f of the bike's, body down to %.2f m" % [title, "still on" if ines.car else "thrown", ines.health.current, bike.health, lowest])
			check(not ines.health.dead, title + ": it kills her")
			if kmh < 15.0:
				check(ines.car == bike and not bike.fallen, title + ": it throws her")
				continue
			check(ines.car == null and bike.fallen, title + ": it does not throw her")
			check(not ines.is_thrown() and ines._model.ragdoll == null, title + ": she does not get up")
			check(lowest > -0.1 and absf(ines.global_position.y) < 0.15, "%s: she is at height %.2f, body as low as %.2f" % [title, ines.global_position.y, lowest])
			check(ines.global_position.z > -29.5, "%s: she went through the wall to %v" % [title, ines.global_position])
			check(adrift > 0.0 and adrift < 1.2, "%s: her body floats %.1f m from where she gets up" % [title, adrift])
			check(fastest < 30.0, "%s: flung away at %.0f m/s" % [title, fastest])
			check(ines.health.current < 100.0 if kmh > 60.0 else true, title + ": it costs nothing")
			check(bike.global_basis.y.y < 0.6, "%s: the bike still stands, %.2f" % [title, bike.global_basis.y.y])
			check(bike.global_position.y > -0.2 and bike.global_position.y < 1.0, "%s: the bike is at %v" % [title, bike.global_position])
			check(not bike.wrecked, title + ": the bike is a wreck")
			ines.enter_car(bike)
			await physics_frames(TICKS * 2)
			check(not bike.fallen and bike.global_basis.y.y > 0.98 and bike.linear_velocity.length() < 0.5, "%s: it does not stand up again, up %.2f" % [title, bike.global_basis.y.y])
			ines.leave_car()
			await physics_frames(TICKS)
			check(not bike.fallen, title + ": it falls off its stand afterwards")


func test_a_parked_car_is_not_launched() -> void:
	for type in TYPES:
		await _plain(400.0)
		var car := Car.create(&"hatch")
		car.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 0.1, -30))
		_world.add_child(car)
		var pair := await _with_ines(type)
		var bike: Bike = pair[0]
		var ines: Player = pair[1]
		ines.enter_car(bike)
		await physics_frames(10)
		await _roll(bike, 80.0)
		var highest := 0.0
		var fastest := 0.0
		for i in TICKS * 8:
			await physics_frames(1)
			highest = maxf(highest, car.global_position.y)
			fastest = maxf(fastest, car.linear_velocity.length())
		print("     %-10s pushes a parked car to %.1f m/s, up %.2f m; health %.0f" % [type, fastest, highest, ines.health.current])
		check(ines.car == null and not ines.health.dead, "%s: hitting a car at 80 km/h does not throw her" % type)
		check(highest < 0.5 and fastest < 7.0, "%s launches a car: %.2f m up, %.1f m/s" % [type, highest, fastest])
		check(ines.global_position.y > -0.1 and ines.global_position.y < 2.5, "%s: she ends up at %v" % [type, ines.global_position])


## She lets go herself, too fast to step off.
func test_jumping_off_at_speed() -> void:
	await _plain(600.0)
	var pair := await _with_ines(&"road_bike")
	var bike: Bike = pair[0]
	var ines: Player = pair[1]
	ines.enter_car(bike)
	await physics_frames(10)
	await _roll(bike, 60.0)
	var key := InputEventAction.new()
	key.action = "enter_vehicle"
	key.pressed = true
	ines._unhandled_input(key)
	await physics_frames(5)
	check(ines.car == null and ines.is_thrown(), "she steps off at 60 km/h")
	ines.place(Transform3D(Basis.IDENTITY, Vector3(50, 0.1, 50)))  # whoever moves her meanwhile gets her on her feet
	await physics_frames(TICKS)
	check(not ines.is_thrown() and ines._model.ragdoll == null and ines.global_position.distance_to(Vector3(50, 0, 50)) < 0.5, "moving her does not end her tumble")
	check(bike.fallen, "the bike rides on without her")


## The garage writes a bike down like any car, and brings a bike back.
func test_written_down_and_brought_back() -> void:
	for type in TYPES:
		await _plain()
		var bike := await _bike(type, Vector3.ZERO, false)
		bike.health = bike.spec.health * 0.6
		var kept: Dictionary = JSON.parse_string(JSON.stringify({"kept": CarShop.describe(bike).merged({"paint": 0}, true)})).kept
		kept.type = StringName(kept.type)
		kept.paint = bike.paint
		kept.tyres = StringName(kept.tyres)
		var again := CarShop.bring_out(kept, Transform3D(Basis.IDENTITY, Vector3(5, 0.05, 0)), _world)
		await physics_frames(TICKS)
		check(again is Bike and again.spec.id == type, "%s comes back as something else" % type)
		check(absf(again.health / again.spec.health - 0.6) < 0.01 and again.paint == bike.paint, "%s comes back in another state" % type)
		check(not (again as Bike).fallen and again.global_position.distance_to(Vector3(5, 0, 0)) < 0.2, "%s does not stand where it was put, %v" % [type, again.global_position])


## Hair of any style goes under the helmet, and is back when she gets off.
func test_helmet() -> void:
	await _plain()
	var pair := await _with_ines(&"scooter")
	var bike: Bike = pair[0]
	var ines: Player = pair[1]
	for style: String in ["knot", "swept", "parted", "bob", "long", "buns", "buzzed"]:
		var look := CharacterLooks.ines()
		look.hair = style
		ines.dress(look)
		await physics_frames(3)
		var before: int = ines._model._full.filter(func(piece: MeshInstance3D) -> bool: return piece.visible).size()
		ines.enter_car(bike)
		await physics_frames(3)
		check(ines._model._helmet != null and not ines._model._tucked.is_empty(), style + ": no helmet, or the hair is not under it")
		check(ines._model._tucked.all(func(piece: MeshInstance3D) -> bool: return not piece.visible), style + ": hair shows through the helmet")
		ines.leave_car()
		await physics_frames(3)
		check(ines._model._helmet == null and ines._model._full.filter(func(piece: MeshInstance3D) -> bool: return piece.visible).size() == before, style + ": she is not as she was")


## Too fast into a wall is the end of her, and she wakes on her feet, without the helmet, like after any other death.
func test_a_fatal_crash_and_waking_after_it() -> void:
	await _plain(600.0)
	_box(Vector3(0, 3, -30), Vector3(60, 6, 2))
	var pair := await _with_ines(&"road_bike")
	var bike: Bike = pair[0]
	var ines: Player = pair[1]
	ines.enter_car(bike)
	await physics_frames(10)
	ines.set_physics_process(true)
	await _roll(bike, 170.0)
	await physics_frames(TICKS * 5)
	check(ines.health.dead and ines.car == null, "she survives a wall at 170 km/h with %.0f" % ines.health.current)
	ines.health.revive()
	ines.place(Transform3D(Basis.IDENTITY, Vector3(50, 0.1, 50)))
	await physics_frames(TICKS)
	check(not ines.is_thrown() and ines._model.ragdoll == null and ines._model._helmet == null, "she wakes limp, or with the helmet on")
	check(ines.rig.limp == null and not ines._collider.disabled, "the camera or her body is still with the crash")
	check(ines.global_position.distance_to(Vector3(50, 0, 50)) < 0.5, "she is not where she woke, %v" % ines.global_position)
