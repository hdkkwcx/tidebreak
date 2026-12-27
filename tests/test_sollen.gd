extends TestCase
## The third island: its plan, how it joins the world, that no chart shows it before she has been there, and that Skelmar is as it was.

const SAVE := "user://test_sollen.save"

static var _skelmar: SkelmarMap
static var _base: SollenMap


func _plan() -> SollenMap:
	if _base == null:
		_skelmar = SkelmarMap.plan(7)
		_base = SollenMap.plan(7, _skelmar)
	return _base


func test_the_runway_is_long_level_and_dry() -> void:
	var map := _plan()
	check(SollenMap.RUNWAY.size.y >= 2000.0, "%d m of runway" % SollenMap.RUNWAY.size.y)
	for area in SollenMap.PAVED:
		var worst := 0.0
		for ix in 9:
			for iz in 60:
				var p := SollenMap.at(area.position + area.size * Vector2(ix / 8.0, iz / 59.0))
				worst = maxf(worst, absf(map.height(p.x, p.y) - SollenMap.LEVEL))
				check(map.coast_distance(p).x > 25.0, "%s is paved %.0f m from the sea" % [SollenMap.local(p.x, p.y), map.coast_distance(p).x])
		check(worst < 0.02, "%s is %.2f m out of level" % [area, worst])
	for end: float in [-1.0, 1.0]:  # nothing in the way of whoever comes in low
		for i in 20:
			var p := SollenMap.at(Vector2(190, end * (1000.0 + i * 25.0)))
			check(map.height(p.x, p.y) < SollenMap.LEVEL + 1.0, "a hill of %.1f m before the runway" % map.height(p.x, p.y))


func test_its_roads_hang_together_and_keep_off_the_paving() -> void:
	var map := _plan()
	for j in map.graph.junctions.size() - 1:
		check(not map.graph.route(0, j).is_empty() or j == 0, "no road from the gate to junction %d" % j)
	for r in map.graph.roads.size() - 1:
		var points := map.graph.roads[r].points
		for i in range(1, points.size()):
			var run := points[i] - points[i - 1]
			check(absf(run.y) / Vector2(run.x, run.z).length() < 0.115, "road %d climbs %.2f" % [r, absf(run.y) / Vector2(run.x, run.z).length()])
			check(points[i].y > 1.8, "road %d lies at %.1f m" % [r, points[i].y])
			check(not SollenMap.is_paved(SollenMap.local(points[i].x, points[i].z), map.info[r].reach()), "road %d runs into the airfield at %s" % [r, SollenMap.local(points[i].x, points[i].z)])


func test_skelmar_is_as_it_was() -> void:
	_plan()
	check(_skelmar.lots.size() == 2835 and _skelmar.parking.size() == 3923, "%d houses, %d parking places" % [_skelmar.lots.size(), _skelmar.parking.size()])
	check(_skelmar.graph.junctions[-1].is_equal_approx(Vector3(Crossing.WEST.x, _skelmar.graph.junctions[-1].y, Crossing.WEST.z)), "the great bridge is no longer its last road")
	var way := _skelmar.graph.roads[_skelmar.graph.roads.size() - 2]
	for lot in _skelmar.lots:
		if lot.transform.origin.x < 5450.0:
			continue
		for p in way.points:
			var local := lot.transform.affine_inverse() * p
			check(Vector2(maxf(absf(local.x) - lot.width * 0.5, 0.0), maxf(absf(local.z - lot.depth * 0.5) - lot.depth * 0.5, 0.0)).length() > 6.5, "the way out runs through a house at %s" % lot.transform.origin)


func test_boats_pass_under_the_way_out() -> void:
	_plan()
	var points := _skelmar.graph.roads[_skelmar.graph.roads.size() - 2].points
	var high := 0
	for p in points:
		high += int(p.y > 9.5)
	check(high > 100, "only %d m of it are high enough" % (high * 4))
	check(absf(points[-1].y - SollenMap.LEVEL) < 0.05, "it ends %.1f m up" % points[-1].y)


