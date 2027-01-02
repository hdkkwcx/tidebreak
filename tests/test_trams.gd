extends TramCase
## The trams of Skelmar: their lines, their hours, what they stop for, and a ride from one stop to the next.

static var _plans: Dictionary[StringName, PackedVector2Array] = {}  # of the tram and of each kind of vehicle, as seen from above


func _init() -> void:
	save = "user://trams_test.save"


func test_the_lines_are_whole_and_keep_to_the_roads() -> void:
	var map := _plan()
	var trams := map.trams
	check(trams.lines.size() == 2 and trams.lines[1].stops.size() >= 18 and trams.lines[2].stops.size() >= 12, "lines or stops are missing")
	for number: int in trams.lines:
		var line := trams.lines[number]
		var points := line.track.points
		check(points[0].distance_to(points[-1]) < 0.05, "line %d does not close" % number)
		for i in range(1, points.size()):
			var step := points[i].distance_to(points[i - 1])
			check(step < 40.0, "line %d has a gap of %.1f m at %s" % [number, step, points[i]])
			var near := map.graph.nearest_road(points[i])
			var wide: float = map.info[near.road].half_width
			check(near.distance < wide + 6.0, "line %d leaves the road by %.1f m at %s" % [number, near.distance - wide, points[i]])
			if i > 1:
				var bend := (points[i] - points[i - 1]).normalized().angle_to((points[i - 1] - points[i - 2]).normalized())
				check(bend < 0.2, "line %d has a kink of %.2f at %s" % [number, bend, points[i]])
		for i in line.halts.size():
			var gap := fposmod(line.halts[(i + 1) % line.halts.size()] - line.halts[i], line.track.length)
			check(gap > 150.0 and gap < 450.0, "line %d: %.0f m from %s to the next stop" % [number, gap, line.stops[i].name])
	for track in trams.yard:
		check(track.length > 100.0 and minf(trams._home.middle().distance_to(track.points[0]), trams._home.middle().distance_to(track.points[-1])) < 60.0, "the depot is not joined to the lines")


## Cars come to rest with their middle a metre or two over the line. Even so a tram that turns must get past them.
func test_a_turning_tram_clears_the_cars_that_wait() -> void:
	var map := _plan()
	for number in map.trams.lines:
		var line := map.trams.lines[number]
		for gate in line.gates:
			var far := fposmod(gate.leave - gate.enter, line.track.length)
			if line.track.pose(gate.enter).basis.z.dot(line.track.pose(gate.enter + far).basis.z) > 0.9:
				continue
			for road in map.graph.links[gate.junction]:
				var facts := map.graph.roads[road]
				for lane in facts.lanes:
					var forward := facts.b == gate.junction
					if road == gate.road and TramLines.in_its_lane(line, gate, map.graph.lane_transform(road, forward, lane, facts.length - TrafficDriver.INSET - 2.5).origin):
						continue
					var back: float = map.trams.setbacks.get(Vector3i(road, int(forward), lane), 0.0)
					check(back < facts.length * 0.5, "cars on road %d wait %.1f m back, and it is only %.0f m long" % [road, back, facts.length])
					var car := _outline(map.graph.lane_transform(road, forward, lane, facts.length - TrafficDriver.INSET - 2.5 - back + 1.7), 0.9, 2.25)
					for i in int(far + 12.0):
						if not Geometry2D.intersect_polygons(car, _outline(line.track.pose(gate.enter + i), 1.12, TramLines.NOSE)).is_empty():
							check(false, "line %d would touch a car waiting on road %d, lane %d" % [number, road, lane])
							break


func test_every_stop_can_be_reached_on_foot() -> void:
	var map := _plan()
	for stop in map.trams.stops:
		for ahead: float in [-stop.half * 0.7, 0.0, stop.half * 0.7]:
			var edge := stop.spot(ahead, TramLines.EDGE + 0.3)
			var behind := stop.spot(ahead, stop.leg.kerb - stop.leg.lane + stop.leg.pavement * 0.5)
			check(edge.y - behind.y < 0.35, "%s: a step of %.2f m from the pavement" % [stop.name, edge.y - behind.y])
			check(not map.is_built(edge.x, edge.z) and not map.is_built(behind.x, behind.z), "%s stands in a building" % stop.name)
		for number: int in stop.lines:
			var line := map.trams.lines[number]
			var tram := line.track.pose(line.halts[line.stops.find(stop)])
			for door: float in [-TramLines.DOOR, TramLines.DOOR]:
				var step := (tram * Vector3(TramLines.HALF_WIDE, TramModel.FLOOR, door)).y - stop.spot(float(stop.berths[number]) - door, TramLines.EDGE + 0.05).y
				check(step > -0.05 and step < 0.2, "%s: a step of %.2f m into the tram" % [stop.name, step])
		for car in map.parking:
			check(absf((stop.at.affine_inverse() * car.origin).x - 1.0) > 2.6 or absf((stop.at.affine_inverse() * car.origin).z) > stop.half + 2.0, "a car is parked at %s" % stop.name)


