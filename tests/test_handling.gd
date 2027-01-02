extends TestCase
## Do the cars hold the road? All types at once, side by side on one plate, steered the way the player steers:
## a key held or not, turned into hands on the wheel by SteeringHand.

const TICKS := 120
const HASTE := 20  ## Runs the same 1/120 s steps this many times faster than real time.
const SLOW: Array[StringName] = [&"lorry", &"farm_truck", &"fire_engine", &"school_bus", &"rocket_truck", &"troop_lorry", &"armoured_car", &"box_van", &"refuse_lorry", &"city_bus", &"tractor"]  # these never reach 140 km/h
const HEAVY: Array[StringName] = [&"lorry", &"fire_engine", &"school_bus", &"rocket_truck", &"troop_lorry", &"armoured_car", &"refuse_lorry", &"city_bus", &"tractor"]  # their tails come round less
const CRAWLERS: Array[StringName] = [&"delivery_cart", &"straddle_carrier", &"forklift"]  # these never reach 60 km/h
const REAR_DRIVE: Array[StringName] = [&"saloon", &"coupe", &"sports", &"farm_truck", &"tourer"]
## Seconds to 100 km/h and top speed in km/h, before the cars were taught to hold the road (25 Dec 2026). The last line: as built the day after.
const PACE := {
	&"hatch": [11.24, 172.2], &"saloon": [8.15, 219.7], &"coupe": [9.47, 183.7], &"sports": [3.50, 312.4],
	&"pickup": [9.19, 187.9], &"van": [12.69, 155.5], &"taxi": [10.98, 176.5], &"patrol": [5.72, 258.9],
	&"lorry": [24.82, 132.9], &"farm_truck": [20.92, 130.4], &"tourer": [5.29, 321.9],
	&"ambulance": [11.89, 167.1], &"fire_engine": [18.47, 138.6], &"school_bus": [24.10, 138.6], &"estate": [9.49, 203.3],
	&"supercar": [1.91, 361.8], &"rocket_truck": [12.06, 150.6],
	&"field_car": [11.25, 152.1], &"troop_lorry": [24.41, 136.0], &"armoured_car": [27.19, 138.7],
	&"box_van": [17.41, 139.5], &"trail_car": [7.27, 169.1], &"refuse_lorry": [26.48, 135.8], &"delivery_cart": [0.0, 50.1],
	&"city_bus": [24.22, 138.6], &"tractor": [15.6, 117.0], &"straddle_carrier": [0.0, 30.3], &"forklift": [0.0, 25.2],
}
## Metres from 100 km/h to a stop, dry and soaked, at the same time. The rocket truck: as rebuilt on 27 Dec 2026, with more grip.
const STOPS := {
	&"hatch": [38.9, 47.9], &"saloon": [36.8, 45.5], &"coupe": [43.7, 53.7], &"sports": [28.9, 35.9],
	&"pickup": [41.8, 50.9], &"van": [44.1, 52.4], &"taxi": [39.8, 48.6], &"patrol": [33.5, 41.5],
	&"lorry": [52.0, 57.7], &"farm_truck": [49.3, 58.5], &"tourer": [34.0, 42.0],
	&"ambulance": [43.3, 52.6], &"fire_engine": [50.5, 58.4], &"school_bus": [51.9, 59.2], &"estate": [39.0, 47.3],
	&"supercar": [25.4, 28.9], &"rocket_truck": [40.0, 40.0],
	&"field_car": [41.8, 51.5], &"troop_lorry": [52.1, 57.8], &"armoured_car": [52.9, 56.4],
	&"box_van": [45.5, 53.6], &"trail_car": [39.2, 47.9], &"refuse_lorry": [55.1, 58.9], &"city_bus": [54.3, 58.4], &"tractor": [61.1, 63.9],
}


## One car on trial and what became of it.
class Trial:
	var car: Car
	var hands := SteeringHand.new()
	var kmh := 0.0
	var peak := 0.0  # widest slide, degrees
	var late := 0.0  # seconds after the last key until it ran straight
	var turned := 0.0  # degrees, to the right
	var aside := 0.0  # metres it got out of the way
	var slid := 0.0  # seconds spent sliding
	var from := Vector3.ZERO

	func title() -> String:
		return "%s at %.0f km/h, %s" % [car.spec.id, kmh, "wet" if Weather.wetness > 0.0 else "dry"]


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


