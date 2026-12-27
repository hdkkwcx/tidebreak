extends TestCase
## Drives cars over the finished city: collision has to match the plan everywhere a wheel can go.

const DRIVES := {
	"quay": ["0:-58", "0:44"],
	"terraces": ["1:-44", "4:-36"],
	"exchange": ["1:40", "4:58"],
	"ridge": ["5:-16", "K1"],
	"coast": ["N2", "N5"],
	"ashworks": ["D4", "A5"],
}
const SECONDS := 26


func _line(map: WorldMap, from: String, to: String) -> PackedVector3Array:
	var stops := map.graph.route(map.names[from], map.names[to])
	var line := PackedVector3Array()
	for i in stops.size() - 1:
		for r in map.graph.links[stops[i]]:
			var road := map.graph.roads[r]
			if road.a == stops[i] and road.b == stops[i + 1] or road.b == stops[i] and road.a == stops[i + 1]:
				var steps := int(road.length / 3.0)
				for s in steps:
					line.append(map.graph.lane_transform(r, road.a == stops[i], 0, s * 3.0).origin)
				break
	return line


func test_cars_drive_the_city() -> void:
	var city := City.new()
	add_child(city)
	var cars: Array[Car] = []
	var lines: Array[PackedVector3Array] = []
	for name: String in DRIVES:
		var line := _line(city.map, DRIVES[name][0], DRIVES[name][1])
		for i in range(0, mini(line.size(), 170), 8):
			city.load_around(line[i], 12.0)
		var car := Car.new()
		var start := 5
		car.transform = Transform3D(Basis.looking_at(line[start + 2] - line[start], Vector3.UP), line[start] + Vector3.UP * 0.35)
		add_child(car)
		cars.append(car)
		lines.append(line)
	var at: Array[int] = []
	at.resize(cars.size())
	at.fill(5)
	var travelled: Array[float] = []
	travelled.resize(cars.size())
	travelled.fill(0.0)
	var deepest := 0.0
	var highest := 0.0
	var tilt := 1.0
	for tick in Engine.physics_ticks_per_second * SECONDS:
		await get_tree().physics_frame
		for i in cars.size():
			var car := cars[i]
			var line := lines[i]
			while at[i] < line.size() - 1 and _flat(car.global_position, line[at[i]]) < 7.0:
				at[i] += 1
			var last := at[i] >= mini(line.size(), 170) - 4
			var aim := car.global_transform.affine_inverse() * line[at[i]]
			car.steer = clampf(atan2(aim.x, -aim.z) * 2.2, -1.0, 1.0)
			var wanted := 3.5 if absf(car.steer) > 0.6 else 13.0
			car.throttle = 0.0 if last or car.speed > wanted else 0.6
			car.brake = 0.5 if (last and car.speed > 0.7) or car.speed > wanted + 3.0 else 0.0
			travelled[i] += car.linear_velocity.length() / Engine.physics_ticks_per_second
			var gap := car.global_position.y - city.map.height(car.global_position.x, car.global_position.z)
			if tick > 120:
				if gap < -0.35 or gap > 0.9:
					check(false, "%s: car is %.2f m from the ground at %s" % [DRIVES.keys()[i], gap, car.global_position])
					city.queue_free()
					return
				deepest = minf(deepest, gap)
				highest = maxf(highest, gap)
				tilt = minf(tilt, car.global_basis.y.y)
	for i in cars.size():
		check(travelled[i] > 120.0, "%s: only drove %.0f m, stopped at %s" % [DRIVES.keys()[i], travelled[i], cars[i].global_position])
	check(tilt > 0.9, "a car leaned to %.2f" % tilt)
	print("     drove %s m; body %.2f to %.2f m from the ground" % [travelled.map(func(d: float) -> int: return int(d)), deepest, highest])
	for car in cars:
		car.queue_free()
	city.queue_free()


