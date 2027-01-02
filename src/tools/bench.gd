extends Node
## Rides through the city in a computer-driven car and reports frame times, then quits.
## godot --path . res://scenes/bench.tscn -- --seconds=60 --hour=11 --weather=rain --pace=1.8 --heat=0
## --on=bridge starts on the great bridge, --on=T2:T3 on that road of Skelmar; both wait for the second island.
## --rush=100 takes her along the straightest roads at so many metres per second instead, and tells how far ahead the city was ready.
## --on=field stands on the apron of Sollen Field and looks round; --troops=0 sends the garrison away, --alarm=1 sets it on her.
## Junctions with a colon in their name take the other sign: "--on=H1:0>H1:60".

func _ready() -> void:
	var options := {"seconds": "60", "pace": "1.6", "heat": "0", "on": "", "rush": "0", "troops": "1", "alarm": "0"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://bench.save"
	world.game.profile.finished.append(Story.ORDER[-1])  # the bridge is open
	add_child(world)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game := world.game
	if options.on == "field":
		await _stand(world, options)
		return
	if options.on != "":
		await _go_to(world, options.on)
	for i in 300:
		await get_tree().process_frame
	if float(options.rush) > 0.0:
		await _rush(world, float(options.rush), float(options.seconds))
		return
	var ride: Car
	for car in game.population.cars:
		if ride == null or car.global_position.distance_to(game.player.global_position) < ride.global_position.distance_to(game.player.global_position):
			ride = car
	for child in ride.get_children():
		if child is TrafficDriver:
			child.pace = float(options.pace)
			if options.on == "bridge":
				child.start(world.city.map.graph.roads.size() - 1, true, 0, 40.0)
				ride.global_transform = game.graph.lane_transform(world.city.map.graph.roads.size() - 1, true, 0, 40.0).translated(Vector3.UP * 0.3)
				ride.reset_physics_interpolation()
	game.population.cars.erase(ride)
	game.player._collider.disabled = true
	game.player.set_physics_process(false)
	game.player.visible = false
	game.player.car = ride
	game.player.rig.car = ride
	if int(options.heat) > 0:
		game.heat.raise_to(int(options.heat), ride.global_position)
	for i in 60:
		game.player.global_position = ride.global_position
		await get_tree().process_frame
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var times: Array[float] = []
	var gpu: Array[float] = []
	var spikes := []
	var travelled := 0.0
	var last := ride.global_position
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < float(options.seconds) * 1000.0:
		var start := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - start) / 1000.0
		times.append(ms)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		if ms > 25.0:
			spikes.append("%.0f@%.1fs gpu %.0f scripts %.0f physics %.0f people %d cars %d" % [ms, (Time.get_ticks_msec() - began) / 1000.0, gpu[-1], Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, game.population.people.size(), game.population.cars.size()])
		if not is_instance_valid(ride):
			break
		game.player.global_position = ride.global_position
		game.player.health.heal(100.0)
		travelled += ride.global_position.distance_to(last)
		last = ride.global_position
	times.sort()
	gpu.sort()
	var at := func(list: Array[float], share: float) -> float: return list[mini(int(list.size() * share), list.size() - 1)]
	print("BENCH %.0f m, %d frames: median %.1f p95 %.1f p99 %.1f worst %.1f ms; gpu median %.1f p95 %.1f; over 16.7 ms %.1f%%; spikes %s" % [travelled, times.size(),
		at.call(times, 0.5), at.call(times, 0.95), at.call(times, 0.99), times[-1], at.call(gpu, 0.5), at.call(gpu, 0.95),
		100.0 * times.filter(func(t: float) -> bool: return t > 16.7).size() / times.size(), spikes.slice(0, 14)])
	print("BENCH ended at %s" % last)
	print("BENCH video memory %.0f MB, static memory %.0f MB, nodes %d, draw calls %d" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


## The worst case for loading: at full speed all the time, straight on at every junction.
func _rush(world: PortMaren, pace: float, seconds: float) -> void:
	var game := world.game
	var graph := game.graph
	game.player.set_physics_process(false)
	game.player._collider.disabled = true
	var near := graph.nearest_road(game.player.global_position)
	var road: int = near.road
	var from_a := true
	var along: float = near.along
	var used := {}
	var ahead: Array[float] = []
	var bare := 0
	var slow := PackedStringArray()
	var times: Array[float] = []
	var travelled := 0.0
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < seconds * 1000.0:
		var start := Time.get_ticks_usec()
		await get_tree().process_frame
		var took := (Time.get_ticks_usec() - start) / 1000.0
		var delta := minf(took / 1000.0, 0.1)
		times.append(took)
		if took > 30.0:
			slow.append("%.0f ms at %.1f s, %s, scripts %.0f physics %.0f" % [took, (Time.get_ticks_msec() - began) / 1000.0, game.player.global_position.round(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
		along += pace * delta
		travelled += pace * delta
		if along >= graph.roads[road].length:
			along -= graph.roads[road].length
			used[road] = used.get(road, 0) + 1
			var end := graph.roads[road].b if from_a else graph.roads[road].a
			var way := graph.lane_transform(road, from_a, 0, graph.roads[road].length).basis.z
			var best := -INF
			var next := road
			for other in graph.links[end]:
				if other == road:
					continue
				var likes := graph.lane_transform(other, graph.roads[other].a == end, 0, 0.0).basis.z.dot(way) - float(used.get(other, 0)) * 0.8
				if likes > best:
					best = likes
					next = other
			from_a = graph.roads[next].a == end if next != road else not from_a
			road = next
		var at := graph.lane_transform(road, from_a, 0, along)
		game.player.global_transform = at
		game.player.rig.yaw = at.basis.get_euler().y
		var free := 0.0
		while free < 240.0 and along + free < graph.roads[road].length and world.is_loaded(graph.lane_transform(road, from_a, 0, along + free).origin):
			free += 10.0
		if free == 0.0:
			bare += 1
		if free < 240.0 and along + free < graph.roads[road].length:
			ahead.append(free)
		else:
			ahead.append(240.0)
	ahead.sort()
	times.sort()
	print("RUSH %.0f km/h, %.0f m, %d frames: bare ground under her in %d; ready ahead at worst %.0f m, 1%% %.0f m, 5%% %.0f m; frames median %.1f p99 %.1f worst %.1f ms" % [pace * 3.6, travelled, times.size(), bare,
		ahead[0], ahead[ahead.size() / 100], ahead[ahead.size() / 20], times[times.size() / 2], times[times.size() * 99 / 100], times[-1]])
	print("RUSH slow: ", "; ".join(slow.slice(0, 12)))
	get_tree().quit()


## Among the hangars, helicopters and soldiers, turning on the spot.
func _stand(world: PortMaren, options: Dictionary) -> void:
	while world.base == null:
		await get_tree().process_frame
	var garrison := world.base.garrison
	if options.troops == "0":
		garrison.posts.clear()
	var game := world.game
	var spot := SollenMap.at(Vector2(-40, 30))
	var at := Vector3(spot.x, SollenMap.LEVEL + 0.3, spot.y)
	world.load_around(at)
	game.player.place(Transform3D(Basis.IDENTITY, at))
	game.profile.outfit = {"id": FieldDesks.UNIFORM}
	for i in 900:
		game.player.rig.yaw += 0.01
		await get_tree().process_frame
	if options.alarm == "1":
		garrison.sound_alarm()
	var times: Array[float] = []
	var physics := 0.0
	var gpu: Array[float] = []  # some displays hold the frame time at 16.7 ms whatever it costs
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < float(options.seconds) * 1000.0:
		var start := Time.get_ticks_usec()
		await get_tree().process_frame
		times.append((Time.get_ticks_usec() - start) / 1000.0)
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		game.player.rig.yaw += 0.01
		game.player.health.heal(100.0)
	times.sort()
	gpu.sort()
	print("FIELD gpu median %.2f p95 %.2f ms" % [gpu[gpu.size() / 2], gpu[gpu.size() * 95 / 100]])
	print("FIELD %d frames: median %.1f p95 %.1f p99 %.1f worst %.1f ms; physics %.1f ms; %d soldiers, state %d, draw calls %d" % [times.size(), times[times.size() / 2], times[times.size() * 95 / 100],
		times[times.size() * 99 / 100], times[-1], physics / times.size(), garrison.soldiers.size(), garrison.state, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _go_to(world: PortMaren, where: String) -> void:
	while world.skelmar == null or not world.skelmar._opening.is_empty():
		await get_tree().process_frame
	var at := game_place(world, where)
	if at == Vector3.ZERO:
		print("BENCH no road ", where)
		get_tree().quit(1)
		return
	world.load_around(at)
	world.game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.5))
	for i in 600:
		await get_tree().process_frame


static func game_place(world: PortMaren, where: String) -> Vector3:
	if where == "bridge":
		return world.atlas.graph.lane_transform(world.city.map.graph.roads.size() - 1, true, 1, 40.0).origin
	var names := where.split(">" if ">" in where else ":", true, 1)
	var map := world.skelmar.map
	if names.size() != 2 or not map.names.has(names[0]) or not map.names.has(names[1]) or map.road_between(names[0], names[1]) < 0:
		return Vector3.ZERO
	return map.graph.lane_transform(map.road_between(names[0], names[1]), true, 0, 20.0).origin