## Every type at every speed it can do, rolling straight ahead.
func _line_up(speeds: Array, wet: float) -> Array[Trial]:
	if _world:
		_world.queue_free()
		await get_tree().process_frame
	_world = Node3D.new()
	add_child(_world)
	Weather.wetness = wet
	var ground := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(80000, 2, 40000)
	collider.shape = slab
	ground.add_child(collider)
	ground.position.y = 4.0  # above the sea
	_world.add_child(ground)
	var trials: Array[Trial] = []
	for kmh: float in speeds:
		for type in CarSpec.IDS:
			if kmh > 110.0 and type in SLOW or kmh > 55.0 and type in CRAWLERS:
				continue
			var trial := Trial.new()
			trial.car = Car.create(type)
			trial.kmh = kmh
			trial.car.position = Vector3(trials.size() * 500 - 14000, 5.05, 15000)
			_world.add_child(trial.car)
			trials.append(trial)
	await physics_frames(TICKS * 3 / 2)
	for trial in trials:
		var car := trial.car
		car.linear_velocity = Vector3(0, 0, -trial.kmh / 3.6)
		while car.gear < car.gear_ratios.size() and trial.kmh / 3.6 / car.wheel_radius * 9.55 * car.gear_ratios[car.gear - 1] * car.final_drive > car.redline_rpm * 0.9:
			car.gear += 1
	await physics_frames(6)
	for trial in trials:
		trial.from = trial.car.global_position
	return trials


## Runs a manoeuvre. `drive` gets the trial and the time, sets the pedals and answers with the key held: -1, 0 or 1.
func _run(trials: Array[Trial], keys_until: float, seconds: float, drive: Callable) -> void:
	for tick in int(seconds * TICKS):
		var at := float(tick) / TICKS
		for trial in trials:
			var car := trial.car
			var wish: float = drive.call(trial, at)
			car.steer = trial.hands.turn(car, wish, 1.0 / TICKS)
			var flat := Vector3(car.linear_velocity.x, 0, car.linear_velocity.z)
			if flat.length() < 3.0:
				continue
			var slide := rad_to_deg((-car.global_basis.z).slide(Vector3.UP).angle_to(flat))
			trial.peak = maxf(trial.peak, slide)
			trial.aside = maxf(trial.aside, car.global_position.x - trial.from.x)
			if at < keys_until:
				trial.turned -= rad_to_deg(car.angular_velocity.y) / TICKS
				trial.slid += 1.0 / TICKS if slide > 12.0 else 0.0
			elif slide > 3.0:
				trial.late = at - keys_until
		await physics_frames(1)


func _controls(car: Car, throttle: float, brake := 0.0, handbrake := false) -> void:
	car.throttle = throttle
	car.brake = brake
	car.handbrake = handbrake


## Turns with the throttle eased, lifted and flat out: keys know no half measures.
func test_no_car_slides_out_of_a_turn() -> void:
	for wet: float in [0.0, 1.0]:
		for throttle: float in [0.6, 0.0, 1.0]:
			var trials := await _line_up([40.0, 60.0, 100.0, 140.0], wet)
			await _run(trials, 1.2, 4.0, func(trial: Trial, at: float) -> float:
				_controls(trial.car, throttle if at < 1.2 else 0.6)
				return 1.0 if at < 1.2 else 0.0)
			for trial in trials:
				check(trial.peak < 16.0, "%s, throttle %.1f: slides %.0f degrees in a turn" % [trial.title(), throttle, trial.peak])
				check(trial.late < 1.3, "%s, throttle %.1f: straight only after %.1f s" % [trial.title(), throttle, trial.late])
				check(trial.turned > (25.0 if trial.kmh < 70.0 else 13.0) * (0.8 if wet else 1.0), "%s, throttle %.1f: turns only %.0f degrees" % [trial.title(), throttle, trial.turned])


