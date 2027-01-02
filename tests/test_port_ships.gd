extends SkelmarCase
## The ships of Tarrowmouth: that they never touch anything on their way in or out, that they move like ships, and what Ines can do aboard.

const WEEK := 7 * 24
const STEP := 1.0 / 40.0  # of an hour: three seconds
const DOCK := Rect2(-1054, 1500, 54, 200)  # the floating dock at the repair quay


## A shape that is convex, seen from above, in the island's metres: [corners].
func _ship_shape(ship: StringName, on: Array) -> PackedVector2Array:
	var size := TarrowCourses.size_of(ship)
	var ahead := Vector2(-sin(on[1]), -cos(on[1]))
	var right := Vector2(-ahead.y, ahead.x)
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(0.0, 0.5), Vector2(0.5, 0.28), Vector2(0.5, -0.40), Vector2(0.38, -0.5), Vector2(-0.38, -0.5), Vector2(-0.5, -0.40), Vector2(-0.5, 0.28)]:
		out.append(on[0] + right * corner.x * size.y + ahead * corner.y * size.x)
	return out


func _box_shape(on: Array, long: float, wide: float) -> PackedVector2Array:
	var ahead := Vector2(-sin(on[1]), -cos(on[1])) * long * 0.5
	var right := Vector2(-ahead.y, ahead.x).normalized() * wide * 0.5
	return [on[0] + ahead + right, on[0] + ahead - right, on[0] - ahead - right, on[0] - ahead + right]


func _rect_shape(area: Rect2) -> PackedVector2Array:
	return [area.position, area.position + Vector2(area.size.x, 0), area.end, area.position + Vector2(0, area.size.y)]


## Metres between two convex shapes along the line that parts them best, negative if they overlap.
static func _gap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := -INF
	for shape: PackedVector2Array in [a, b]:
		for i in shape.size():
			var edge := shape[(i + 1) % shape.size()] - shape[i]
			var n := Vector2(edge.y, -edge.x).normalized()
			var a0 := INF
			var a1 := -INF
			var b0 := INF
			var b1 := -INF
			for p in a:
				a0 = minf(a0, n.dot(p))
				a1 = maxf(a1, n.dot(p))
			for p in b:
				b0 = minf(b0, n.dot(p))
				b1 = maxf(b1, n.dot(p))
			best = maxf(best, maxf(b0 - a1, a0 - b1))
	return best


func _obstacles() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = [_rect_shape(DOCK)]
	for pad in Tarrow.PADS:
		out.append(_rect_shape(pad.grow(Tarrow.FACE)))
	return out


func test_no_ship_or_tug_ever_touches_anything() -> void:
	var land := _obstacles()
	var nearest: Dictionary[StringName, float] = {}
	var meeting := INF
	var tug_least := INF
	var where := ""
	var tug_where := ""
	var before := {}
	var leap := 0.0
	var leap_where := ""
	var hour := 0.0
	while hour < WEEK:
		var day := int(hour / 24.0)
		var now := hour - day * 24.0
		var shapes: Dictionary[StringName, PackedVector2Array] = {}
		for ship in TarrowShips.IDS:
			var state := TarrowTimes.state(ship, day + 7, now)
			if state[0] == &"away":
				continue
			shapes[ship] = _ship_shape(ship, TarrowCourses.at(ship, state[0], state[1]))
			for thing in land:
				var gap := _gap(shapes[ship], thing)
				if gap < nearest.get(ship, INF):
					nearest[ship] = gap
				if gap < 0.3:
					check(false, "%s comes within %.1f m of a quay %s at %.2f on day %d, at %s" % [ship, gap, state, now, day, shapes[ship][0]])
					return
		var names := shapes.keys()
		for i in names.size():
			for k in range(i + 1, names.size()):
				var gap := _gap(shapes[names[i]], shapes[names[k]])
				if gap < meeting:
					meeting = gap
					where = "%s and %s at %.2f on day %d" % [names[i], names[k], now, day]
		var tugs: Array[PackedVector2Array] = []
		for pair: int in [0, 2]:
			var work := TarrowShips.tug_work(pair, day + 7, now)
			for k in 2:
				var on := TarrowCourses.tug_home(pair + k) if work.is_empty() else TarrowCourses.tug_at(work[0], work[1], work[2], k == 1)
				tugs.append(_box_shape(on, 24.0, 9.0))
				var far := (on[0] as Vector2).distance_to(before.get(pair + k, on[0])) / (STEP * 120.0)
				if far > leap:
					leap = far
					leap_where = "tug %d at %.2f on day %d, %s" % [pair + k, now, day, work]
				before[pair + k] = on[0]
		for i in tugs.size():
			for thing: PackedVector2Array in land + shapes.values() + tugs.slice(i + 1):
				var gap := _gap(tugs[i], thing)
				if gap < tug_least:
					tug_least = gap
					tug_where = "tug %d at %.2f on day %d, %s" % [i, now, day, TarrowShips.tug_work(i / 2 * 2, day + 7, now)]
		hour += STEP
	print("ships: nearest to a quay %s, to each other %.0f m (%s), tugs %.1f m (%s)" % [nearest, meeting, where, tug_least, tug_where])
	check(meeting > 60.0, "two ships come within %.0f m: %s" % [meeting, where])
	print("ships: the fastest tug makes %.1f m/s, %s" % [leap, leap_where])
	check(leap < 9.5, "a tug runs at %.1f m/s: %s" % [leap, leap_where])
	check(tug_least > 0.2, "a tug comes within %.1f m: %s" % [tug_least, tug_where])
	check(nearest.size() == TarrowShips.IDS.size() and nearest.values().all(func(gap: float) -> bool: return gap < 1.0), "not all of them come alongside: %s" % nearest)


