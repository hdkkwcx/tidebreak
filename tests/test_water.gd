extends TestCase

const TICKS := 120


func _block(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	body.position = at
	add_child(body)


## Sea bed at -8 and a quay whose top is 2.6 m above the water, its face at z = -10.
func _harbour() -> void:
	_block(Vector3(0, -9, 0), Vector3(200, 2, 200))
	_block(Vector3(0, -3, -30), Vector3(200, 11.2, 40))


func test_swims_and_climbs_onto_a_quay() -> void:
	_harbour()
	var player := Player.new()
	player.position = Vector3(0, 1, 0)
	add_child(player)
	await physics_frames(TICKS * 3)
	check(player.swimming and absf(player.global_position.y + Sea.FLOAT_DEPTH) < 0.15, "floats with feet at %.2f" % player.global_position.y)
	Input.action_press("move_forward")
	await physics_frames(TICKS * 12)
	Input.action_release("move_forward")
	await physics_frames(TICKS)
	check(not player.swimming and player.global_position.y > 2.5, "ended at %s" % player.global_position)
	check(player.is_on_floor() and not player._collider.disabled, "not standing on the quay")


func test_climbs_a_crate_but_not_a_house() -> void:
	_block(Vector3(0, -1, 0), Vector3(200, 2, 200))
	_block(Vector3(0, 0.7, -1.4), Vector3(2, 1.4, 1.4))
	_block(Vector3(20, 3, -1.4), Vector3(2, 6, 1.4))
	var player := Player.new()
	player.position = Vector3(0, 0.05, 0)
	add_child(player)
	await physics_frames(20)
	Input.action_press("jump")
	await physics_frames(2)
	Input.action_release("jump")
	await physics_frames(TICKS * 2)
	check(absf(player.global_position.y - 1.4) < 0.1, "on the crate at %.2f" % player.global_position.y)
	player.place(Transform3D(Basis.IDENTITY, Vector3(20, 0.05, 0)))
	await physics_frames(20)
	Input.action_press("jump")
	await physics_frames(2)
	Input.action_release("jump")
	await physics_frames(TICKS * 2)
	check(player.global_position.y < 0.2, "climbed a 6 m wall")


func test_car_floats_then_sinks_and_its_engine_dies() -> void:
	_harbour()
	var car := Car.create(&"saloon")
	car.position = Vector3(0, 1.5, 20)
	add_child(car)
	await physics_frames(TICKS * 2)
	check(car.global_position.y > -1.6, "sank at once, to %.1f" % car.global_position.y)
	await physics_frames(TICKS * 16)
	check(car.flooded > 2.0 and not car.is_running(), "still running after %.1f s in the water" % car.flooded)
	check(car.global_position.y < -5.5, "still floating at %.1f" % car.global_position.y)
	check(not car.wrecked, "it blew up under water")


func test_constable_stops_at_the_edge() -> void:
	_harbour()
	var player := Player.new()
	player.position = Vector3(0, 0, 5)
	add_child(player)
	var officer := Constable.new()
	officer.heat = Heat.new()
	officer.add_child(officer.heat)
	officer.suspect = player
	officer.position = Vector3(0, 2.7, -22)
	add_child(officer)
	officer.heat.level = 1
	officer.heat.last_seen = player.position
	await physics_frames(TICKS * 6)
	check(officer.global_position.y > 2.0, "walked into the sea, at %s" % officer.global_position)
	check(officer.global_position.z > -14.0, "did not come to the edge, at %s" % officer.global_position)
