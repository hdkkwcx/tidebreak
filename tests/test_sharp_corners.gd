extends TestCase
## Sharp corners to the right, as they are in Port Maren: each car drives through one alone, on flat ground.

const CORNERS: Array[Vector3i] = [  # junction, road, next road
	Vector3i(53, 87, 96), Vector3i(20, 55, 17), Vector3i(46, 40, 122), Vector3i(68, 110, 137), Vector3i(58, 98, 94), Vector3i(37, 31, 59)]
const WIDE := {&"saloon": 1.3, &"van": 1.9}  # metres off its line; they used to swing out by 3 to 10. The van is the longer one
const OVER_KERB := 0.5

static var _map: WorldMap


func _plan() -> WorldMap:
	if _map == null:
		_map = WorldMap.create(7)
	return _map


func _floor() -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4000, 2, 4000)
	collider.shape = shape
	collider.position.y = -1
	body.add_child(collider)
	add_child(body)


## Nothing but the roads of some corners, without their hills.
func _flat(ids: Array[int]) -> RoadGraph:
	var graph := RoadGraph.new()
	for at in _plan().graph.junctions:
		graph.add_junction(at * Vector3(1, 0, 1))
	for id in ids:
		var road := _plan().graph.roads[id].copy()
		for i in road.points.size():
			road.points[i].y = 0.0
		graph.add_road(road)
	return graph


func _put(graph: RoadGraph, road: int, junction: int, kind: StringName, before: float) -> TrafficDriver:
	var from_a := graph.roads[road].b == junction
	var along := graph.roads[road].length - before
	var car := Car.create(kind)
	car.transform = graph.lane_transform(road, from_a, 0, along).translated(Vector3.UP * 0.3)
	add_child(car)
	var driver := TrafficDriver.new()
	driver.graph = graph
	car.add_child(driver)
	driver.start(road, from_a, 0, along)
	return driver


func test_cars_get_round_without_swinging_out() -> void:
	_floor()
	var builder := RoadBuilder.new(_plan())
	for kind: StringName in WIDE:
		var runs: Array[Dictionary] = []
		for corner in CORNERS:
			var driver := _put(_flat([corner.y, corner.z]), 0, corner.x, kind, 40.0)
			runs.append({"corner": corner, "driver": driver, "car": driver.get_parent(), "wide": 0.0, "kerb": 0.0, "round": false})
		for i in 20 * 30:
			await physics_frames(4)
			for run in runs:
				var driver: TrafficDriver = run.driver
				if run.round or driver.next_road < 0 and driver.roads_driven == 0:
					continue
				run.wide = maxf(run.wide, driver.off_line)
				run.kerb = maxf(run.kerb, _over_kerb(builder, run.car))
				run.round = driver.roads_driven == 1 and driver.distance > 28.0
			if runs.all(func(run: Dictionary) -> bool: return run.round):
				break
		for run in runs:
			print("     %s at %s: %.1f m off its line, %.1f over the kerb" % [kind, run.corner, run.wide, run.kerb])
			check(run.round, "%s at %s: never gets round" % [kind, run.corner])
			check(run.wide < WIDE[kind], "%s at %s: %.1f m off its line" % [kind, run.corner, run.wide])
			check(run.kerb < OVER_KERB, "%s at %s: %.1f m over the kerb" % [kind, run.corner, run.kerb])
			run.car.queue_free()
		await physics_frames(3)


func _over_kerb(builder: RoadBuilder, car: Car) -> float:
	var most := 0.0
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			var at := car.global_transform * Vector3(car.body_size.x * x, 0, car.body_size.z * z)
			var out := 0.0
			while out < 2.0 and not _is_tarmac_near(builder, at, out):
				out += 0.25
			most = maxf(most, out)
	return most


func _is_tarmac_near(builder: RoadBuilder, at: Vector3, out: float) -> bool:
	for i in (12 if out > 0.0 else 1):
		if builder.is_tarmac(at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0) * out):
			return true
	return false


## A lorry cannot get round the sharpest ones at all. It takes another road where there is one.
func test_lorries_leave_the_sharpest_corners_alone() -> void:
	_floor()
	var corner := CORNERS[1]
	var ids: Array[int] = []
	for id in _plan().graph.links[corner.x]:
		ids.append(id)
	var graph := _flat(ids)
	var driver := _put(graph, ids.find(corner.y), corner.x, &"lorry", 40.0)
	var car := _put(graph, ids.find(corner.y), corner.x, &"saloon", 60.0)
	var taken := {}
	var by_car := {}
	for i in 60:
		driver._choose_next()
		taken[ids[driver.next_road]] = true
		car._choose_next()
		by_car[ids[car.next_road]] = true
	check(not taken.has(corner.z) and not taken.is_empty(), "the lorry turns into %s" % [taken.keys()])
	check(by_car.has(corner.z), "cars no longer go there either: %s" % [by_car.keys()])
	driver.get_parent().queue_free()
	car.get_parent().queue_free()