func test_city_streams_and_frees() -> void:
	var city := City.new()
	var focus := Node3D.new()
	add_child(focus)
	focus.position = city_point(300.0, 0.0)
	city.focus = focus
	add_child(city)
	var near := focus.position
	var far := city_point(550.0, 60.0)
	check(await _until_loaded(city, near), "ground near the focus never loaded")
	check(not city.is_loaded(far), "distant chunk loaded too early")
	check(_ground_hit(city, near), "no collision under a loaded chunk")
	focus.position = far
	check(await _until_loaded(city, far), "chunk did not load after the focus moved")
	check(_ground_hit(city, far), "no collision after streaming")
	for i in 120:
		await get_tree().process_frame
	check(not city.is_loaded(near), "chunk left behind was not dropped")
	for value: float in [0.0, 0.5, 1.0]:
		city.night = value
		await get_tree().process_frame
		check(is_equal_approx(city.night, value), "night did not hold %.1f" % value)
	var map: WeakRef = weakref(city.map)
	remove_child(city)  # waits for the loading threads
	city.free()
	focus.free()
	await get_tree().process_frame
	check(map.get_ref() == null, "the map outlives its city")


func test_cable_cabins_clear_everything() -> void:
	var city := City.new()
	add_child(city)
	var marks := city.landmarks
	for point in marks._line[0]:
		city.load_around(point, 30.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var skip: Array[RID] = []
	for cabin in marks._cabins:
		skip.append(cabin.get_rid())
	var least := INF
	for cable in marks._line:
		for i in cable.size() - 1:
			for s in 4:
				var p := cable[i].lerp(cable[i + 1], s / 4.0)
				var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 8.0, p + Vector3.DOWN * 90.0, 0xFFFFFFFF, skip)
				# Skip the stations' own decks and roofs.
				if minf(p.distance_to(cable[0]), p.distance_to(cable[-1])) < 16.0:
					continue
				var hit := city.get_world_3d().direct_space_state.intersect_ray(query)
				if hit and hit.position.y < p.y:
					least = minf(least, p.y - hit.position.y)
				elif hit:
					# Only a pylon may stand as high as the cable.
					var support := false
					for k in range(0, cable.size(), 12):
						support = support or _flat(p, cable[k]) < 4.0
					check(support, "something stands above the cable at %s" % p)
	check(least > 5.0, "cabins hang 4.4 m, but the cable is only %.2f m up" % least)
	print("     cable clears everything by %.2f m" % least)
	city.free()


func test_nothing_stands_on_the_road() -> void:
	var city := City.new()
	add_child(city)
	var keys := city._roads.by_chunk.keys()
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: city._build_near(city._chunks[keys[i]]), keys.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	var seen := 0
	for key: Vector2i in keys:
		var placed: Dictionary = city._chunks[key].props
		for prop: StringName in placed:
			if prop == &"barrier" or not city.props.solid_size.has(prop):
				continue
			for at: Transform3D in placed[prop]:
				seen += 1
				check(city._roads.is_off_road(at, city.props.solid_size[prop]), "%s on the road at %s" % [prop, at.origin.snappedf(0.1)])
	check(seen > 2000, "only %d things looked at" % seen)
	_doors_are_free(city, keys)
	city.free()


## Whoever comes out of a room she can enter walks straight on to the kerb, and a car out of a gate does too.
func _doors_are_free(city: City, keys: Array) -> void:
	for place in city.map.interiors:
		var door: Transform3D = city.map.interiors[place].door
		var half := 2.2 if Interiors.has_gate(place) else 0.6
		for key: Vector2i in keys:
			var placed: Dictionary = city._chunks[key].props
			for prop: StringName in placed:
				if not city.props.solid_size.has(prop):
					continue
				for at: Transform3D in placed[prop]:
					var local := door.affine_inverse() * at.origin
					var wide: float = city.props.solid_size[prop].x * 0.5
					check(absf(local.x) > half + wide or local.z > 0.0 or local.z < -4.5, "%s %.1f m before the door of %s" % [prop, -local.z, place])


