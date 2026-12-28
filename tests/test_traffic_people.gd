extends RoadCase
## Whoever stands in the lane is waited for. Whoever only stands at the edge of a vehicle's way is passed, so slowly that it does not hurt.

const AT := 110.0  # metres along the street where they stand
const TOUCH := 0.35  # half of what a person takes up

const STRIP := 0.85  # half of the strip in which a driver waits for whatever stands there


func test_nobody_is_run_over_and_nobody_closes_the_street() -> void:
	await _drive_past(func(x: float) -> PackedVector3Array: return PackedVector3Array([Vector3(x, 0, 150), Vector3(x, 0, -150)]), [-9.0, -0.3, 0.2, 0.33])


## On a bend a long straight look cuts the corner, and misses those who stand at the edge.
func test_nor_on_a_bend() -> void:
	for way: float in [-1.0, 1.0]:
		await _drive_past(func(x: float) -> PackedVector3Array:
			var out := PackedVector3Array()
			for i in 41:
				var angle := i * 0.0375
				out.append(Vector3(x + way * 110.0 * (1.0 - cos(angle)), 0, 150.0 - 110.0 * sin(angle)))
			return out, [0.2, 0.33])


func _drive_past(points: Callable, beyonds: Array) -> void:
	var ground := StaticBody3D.new()
	var slab := CollisionShape3D.new()
	slab.shape = BoxShape3D.new()
	(slab.shape as BoxShape3D).size = Vector3(4000, 2, 800)  # room for a lane each
	ground.add_child(slab)
	ground.position.y = -1.0
	add_child(ground)
	var graph := RoadGraph.new()
	var runs: Array[Dictionary] = []
	var ids := {}
	for mix: Dictionary in CarSpec.MIXES.values():
		ids.merge(mix)
	for id in BikeSpec.KINDS:
		ids[id] = 1.0
	for id: StringName in ids:
		for side: float in [-1.0, 1.0]:
			for beyond: float in beyonds:  # metres outside its flank: the last are only brushed
				var x := runs.size() * 14.0 - 900.0
				var road := RoadGraph.Road.new()
				road.a = graph.add_junction(points.call(x)[0])
				road.b = graph.add_junction(points.call(x)[-1])
				road.points = points.call(x)
				var number := graph.add_road(road)
				var car := Car.create(id)
				car.transform = graph.lane_transform(number, true, 0, 20.0).translated(Vector3.UP * 0.3)
				add_child(car)
				var off := side * maxf(car.body_size.x * 0.5 + beyond, 0.0)
				var driver := RiderDriver.new() if car is Bike else TrafficDriver.new()
				driver.graph = graph
				car.add_child(driver)
				driver.start(number, true, 0, 20.0)
				var who := StaticBody3D.new()
				who.collision_layer = 1 << 1
				who.collision_mask = 0
				var shape := CollisionShape3D.new()
				shape.shape = CapsuleShape3D.new()
				(shape.shape as CapsuleShape3D).radius = TOUCH
				(shape.shape as CapsuleShape3D).height = 1.75
				shape.position.y = 0.9
				who.add_child(shape)
				who.position = graph.lane_transform(number, true, 0, AT) * Vector3(off, 0, 0)
				add_child(who)
				runs.append({"id": id, "what": "%s, %.2f m off its middle" % [id, off], "car": car, "who": who, "fast": 0.0, "hit": -1.0, "off": absf(off)})
	for tick in 120 * 26:
		await physics_frames(1)
		for run in runs:
			var car: Car = run.car
			run.fast = maxf(run.fast, car.speed)
			var local: Vector3 = car.global_transform.affine_inverse() * run.who.global_position
			if absf(local.x) < car.body_size.x * 0.5 + TOUCH and absf(local.z) < car.body_size.z * 0.5 + TOUCH:
				run.hit = maxf(run.hit, absf(car.speed))
			run.past = local.z > car.body_size.z * 0.5 + 1.0
	for run in runs:
		check(run.fast > 7.0, "%s: only reached %.1f m/s" % [run.what, run.fast])
		check(run.hit < 2.9, "%s: touches them at %.1f m/s" % [run.what, run.hit])  # `VehicleDamage.run_over` hurts from 3 on
		if absf(run.off - STRIP - TOUCH) > 0.03:  # where the strip just touches them, either will do
			check(run.past == (run.off > STRIP + TOUCH), "%s: %s" % [run.what, "drives on through them" if run.past else "waits for ever"])
	ground.free()
	for run in runs:
		run.car.free()
		run.who.free()
