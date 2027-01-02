extends TestCase
## What breaks off a car, a barrier or a gate lies in the street afterwards. It weighs next to nothing, and whoever drives into it must feel
## next to nothing: a thing that does not look out for vehicles counts as immovable for them, and a door stopped a fire engine dead.

const TICKS := 120


func _floor() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)


## Drives a car over what another one has lost. Answers with the least of its speed it had left, as a share, and its health.
func _over(kind: StringName, part: StringName, speed: float) -> Dictionary:
	var world := Node3D.new()
	add_child(world)
	var wreck := Car.create(&"hatch")
	wreck.position = Vector3(0, 0.4, 0)
	world.add_child(wreck)
	await physics_frames(4)
	var before := world.get_children()
	wreck.damage.throw_panel(part, Vector3.ZERO)
	var lost: RigidBody3D
	for node in world.get_children():
		if node not in before and node is RigidBody3D:
			lost = node
	wreck.position = Vector3(60, 0.4, 0)
	lost.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, 0))
	lost.linear_velocity = Vector3.ZERO
	lost.angular_velocity = Vector3.ZERO
	await physics_frames(TICKS)
	var car := Car.create(kind)
	car.position = Vector3(0, 0.3, 22)
	world.add_child(car)
	await physics_frames(60)
	car.linear_velocity = Vector3(0, 0, -speed)
	car.engine_on = true
	var least := [1.0, 0.0]
	var full := car.health
	for i in TICKS * 3:
		car.throttle = 0.6 if car.speed < speed else 0.0
		await physics_frames(1)
		if i > 6:
			least[0] = minf(least[0], -car.linear_velocity.z / speed)
			least[1] = maxf(least[1], car.global_position.y)
	var out := {"share": least[0], "lost": full - car.health, "high": least[1], "past": car.global_position.z < lost.global_position.z or car.global_position.z < -6.0}
	world.queue_free()
	await physics_frames(2)
	return out


func test_a_lost_panel_stops_nobody() -> void:
	_floor()
	for kind: StringName in [&"hatch", &"saloon", &"fire_engine", &"road_bike"]:
		for part: StringName in [&"DoorL", &"BumperF", &"Hood"]:
			var done := await _over(kind, part, 13.0)
			print("     %s over %s: %.2f of its speed left, %.1f damage, %.2f m up" % [kind, part, done.share, done.lost, done.high])
			check(done.share > 0.8, "%s: a lost %s takes it down to %.0f%% of its speed" % [kind, part, done.share * 100.0])
