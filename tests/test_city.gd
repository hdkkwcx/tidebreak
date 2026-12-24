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


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