static func city_point(radius: float, bearing: float) -> Vector3:
	var p := WorldMap.polar(radius, bearing)
	return Vector3(p.x, 0.0, p.y)


func _until_loaded(city: City, at: Vector3) -> bool:
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 30000:  # by the clock for once: threads load the city, and frames run ahead of them on a slow machine
		if city.is_loaded(at):
			await get_tree().physics_frame
			await get_tree().physics_frame
			return true
		await get_tree().process_frame
	return false


func _ground_hit(city: City, at: Vector3) -> bool:
	var level := city.map.height(at.x, at.z)
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, level + 60.0, at.z), Vector3(at.x, level - 5.0, at.z))
	return not city.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func test_scaled_barriers_and_beach_furniture() -> void:
	var kit := PropKit.new(CityMaterials.new())
	var boxes: Array[Array] = []
	kit.add_boxes(boxes, &"barrier", Transform3D(Basis(Vector3.UP, PI / 2).scaled_local(Vector3(2, 1, 1)), Vector3.ZERO))
	kit.add_boxes(boxes, &"sunshade", Transform3D(Basis.IDENTITY, Vector3(8, 0, 0)))
	kit.add_boxes(boxes, &"cafe", Transform3D(Basis.IDENTITY, Vector3(16, 0, 0)))
	var body := StaticBody3D.new()
	for box in boxes:
		var shape := BoxShape3D.new()
		shape.size = box[1]
		City._shape(body, shape, box[0])
	add_child(body)
	await get_tree().physics_frame
	var space := body.get_world_3d().direct_space_state
	for size: Vector3 in [Vector3(0.5, 1.7, 0.5), Vector3(2, 1, 1.6)]:
		var query := PhysicsShapeQueryParameters3D.new()
		var hull := BoxShape3D.new()
		hull.size = size
		query.shape = hull
		query.transform = Transform3D(Basis.IDENTITY, Vector3(-3, 0.9, 3.5))
		query.motion = Vector3(6, 0, 0)
		check(space.cast_motion(query)[0] < 1.0, "passed through extended barrier")
		query.transform.origin.z = 5.2
		check(space.cast_motion(query)[0] == 1.0, "blocked beyond barrier end")
	for x: float in [7.25, 8.0, 8.75, 16.0]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 3, 0), Vector3(x, -1, 0))
		check(not space.intersect_ray(ray).is_empty(), "missing furniture collision at %s" % x)


func test_villa_wall_blocks_both_sides_and_releases_saved_player() -> void:
	var city := City.new()
	add_child(city)
	var villa: WorldMap.Lot
	for lot in city.map.lots:
		if lot.style == &"villa" and lot.transform.origin.distance_to(Vector3(532, 7, 737)) < 12.0:
			villa = lot
			break
	check(villa != null, "missing hillside villa")
	if villa == null:
		return
	var wall := villa.transform.translated_local(Vector3(-6.53, 0, -5.025))
	var at := wall * Vector3(0, -0.02, 0.06)
	city.load_around(at)
	var player := Player.new()
	add_child(player)
	city.focus = player
	player.place(Transform3D(Basis.IDENTITY, at))
	await physics_frames(40)
	var local := wall.inverse() * player.global_position
	check(absf(local.z) > 0.47 or local.y >= 0.82, "player stuck inside garden wall after loading")
	for side: float in [-1.0, 1.0]:
		var start := wall.translated_local(Vector3(0, 0.06, side * 1.1))
		check(player.test_move(start, wall.basis.z * -side * 2.2), "player crossed garden wall")
	var gate := villa.transform.translated_local(Vector3(-villa.width * 0.175, 0.25, -6.125))
	check(not player.test_move(gate, gate.basis.z * 2.2), "garden entrance blocked")
	player.queue_free()
	city.queue_free()
