extends TestCase
## The two that only the phone brings: how the rocket pushes, and what the truck does to whatever is in its way.

const TICKS := 120
const HASTE := 20  ## Runs the same 1/120 s steps this many times faster than real time.

var _world: Node3D


func _enter_tree() -> void:
	Engine.physics_ticks_per_second = TICKS * HASTE
	Engine.time_scale = HASTE
	Engine.max_physics_steps_per_frame = HASTE * 4


func _exit_tree() -> void:
	Engine.physics_ticks_per_second = TICKS
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8


func _truck() -> Car:
	if _world:
		_world.queue_free()
		await get_tree().process_frame
	_world = Node3D.new()
	add_child(_world)
	var ground := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(8000, 2, 14000)
	collider.shape = slab
	ground.add_child(collider)
	ground.position.y = -1.0
	_world.add_child(ground)
	return await _add(&"rocket_truck", Vector3(0, 0.1, 6900))


func _add(type: StringName, at: Vector3, yaw := 0.0) -> Car:
	var car := Car.create(type)
	car.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_world.add_child(car)
	await physics_frames(TICKS)
	return car


func test_the_rocket_makes_it_quick() -> void:
	var truck := await _truck()
	truck.throttle = 1.0
	truck.boost = true
	var to_100 := 0.0
	var top := 0.0
	var steepest := 1.0
	for tick in TICKS * 20:
		await physics_frames(1)
		top = maxf(top, truck.speed * 3.6)
		steepest = minf(steepest, truck.global_basis.y.y)
		if to_100 == 0.0 and truck.speed >= 27.78:
			to_100 = float(tick) / TICKS
	print("     with the rocket 0-100 in %.2f s, top %.0f km/h, %.1f degrees off level" % [to_100, top, rad_to_deg(acos(steepest))])
	check(to_100 > 1.5 and to_100 < 2.8, "%.2f s to 100 km/h" % to_100)
	check(top > 235.0 and top < 262.0, "%.0f km/h at most" % top)
	check(steepest > 0.99 and truck.grounded_wheels == 4, "the push tips it over")
	truck.boost = false
	await physics_frames(TICKS)
	check(truck.burn == 0.0, "the rocket burns on")
	truck.damage.explode()
	truck.boost = true
	await physics_frames(TICKS)
	check(truck.burn == 0.0, "a wreck burns its rocket")


func test_only_the_truck_has_one() -> void:
	for type in CarSpec.IDS:
		check((CarSpec.named(type).thrust > 0.0) == (type == &"rocket_truck"), "%s and the rocket" % type)


## Every kind of vehicle, across the road and along it, struck in the middle and at a corner. Each has a lane and a truck of its own.
func test_it_goes_through_anything_on_wheels() -> void:
	for kmh: float in [70.0, 230.0]:
		await _truck()
		var runs: Array[Dictionary] = []
		for type in CarSpec.IDS:
			if type == &"rocket_truck":
				continue
			for yaw: float in [0.0, PI * 0.5]:
				for off: float in [0.2, 1.1]:
					var lane := runs.size() * 60.0 - 3000.0  # the ground is 8 km wide, and there are four lanes to a vehicle
					var truck := Car.create(&"rocket_truck")
					truck.position = Vector3(lane, 0.05, 100.0)
					_world.add_child(truck)
					var other := Car.create(type)
					other.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(lane + off, 0.05, 40.0))
					_world.add_child(other)
					runs.append({"what": "%s %s, %.1f m off, at %.0f km/h" % [type, "across" if yaw > 0.0 else "ahead", off, kmh], "between": type == &"straddle_carrier" and yaw == 0.0 and off < 0.5, "truck": truck, "other": other, "lane": lane, "level": 1.0, "high": 0.0, "slow": INF})
		await physics_frames(TICKS)
		for run in runs:
			run.truck.linear_velocity = Vector3(0, 0, -kmh / 3.6)
			run.truck.throttle = 1.0
			run.truck.boost = kmh > 100.0
		for tick in TICKS * 5:
			await physics_frames(1)
			for run in runs:
				run.level = minf(run.level, run.truck.global_basis.y.y)
				run.high = maxf(run.high, run.truck.global_position.y)
				run.slow = minf(run.slow, -run.truck.linear_velocity.z * 3.6)
		var worst := {"tilt": 0.0, "high": 0.0, "slow": INF, "aside": 0.0, "turned": 0.0}
		for run in runs:
			var truck: Car = run.truck
			var tilt := rad_to_deg(acos(run.level))
			var aside: float = absf(truck.global_position.x - run.lane)
			var turned := rad_to_deg(absf(truck.global_rotation.y))
			worst = {"tilt": maxf(worst.tilt, tilt), "high": maxf(worst.high, run.high), "slow": minf(worst.slow, run.slow), "aside": maxf(worst.aside, aside), "turned": maxf(worst.turned, turned)}
			check(tilt < 14.0 and run.high < 0.8, "%s: the truck tilts %.0f degrees and rises %.1f m" % [run.what, tilt, run.high])
			check(run.slow > kmh * 0.8, "%s: slows it to %.0f km/h" % [run.what, run.slow])
			check(turned < 12.0 and aside < 14.0, "%s: turns it %.0f degrees, %.1f m aside" % [run.what, turned, aside])
			check(truck.health > truck.spec.health * 0.9, "%s: leaves it %.0f%% sound" % [run.what, truck.health / truck.spec.health * 100.0])
			if run.between:  # there is room for a truck between its legs
				check(run.other.health == run.other.spec.health and truck.health == truck.spec.health and truck.global_position.z < 20.0, "%s: does not pass between its legs" % run.what)
				continue
			check(run.other.health < run.other.spec.health * 0.9, "%s: took it without a scratch" % run.what)
			check(run.other.global_position.distance_to(Vector3(run.lane, 0, 40.0)) > 4.0, "%s: still stands in the way" % run.what)
		print("     at %.0f km/h, worst of %d: tilts %.0f degrees, rises %.1f m, slows to %.0f km/h, turns %.0f degrees, %.1f m aside" % [kmh, runs.size(), worst.tilt, worst.high, worst.slow, worst.turned, worst.aside])


