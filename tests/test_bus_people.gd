extends BusCase
## The bus stops for whoever stands in its way, and goes slowly past those who only stand at the edge of it.

const HERS := 0.35  # half of what Ines takes up


func test_it_hurts_nobody() -> void:
	save = "user://bus_people_test.save"
	await _start(1, 11.0)
	var clear := _line.stops[1].halt + 45.0
	for off: float in [0.0, 1.0, 1.55, -1.55]:
		var pose := _line.pose(clear)
		_world.load_around(pose.origin)
		var bus := await _put(clear - 38.0)
		_world.game.player.place(Transform3D(pose.basis, pose * Vector3(off, 0.1, 0)))
		var hit := [0.0]
		var hurt := func(info: DamageInfo) -> void: hit[0] = info.amount
		_world.game.player.health.hurt.connect(hurt)
		var fast := 0.0
		var stood := 0
		var at_edge := absf(off) > 1.5
		var past := false
		for i in 200:
			await physics_frames(12)
			fast = maxf(fast, bus.car.speed)
			stood = stood + 1 if absf(bus.car.speed) < 0.1 and fast > 3.0 else 0
			past = (bus.car.global_transform.affine_inverse() * _world.game.player.global_position).z > BusLine.NOSE + 1.0
			if stood > 10 or past or hit[0] > 0.0:
				break
		var local := bus.car.global_transform.affine_inverse() * _world.game.player.global_position
		print("     %.2f m off its middle: up to %.1f m/s, stands with its nose %.1f m before her, hurt %.0f" % [off, fast, -local.z - BusLine.NOSE, hit[0]])
		check(fast > 3.0, "%.2f m off: it never got going" % off)
		check(hit[0] == 0.0 and (past if at_edge else stood > 10 and -local.z > BusLine.NOSE + HERS), "%.2f m off its middle: hurt %.0f, she is at %s from it" % [off, hit[0], local.snappedf(0.1)])
		if at_edge and past:
			var on := 0.0
			for i in 60:
				await physics_frames(12)
				on = maxf(on, bus.car.speed)
			check(on > 4.0, "%.2f m off: it goes on at %.1f m/s for good" % [off, on])
		_world.game.player.health.hurt.disconnect(hurt)
		_world.game.player.health.revive()
	await _end()
