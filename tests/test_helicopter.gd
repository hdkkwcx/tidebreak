extends TestCase
## Helicopters: starting, lifting, hanging still, flying, landing, hitting things, and getting in and out.

const TICKS := 120


func _field() -> void:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4000, 2, 4000)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 9.0  # its top at 10 m, clear of the sea
	body.add_child(collider)
	add_child(body)


func _craft(kind: StringName, high := 0.0) -> Helicopter:
	_field()
	var craft := Car.create(kind) as Helicopter
	craft.position = Vector3(0, 10.05 + high, 0)
	add_child(craft)
	if high > 0.0:
		craft.spool = 1.0
		craft.engine_on = true
	return craft


func _height(craft: Aircraft) -> float:
	return craft.global_position.y - 10.0


func test_every_aircraft_is_made_by_its_spec() -> void:
	for kind in AircraftSpec.KINDS:
		var craft := Car.create(kind)
		check(craft is Helicopter, "%s is no helicopter" % kind)
		check(craft.spec.id == kind, "%s has the spec of %s" % [kind, craft.spec.id])
		check(not CarSpec.IDS.has(kind), "%s would turn up in traffic" % kind)
		craft.free()


func test_it_rests_on_its_skids_and_does_not_creep() -> void:
	for kind in AircraftSpec.KINDS:
		var craft := _craft(kind)
		await physics_frames(TICKS * 2)
		var at := craft.global_position
		await physics_frames(TICKS * 2)
		check(craft.grounded_wheels == 4, "%s stands on %d points" % [kind, craft.grounded_wheels])
		check(absf(_height(craft)) < 0.12, "%s rests at %.2f m" % [kind, _height(craft)])
		check(craft.global_position.distance_to(at) < 0.03, "%s crept %.2f m" % [kind, craft.global_position.distance_to(at)])
		check(craft.global_basis.y.y > 0.998, "%s stands crooked" % kind)
		craft.queue_free()


func test_it_needs_its_rotor_before_it_lifts() -> void:
	var craft := _craft(&"dipper")
	await physics_frames(TICKS)
	craft.engine_on = true
	craft.rise = 1.0
	await physics_frames(TICKS)
	check(_height(craft) < 0.2, "in the air after one second, at %.1f m" % _height(craft))
	await physics_frames(TICKS * 7)
	check(_height(craft) > 12.0, "only %.1f m up after eight seconds" % _height(craft))


func test_hands_off_it_hangs_still() -> void:
	for kind in AircraftSpec.KINDS:
		var craft := _craft(kind, 40.0)
		craft.linear_velocity = Vector3(9, -4, -14)
		await physics_frames(TICKS * 9)
		var at := craft.global_position
		await physics_frames(TICKS * 4)
		check(craft.linear_velocity.length() < 1.2, "%s still moves at %.1f m/s" % [kind, craft.linear_velocity.length()])
		check(craft.global_position.distance_to(at) < 3.0, "%s wandered %.1f m" % [kind, craft.global_position.distance_to(at)])
		check(craft.global_basis.y.y > 0.99, "%s hangs crooked" % kind)
		craft.queue_free()


func test_it_reaches_its_speed_and_keeps_its_height() -> void:
	for kind in AircraftSpec.KINDS:
		var craft := _craft(kind, 60.0)
		craft.lean = 1.0
		await physics_frames(TICKS * 4)
		check(craft.global_basis.z.y > 0.1, "%s does not dip its nose" % kind)
		await physics_frames(TICKS * 18)
		var top := craft.flight().top_speed
		check(craft.speed > top * 0.9 and craft.speed < top * 1.08, "%s flies at %.0f m/s of %.0f" % [kind, craft.speed, top])
		check(absf(_height(craft) - 60.0) < 8.0, "%s strayed to %.0f m" % [kind, _height(craft)])
		craft.lean = 0.0
		await physics_frames(TICKS * 20)
		check(absf(craft.speed) < 5.0, "%s still at %.0f m/s" % [kind, craft.speed])
		craft.queue_free()


func test_it_turns_the_way_it_is_told() -> void:
	var craft := _craft(&"dipper", 60.0)
	craft.steer = 1.0
	await physics_frames(TICKS)
	check(craft.rotation.y < -0.8, "a right turn on the spot came to %.2f rad" % craft.rotation.y)
	craft.steer = 0.0
	craft.lean = 1.0
	await physics_frames(TICKS * 10)
	craft.steer = -1.0
	await physics_frames(TICKS * 2)
	check(craft.global_basis.x.y > 0.2, "it does not bank to the left: %.2f" % craft.global_basis.x.y)  # its right side is up
	var flat := Vector3(craft.linear_velocity.x, 0, craft.linear_velocity.z).normalized()
	var nose := Vector3(-craft.global_basis.z.x, 0, -craft.global_basis.z.z).normalized()
	check(flat.dot(nose) > 0.86, "it skids through the bend, %.0f degrees off" % rad_to_deg(flat.angle_to(nose)))