func test_the_hour_decides_how_many_run() -> void:
	for number: int in [1, 2]:
		check(TramLines.service(number, 3.0) == 0 and TramLines.service(number, 1.4) > 0 and TramLines.service(number, 5.1) > 0, "line %d: night hours" % number)
		check(TramLines.service(number, 8.0) > TramLines.service(number, 13.0) - 1 and TramLines.service(number, 8.0) > TramLines.service(number, 23.0), "line %d: rush hours" % number)
	var world := await _start(5, 8.0)
	await physics_frames(130)
	var trams := world.trams
	var rush := trams.runs.size()
	check(rush == TramLines.service(1, 8.0) + TramLines.service(2, 8.0), "%d trams at eight" % rush)
	check(trams.real.size() <= TramService.MOST_REAL and trams.real.size() < rush, "%d of %d are real" % [trams.real.size(), rush])
	world.day.hour = 3.0
	world.game.player.place(Transform3D(Basis.IDENTITY, _stop(28).spot(-13.0, 3.0) + Vector3.UP * 0.05))
	await physics_frames(360)
	check(trams.runs.size() == 0 and trams.real.size() == 0, "%d trams run at three in the morning" % trams.runs.size())
	await _end()


func test_a_tram_calls_at_a_stop() -> void:
	await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [60.0, 70.0, 50.0, 40.0, 30.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var fastest := 0.0
		var hardest := 0.0
		var before := tram.speed
		var ticks := 0
		while tram.state == Tram.State.ROLL and ticks < 120 * 40:
			await physics_frames(1)
			ticks += 1
			fastest = maxf(fastest, tram.speed)
			if before > 0.15:
				hardest = maxf(hardest, (before - tram.speed) * 120.0)
			before = tram.speed
		var stop := _stop(6)
		var off := (stop.at.affine_inverse() * tram.global_position).z + float(stop.berths[tram.line.number])
		check(tram.state == Tram.State.OPENING and absf(off) < 0.3, "it is in state %d, %.2f m off its place" % [tram.state, off])
		check(fastest <= TramLines.FASTEST + 0.01 and hardest < 3.0, "up to %.1f m/s, braking with %.1f m/s2" % [fastest, hardest])
		await physics_frames(ceili(Tram.DOORS * 120.0) + 5)
		check(tram.state == Tram.State.OPEN and tram._doors[0].disabled, "the doors are shut")
		await physics_frames(120 * 18)
		check(tram.state == Tram.State.ROLL and not tram._doors[0].disabled, "it did not leave")
	await _end()


func test_it_waits_for_a_car_and_for_her() -> void:
	var world := await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [70.0, 75.0, 60.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var ahead := tram.line.track.pose(tram.along + 40.0)
		var car := Car.new()
		car.handbrake = true
		world.add_child(car)
		car.global_transform = ahead.translated(Vector3.UP * 0.5)
		car.reset_physics_interpolation()
		await physics_frames(120 * 14)
		var rest := (ahead.affine_inverse() * tram.global_position).z
		check(tram.speed == 0.0 and tram.state == Tram.State.ROLL and rest > TramLines.NOSE + 1.5, "it came within %.1f m of the car's middle" % rest)
		check((ahead.origin - car.global_position).length() < 1.2, "it pushed the car")
		car.queue_free()
		await physics_frames(3)
		var player := world.game.player
		var spot := tram.line.track.pose(tram.along + TramLines.NOSE + 5.0)
		player.place(Transform3D(Basis.IDENTITY, spot.origin + Vector3.UP * 0.1))
		var health := player.health.current
		var bell := tram._bell
		await physics_frames(120 * 12)
		check(tram.speed == 0.0 and (spot.origin - player.global_position).length() < 0.5, "it ran into her")
		check(player.health.current == health and tram.blocked_by == player, "she is hurt, or it does not see her")
		check(tram._bell != bell, "it does not ring")
		player.place(Transform3D(Basis.IDENTITY, _stop(6).spot(-13.0, 3.0) + Vector3.UP * 0.05))
		await physics_frames(120 * 4)
		check(tram.speed > 1.0 or tram.state != Tram.State.ROLL, "it does not go on")
	await _end()


## A van on its round is none of the ordinary traffic, which is taken away where nobody looks. It stood nose to nose with a tram until it
## gave up its round.
func test_a_van_backs_up_for_a_tram() -> void:
	var world := await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [70.0, 75.0, 60.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var graph := world.game.graph
		var at := tram.line.track.pose(tram.along + 40.0)
		var near := graph.nearest_road(at.origin)
		var road := graph.roads[near.road]
		var from_a := graph.lane_transform(near.road, true, 0, near.along).basis.z.dot(at.basis.z) < 0.0  # towards the tram
		var along: float = near.along if from_a else road.length - near.along
		var van := Car.create(&"box_van")
		van.transform = Transform3D(at.basis.rotated(Vector3.UP, PI), at.origin + Vector3.UP * 0.4)
		world.add_child(van)
		Occupant.seat(van, CharacterModel.create(CharacterModel.random_look(world.game.population.rng, &"courier")))
		var driver := TrafficDriver.new()
		driver.graph = graph
		van.add_child(driver)
		driver.start(near.road, from_a, 0, along)
		van.linear_velocity = Vector3.ZERO
		van.handbrake = true
		driver.set_physics_process(false)  # it stands there when the tram comes
		await physics_frames(120 * 14)
		check(tram.speed == 0.0 and tram.blocked_by == van, "the tram does not stand before the van")
		driver.set_physics_process(true)
		var from := tram.along
		var free := INF
		for tick in 60 * 10:
			await physics_frames(12)
			var gone := fposmod(tram.along - from, tram.line.track.length)
			if gone > 25.0 and gone < 400.0:
				free = tick * 0.1
				break
		print("     the tram is past it after %.0f s" % free)
		check(free < 45.0 and is_instance_valid(van), "van and tram stand against each other")
	await _end()


## A car that waits at the stop line can only go once the junction is free, so a tram behind it must not hold the junction.
func test_it_leaves_the_junction_to_a_car_in_front() -> void:
	var world := await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [-12.0, -16.0, -20.0, -25.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var gate := tram.line.gates[tram._gate]
		var car := _block(tram.line.track.pose(gate.halt - 3.0))
		var stood := 0
		var kept := 0
		for i in 45 * 10:  # long enough for the light to turn green
			await physics_frames(12)
			if tram.speed == 0.0 and tram.state == Tram.State.ROLL and tram.blocked_by == car:
				stood += 1
				kept += int(tram._granted or tram._pass._booked >= 0)
		check(stood > 50, "it never stood behind the car")
		check(kept == 0, "it kept the junction for %.1f s of the %.1f s it stood there" % [kept * 0.1, stood * 0.1])
		car.queue_free()
		var from := tram.along
		await physics_frames(120 * 60)
		check(fposmod(tram.along - from, tram.line.track.length) > 15.0, "it does not go on when the car has gone")
	await _end()


## Trams stop further back than cars do. One that had come a little past its own place still held the junction, and the van at the line in
## front of it waited for the tram for ever. The light is green all the time: that is when it would take the junction, at once.
func test_it_leaves_the_junction_when_a_little_too_far() -> void:
	var world := await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [-12.0, -16.0, -20.0, -25.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var usual := world.trams.signals
		world.trams.signals = AlwaysGreen.new()
		world.trams.held = true  # no other one of the timetable comes up on the same rails
		var line := tram.line
		var gate := line.gates[tram._gate]
		for short: float in [4.0, 1.5]:  # metres from its nose to the junction: a van at the line, and a scooter a little over it
			check(gate.enter - short > gate.halt, "it is not past its own place to stop")
			var car := _waiting(line.track.pose(gate.enter - short + 1.6 + 2.2), world.trams.first_road + gate.road)
			await physics_frames(3)
			tram.start(line, gate.enter - short - Tram.NOSE)
			tram.speed = 0.0
			await physics_frames(60)
			var stood := 0
			var kept := 0
			var else_by := ""
			for i in 60:
				await physics_frames(12)
				if tram.speed == 0.0 and tram.blocked_by == car:
					stood += 1
					kept += int(tram._granted or tram._pass._booked >= 0)
				else:
					else_by = "at %.1f m/s, %.1f m clear, held up by %s, the car %.1f m from its nose" % [tram.speed, tram.clear, tram.blocked_by, car.global_position.distance_to(tram.global_position) - Tram.NOSE]
			check(stood == 60, "%.1f m before it, it stood behind the car for only %.1f of 6 s: %s" % [short, stood * 0.1, else_by])
			check(kept == 0, "%.1f m before it, it kept the junction for %.1f s of the %.1f s it stood there" % [short, kept * 0.1, stood * 0.1])
			car.queue_free()
			var from := tram.along
			var gone := 0.0
			for i in 60 * 10:
				await physics_frames(12)
				gone = fposmod(tram.along - from, line.track.length)
				if gone > 15.0 and gone < 400.0:
					break
			check(gone > 15.0 and gone < 400.0, "%.1f m before it, it does not go on when the car has gone" % short)
		world.trams.signals = usual
	await _end()


class AlwaysGreen extends TrafficSignals:
	func may_go(_junction: int, _heading: Vector3, _road := -1) -> bool:
		return true


## A car with a driver who waits at the end of a road and has not been let go.
func _waiting(at: Transform3D, road: int) -> Car:
	var car := Car.new()
	car.handbrake = true
	car.transform = at.translated(Vector3.UP * 0.1)
	_world.add_child(car)
	var driver := TrafficDriver.new()
	driver.graph = _world.game.graph
	car.add_child(driver)
	driver.start(road, true, 0, 20.0)
	driver.set_physics_process(false)
	car.freeze = true  # stands there whatever happens, also on a slope
	car.reset_physics_interpolation()
	return car


## Held up with its nose inside the junction, it must keep it, or cars would be let into its side.
func test_it_keeps_the_junction_it_stands_in() -> void:
	var world := await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [-12.0, -16.0, -20.0, -25.0])
	check(tram != null, "no tram could be sent")
	if tram:
		world.trams.held = true  # as above
		var line := tram.line
		var gate := line.gates[tram._gate]
		tram.start(line, gate.enter - Tram.NOSE + 1.0)
		tram.speed = 0.0
		var car := _block(line.track.pose(gate.enter + 1.0 + 1.6 + 2.2))
		var stood := 0
		var kept := 0
		for i in 20 * 10:
			await physics_frames(12)
			if i >= 10 and tram.speed == 0.0 and tram.blocked_by == car:
				stood += 1
				kept += int(tram._pass._booked >= 0)
		check(stood > 150 and kept == stood, "it held the junction for %.1f s of the %.1f s it stood in it" % [kept * 0.1, stood * 0.1])
	await _end()


## The refuse lorry was put on the street inside a tram, and neither could move.
func test_no_round_begins_inside_a_tram() -> void:
	var world := await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [70.0, 75.0, 60.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var line := tram.line
		var ways: Array[Callable] = [world.game.rescue._is_hidden, world.game.delivery._is_hidden.bind(null)]
		var tried := 0
		for back in range(80, 400, 20):
			var at := fposmod(line.halts[line.stops.find(_stop(6))] - back, line.track.length)
			var place := line.track.place(at)
			tram.start(line, fposmod(at + 200.0, line.track.length))
			if not ways.all(func(way: Callable) -> bool: return way.call(place)):
				continue
			tried += 1
			for off: float in [0.0, 16.0]:  # inside it, and close behind
				tram.start(line, fposmod(at + off, line.track.length))
				for way in ways:
					check(not way.call(place), "a car may appear %.0f m from the middle of a tram (%s)" % [off, way.get_object().get_script().resource_path.get_file()])
		check(tried >= 2, "only %d places could be tried" % tried)
	await _end()


## In a bend the middle of the tram comes further in than its nose. Whatever stands there has to be seen in time.
func test_it_brakes_for_what_its_side_would_touch() -> void:
	var bend := _inside_bend(_plan().trams.lines[2])
	var near := _nearest_stop(bend[1])
	var world := await _start(near, 11.0)
	await _empty_streets()
	var tram := _send(near, [40.0, 60.0, 80.0, 100.0, 150.0])
	check(tram != null, "no tram could be sent")
	if tram:
		tram.start(world.trams.lines.lines[2], bend[0] - 45.0)
		var post := _block(Transform3D(Basis.IDENTITY, bend[1]), Vector3(0.2, 2.0, 0.2))
		var hardest := 0.0
		var before := tram.speed
		for i in 120 * 90:
			await physics_frames(1)
			hardest = maxf(hardest, (before - tram.speed) * 120.0)
			before = tram.speed
			if tram.speed == 0.0 and tram.blocked_by == post:
				break
		check(tram.speed == 0.0 and tram.blocked_by == post, "it did not stop for the post")
		check(hardest < Tram.HARD + 0.5, "it braked with %.1f m/s2" % hardest)
		var side := tram.global_transform.affine_inverse() * post.global_position
		check(absf(side.x) > 1.2 or absf(side.z) > Tram.NOSE, "the post is inside the tram, at %s" % side)
	await _end()


## People on a crossing walk on until they touch the side of a tram that stands there. It has to leave them behind, but nobody in front.
func test_it_leaves_those_who_stand_at_its_side() -> void:
	var bend := _inside_bend(_plan().trams.lines[2])
	var world := await _start(_nearest_stop(bend[1]), 11.0)
	await _empty_streets()
	var tram := _send(_nearest_stop(bend[1]), [40.0, 60.0, 80.0, 100.0, 150.0])
	check(tram != null, "no tram could be sent")
	if tram:
		for place: Vector3 in [Vector3(1.3, 0.05, 2.0), Vector3(0.6, 0.05, -Tram.NOSE - 1.0)]:
			tram.start(world.trams.lines.lines[2], bend[0] - 1.0)
			tram.speed = 0.0
			var person := Pedestrian.new()
			world.add_child(person)
			person.disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
			person.process_mode = Node.PROCESS_MODE_DISABLED  # stands there whatever happens
			person.global_position = tram.global_transform * place
			await physics_frames(5)
			var from := tram.along
			await physics_frames(120 * 7)
			var gone := tram.along - from
			check(gone < 0.05 if place.z < 0.0 else gone > 3.0, "it went %.1f m with somebody at %s" % [gone, place])
			person.queue_free()
			await physics_frames(3)
	await _end()


func _nearest_stop(at: Vector3) -> int:
	var stops := _plan().trams.stops
	return range(stops.size()).reduce(func(a: int, b: int) -> int: return a if stops[a].at.origin.distance_to(at) <= stops[b].at.origin.distance_to(at) else b)


## Something solid on the track that the tram takes for a car.
func _block(at: Transform3D, size := Vector3(1.8, 1.4, 4.4)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 0b100
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	body.add_child(shape)
	_world.add_child(body)
	body.global_transform = at.translated(Vector3.UP * 1.0)
	return body


## The bend in which most room opens beside the nose: metres along the line, and a place there that only the flank would touch.
func _inside_bend(line: TramLines.Line) -> Array:
	var track := line.track
	var best := []
	var widest := 1.3  # metres between the middle of the nose and the place, as it goes by
	for at in range(60, int(track.length) - 60):
		var pose := track.pose(at)
		if pose.basis.z.angle_to(track.pose(at - 5.0).basis.z) < 0.15:
			continue
		for side: float in [-1.0, 1.0]:
			var p := pose * Vector3(side * 1.0, 0, 0)
			var room := INF
			for k in 60:
				var q := track.pose(at - 12.0 + k * 0.4).affine_inverse() * p
				if absf(q.z + Tram.NOSE) < 0.6:
					room = minf(room, absf(q.x))
			if room > widest and room < INF:
				widest = room
				best = [float(at), p]
	return best


func test_she_rides_to_the_next_stop() -> void:
	var world := await _start(5, 11.0)
	var player := world.game.player
	await _empty_streets()
	var tram := _send(5, [30.0, 35.0, 40.0, 25.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var ticks := 0
		while tram.state != Tram.State.OPEN and ticks < 120 * 40:
			await physics_frames(1)
			ticks += 1
		var goal := func(out: float) -> void:
			var to := tram.global_transform * Vector3(out, 0, TramLines.DOOR) - player.global_position
			player.rig.yaw = atan2(-to.x, -to.z)
		player.place(Transform3D(Basis.IDENTITY, tram.global_transform * Vector3(2.4, 0.4, TramLines.DOOR)))
		await physics_frames(20)
		var money := world.game.profile.money
		Input.action_press("move_forward")
		ticks = 0
		while (tram.global_transform.affine_inverse() * player.global_position).x > 0.0 and ticks < 120 * 8:
			goal.call(-0.4)
			await physics_frames(1)
			ticks += 1
		Input.action_release("move_forward")
		check(world.trams.rider == tram and player.aboard == tram, "she is not aboard")
		while tram.state != Tram.State.ROLL and ticks < 120 * 40:
			await physics_frames(1)
			ticks += 1
		await physics_frames(60)
		check(world.game.profile.money == money - TramService.FARE, "the fare was %d" % (money - world.game.profile.money))
		var place := tram.global_transform.affine_inverse() * player.global_position
		var slid := 0.0
		var from := player.global_position
		var target := tram.stop_at
		ticks = 0
		while tram.state == Tram.State.ROLL and ticks < 120 * 120:
			await physics_frames(1)
			ticks += 1
			slid = maxf(slid, (tram.global_transform.affine_inverse() * player.global_position).distance_to(place))
		check(slid < 0.12, "she slid %.2f m" % slid)
		check(tram.stop_at == target and player.global_position.distance_to(from) > 120.0, "it did not reach the next stop")
		while tram.state != Tram.State.OPEN and ticks < 120 * 130:
			await physics_frames(1)
			ticks += 1
		Input.action_press("move_forward")
		ticks = 0
		while player.aboard and ticks < 120 * 10:
			goal.call(4.0)
			await physics_frames(1)
			ticks += 1
		await physics_frames(30)
		Input.action_release("move_forward")
		await physics_frames(60)
		var stop: TramLines.Stop = tram.line.stops[target]
		check(player.aboard == null and (stop.at.affine_inverse() * player.global_position).x > TramLines.EDGE, "she did not get off")
		check(player.health.current == player.health.maximum and player.is_on_floor(), "the ride did her no good")
	await _end()


func test_the_depot_can_be_walked_into() -> void:
	var world := await _start(5, 23.0)
	var home: WorldMap.Site = world.trams.lines._home
	var player := world.game.player
	for gate: float in [20.3, 0.5 * (TramDepot.TRACKS[1] + 1.1)]:  # the workshop's, and the hall's second
		var from := home.front * Vector3(gate, 0.3, 19.0)
		world.load_around(from)
		player.place(Transform3D(Basis.IDENTITY, from))
		await physics_frames(60)
		var way := home.front.basis.z
		player.rig.yaw = atan2(-way.x, -way.z)
		Input.action_press("move_forward")
		await physics_frames(120 * 5)
		Input.action_release("move_forward")
		var p := home.front.affine_inverse() * player.global_position
		check(p.z > TramDepot.FRONT + 3.0 and absf(p.y) < 0.4, "she got as far as %s" % p)
		check(world.atlas.interior_at(player.global_position) == TramDepot.HALL, "the hall does not know her")
	await physics_frames(120 * 5)
	check(world.trams._asleep.size() >= 2, "%d trams sleep in the depot at eleven" % world.trams._asleep.size())
	await _end()


## The body of a car or tram as seen from above.
static func _outline(at: Transform3D, wide: float, long: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-wide, -long), Vector2(wide, -long), Vector2(wide, long), Vector2(-wide, long)]:
		var p := at * Vector3(corner.x, 0, corner.y)
		out.append(Vector2(p.x, p.z))
	return out


func test_no_tram_turns_up_in_the_depot_before_her_eyes() -> void:
	var home := _plan().trams._home
	await _start(0, 3.0)
	var world := _world
	var service := world.trams
	var street := home.front * Vector3(0, 0.3, -9.0)
	world.load_around(street)
	world.game.player.place(Transform3D(home.front.basis.rotated(Vector3.UP, PI), street))
	await physics_frames(70)
	check(service._asleep.size() == 8, "%d trams are there when she has been set down" % service._asleep.size())
	var camera := Camera3D.new()
	world.add_child(camera)
	camera.global_position = street + Vector3.UP * 1.5
	camera.look_at(home.front * Vector3(0, 1.5, 40.0))
	camera.make_current()
	while service._asleep.size() > 3:
		service._spare.append(service._asleep.pop_back())
		service._spare[-1].put_away()
	var next := TramDepot.berths(service.lines._home)[3]
	check(service._in_sight(next), "the camera does not look into the hall")
	await physics_frames(300)
	check(service._asleep.size() == 3, "a tram appeared in plain view, %d now" % service._asleep.size())
	camera.rotate_y(PI)
	await physics_frames(400)
	check(service._asleep.size() == 8, "%d trams when she looks away" % service._asleep.size())
	await _end()


func test_the_ways_to_the_depot_are_whole() -> void:
	var plan := _plan().trams
	check(plan.ways_home.size() == 2 and plan.ways_out.size() == 2, "%d ways home, %d out" % [plan.ways_home.size(), plan.ways_out.size()])
	var main := plan.lines[TramLines.HOME_LINE]
	for way in plan.ways_home + plan.ways_out:
		var out := way in plan.ways_out
		var name := "%s %d" % ["out" if out else "home", (plan.ways_out if out else plan.ways_home).find(way)]
		var points := way.track.points
		for i in range(1, points.size() - 1):
			var before := (points[i] - points[i - 1]).slide(Vector3.UP)
			var after := (points[i + 1] - points[i]).slide(Vector3.UP)
			check(rad_to_deg(before.angle_to(after)) < 14.0, "%s bends %.0f degrees at %s" % [name, rad_to_deg(before.angle_to(after)), points[i]])
			check(absf(after.y) < 0.01 and absf(points[i + 1].y - points[i].y) < 0.15 * maxf(after.length(), 0.3) + 0.02, "%s jumps %.2f m at %s" % [name, points[i + 1].y - points[i].y, points[i]])
		check(way.gates.size() == 3, "%s has %d junctions" % [name, way.gates.size()])
		check(way.berth > 60.0 and way.pace[way.track.marks.bsearch(way.berth)] <= TramLines.YARD_PACE + 0.01 or out and way.berth > 10.0, "%s: its place in the hall is at %.0f m" % [name, way.berth])
		# On the stretch they share a tram can change over without a jerk.
		var from := way.joins + TramLines.NOSE + 1.0 if out else 8.0
		for k in 8:
			var at := from + k * 2.0
			var off := way.track.pose(at).origin.distance_to(main.track.pose(at + way.offset).origin)
			check(off < 0.03, "%s lies %.2f m beside the line %.0f m along" % [name, off, at])


## The hour asks for more trams, then for fewer, and she stands in the street before the depot.
func test_trams_set_out_and_come_home() -> void:
	var home := _plan().trams._home
	await _start(0, 12.0)
	var world := _world
	var service := world.trams
	_empty_streets()
	var street := home.front * Vector3(-24.0, 0.3, -3.0)
	world.load_around(street)
	world.game.player.place(Transform3D(home.front.basis.rotated(Vector3.UP, PI), street))
	await physics_frames(70)
	var line := service.lines.lines[TramLines.HOME_LINE]
	var asleep := service._asleep.size()
	check(asleep >= 2, "%d trams sleep there" % asleep)
	for run: TramService.Run in service.runs.duplicate():  # one of line 1 is missing
		if run.line == line:
			service._drop(run)
			break
	await physics_frames(130)
	var out: TramService.Run
	for run in service.runs:
		if run.bound > 0:
			out = run
	check(out != null and out.tram and out.tram.line in service.lines.ways_out, "none sets out")
	if out == null:
		await _end()
		return
	var tram := out.tram
	check(service._asleep.size() == asleep - 1, "%d are left of %d" % [service._asleep.size(), asleep])
	var steady := [0.0]
	var was := [tram.global_position]
	var joined := false
	for i in 120 * 150:
		await physics_frames(1)
		steady[0] = maxf(steady[0], tram.global_position.distance_to(was[0]))
		was[0] = tram.global_position
		if tram.line == line:
			joined = true
			break
	check(joined and out.bound == 0 and out in service.runs, "it never came on to the line: %.0f m of %.0f, held by %s" % [tram.along, tram.line.joins, tram.blocked_by])
	check(steady[0] < TramLines.FASTEST / 120.0 * 1.3, "it jumped %.2f m in a tick" % steady[0])

	# One too many, on its way to the last stop before the depot.
	var way := service.lines.ways_home[0]
	for i in range(service.real.size() - 1, -1, -1):
		service._retire(i)
	var next: TramService.Run
	for run in service.runs:
		if run.line == line:
			next = run
	next.along = fposmod(way.offset - 60.0, line.track.length)
	next.seconds = line.seconds_at(next.along)
	service._fresh = 3
	service._make_real(next)
	tram = next.tram
	check(service._call_home(line, [next]), "it is not called home")
	was[0] = tram.global_position
	steady[0] = 0.0
	var called := false
	var there := false
	for i in 120 * 260:
		await physics_frames(1)
		steady[0] = maxf(steady[0], tram.global_position.distance_to(was[0]))
		was[0] = tram.global_position
		called = called or tram.state == Tram.State.OPEN and tram.destination == "DEPOT"
		if tram in service._asleep:
			there = true
			break
	check(called, "it did not stop to let everybody out")
	check(there and not next in service.runs, "it never came home: at %.0f m, held by %s" % [tram.along, tram.blocked_by])
	check(steady[0] < TramLines.FASTEST / 120.0 * 1.3, "it jumped %.2f m in a tick" % steady[0])
	var p := home.front.affine_inverse() * tram.global_position
	check(absf(p.z - TramDepot.FRONT_BERTH) < 0.6 and p.z - TramLines.NOSE > TramDepot.FRONT - 0.6, "it stands at %s" % p)
	check(service._seats.all(func(seat: TramService.Seat) -> bool: return seat.tram != tram), "somebody sleeps in it")
	await _end()


## Whether a tram and a car touch, seen from above and by the shapes they collide with: a scooter is narrow, a lorry wide and long.
func _touch(tram: Tram, car: Car) -> bool:
	if not _plans.has(&"tram"):
		_plans[&"tram"] = _seen_from_above(tram.model.hulls)
	if not _plans.has(car.spec.id):
		var hulls: Array[PackedVector3Array] = []
		for child in car.get_children():
			if child is CollisionShape3D and child.shape is ConvexPolygonShape3D:
				hulls.append(child.transform * (child.shape as ConvexPolygonShape3D).points)
		_plans[car.spec.id] = _seen_from_above(hulls)
	return not Geometry2D.intersect_polygons(_laid(_plans[&"tram"], tram.global_transform), _laid(_plans[car.spec.id], car.global_transform)).is_empty()


func _seen_from_above(hulls: Array[PackedVector3Array]) -> PackedVector2Array:
	var points := PackedVector2Array()
	for hull in hulls:
		for p in hull:
			points.append(Vector2(p.x, p.z))
	return Geometry2D.convex_hull(points)


func _laid(plan: PackedVector2Array, at: Transform3D) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in plan:
		var q := at * Vector3(p.x, 0, p.y)
		out.append(Vector2(q.x, q.z))
	return out


## The measure of the test below: a scooter may pass where a lorry would scrape along.
func test_each_vehicle_is_as_wide_as_it_is() -> void:
	var tram := Tram.new()
	add_child(tram)
	for row: Array in [[&"scooter", 1.7, 1.4], [&"saloon", 2.25, 2.0], [&"lorry", 2.5, 2.25], [&"city_bus", 2.6, 2.3]]:
		var car := Car.create(row[0])
		car.freeze = true
		add_child(car)
		car.global_position = Vector3(row[1], 0, 3)
		check(not _touch(tram, car), "a %s %.2f m beside the tram's middle is said to touch it" % [row[0], row[1]])
		car.global_position = Vector3(row[2], 0, 3)
		check(_touch(tram, car), "a %s %.2f m beside the tram's middle is said not to touch it" % [row[0], row[2]])
		var ends := 7.0 + car.body_size.z * 0.5
		car.global_position = Vector3(0, 0, ends + 0.2)
		check(not _touch(tram, car), "a %s behind the tram is said to touch it" % row[0])
		car.global_position = Vector3(0, 0, ends - 0.3)
		check(_touch(tram, car), "a %s with its nose in the tram is not seen" % row[0])
		car.queue_free()
	tram.queue_free()
	await get_tree().process_frame


func test_trams_and_cars_never_share_a_place() -> void:
	var world := await _start(6, 8.0)
	var trams := world.trams
	var touched := {}
	var moved := {}
	var met := 0
	for i in 1000:  # a hundred seconds
		await physics_frames(12)
		for tram in trams.real:
			moved[tram] = maxf(moved.get(tram, 0.0), tram.speed)
			var body := _outline(tram.global_transform, 1.12, TramLines.NOSE - 0.15)
			for car in world.game.population.cars:
				if not is_instance_valid(car) or car.global_position.distance_to(tram.global_position) > 14.0 or absf(car.global_position.y - tram.global_position.y) > 3.0:
					continue
				if car.global_position.distance_to(tram.global_position) < 12.0:
					met += 1
				if _touch(tram, car):
					touched[[tram, car]] = "%s at %s, tram %.1f m/s, %s %.1f m/s" % [tram.line.number, tram.global_position, tram.speed, car.spec.id, car.linear_velocity.length()]
			for other in trams.real:
				if other != tram and other.global_position.distance_to(tram.global_position) < 15.0:
					check(Geometry2D.intersect_polygons(body, _outline(other.global_transform, 1.12, TramLines.NOSE - 0.15)).is_empty(), "two trams in one place at %s" % tram.global_position)
	check(touched.is_empty(), "tram and car together: %s" % [touched.values()])
	check(moved.size() >= 3 and met > 100, "too little traffic to tell: %d trams, %d meetings" % [moved.size(), met])
	for tram in moved:
		check(moved[tram] > 0.5, "a tram never moved")
	await _end()


func _bystander(at: Vector3) -> Pedestrian:
	var person := Pedestrian.new()
	_world.game.population.add_child(person)
	person.set_physics_process(false)
	person.global_position = at
	return person


## The list of passers-by is tidied only now and then. Whoever was deleted in between must not keep the others from getting on or off.
func test_somebody_deleted_does_not_hold_up_a_stop() -> void:
	await _start(6, 11.0)
	await _empty_streets()
	var tram := _send(6, [60.0, 70.0, 50.0, 40.0, 30.0])
	check(tram != null, "no tram could be sent")
	if tram:
		var town := _world.game.population
		var stop := _stop(6)
		var waits := _bystander(stop.at * Vector3(1.0, 0.0, -float(stop.berths[tram.line.number])))
		for z in 30:  # from the line out to where the pavement is
			if _world.trams.lines.near_stop(waits.global_position):
				break
			waits.global_position = stop.at * Vector3(1.0 + z * 0.2, 0.0, -float(stop.berths[tram.line.number]))
		waits.pose = &"Stand"
		var steps := _bystander(tram.by_door(0, 1.3))
		var aboard := _bystander(tram.global_transform * Vector3(0, 0.9, 1.0))
		var gone := _bystander(stop.at.origin)
		town.people.assign([gone, waits, steps, aboard])
		gone.free()
		tram.stop_at = tram.line.stops.find(stop)
		_world.trams._boarding.clear()
		_world.trams.reached_stop(tram)
		check(_world.trams._boarding.size() == 1, "%d get ready to board" % _world.trams._boarding.size())
		_world.trams._boarding.clear()
		tram.state = Tram.State.OPEN
		tram.held_open = false
		tram.set_meta(&"let_out", true)
		_world.trams._board()
		check(tram.held_open, "the doors would shut on somebody")
		_world.trams.left_stop(tram)
		check(not aboard in town.people and steps in town.people, "whoever is inside is no passenger")
	await _end()