func test_it_joins_the_world_unseen_and_is_found() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE + suffix))
	PortMaren.alone = false
	PortMaren.without_base = false
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	PortMaren.alone = true
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	var game := world.game
	game.profile.finish(Story.ORDER[-1])
	var gate := SollenWay.gate()
	world.load_around(gate)
	PortMaren.without_base = true
	check(world.sollen != null and world.atlas.regions.size() == 3, "%d regions" % world.atlas.regions.size())
	check(world.atlas.charted().size() == 2 and world.atlas.uncharted != null, "the chart gives it away")
	check(world.atlas.charted_roads() == world.atlas.graph.roads.size() - world.sollen.map.graph.roads.size(), "%d of %d roads on the chart" % [world.atlas.charted_roads(), world.atlas.graph.roads.size()])
	await physics_frames(90)
	check(not game.profile.found.has(&"sollen"), "found from Port Maren")
	# The way there is one road, solid from end to end, and civil traffic stays off it.
	var graph := world.atlas.graph
	var a3: int = world.atlas.names["S.A3"]
	var gate_junction: int = world.atlas.names["B.GATE"]
	check(graph.route(a3, gate_junction).is_empty(), "drivers are sent to the base")
	check(graph.route(a3, world.atlas.names["B.P2"], true).size() > 2, "nobody could be sent there at all")
	var space := world.get_world_3d().direct_space_state
	var points := world.way_out.map.graph.roads[world.way_out.road].points
	for i in range(4, points.size() - 4, 3):
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(points[i] + Vector3.UP * 2.0, points[i] + Vector3.DOWN * 2.0, 1))
		check(not hit.is_empty() and absf(hit.position.y - points[i].y) < 0.1, "a hole in the way out at %s" % points[i])
	# She drives over the threshold on foot of the gate, and it is on her chart from then on.
	game.player.place(Transform3D(Basis.IDENTITY, gate + Vector3(-12, 0.3, 0)))
	await physics_frames(150)
	check(game.player.is_on_floor() and absf(game.player.global_position.y - SollenMap.LEVEL) < 0.8, "at the gate she stands at %s" % game.player.global_position)
	check(game.profile.found.has(&"sollen") and world.atlas.uncharted == null, "still on no chart")
	var strip := SollenMap.at(Vector2(190, 300))
	world.load_around(Vector3(strip.x, SollenMap.LEVEL, strip.y))
	game.player.place(Transform3D(Basis.IDENTITY, Vector3(strip.x, SollenMap.LEVEL + 0.4, strip.y)))
	await physics_frames(200)
	check(game.player.is_on_floor() and absf(game.player.global_position.y - SollenMap.LEVEL - Airfield.TOP) < 0.06, "on the runway she stands at %.2f" % game.player.global_position.y)
	check(Vector2(game.player.global_position.x, game.player.global_position.z).distance_to(strip) < 1.0, "she is blown off the island")
	check(world.atlas.district_at(game.player.global_position) == &"sollen", "it lies in %s" % world.atlas.district_at(game.player.global_position))
	check(game.interface.save_game(), "could not save there")
	var saved := Profile.restore(SAVE)
	check(saved.found == [&"sollen"] and saved.position.distance_to(game.player.global_position) < 1.0, "the save puts her at %s" % saved.position)
	var data: Dictionary = str_to_var(FileAccess.get_file_as_string(SAVE))
	data.erase("found")
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(var_to_str(data))
	file.close()
	check(Profile.restore(SAVE).found.is_empty(), "a save from before does not load")
	world.free()


func test_a_save_on_the_base_loads_there() -> void:
	var profile := Profile.new()
	var strip := SollenMap.at(Vector2(190, -400))
	profile.position = Vector3(strip.x, SollenMap.LEVEL + Airfield.TOP, strip.y)
	profile.finish(Story.ORDER[-1])
	profile.found.append(&"sollen")
	profile.save(SAVE)
	PortMaren.alone = false
	PortMaren.without_base = false
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	PortMaren.alone = true
	PortMaren.without_base = true
	await physics_frames(120)
	check(world.sollen != null and world.game.player.is_on_floor() and world.game.player.global_position.distance_to(profile.position) < 1.5, "she wakes at %s" % world.game.player.global_position)
	check(world.atlas.uncharted == null, "it has gone from her chart")
	world.free()


