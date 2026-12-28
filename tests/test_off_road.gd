extends RoundsCase
## The open off-roader on the real ground of Skelmar: up hillsides of The Glassback where ordinary cars come to a stop.

const HILLS: Array[Array] = [[Vector2(3604, -1007), Vector2(0.662, -0.750)], [Vector2(3560, -1096), Vector2(0.901, -0.433)]]  # a place, and the way up
const LONG := 46.0


func _init() -> void:
	save = "user://off_road_test.save"


## Metres it gets up a hillside in so many seconds, flat out and steered for the top. Then its worst tilt, compared with the ground below.
func _climb(id: StringName, from: Vector2, up: Vector2) -> Vector2:
	var map := _world.atlas
	await _stand(Vector3(from.x - up.x * 16.0, 0.0, from.y - up.y * 16.0))
	var car := Car.create(id)
	_world.add_child(car)
	var level := map.normal(from.x, from.y)
	car.global_transform = Transform3D(Basis.looking_at(Vector3(up.x, 0, up.y).slide(level).normalized(), level), Vector3(from.x, map.height(from.x, from.y) + 0.35, from.y))
	car.handbrake = true
	await physics_frames(60)
	car.handbrake = false
	car.throttle = 1.0
	var most := 0.0
	var tilt := 0.0
	for i in TICKS * 14:
		var goal := Vector3(from.x + up.x * 80.0, car.global_position.y, from.y + up.y * 80.0) - car.global_position
		var ahead := -car.global_basis.z.slide(Vector3.UP).normalized()
		car.steer = clampf(-ahead.signed_angle_to(goal.normalized(), Vector3.UP) * 2.0, -1.0, 1.0)
		await physics_frames(1)
		most = maxf(most, (Vector2(car.global_position.x, car.global_position.z) - from).dot(up))
		tilt = maxf(tilt, car.global_basis.y.angle_to(map.normal(car.global_position.x, car.global_position.z)))
		if most > LONG:
			break
	car.queue_free()
	return Vector2(most, rad_to_deg(tilt))


func test_it_climbs_where_others_cannot() -> void:
	await _open(Vector3(3604, 40, -1007))
	for hill in HILLS:
		var got := await _climb(&"trail_car", hill[0], hill[1])
		print("     %v: %.0f m up, %.0f degrees off the slope at most" % [hill[0], got.x, got.y])
		check(got.x > LONG and got.y < 30.0, "it got %.0f m up the hill at %v, tilted %.0f degrees" % [got.x, hill[0], got.y])
		for id: StringName in [&"hatch", &"saloon", &"pickup"]:
			var other := await _climb(id, hill[0], hill[1])
			check(other.x < 12.0, "a %s gets %.0f m up the hill at %v" % [id, other.x, hill[0]])
	await _close()
