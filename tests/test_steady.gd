extends TestCase
## The truck with the rocket stays on its wheels, whatever it is driven into. Before it weighed sixty tonnes, sat low and
## pulled itself level, 24 in 405 of these crashes left it far off level, most of those on its side.

const TICKS := 120
const HASTE := 20  ## Runs the same 1/120 s steps this many times faster than real time.
const THINGS: Array[StringName] = [&"wall", &"post", &"low wall", &"kerb", &"bank", &"block", &"tram", &"lorry", &"saloon"]

var _world: Node3D


func _enter_tree() -> void:
	Engine.physics_ticks_per_second = TICKS * HASTE
	Engine.time_scale = HASTE
	Engine.max_physics_steps_per_frame = HASTE * 4


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = TICKS
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8


func _box(at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.transform = Transform3D(turn, at)
	_world.add_child(body)


func _clear() -> void:
	if _world:
		_world.queue_free()
		await get_tree().process_frame
	_world = Node3D.new()
	add_child(_world)
	_box(Vector3(0, -1, 0), Vector3(30000, 2, 6000))


func _truck(x: float) -> Car:
	var truck := Car.create(&"rocket_truck")
	truck.position = Vector3(x, 0.05, 100)
	_world.add_child(truck)
	return truck


## Puts something 40 m ahead of the truck that starts at x. `angle` is between its line and the way the truck comes.
func _put(what: StringName, x: float, angle: float, off: float, slope: float) -> void:
	var across := Basis(Vector3.UP, PI * 0.5 - angle)
	match what:
		&"wall": _box(Vector3(x, 3, 60), Vector3(80, 6, 1), across)
		&"post": _box(Vector3(x + off, 2, 60), Vector3(0.35, 4, 0.35))
		&"low wall": _box(Vector3(x, 0.35, 60), Vector3(80, 0.7, 0.4), across)
		&"kerb": _box(Vector3(x + 40, 0, 60), Vector3(160, 0.3, 80), across)
		&"bank": _box(Vector3(x + 5, -0.4, 20), Vector3(10, 1, 120), Basis(Vector3.BACK, slope))
		&"block": _box(Vector3(x + off * 2.0, 0.2, 60), Vector3(2, 0.8, 2), Basis(Vector3.UP, angle))
		&"tram":
			var tram := Tram.new()
			var wreck := TramWreck.new(tram.shell(), Transform3D(Basis(Vector3.UP, angle), Vector3(x + off, 0.2, 55)))
			tram.free()
			_world.add_child(wreck)
		_:
			var other := Car.create(what)
			other.transform = Transform3D(Basis(Vector3.UP, angle), Vector3(x + off, 0.05, 55))
			_world.add_child(other)


func test_nothing_it_hits_turns_it_over() -> void:
	var worst := 0.0
	var leant := 0
	var ran := 0
	for turn in 3:
		await _clear()
		var rng := RandomNumberGenerator.new()
		rng.seed = 77 + turn
		var runs: Array[Dictionary] = []
		for n in 135:
			var x := n * 200.0 - 13500.0
			var what := THINGS[n % THINGS.size()]
			var kmh := rng.randf_range(50, 230)
			var angle := deg_to_rad(rng.randf_range(8, 75))
			_put(what, x, angle, rng.randf_range(-1.3, 1.3), deg_to_rad(rng.randf_range(12, 32)))
			runs.append({"what": "%s at %.0f km/h, %.0f degrees" % [what, kmh, rad_to_deg(angle)], "truck": _truck(x), "kmh": kmh,
					"key": rng.randf_range(-2, 2), "boost": rng.randf() < 0.6, "hands": SteeringHand.new(), "lean": 0.0})
		await physics_frames(TICKS)
		for run in runs:
			run.truck.linear_velocity = Vector3(0, 0, -run.kmh / 3.6)
			run.truck.throttle = 1.0
			run.truck.boost = run.boost
		for tick in TICKS * 6:
			await physics_frames(1)
			var at := float(tick) / TICKS
			for run in runs:
				var truck: Car = run.truck
				truck.steer = run.hands.turn(truck, signf(run.key) if at > 0.3 and at < 0.3 + absf(run.key) else 0.0, 1.0 / TICKS)
				run.lean = maxf(run.lean, rad_to_deg(truck.global_basis.y.angle_to(Vector3.UP)))
		for run in runs:
			ran += 1
			worst = maxf(worst, run.lean)
			leant += 1 if run.lean > 40.0 else 0
			check(run.truck.global_basis.y.y > 0.7, "%s: ends %.0f degrees off level" % [run.what, rad_to_deg(run.truck.global_basis.y.angle_to(Vector3.UP))])
			check(run.lean < 75.0, "%s: leans %.0f degrees" % [run.what, run.lean])
	print("     %d crashes: leans %.0f degrees at most, past 40 in %d" % [ran, worst, leant])
	check(leant <= 4, "leans past 40 degrees in %d of %d crashes" % [leant, ran])


## Thrown on its side or its roof all the same, it gets back on its wheels. A wreck stays as it fell.
func test_it_gets_up_again() -> void:
	await _clear()
	var trucks: Array[Car] = []
	for roll: float in [90.0, -90.0, 180.0, 180.0]:
		var truck := _truck(trucks.size() * 40.0)
		truck.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(roll)), Vector3(trucks.size() * 40.0, 3.0, 0))
		trucks.append(truck)
	trucks[3].wrecked = true
	await physics_frames(TICKS * 6)
	for i in 3:
		check(trucks[i].global_basis.y.y > 0.99 and trucks[i].grounded_wheels == 4, "truck %d lies %.0f degrees off level" % [i, rad_to_deg(trucks[i].global_basis.y.angle_to(Vector3.UP))])
	check(trucks[3].global_basis.y.y < 0.5, "a wreck got up")


## It must not lean on that help in a plain bend, dry road and rocket burning.
func test_a_bend_does_not_lift_a_wheel() -> void:
	await _clear()
	var runs: Array[Dictionary] = []
	for kmh: float in [60.0, 100.0, 150.0, 220.0]:
		for boost: bool in [false, true]:
			runs.append({"truck": _truck(runs.size() * 700.0 - 3000.0), "kmh": kmh, "boost": boost, "hands": SteeringHand.new(), "lean": 0.0, "turned": 0.0})
	await physics_frames(TICKS)
	for run in runs:
		run.truck.linear_velocity = Vector3(0, 0, -run.kmh / 3.6)
		run.truck.throttle = 1.0
		run.truck.boost = run.boost
	for tick in TICKS * 2:
		for run in runs:
			run.truck.steer = run.hands.turn(run.truck, 1.0, 1.0 / TICKS)
		await physics_frames(1)
		for run in runs:
			run.lean = maxf(run.lean, rad_to_deg(run.truck.global_basis.y.angle_to(Vector3.UP)))
			run.turned -= rad_to_deg(run.truck.angular_velocity.y) / TICKS
	for run in runs:
		var what := "%.0f km/h%s" % [run.kmh, " with the rocket" if run.boost else ""]
		print("     two seconds of steering at %s: turns %.0f degrees, leans %.1f" % [what, run.turned, run.lean])
		check(run.lean < 3.5 and run.truck.grounded_wheels == 4, "%s: leans %.1f degrees" % [what, run.lean])
		check(run.turned > {60.0: 58.0, 100.0: 44.0, 150.0: 33.0, 220.0: 25.0}[run.kmh], "%s: turns only %.0f degrees" % [what, run.turned])
