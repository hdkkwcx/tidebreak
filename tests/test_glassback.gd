extends TestCase
## The mountains of Skelmar: a road through them, and a dam one can drive over.

func test_the_tunnel_runs_under_the_mountain() -> void:
	var map := SkelmarMap.plan(7)
	check(map.tunnels.size() == 1 and map.mouths.size() == 2, "%d tunnels with %d mouths" % [map.tunnels.size(), map.mouths.size()])
	var road := map.graph.roads[map.tunnels[0]]
	var length := road.length
	check(length > 400.0, "it is %.0f m long" % length)
	var gone := 0.0
	for i in range(1, road.points.size()):
		gone += road.points[i].distance_to(road.points[i - 1])
		var over := map.height(road.points[i].x, road.points[i].z) - road.points[i].y
		if gone > Tunnel.PORTAL + map.mouths[0].long and gone < length - Tunnel.PORTAL - map.mouths[1].long:
			check(over > Tunnel.CROWN, "only %.1f m of rock at %.0f m" % [over, gone])
		elif gone < Tunnel.PORTAL - 2.0 or gone > length - Tunnel.PORTAL + 2.0:
			check(absf(over) < 0.6, "the ground stands %.1f m off the road at %.0f m" % [over, gone])
	var middle := road.points[road.points.size() / 2]
	check(Tunnel.holds(map, middle + Vector3.UP), "the middle counts as inside")
	check(not Tunnel.holds(map, middle + Vector3.UP * 60.0), "the mountain above does not")


func test_the_road_meets_the_crest_of_the_dam() -> void:
	var map := SkelmarMap.plan(7)
	var end := map.graph.junctions[map.names["Q2"]]
	check(absf(end.y - Glassback.CREST) < 0.3, "the road ends at %.2f, the crest lies at %.2f" % [end.y, Glassback.CREST])
	var high := map.height(SkelmarMap.at(Glassback.arch(0.5, 40.0)).x, SkelmarMap.at(Glassback.arch(0.5, 40.0)).y)
	check(Glassback.CREST - high > 30.0, "the dam stands only %.0f m high" % (Glassback.CREST - high))
	# Water behind it, none below, and the shore all round higher than the lake.
	var lake := SkelmarMap.at(Glassback.arch(0.5, -40.0))
	var below := SkelmarMap.at(Glassback.arch(0.5, 40.0))
	check(Sea.level(lake.x, lake.y) == Glassback.WATER, "the lake lies at %.1f" % Sea.level(lake.x, lake.y))
	check(Sea.level(below.x, below.y) < 5.0, "no lake below the dam")
	for i in 21:
		var t := i / 20.0
		for p: Vector2 in [Vector2(lerpf(Glassback.LAKE.position.x, Glassback.LAKE.end.x, t), Glassback.LAKE.position.y), Vector2(Glassback.LAKE.position.x, lerpf(Glassback.LAKE.position.y, Glassback.A.y, t)), Vector2(Glassback.LAKE.end.x, lerpf(Glassback.LAKE.position.y, Glassback.B.y, t))]:
			var at := SkelmarMap.at(p)
			check(map.height(at.x, at.y) > Glassback.WATER, "the lake would run out at %s, ground %.1f" % [p, map.height(at.x, at.y)])


## Rays instead of a drive: the road must carry everywhere, the vault must close, and nothing may stand in the way.
func test_one_can_drive_through_and_over() -> void:
	PortMaren.alone = false
	var world := PortMaren.new()
	world.game.director.save_path = "user://glassback_test.save"
	world.game.profile.finished.append(Story.ORDER[-1])
	add_child(world)
	PortMaren.alone = true
	world.day.hours_per_second = 0.0
	world.game.population.process_mode = Node.PROCESS_MODE_DISABLED
	var viewer := Node3D.new()
	world.add_child(viewer)
	var map := SkelmarMap.plan(7)
	var space := world.get_world_3d().direct_space_state
	var cast := func(from: Vector3, to: Vector3) -> Dictionary: return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	var line := map.graph.roads[map.tunnels[0]].points
	for part in 3:
		var i := [2, line.size() / 2, line.size() - 6][part] as int
		viewer.global_position = line[i]
		world.load_around(line[i])
		world.city.focus = viewer
		await physics_frames(3)
		for k in range(i - 2, i + 3):
			var here := line[k]
			var ahead := (line[k + 1] - line[k]).normalized()
			var side := ahead.cross(Vector3.UP).normalized()
			for across: float in [-1.8, 1.8]:
				var from := here + side * across + Vector3.UP * 1.2
				var down: Dictionary = cast.call(from, from + Vector3.DOWN * 3.0)
				check(not down.is_empty() and absf(down.position.y - here.y) < 0.15, "no road at %s" % from)
				check((cast.call(from, from + ahead * 3.5) as Dictionary).is_empty(), "something stands in the way at %s" % from)
			if part == 1:
				for way: Vector3 in [Vector3.UP * 8.0, side * 7.0, -side * 7.0]:
					check(not (cast.call(here + Vector3.UP * 1.5, here + Vector3.UP * 1.5 + way) as Dictionary).is_empty(), "the vault is open at %s towards %s" % [here, way])
	world.game.player.set_physics_process(false)
	world.game.player.global_position = line[line.size() / 2] + Vector3.UP
	for i in 600:
		if world.day.rain.covered:
			break
		await get_tree().process_frame
	check(world.day.rain.covered, "it rains in the tunnel")
	check(world.game.player.global_position.distance_to(line[line.size() / 2]) < 3.0, "she was taken out of the tunnel to %s" % world.game.player.global_position)
	var top := SkelmarMap.at(Glassback.arch(0.9))
	viewer.global_position = Vector3(top.x, Glassback.CREST, top.y)
	world.load_around(Vector3(top.x, Glassback.CREST, top.y))
	await physics_frames(3)
	for i in 30:
		var p := SkelmarMap.at(Glassback.arch(0.75 + i * 0.0095))
		var at := Vector3(p.x, Glassback.CREST, p.y)
		var hit: Dictionary = cast.call(at + Vector3.UP * 2.0, at + Vector3.DOWN * 2.0)
		check(not hit.is_empty() and absf(hit.position.y - Glassback.CREST) < 0.2, "the crest is broken at %s: %s" % [at, hit.get("position")])
	world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists("user://glassback_test.save" + suffix):
			DirAccess.remove_absolute("user://glassback_test.save" + suffix)