func test_it_slides_sideways() -> void:
	var craft := _craft(&"dipper", 30.0)
	craft.slip = 1.0
	await physics_frames(TICKS * 4)
	check(craft.global_position.x > 12.0, "slid %.1f m to the right" % craft.global_position.x)
	check(absf(craft.rotation.y) < 0.15, "and turned %.2f rad" % craft.rotation.y)


func test_it_lands_softly_and_stays_down() -> void:
	for kind in AircraftSpec.KINDS:
		var craft := _craft(kind, 25.0)
		craft.rise = -1.0
		await physics_frames(TICKS * 12)
		craft.rise = 0.0
		await physics_frames(TICKS * 2)
		check(craft.grounded_wheels == 4, "%s stands on %d points" % [kind, craft.grounded_wheels])
		check(craft.health > craft.spec.health * 0.98, "%s lost %.0f of its health" % [kind, craft.spec.health - craft.health])
		craft.queue_free()


func test_it_does_not_climb_for_ever() -> void:
	var craft := _craft(&"dipper", 480.0)
	craft.rise = 1.0
	await physics_frames(TICKS * 20)
	check(craft.global_position.y < craft.flight().ceiling + 6.0, "it is at %.0f m" % craft.global_position.y)


func test_blades_in_a_wall_cost_health() -> void:
	var craft := _craft(&"dipper", 12.0)
	var wall := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(60, 80, 4)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0, 40, -16)
	add_child(wall)
	craft.lean = 0.25
	await physics_frames(TICKS * 4)
	check(craft.health < craft.spec.health - 20.0, "the blades passed through a wall unhurt")
	check(craft.global_position.z > -12.0, "it is inside the wall")


func test_a_crash_at_speed_is_the_end_of_it() -> void:
	var craft := _craft(&"dipper", 40.0)
	craft.linear_velocity = Vector3(0, -42, -30)
	craft.spool = 0.0
	craft.engine_on = false
	await physics_frames(TICKS * 3)
	check(craft.wrecked, "it survived with %.0f" % craft.health)


func test_without_a_pilot_it_comes_down() -> void:
	var craft := _craft(&"dipper", 60.0)
	craft.engine_on = false
	await physics_frames(TICKS * 14)
	check(_height(craft) < 4.0, "it hangs at %.0f m by itself" % _height(craft))


func test_ines_flies_it_and_leaves_it_on_the_ground() -> void:
	var craft := _craft(&"dipper")
	var player := Player.new()
	player.position = Vector3(-2.2, 10.1, -0.8)
	add_child(player)
	await physics_frames(20)
	check(player.nearest_car() == craft, "she cannot reach the door")
	player.enter_car(craft)
	Input.action_press("fly_rise")
	await physics_frames(TICKS * 8)
	Input.action_release("fly_rise")
	check(_height(craft) > 8.0, "it lifted her %.1f m" % _height(craft))
	var press := InputEventAction.new()
	press.action = "enter_vehicle"
	press.pressed = true
	player._unhandled_input(press)
	check(player.car == craft, "one press threw her out in mid-air")
	Input.action_press("fly_sink")
	await physics_frames(TICKS * 14)
	Input.action_release("fly_sink")
	player._unhandled_input(press)
	await physics_frames(TICKS)
	check(player.car == null, "she is still aboard")
	check(absf(player.global_position.y - 10.0) < 0.3, "she stands at %.1f m" % (player.global_position.y - 10.0))
	check(player.health.current > player.health.maximum - 1.0, "getting out hurt her")


func test_a_long_fall_hurts_and_a_short_one_does_not() -> void:
	_field()
	for drop: Array in [[4.0, 0.0, 1.0], [16.0, 15.0, 80.0], [60.0, 100.0, 9999.0]]:
		var player := Player.new()
		player.position = Vector3(0, 10.0 + drop[0], 0)
		add_child(player)
		await physics_frames(TICKS * 5)
		var lost := player.health.maximum - player.health.current
		check(lost >= drop[1] and lost <= drop[2], "a drop of %.0f m cost %.0f" % [drop[0], lost])
		player.queue_free()
		await physics_frames(2)
