extends TramCase
## What the rocket truck does to a tram.


func _init() -> void:
	save = "user://tram_ram_test.save"


## The rocket truck knocks a tram off its rails, from the side and head on, and the timetable goes on without it.
func test_the_truck_knocks_a_tram_off_its_rails() -> void:
	await _start(5, 11.0)
	_empty_streets()
	var service := _world.trams
	for from_side: bool in [true, false]:
		for kmh: float in ([40.0] if from_side else [70.0, 200.0]):  # there are houses beside the street
			var tram := _send(5, [60.0, 70.0, 80.0, 90.0, 110.0, 130.0])
			check(tram != null, "no tram came")
			if tram == null:
				continue
			var what := "%s at %.0f km/h" % ["side" if from_side else "head on", kmh]
			var way := tram.global_basis.x if from_side else tram.global_basis.z
			var truck := Car.create(&"rocket_truck")
			truck.transform = Transform3D(Basis.looking_at(way, Vector3.UP), tram.global_position - way * (13.5 if not from_side else 7.5) + Vector3.UP * 0.05)
			_world.add_child(truck)
			truck.engine_on = true
			truck.linear_velocity = way * kmh / 3.6
			truck.throttle = 1.0
			var level := 1.0
			var slow := INF
			var usec := Time.get_ticks_usec()
			var longest := 0
			for tick in 40 if from_side else 120:
				await physics_frames(1)
				longest = maxi(longest, Time.get_ticks_usec() - usec)
				usec = Time.get_ticks_usec()
				level = minf(level, truck.global_basis.y.y)
				slow = minf(slow, truck.linear_velocity.dot(way) * 3.6)
			check(service.wrecks.size() == 1 and (tram.line == null or tram.global_position.distance_to(truck.global_position) > 100.0), what + ": it stayed on its rails")
			if not service.wrecks.is_empty():
				var wreck := service.wrecks[0]
				var moved := wreck.global_position.distance_to(truck.global_position)
				print("     %s: truck never under %.0f km/h, %.0f degrees off level, %.0f%% sound; the tram lies %.0f m from it, longest tick %.0f ms" % [what, slow, rad_to_deg(acos(level)), truck.health / truck.spec.health * 100.0, moved, longest / 1000.0])
				check(slow > kmh * 0.35, what + ": the truck was stopped")
				check(level > 0.93, what + ": the truck fell over")
				check(truck.health > truck.spec.health * 0.85, what + ": the truck was badly hurt")
				check(wreck.global_position.is_finite() and absf(wreck.global_position.y - tram.global_position.y) < 200.0, what + ": it flew off")
				service._clear_away(wreck)
			truck.queue_free()
			await physics_frames(4)
	await physics_frames(400)
	var wanted := TramLines.service(1, 11.0) + TramLines.service(2, 11.0)
	check(service.runs.size() == wanted, "%d trams in the timetable afterwards, not %d" % [service.runs.size(), wanted])
	await _end()


## A car that is no truck stops at a tram as before, and she cannot be thrown off the rails with it.
func test_only_the_truck_can_do_that() -> void:
	await _start(5, 11.0)
	_empty_streets()
	var tram := _send(5, [60.0, 70.0, 80.0, 90.0, 110.0, 130.0])
	var way := tram.global_basis.x
	var lorry := Car.create(&"lorry")
	lorry.transform = Transform3D(Basis.looking_at(way, Vector3.UP), tram.global_position - way * 7.5 + Vector3.UP * 0.05)
	_world.add_child(lorry)
	lorry.linear_velocity = way * 25.0
	await physics_frames(60)
	check(_world.trams.wrecks.is_empty() and tram.line != null, "a lorry knocked it off")
	_world.trams.rider = tram
	check(_world.trams.derail(tram) == null, "it left the rails with her inside")
	_world.trams.rider = null
	await _end()