func test_they_move_like_ships_and_have_water_under_them() -> void:
	var map := SkelmarMap.plan(7)
	for ship in TarrowShips.IDS:
		var hull := TarrowShips.parts(ship).hull
		for doing: StringName in [&"arriving", &"leaving"]:
			var fastest := 0.0
			var jerk := 0.0
			var spin := 0.0
			var deep := INF
			var last: Array = []
			var v := Vector2.INF
			const TICKS := 720
			var tick := TarrowTimes.WAY * 120.0 / TICKS  # seconds
			for i in TICKS + 1:
				var on := TarrowCourses.at(ship, doing, float(i) / TICKS)
				if not last.is_empty():
					var now: Vector2 = (on[0] - last[0]) / tick
					fastest = maxf(fastest, now.length())
					spin = maxf(spin, absf(angle_difference(last[1], on[1])) / tick)
					if v.is_finite():
						jerk = maxf(jerk, now.distance_to(v) / tick)
					v = now
				last = on
				for p in _ship_shape(ship, on):
					var at := SkelmarMap.at(p)
					if map.covers(at.x, at.y):
						deep = minf(deep, -map.height(at.x, at.y))
			var ends := rad_to_deg(spin) * deg_to_rad(1.0) * hull.length * 0.5
			check(fastest < 15.5, "%s %s at %.1f m/s" % [ship, doing, fastest])
			check(jerk < 0.45, "%s %s: her speed jumps by %.2f m/s each second" % [ship, doing, jerk])
			check(ends < 4.6, "%s %s: her bow swings at %.1f m/s" % [ship, doing, ends])
			check(deep > hull.draft + 1.0, "%s %s over %.1f m of water, and she draws %.1f" % [ship, doing, deep, hull.draft])
		# Coming alongside and casting off both begin and end where she lies.
		var lies := TarrowCourses.berth(ship)
		for end: Array in [TarrowCourses.at(ship, &"arriving", 1.0), TarrowCourses.at(ship, &"leaving", 0.0)]:
			check((end[0] as Vector2).distance_to(lies[0]) < 0.05 and absf(angle_difference(end[1], lies[1])) < 0.002, "%s is not at her berth but %s" % [ship, end])
		check((TarrowCourses.at(ship, &"arriving", 0.0)[0] as Vector2).distance_to(Vector2(-1160, 2052)) > 1800.0, "%s appears too near" % ship)


func test_timetable_keeps_port_alive() -> void:
	# At ten in the morning and at ten at night there is always something to see, and nobody is at sea and at the quay at once.
	for day in range(7, 14):
		for hour: float in [10.5, 22.0]:
			var here := TarrowShips.IDS.filter(func(ship: StringName) -> bool: return TarrowTimes.state(ship, day, hour)[0] != &"away")
			check(here.size() >= 1, "the port is empty at %.1f on day %d" % [hour, day])
	check(TarrowTimes.is_berthed(&"container_ship", 1, 0.3), "a call over midnight ends at midnight")


