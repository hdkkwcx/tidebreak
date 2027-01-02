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