func test_the_buildings_leave_the_runway_and_each_other_alone() -> void:
	var map := _plan()
	check(map.sites.size() == SollenSites.TABLE.size(), "%d sites" % map.sites.size())
	var taken: Array[Rect2] = []
	for site in map.sites:
		var a := site.front * Vector3(-site.width * 0.5, 0, 0)
		var b := site.front * Vector3(site.width * 0.5, 0, site.depth)
		var box := Rect2(minf(a.x, b.x), minf(a.z, b.z), absf(a.x - b.x), absf(a.z - b.z))
		for other in taken:
			check(not box.intersects(other), "%s stands in another site" % site.id)
		taken.append(box)
		var here := Rect2(box.position - SollenMap.MIDDLE, box.size)
		for area in SollenMap.PAVED:
			check(not here.intersects(area), "%s stands on the paving" % site.id)
		for r in map.graph.roads.size() - 1:
			for p in map.graph.roads[r].points:
				check(not box.grow(map.info[r].half_width).has_point(Vector2(p.x, p.z)), "%s stands in road %d" % [site.id, r])


func test_the_fence_goes_round_and_has_two_holes() -> void:
	var map := _plan()
	var length := 0.0
	for piece in map.fence:
		length += (piece[0] as Vector3).distance_to(piece[1])
		check((piece[0] as Vector3).y > 0.8, "the fence stands in the sea at %s" % piece[0])
	check(length > 4500.0, "%.0f m of fence" % length)
	check(map.fence.filter(func(piece: Array) -> bool: return piece[2]).size() == FieldFence.HOLES.size(), "the wrong number of holes")


func test_what_the_base_has_to_offer() -> void:
	PortMaren.alone = false
	PortMaren.without_base = false
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE + "x"
	add_child(world)
	PortMaren.alone = true
	var game := world.game
	game.population.max_cars = 0
	game.population.max_people = 0
	game.profile.finish(Story.ORDER[-1])
	world.load_around(SollenWay.gate())
	PortMaren.without_base = true
	var desks := world.base.desks
	for id in desks.spots:
		world.load_around(desks.spots[id])
		game.player.place(Transform3D(Basis.IDENTITY, desks.spots[id] + Vector3.UP * 0.2))
		await physics_frames(50)
		var at := game.player.global_position
		check(game.player.is_on_floor() and at.distance_to(desks.spots[id]) < 0.9, "at the %s she stands at %s, not %s" % [id, at, desks.spots[id]])
		check(game.counters.offered() == &"field", "nothing to use at the %s" % id)
		match id:
			&"switch":
				game.counters.use(&"field")
				check(not world.base.lights.burning, "the lights burn on")
				game.counters.use(&"field")
			&"drawer":
				var money := game.profile.money
				game.counters.use(&"field")
				check(game.profile.money == money + FieldDesks.DRAWER_MONEY and game.counters.prompt(&"field")[0] == &"", "the drawer is as it was")
			&"rack":
				game.counters.use(&"field")
				check(game.player.weapons.any(func(w: Weapon) -> bool: return w.id == &"rifle") and game.counters.prompt(&"field")[0] == &"", "no rifle, or one after another")
			&"rail":
				game.counters.use(&"field")
				check(desks.in_uniform(), "she wears %s" % Wardrobe.worn(game.profile))
				game.counters.use(&"field")
				check(Wardrobe.worn(game.profile) == &"yard", "she does not get her own things back")
	var line := world.base.line
	await physics_frames(200)
	var standing := line._craft.filter(func(craft: Variant) -> bool: return is_instance_valid(craft))
	check(standing.size() == line.stands.size(), "%d machines on the flight line" % standing.size())
	for i in line.stands.size():
		if is_instance_valid(line._craft[i]):
			check(line._craft[i].global_position.distance_to(line.stands[i].origin) < 0.6 and line._craft[i].health > line._craft[i].spec.health * 0.99, "machine %d is at %s" % [i, line._craft[i].global_position - line.stands[i].origin])
	var pad := line.stands[0].origin
	world.load_around(pad)
	game.player.place(Transform3D(Basis.IDENTITY, pad + Vector3(9, 0.3, 0)))
	await physics_frames(120)
	check(not line._craft[0].freeze and line._craft[0].global_position.distance_to(pad) < 0.6, "let go, it moved by %s" % (line._craft[0].global_position - pad))
	line._craft[0].global_position += Vector3(0, 0.1, 40)
	await physics_frames(60)
	check(line._craft[0] == null and line._emptied[0], "the pad is filled again at once")
	world.free()