func test_ines_walks_aboard_the_liner_and_is_put_ashore() -> void:
	var world := await _open(11.0)
	_at(11.0, 7)
	var ships := world.port.ships
	var ines := world.game.player
	var gate := TarrowGangways.place()
	world.load_around(gate.origin)
	world.game.prepare_ground.call(gate.origin)
	ships.build_now()
	ines.place(ships.gangways.foot(&"liner"))
	await physics_frames(90)
	check(ships.is_berthed(&"liner"), "she is not at her quay at eleven on a Monday")
	check(ines.is_on_floor(), "no ground at the foot of the gangway")
	# Up the ramp, over the bridge, and right round the promenade.
	var way: Array[Vector3] = []
	for p: Vector3 in [Vector3(28, 0, TarrowGangways.BACK), Vector3(2, 7, TarrowGangways.BACK), Vector3(0, 7, TarrowGangways.BACK), Vector3(0, 7, -3.9)]:
		way.append(gate * p)
	var ship: Node3D = ships.vessels[&"liner"].node
	for p: Vector2 in [Vector2(-12.2, 10), Vector2(-12.3, 40), Vector2(-11.3, 75), Vector2(-6, 97), Vector2(6, 97), Vector2(11.3, 75), Vector2(12.3, 30), Vector2(12.3, -40), Vector2(8.3, -67.2), Vector2(0, -68.3), Vector2(-8.3, -67.2), Vector2(-12.2, -54), Vector2(-12.3, -40), Vector2(-12.2, 8)]:
		way.append(ship.global_transform * Vector3(p.x, LinerDesign.DECK, p.y))
	var lowest := INF
	for i in way.size():
		if not await _walk_to(way[i]):
			check(false, "she gets stuck before place %d: at %s of the ship, wanted %s" % [i, ship.to_local(ines.global_position), ship.to_local(way[i])])
			break
		if i > 4:
			lowest = minf(lowest, ship.to_local(ines.global_position).y)
	check(absf(lowest - LinerDesign.DECK) < 0.15, "the promenade lies at %.2f" % lowest)
	check(ships.is_aboard(&"liner", ines.global_position), "she does not count as aboard")
	# The rail holds her, wherever she runs against it.
	for z: float in [-60.0, -20.0, GATE_SIDE, 50.0, 90.0]:
		for side: float in [-1.0, 1.0]:
			ines.place(ship.global_transform * Transform3D(Basis.IDENTITY, Vector3(side * (TarrowShips.parts(&"liner").hull.wide(LinerDesign.DECK, z) - 1.2), LinerDesign.DECK + 0.05, z)))
			await physics_frames(6)
			for i in 90:
				ines.velocity = ship.global_basis.x * side * 6.0
				ines.move_and_slide()
				await get_tree().physics_frame
			check(ships.is_aboard(&"liner", ines.global_position), "she fell through the rail at %.0f m on side %.0f" % [z, side])
	# At eight she sails, without visitors.
	ines.place(ships.deck_spot(&"liner", &"pool"))
	await physics_frames(5)
	_at(20.003, 7)
	await physics_frames(10)
	check(ships.vessels[&"liner"].state == &"leaving", "she does not sail at eight")
	check(not ships.is_aboard(&"liner", ines.global_position) and ines.global_position.distance_to(gate.origin) < 60.0, "Ines sails with her")
	await physics_frames(40)
	check(ines.is_on_floor(), "she was not set down on the quay")
	check(not ships.gangways._gate.disabled, "the landing stands open with no ship before it")


const GATE_SIDE := 24.0


## Ines goes to a place on her own feet, in a straight line.
func _walk_to(to: Vector3) -> bool:
	var ines := _world.game.player
	for i in 1500:
		var off := to - ines.global_position
		off.y = 0.0
		if off.length() < 0.5:
			return true
		var v := off.normalized() * 6.0
		ines.velocity = Vector3(v.x, ines.velocity.y, v.z)
		ines.move_and_slide()
		await get_tree().physics_frame
	return false


func test_the_container_ship_is_climbed_by_her_ladder() -> void:
	var world := await _open(11.0)
	_at(11.0, 8)
	var ships := world.port.ships
	var ines := world.game.player
	var plank := TarrowGangways.plank_place()
	world.load_around(plank.origin)
	world.game.prepare_ground.call(plank.origin)
	ships.build_now()
	ines.place(plank * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 2.4)))
	await physics_frames(60)
	check(await _walk_to(plank * Vector3(0, 0.2, TarrowGangways._side() + 0.9)), "the plank cannot be walked")
	var ladder := Ladder.near(ines.global_position)
	check(ladder != null, "no ladder within reach on the plank")
	if ladder:
		ines.place(Transform3D(Basis.IDENTITY, ladder.top + Vector3.UP * 0.1))
		await physics_frames(40)
		check(ines.is_on_floor() and ships.is_aboard(&"container_ship", ines.global_position), "the ladder does not lead to her deck: %s" % ships.vessels[&"container_ship"].node.to_local(ines.global_position))
		for spot: StringName in [&"ladder", &"house", &"stern", &"bay_3", &"bay_6", &"bow"]:
			var at := ships.deck_spot(&"container_ship", spot)
			check(_is_free(at.origin) == "", "%s is not free but in %s" % [spot, _is_free(at.origin)])
		# Along the side from the ladder to the forecastle.
		var ship: Node3D = ships.vessels[&"container_ship"].node
		check(await _walk_to(ship.global_transform * Vector3(14.9, CargoDesigns.MAIN, 20)), "no way along her side")
	_at(13.0, 8)
	await physics_frames(20)
	check(Ladder.near(plank * Vector3(0, 0.27, TarrowGangways._side() + 0.5)) == null, "the ladder hangs in the air after she has sailed")


func test_ships_cost_little() -> void:
	var world := await _open(11.0)
	_at(8.9, 7)  # grain ship coming in, tugs about
	var ships := world.port.ships
	world.game.player.place(Transform3D(Basis.IDENTITY, Tarrow.quay(&"prospect", 80.0, 6.0).origin + Vector3.UP))
	ships.build_now()
	await physics_frames(20)
	var began := Time.get_ticks_usec()
	for i in 600:
		ships._process(1.0 / 60.0)
	var each := (Time.get_ticks_usec() - began) / 600000.0
	began = Time.get_ticks_usec()
	for i in 600:
		ships.craft._process(1.0 / 60.0)
	print("ships: %.3f ms a frame, the small boats %.3f" % [each, (Time.get_ticks_usec() - began) / 600000.0])
	check(each < 0.5, "they take %.2f ms of every frame" % each)
	_close()
