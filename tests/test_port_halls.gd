extends PortCase
## The great houses of Tarrowmouth on foot: into each from the street, through it, and out again.

const F := TarrowTerminal.F


func test_through_the_terminal_from_the_city_to_the_ship_and_the_sea() -> void:
	await _open(13.0)
	var court := _site(&"tarrow_forecourt")
	await _put(court, Vector3(0, 0, 3))
	var said := await _walk(court, [Vector3(0, 0, 14), Vector3(-9, 0, 30), Vector3(-9, 0, 80), Vector3(-16.5, 0, 97), Vector3(-9, 0, 116), Vector3(-8.6, 0, 186)], 9000)
	check(said == "", "along the water: %s" % said)
	var house := _site(&"tarrow_terminal")
	await _put(house, Vector3(-4, 0, 6))
	said = await _walk(house, [Vector3(-2, F, 26), Vector3(0, F, 40), Vector3(0, F, 56)])
	check(said == "", "from the street into the hall: %s" % said)
	check(_world.atlas.interior_at(_world.game.player.global_position) == TarrowTerminal.HALL, "the hall is no room")
	said = await _walk(house, [Vector3(-10, F, 66), Vector3(-30, F, 66), Vector3(-50, F, 66), Vector3(-64, F - 0.6, 66), Vector3(-74, 0, 66)], 4000)
	check(said == "", "to the quay: %s" % said)
	said = await _walk(house, [Vector3(-60, F, 66), Vector3(-30, F, 66), Vector3(-10, F, 66), Vector3(0, F, 72), Vector3(10, F, 66), Vector3(32, F, 66), Vector3(50, F, 66)], 4000)
	check(said == "", "back and into the cafe: %s" % said)
	check(_world.atlas.interior_at(_world.game.player.global_position) == TarrowTerminal.CAFE, "the cafe is no room")
	said = await _walk(house, [Vector3(30, F, 66), Vector3(10, F, 66), Vector3(0, F, 88), Vector3(0, F, 100), Vector3(3, F, 108), Vector3(3, 0, 122), Vector3(3, 0, 180)], 5000)
	check(said == "", "out to the sea: %s" % said)


func test_nothing_stands_in_the_ways_of_the_terminal() -> void:
	await _open(13.0)
	var house := _site(&"tarrow_terminal")
	await _put(house, Vector3(-4, 0, 6))
	for x: float in [-8.04, 0.0, 8.04]:
		for dx: float in [-1.2, 0.0, 1.2]:
			for run: Array in [[30.0, 44.0], [88.0, 104.0]]:
				var said := _blocked(house, Vector3(x + dx, F, run[0]), Vector3(x + dx, F, run[1]))
				check(said == "", "door at x %.1f: %s" % [x + dx, said])
	for z: float in [59.1, 66.0, 72.9]:
		var said := _blocked(house, Vector3(-61.4, F, z), Vector3(-57.6, F, z))
		check(said == "", "door to the quay at z %.1f: %s" % [z, said])
	for side: float in [-1.0, 1.0]:
		var said := _blocked(house, Vector3(side * 21.5, F, 66), Vector3(side * 50.0, F, 66))
		check(said == "", "the way into the wing %.0f: %s" % [side, said])
	check(_blocked(house, Vector3(-16, F, 30), Vector3(-16, F, 44)) != "", "the glass of an outer arch holds nobody back")
	check(_blocked(house, Vector3(-30, F, 48), Vector3(-20, F, 48)) != "", "the wall holds nobody back")


func test_the_roof_keeps_the_rain_out() -> void:
	await _open(13.0)
	var house := _site(&"tarrow_terminal")
	var map := _world.atlas
	for at: Vector3 in [Vector3(0, F + 1, 66), Vector3(-26, F + 1, 40), Vector3(26, F + 1, 93), Vector3(0, F + 24, 66)]:
		check(map.interior_at(house.front * at) == TarrowTerminal.HALL, "%s is not in the hall" % at)
	check(map.interior_at(house.front * Vector3(-45, F + 1, 66)) == TarrowTerminal.QUAY_WING, "the west wing is no room")
	for at: Vector3 in [Vector3(0, F + 1, 30), Vector3(0, F + 1, 100), Vector3(-40, F + 1, 50)]:
		check(map.interior_at(house.front * at) == &"", "%s is indoors" % at)


func test_one_can_land_on_the_dome() -> void:
	await _open(13.0)
	var house := _site(&"tarrow_terminal")
	await _put(house, Vector3(0, 0, 6))
	var space := _world.get_world_3d().direct_space_state
	for at: Array in [[Vector3(6, 0, 64.3), 30.0, 44.0], [Vector3(18, 0, 64.3), 20.0, 40.0], [Vector3(25, 0, 50), 13.5, 15.0], [Vector3(-45, 0, 66), 12.0, 15.0]]:
		var from: Vector3 = at[0]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(house.front * (from + Vector3.UP * 80.0), house.front * from, 1))
		var high: float = (house.front.affine_inverse() * (hit.position as Vector3)).y if hit else -1.0
		check(high > at[1] and high < at[2], "over %s the roof is met at %.1f m" % [from, high])


