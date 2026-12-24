extends TestCase
## Walks a player-sized body through every interior door and back, and drives a car into the garage.

const SHOPS: Array[StringName] = [&"gun_shop", &"clothes_shop", &"garage", &"safehouse", &"boatyard"]
## Ways round the furniture, as x and z in room space, from the doorway to the counter.
const WAYS := {&"clothes_shop": [Vector2(0.4, 6.6)]}
const RADIUS := 0.31
const HEIGHT := 1.78

var _city: City


func _open() -> City:
	if _city == null:
		_city = City.new()
		add_child(_city)
		for place in SHOPS:
			_city.load_around((_city.map.interiors[place].door as Transform3D).origin, 40.0)
		await physics_frames(2)
	return _city


func _walker() -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.floor_snap_length = 0.35
	body.floor_max_angle = deg_to_rad(48)
	body.collision_layer = 0
	body.collision_mask = 1
	var shape := CapsuleShape3D.new()
	shape.radius = RADIUS
	shape.height = HEIGHT
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = HEIGHT * 0.5
	body.add_child(collider)
	add_child(body)
	return body


## Walks straight to a point. Returns how far short it stopped.
func _walk(body: CharacterBody3D, to: Vector3) -> float:
	var step := 1.0 / Engine.physics_ticks_per_second
	var limit := body.global_position.distance_to(to) / 2.4 + 1.0
	var time := 0.0
	while time < limit:
		var away := to - body.global_position
		away.y = 0.0
		if away.length() < 0.12:
			return 0.0
		var flat := away.normalized() * 3.0
		body.velocity = Vector3(flat.x, body.velocity.y - 18.0 * step, flat.z)
		body.move_and_slide()
		if body.is_on_floor():
			body.velocity.y = 0.0
		time += step
	await get_tree().physics_frame  # nothing else moves, so the whole stretch fits in one frame
	return Vector2(to.x - body.global_position.x, to.z - body.global_position.z).length()


func test_every_door_can_be_walked_through() -> void:
	var city := await _open()
	var body := _walker()
	for place in SHOPS:
		var room := city.map.interiors[place]
		var door: Transform3D = room.door
		for start: float in [0.0, -5.0, 5.0]:
			var way: Array[Vector3] = [door * Vector3(start, 0, -1.0), door * Vector3(0, 0, -1.0), door * Vector3(0, 0, 1.5)]
			for point: Vector2 in WAYS.get(place, []):
				way.append(door * Vector3(point.x, 0, point.y))
			way.append((room.counter as Transform3D).origin)
			body.global_position = way[0] + Vector3.UP * 0.6
			body.velocity = Vector3.ZERO
			await physics_frames(1)
			var there := 0.0
			for point in way:
				there = maxf(there, await _walk(body, point))
			check(there == 0.0, "%s: stopped %.2f m short on the way in from %.0f" % [place, there, start])
			check(absf(body.global_position.y - door.origin.y) < 0.08, "%s: floor is %.2f m off" % [place, body.global_position.y - door.origin.y])
			check(city.map.interior_at(body.global_position + Vector3.UP) == place, "%s: not inside at the counter" % place)
			way.reverse()
			var back := 0.0
			for point in way:
				back = maxf(back, await _walk(body, point))
			check(back == 0.0, "%s: stopped %.2f m short on the way out to %.0f" % [place, back, start])
			check(city.map.interior_at(body.global_position + Vector3.UP) == &"", "%s: still inside on the pavement" % place)
	body.free()


func test_marked_spots_are_free_and_faced() -> void:
	var city := await _open()
	var space := city.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = HEIGHT
	for place in SHOPS:
		var room := city.map.interiors[place]
		for spot: String in ["door", "counter", "clerk"]:
			var at: Transform3D = room[spot]
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = capsule
			query.transform.origin = at.origin + Vector3.UP * (HEIGHT * 0.5 + 0.06)
			query.collision_mask = 1
			check(space.intersect_shape(query, 1).is_empty(), "%s: something stands on the %s spot" % [place, spot])
			var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(at.origin + Vector3.UP, at.origin + Vector3.DOWN, 1))
			check(not ray.is_empty() and absf(ray.position.y - at.origin.y) < 0.05, "%s: no floor at the %s spot" % [place, spot])
		if place != &"safehouse":
			var across: Vector3 = (room.clerk as Transform3D).origin - (room.counter as Transform3D).origin
			check(-(room.counter as Transform3D).basis.z.dot(across.normalized()) > 0.95, "%s: the customer does not face the clerk" % place)
			check((room.clerk as Transform3D).basis.z.dot(across.normalized()) > 0.95, "%s: the clerk does not face the customer" % place)


func test_ground_never_shows_in_a_room() -> void:
	var city := await _open()
	for place in SHOPS:
		var room := city.map.interiors[place]
		var door: Transform3D = room.door
		var size: Vector3 = room.size
		var chunk: City.Chunk = city._chunks[City.chunk_of((room.bounds as Transform3D).origin)]
		var into := door.affine_inverse() * Transform3D(Basis.IDENTITY, chunk.origin)
		for i in range(0, chunk.ground_faces.size(), 3):
			var middle := into * ((chunk.ground_faces[i] + chunk.ground_faces[i + 1] + chunk.ground_faces[i + 2]) / 3.0)
			if absf(middle.x) < size.x * 0.5 and middle.z > 0.5 and middle.z < size.z:
				check(false, "%s: ground inside at %s" % [place, middle])
				break


func test_a_car_drives_into_the_garage_and_out() -> void:
	var city := await _open()
	var room := city.map.interiors[&"garage"]
	var bay: Transform3D = room.bay
	var car := Car.new()
	var start: Transform3D = (room.door as Transform3D) * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -6.5))
	start.origin.y = city.map.height(start.origin.x, start.origin.z) + 0.4
	car.transform = start
	add_child(car)
	await physics_frames(60)
	for leg in 2:
		var target := bay.origin if leg == 0 else start.origin
		for tick in Engine.physics_ticks_per_second * 14:
			await get_tree().physics_frame
			var left := (target - car.global_position).dot(bay.basis.z * (-1.0 if leg == 0 else 1.0))
			if left < 0.4 and car.linear_velocity.length() < 0.2:
				break
			var slow := car.linear_velocity.length() > minf(3.5, maxf(left - 0.5, 0.0) * 0.6)
			car.throttle = (0.0 if slow else 0.45) if leg == 0 else 0.0
			car.brake = (0.6 if slow else 0.0) if leg == 0 else (0.0 if slow else 0.45)
			if leg == 1 and slow:
				car.throttle = 0.3
		var off := (target - car.global_position)
		off.y = 0.0
		check(off.length() < (1.2 if leg == 0 else 3.0), "The car stopped %.1f m from %s" % [off.length(), "the bay" if leg == 0 else "the road"])
		check(car.global_basis.y.y > 0.97, "The car is tilted")
	check(car.health > car.spec.health * 0.98, "The car was damaged on the way: %.0f" % car.health)
	car.free()