## A loose tram weighs a third of the truck. Hit across or end on, in the middle or near one end, it has to go.
func test_it_goes_through_a_tram() -> void:
	for kmh: float in [60.0, 220.0]:
		await _truck()
		var runs: Array[Dictionary] = []
		for yaw: float in [0.0, PI * 0.5, 0.8]:
			for off: float in [0.3, 1.2, 4.5]:
				if yaw == 0.0 and off > 2.0:
					continue
				var lane := runs.size() * 200.0 - 1000.0
				var truck := Car.create(&"rocket_truck")
				truck.position = Vector3(lane, 0.05, 100.0)
				_world.add_child(truck)
				var tram := Tram.new()
				var wreck := TramWreck.new(tram.shell(), Transform3D(Basis(Vector3.UP, yaw), Vector3(lane + off, 0.2, 60.0)))
				tram.free()
				_world.add_child(wreck)
				runs.append({"what": "%.0f degrees, %.1f m off, at %.0f km/h" % [rad_to_deg(yaw), off, kmh], "truck": truck, "wreck": wreck, "level": 1.0, "slow": INF, "deep": 0.0})
		await physics_frames(TICKS)
		for run in runs:
			run.truck.linear_velocity = Vector3(0, 0, -kmh / 3.6)
			run.truck.throttle = 1.0
			run.truck.boost = kmh > 100.0
		for tick in TICKS * 4:
			await physics_frames(1)
			for run in runs:
				run.level = minf(run.level, run.truck.global_basis.y.y)
				run.slow = minf(run.slow, -run.truck.linear_velocity.z * 3.6)
				var nose: Vector3 = run.wreck.to_local(run.truck.to_global(Vector3(0, 1.0, -2.5)))
				if absf(nose.x) < 1.1 and absf(nose.z) < 6.5 and nose.y > 0.0 and nose.y < 2.5:
					run.deep += 1.0
		for run in runs:
			var truck: Car = run.truck
			var tilt := rad_to_deg(acos(run.level))
			print("     tram at %s: never under %.0f km/h, %.0f degrees off level, %.0f%% sound, %.0f ticks inside it, ends %.0f m on at %.0f km/h, tram %.0f m from its place and %.1f m up" % [run.what, run.slow, tilt, truck.health / truck.spec.health * 100.0, run.deep, 100.0 - truck.global_position.z, -truck.linear_velocity.z * 3.6, run.wreck.global_position.distance_to(Vector3(truck.position.x, 0, 60)), run.wreck.global_position.y])
			check(run.slow > kmh * 0.3, "%s: slows it to %.0f km/h" % [run.what, run.slow])
			check(tilt < 25.0, "%s: tips it by %.0f degrees" % [run.what, tilt])
			check(run.deep < 12, "%s: drives through it for %d ticks" % [run.what, run.deep])
			check(truck.health > truck.spec.health * 0.8, "%s: leaves it %.0f%% sound" % [run.what, truck.health / truck.spec.health * 100.0])


## At a crawl it is a lorry like any other.
func test_a_gentle_touch_throws_nobody() -> void:
	var truck := await _truck()
	var other := await _add(&"saloon", Vector3(0, 0.1, 6888.0))
	truck.linear_velocity = Vector3(0, 0, -2.0)
	await physics_frames(TICKS * 3)
	check(other.linear_velocity.length() < 4.0 and other.global_position.y < 0.3, "sent flying at walking pace")