func test_a_long_bend_is_held() -> void:
	for wet: float in [0.0, 1.0]:
		var trials := await _line_up([60.0, 100.0], wet)
		await _run(trials, 5.0, 6.5, func(trial: Trial, at: float) -> float:
			_controls(trial.car, 1.0)
			return 1.0 if at < 5.0 else 0.0)
		for trial in trials:
			check(trial.peak < 20.0, "%s: slides %.0f degrees in a long bend" % [trial.title(), trial.peak])


## Right, left and straight on, as fast as the keys go.
func test_a_swerve_is_caught() -> void:
	for wet: float in [0.0, 1.0]:
		var trials := await _line_up([60.0, 100.0, 140.0], wet)
		await _run(trials, 1.0, 6.0, func(trial: Trial, at: float) -> float:
			_controls(trial.car, 0.6)
			return 1.0 if at < 0.5 else (-1.0 if at < 1.0 else 0.0))
		for trial in trials:
			var fast := trial.kmh > 110.0
			check(trial.peak < (36.0 if fast else 17.0), "%s: slides %.0f degrees in a swerve" % [trial.title(), trial.peak])
			check(trial.late < (3.7 if fast else 1.7), "%s: straight %.1f s after a swerve" % [trial.title(), trial.late])
			check(trial.aside > (1.8 if wet else 2.3), "%s: gets only %.1f m out of the way" % [trial.title(), trial.aside])


func test_braking_in_a_bend() -> void:
	for wet: float in [0.0, 1.0]:
		var trials := await _line_up([60.0, 100.0, 140.0], wet)
		await _run(trials, 1.2, 4.0, func(trial: Trial, at: float) -> float:
			_controls(trial.car, 0.0 if at < 1.2 else 0.6, 1.0 if at > 0.3 and at < 1.2 else 0.0)
			return 1.0 if at < 1.2 else 0.0)
		for trial in trials:
			check(trial.peak < 25.0, "%s: slides %.0f degrees braking in a bend" % [trial.title(), trial.peak])


## The handbrake still brings the tail round, and a tap of it is over when she lets go of the wheel.
func test_handbrake_turns() -> void:
	for wet: float in [0.0, 1.0]:
		var trials := await _line_up([60.0], wet)
		await _run(trials, 1.0, 1.6, func(trial: Trial, at: float) -> float:
			_controls(trial.car, 0.0, 0.0, at < 1.0)
			return 1.0 if at < 1.0 else 0.0)
		for trial in trials:
			var least := 10.0 if trial.car.spec.id in HEAVY else 38.0
			check(trial.peak > least, "%s: the handbrake turns it only %.0f degrees" % [trial.title(), trial.peak])
		trials = await _line_up([60.0], wet)
		await _run(trials, 0.5, 5.0, func(trial: Trial, at: float) -> float:
			_controls(trial.car, 1.0, 0.0, at < 0.5)
			return 1.0 if at < 0.5 else 0.0)
		for trial in trials:
			check(trial.peak < 45.0 and trial.late < 3.5, "%s: a tap of the handbrake ends %.0f degrees round, straight after %.1f s" % [trial.title(), trial.peak, trial.late])


## Tail out on the handbrake, then throttle and opposite lock.
func test_a_drift_can_be_held_and_ended() -> void:
	for wet: float in [0.0, 1.0]:
		var trials := await _line_up([60.0], wet)
		await _run(trials, 4.0, 6.5, func(trial: Trial, at: float) -> float:
			_controls(trial.car, 0.0 if at < 0.6 else (1.0 if at < 4.0 else 0.4), 0.0, at < 0.6)
			var out := absf(rad_to_deg(trial.car.slide))
			if at < 0.6:
				return 1.0
			return 0.0 if at > 4.0 else (-1.0 if out > 26.0 else (1.0 if out < 18.0 else 0.0)))
		for trial in trials:
			if trial.car.spec.id in REAR_DRIVE:
				check(trial.slid > 0.8, "%s: drifts for only %.1f s" % [trial.title(), trial.slid])
			check(trial.peak < 65.0, "%s: a drift ends in a spin, %.0f degrees" % [trial.title(), trial.peak])
			check(trial.late < 1.5, "%s: still sliding %.1f s after the drift" % [trial.title(), trial.late])


