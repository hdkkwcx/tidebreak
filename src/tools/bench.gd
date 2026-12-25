extends Node
## Rides through the city in a computer-driven car and reports frame times, then quits.
## godot --path . res://scenes/bench.tscn -- --seconds=60 --hour=11 --weather=rain --pace=1.8 --heat=0
## --on=bridge starts on the great bridge, --on=T2:T3 on that road of Skelmar; both wait for the second island.
## Junctions with a colon in their name take the other sign: "--on=H1:0>H1:60".

func _ready() -> void:
	var options := {"seconds": "60", "pace": "1.6", "heat": "0", "on": ""}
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
	if options.on != "":
		await _go_to(world, options.on)
	for i in 300:
		await get_tree().process_frame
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