func test_seen_from_afar_it_has_the_same_shape() -> void:
	await _open(13.0)
	var far := _site(&"tarrow_terminal").far
	var top := 0.0
	for p in far.points:
		top = maxf(top, p.y)
	check(top > 50.0 and top < 62.0, "the far dome is %.0f m high" % top)
	check(far.points.size() < 9000, "%d corners for a view from afar" % far.points.size())


## Where a floor is drawn it must also carry her: rays down through every room find it, or something that stands on it.
func test_every_floor_is_solid_where_it_is_drawn() -> void:
	await _open(13.0)
	var space := _world.get_world_3d().direct_space_state
	for id: StringName in [&"tarrow_terminal", TarrowControl.PLACE, TarrowCustoms.PLACE, TarrowBar.PLACE, TarrowFish.PLACE]:
		var house := _site(id)
		await _put(house, Vector3(0, 0, 0.5))
		var into := house.front.affine_inverse()
		var rooms := TarrowSites.rooms(house)
		for place in rooms:
			var middle := into * (rooms[place].bounds as Transform3D).origin
			var size: Vector3 = rooms[place].size
			var level := middle.y - size.y * 0.5
			var is_round := place in [TarrowControl.PLACE, TarrowControl.CROWN]
			var reach: float = TarrowControl.RAIL - 0.5 if place == TarrowControl.CROWN else minf(size.x, size.z) * 0.5  # the gallery too
			var half := Vector2(reach, reach) if is_round else Vector2(size.x, size.z) * 0.5 - Vector2.ONE * 0.3
			var bare := 0
			var all := 0
			var holes: Array[String] = []
			for ix in 17:
				for iz in 17:
					var off := Vector2(lerpf(-half.x, half.x, ix / 16.0), lerpf(-half.y, half.y, iz / 16.0))
					if is_round and off.length() > reach:
						continue
					all += 1
					var at := Vector3(middle.x + off.x, level, middle.z + off.y)
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(house.front * (at + Vector3.UP * 2.2), house.front * (at + Vector3.DOWN * 4.0), 1))
					var found: float = (into * (hit.position as Vector3)).y - level if hit else -INF
					if found < -0.06:
						holes.append("%.1f, %.1f: %.2f" % [at.x, at.z, found])
					elif found < 0.06:
						bare += 1
			check(holes.is_empty(), "%s: no floor at %d of %d places, such as %s" % [place, holes.size(), all, holes.slice(0, 4)])
			check(bare > all * 0.3, "%s: bare floor at only %d of %d places" % [place, bare, all])


func _room() -> StringName:
	return _world.atlas.interior_at(_world.game.player.global_position)


func test_up_the_control_tower_and_down_again() -> void:
	await _open(13.0)
	var game := _world.game
	var player := game.player
	var house := _site(TarrowControl.PLACE)
	const LOW := TarrowControl.FLOOR
	const TOP := TarrowControl.TOP
	await _put(house, Vector3(0, 0, 0.5))
	var said := await _walk(house, [Vector3(0, LOW, 7.5)])
	check(said == "", "from the pier into the tower: %s" % said)
	check(_room() == TarrowControl.PLACE, "its foot is no room but '%s'" % _room())
	said = await _walk(house, [Vector3(0, LOW, 9.5), Vector3(0, LOW, 12.9)])
	check(said == "", "into the lift: %s" % said)
	var lift: Lift = game.counters.others[&"port_lift"]
	for way in 2:
		check(game.counters.offered() == &"port_lift", "nothing to press going %s" % ["up", "down"][way])
		check(game.counters.prompt(&"port_lift")[1] == TarrowControl.LIFT.offers[way], "the lift says %s" % [game.counters.prompt(&"port_lift")])
		game.counters.use(&"port_lift")
		for i in 1200:
			await get_tree().physics_frame
			if not lift.riding:
				break
		check(not lift.riding, "the lift never arrives")
		var level: float = [TOP, LOW][way]
		check(absf(_here(house).y - level) < 0.3, "she stands at %s and not at %.1f m" % [_here(house), level])
		if way == 0:
			check(_room() == TarrowControl.CROWN, "the watch room is no room but '%s'" % _room())
			# Round the lift on to the gallery, as far as the telescope, and back. The rail holds.
			said = await _walk(house, [Vector3(0, TOP, 9.3), Vector3(3.6, TOP, 10.5), Vector3(3.6, TOP, 18.0), Vector3(0, TOP, 20.2), Vector3(0, TOP, 22.3), Vector3(-1.7, TOP, 22.3)])
			check(said == "", "to the gallery: %s" % said)
			said = await _walk(house, [Vector3(-1.0, TOP, 30.0)], 300)
			check(said != "" and _here(house).y > TOP - 0.3, "she walked through the rail to %s" % _here(house))
			said = await _walk(house, [Vector3(0, TOP, 22.3), Vector3(0, TOP, 20.2), Vector3(3.6, TOP, 18.0), Vector3(3.6, TOP, 10.5), Vector3(0, TOP, 9.3), Vector3(0, TOP, 12.9)])
			check(said == "", "back into the lift: %s" % said)
			check(player.health.current > 99.0, "the ride hurt her")
	said = await _walk(house, [Vector3(0, LOW, 9.5), Vector3(0, LOW, 6.0), Vector3(0, 0, 0.5)])
	check(said == "", "out on to the pier: %s" % said)