## Holding the road must not have made any car quicker or slower.
func test_pace_is_what_it_was() -> void:
	var trials := await _line_up([0.0], 0.0)
	var reached := {}
	for trial in trials:
		trial.car.throttle = 1.0
	var top := {}
	for tick in TICKS * 110:
		await physics_frames(1)
		for trial in trials:
			var id := trial.car.spec.id
			top[id] = maxf(top.get(id, 0.0), trial.car.speed * 3.6)
			if not reached.has(id) and trial.car.speed >= 27.78:
				reached[id] = float(tick) / TICKS
	for trial in trials:
		var id := trial.car.spec.id
		check(absf(reached.get(id, 0.0) - PACE[id][0]) <= PACE[id][0] * 0.02, "%s takes %.2f s to 100 km/h, was %.2f" % [id, reached.get(id, 0.0), PACE[id][0]])
		check(absf(top[id] / PACE[id][1] - 1.0) < 0.02, "%s reaches %.1f km/h, was %.1f" % [id, top[id], PACE[id][1]])


func test_brakes_are_what_they_were() -> void:
	for wet: float in [0.0, 1.0]:
		var trials := await _line_up([100.0], wet)
		var stopped := {}
		for trial in trials:
			trial.car.linear_velocity = Vector3(0, 0, -27.78)
			trial.car.brake = 1.0
			trial.from = trial.car.global_position
		for tick in TICKS * 9:
			await physics_frames(1)
			for trial in trials:
				if not stopped.has(trial.car.spec.id) and trial.car.speed < 0.7:
					stopped[trial.car.spec.id] = trial.car.global_position.distance_to(trial.from)
		for trial in trials:
			var id := trial.car.spec.id
			var was: float = STOPS[id][int(wet)]
			check(absf(stopped.get(id, 0.0) / was - 1.0) < 0.02, "%s stops in %.1f m, was %.1f" % [trial.title(), stopped.get(id, 0.0), was])


## The same through the real controls, with Ines at the wheel.
func test_she_steers_through_the_keys() -> void:
	var trials := await _line_up([60.0], 0.0)
	var car := trials[CarSpec.IDS.find(&"coupe")].car
	var ines := Player.new()
	_world.add_child(ines)
	ines.enter_car(car)
	await physics_frames(2)
	car.linear_velocity = Vector3(0, 0, -100.0 / 3.6)
	Input.action_press("accelerate")
	Input.action_press("move_right")
	await physics_frames(6)
	check(car.steer > 0.05 and car.steer < 0.5, "a key turns the wheel to %.2f in a twentieth of a second" % car.steer)
	var peak := 0.0
	for tick in TICKS * 3:
		if tick == TICKS / 2:
			Input.action_release("move_right")
			Input.action_press("move_left")
		elif tick == TICKS:
			Input.action_release("move_left")
		await physics_frames(1)
		peak = maxf(peak, absf(rad_to_deg(car.slide)))
	Input.action_release("accelerate")
	check(peak < 20.0, "the coupe slides %.0f degrees under her hands" % peak)
	ines.leave_car()
	check(car.steer == 0.0 and not car.drifting, "she left with a hand on the wheel")


## A car on the handbrake must not creep down a hill, into whatever waits below it.
func test_a_parked_car_stays_on_a_hill() -> void:
	var trials := await _line_up([0.0], 0.0)
	var ground: StaticBody3D = _world.get_child(0)
	for angle: float in [6.0, 12.0]:
		var tilt := Basis(Vector3.RIGHT, deg_to_rad(angle))
		ground.transform = Transform3D(tilt, Vector3(0, 4.0, 15000))
		for trial in trials:
			var car := trial.car
			_controls(car, 0.0, 0.0, true)
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.global_transform = ground.transform * Transform3D(Basis.IDENTITY, Vector3(car.global_position.x, 2.05, 0))
		await physics_frames(TICKS * 4)
		for trial in trials:
			trial.from = trial.car.global_position
		await physics_frames(TICKS * 30)
		for trial in trials:
			var crept := trial.car.global_position.distance_to(trial.from)
			check(crept < 0.05, "%s crept %.2f m in 30 s on %.0f degrees" % [trial.car.spec.id, crept, angle])
