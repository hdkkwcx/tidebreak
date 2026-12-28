extends RoadCase
## Nobody who drives in the traffic runs into somebody who stands in the lane, in the middle of it or near its edge.

const AT := 110.0  # metres along the street where they stand
const TOUCH := 0.35  # half of what a person takes up


func test_whoever_stands_before_its_body_is_seen() -> void:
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
			for beyond: float in [-9.0, -0.3, 0.05, 0.2]:  # metres outside its flank: the last are only brushed, and that at full speed
				var x := runs.size() * 14.0 - 900.0
				var road := RoadGraph.Road.new()
				road.a = graph.add_junction(Vector3(x, 0, 150))
				road.b = graph.add_junction(Vector3(x, 0, -150))
				road.points = PackedVector3Array([Vector3(x, 0, 150), Vector3(x, 0, -150)])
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
				runs.append({"id": id, "what": "%s, %.2f m off its middle" % [id, off], "car": car, "who": who, "fast": 0.0, "hit": -1.0})
	for tick in 120 * 16:
		await physics_frames(1)
		for run in runs:
			var car: Car = run.car
			run.fast = maxf(run.fast, car.speed)
			var local: Vector3 = car.global_transform.affine_inverse() * run.who.global_position
			if run.hit < 0.0 and absf(local.x) < car.body_size.x * 0.5 + TOUCH and absf(local.z) < car.body_size.z * 0.5 + TOUCH:
				run.hit = absf(car.speed)
	for run in runs:
		check(run.fast > 7.0, "%s: only reached %.1f m/s" % [run.what, run.fast])
		check(run.hit < 0.0, "%s: runs into them at %.1f m/s" % [run.what, run.hit])