func test_through_the_customs_house_and_not_into_its_store() -> void:
	await _open(13.0)
	var house := _site(TarrowCustoms.PLACE)
	const LOW := TarrowCustoms.F
	await _put(house, Vector3(0, 0, -1))
	var said := await _walk(house, [Vector3(0, LOW, 5.5), Vector3(0, LOW, 11), Vector3(7.9, LOW, 14.5), Vector3(7.9, LOW, 19.5)])
	check(said == "", "from the street behind the counter: %s" % said)
	check(_room() == TarrowCustoms.PLACE, "the hall is no room but '%s'" % _room())
	var part: PortHouses = _world.game.town.part(PortHouses)
	check(not part.is_open(), "the store stands open")
	said = await _walk(house, [Vector3(7.6, LOW, 22.4), Vector3(7.6, LOW, 26.5)], 400)
	check(said != "" and _here(house).z < 23.9, "she walked through the bars to %s" % _here(house))
	await _walk(house, [Vector3(7.6, LOW, 21.0)])
	part.open()
	await physics_frames(200)
	check(part.is_open(), "the store does not open")
	said = await _walk(house, [Vector3(7.6, LOW, 22.4), Vector3(7.6, LOW, 26.5), Vector3(6.8, LOW, 30.0)])
	check(said == "", "into the store: %s" % said)
	check(_room() == TarrowCustoms.STORE, "the store is no room but '%s'" % _room())
	said = await _walk(house, [Vector3(7.6, LOW, 26.5), Vector3(7.6, LOW, 21.0), Vector3(7.9, LOW, 14.5), Vector3(0, LOW, 11), Vector3(0, LOW, 5.5), Vector3(0, 0, -1)])
	check(said == "", "out to the street: %s" % said)


func test_the_marked_places_of_the_store_are_free() -> void:
	await _open(13.0)
	var house := _site(TarrowCustoms.PLACE)
	await _put(house, Vector3(0, 0, -1))
	var spots := TarrowCustoms.spots(house)
	check(spots.size() >= 10, "%d marked places" % spots.size())
	for name in spots:
		if name == &"store_door":
			continue
		var at := house.front.affine_inverse() * spots[name].origin
		check(_is_free(spots[name].origin) == "", "%s at %s: %s stands there" % [name, at, _is_free(spots[name].origin)])
		var inside := _world.atlas.interior_at(spots[name].origin + Vector3.UP)
		check(inside == ({&"yard": &"", &"guard_hall": TarrowCustoms.PLACE, &"before_the_door": TarrowCustoms.PLACE} as Dictionary).get(name, TarrowCustoms.STORE), "%s lies in '%s'" % [name, inside])
	check(_is_free(house.front * Vector3(0.8, TarrowCustoms.F, 30)) != "", "the shelves hold nobody back")


func test_into_the_eighth_bell_and_out() -> void:
	await _open(18.0)
	var house := _site(TarrowBar.PLACE)
	const LOW := TarrowBar.F
	await _put(house, Vector3(0, 0, 0.5))
	var said := await _walk(house, [Vector3(0, LOW, 5.0), Vector3(-0.8, LOW, 9.8)])
	check(said == "", "from the street to the counter: %s" % said)
	check(_room() == TarrowBar.PLACE, "the bar is no room but '%s'" % _room())
	said = await _walk(house, [Vector3(0, LOW, 5.0), Vector3(0, 0, 0.5)])
	check(said == "", "out again: %s" % said)
	_at(12.0)
	await physics_frames(200)
	said = await _walk(house, [Vector3(0, LOW, 5.0)], 400)
	check(said != "", "at noon the door of the bar is open")


func test_through_the_fish_hall_from_the_quay_to_the_lorries() -> void:
	await _open(13.0)
	var house := _site(TarrowFish.PLACE)
	const LOW := TarrowFish.F
	await _put(house, Vector3(1.5, 0, 0.5))
	var said := await _walk(house, [Vector3(1.5, LOW, 8), Vector3(1.5, LOW, 24), Vector3(26, LOW, 26.6), Vector3(33, LOW, 26.6), Vector3(33, LOW, 27.8)], 4000)
	check(said == "", "from the quay to the cookhouse: %s" % said)
	check(_room() == TarrowFish.PLACE, "the fish hall is no room but '%s'" % _room())
	said = await _walk(house, [Vector3(33, LOW, 26.6), Vector3(26, LOW, 26.6), Vector3(18.6, LOW, 36), Vector3(18.6, 0, 43.5)], 4000)
	check(said == "", "out at the back: %s" % said)
	said = _blocked(house, Vector3(-17.9, LOW, 36), Vector3(-17.9, LOW, 40.4))
	check(said == "", "the other way out: %s" % said)
	check(_blocked(house, Vector3(-10, LOW, 36), Vector3(-10, LOW, 42)) != "", "the brick wall holds nobody back")
