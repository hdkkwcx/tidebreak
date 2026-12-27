extends Node
## Flies a set way over the islands and reports frame times and whether the ground was ready underneath, then quits.
## godot --path . res://scenes/fly_probe.tscn -- --high=60 --pace=68 --way=maren --seconds=40 [--out=captures/fly/x]
## --way: maren (round the city), skelmar (over the second island) or across (from one to the other). With --out it takes eight pictures.

const WAYS := {
	"maren": [Vector2(-700, 300), Vector2(-300, -300), Vector2(300, -600), Vector2(700, -100), Vector2(300, 250), Vector2(-300, 100), Vector2(-700, 300)],
	"skelmar": [Vector2(2700, -40), Vector2(3300, 100), Vector2(4000, -300), Vector2(4500, -900), Vector2(5200, -300), Vector2(4700, 700), Vector2(3600, 500), Vector2(2700, -40)],
	"across": [Vector2(-300, 0), Vector2(900, -40), Vector2(2500, -40), Vector2(4100, -250), Vector2(5400, -200)],
}


func _ready() -> void:
	var options := {"high": "60", "pace": "68", "way": "maren", "seconds": "40", "out": "", "hour": "11"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://fly_probe.save"
	world.game.profile.finished.append(Story.ORDER[-1])
	add_child(world)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game := world.game
	while world.skelmar == null or not world.skelmar._opening.is_empty():
		await get_tree().process_frame
	var way: Array = WAYS[options.way]
	var craft := Car.create(&"dipper") as Aircraft
	craft.freeze = true
	craft.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	var high := float(options.high)
	var first: Vector2 = way[0]
	world.load_around(Vector3(first.x, 0, first.y))
	craft.position = Vector3(first.x, maxf(world.atlas.height(first.x, first.y), 0.0) + high, first.y)
	craft.collision_mask = 0  # it flies where the way leads, not where the rock lets it
	craft.collision_layer = 0
	game.add_child(craft)
	game.player.enter_car(craft)
	craft.spool = 1.0
	game.player.set_physics_process(false)
	for i in 240:
		await get_tree().process_frame
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var times: Array[float] = []
	var gpu: Array[float] = []
	var bare := 0
	var leg := 0
	var along := 0.0
	var shots := 0
	var level := craft.position.y
	var spikes: Array[String] = []
	var began := Time.get_ticks_msec()
	while leg < way.size() - 1 and Time.get_ticks_msec() - began < float(options.seconds) * 1000.0:
		var start := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - start) / 1000.0
		var delta := minf(ms * 0.001, 0.1)
		times.append(ms)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		if ms > 28.0:
			spikes.append("%.0f@%.0f,%.0f" % [ms, craft.position.x, craft.position.z])
		along += float(options.pace) * delta
		var from: Vector2 = way[leg]
		var to: Vector2 = way[leg + 1]
		if along > from.distance_to(to):
			along -= from.distance_to(to)
			leg += 1
			continue
		var at := from.lerp(to, along / from.distance_to(to))
		level = lerpf(level, maxf(world.atlas.height(at.x, at.y), 0.0) + high, 1.0 - exp(-1.5 * delta))
		var heading := lerp_angle(craft.rotation.y, atan2(from.x - to.x, from.y - to.y), 1.0 - exp(-1.5 * delta))
		craft.global_transform = Transform3D(Basis.from_euler(Vector3(-0.12, heading, 0)), Vector3(at.x, level, at.y))
		craft.reset_physics_interpolation()
		game.player.global_position = craft.global_position
		game.player.rig.yaw = heading
		game.player.rig.pitch = -0.32
		if world.atlas.height(at.x, at.y) > 0.5 and not world.is_loaded(craft.global_position):
			bare += 1
		if options.out != "" and shots < 8 and (Time.get_ticks_msec() - began) > shots * float(options.seconds) * 125.0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://%s_%d.png" % [options.out, shots])
			shots += 1
	times.sort()
	gpu.sort()
	var share := func(list: Array[float], part: float) -> float: return list[mini(int(list.size() * part), list.size() - 1)]
	print("FLY %s at %s m, %.0f km/h, %d frames: median %.1f p95 %.1f p99 %.1f worst %.1f ms; gpu median %.1f p95 %.1f; no ground below in %d; draw calls %d; spikes %s" % [options.way, options.high,
		float(options.pace) * 3.6, times.size(), share.call(times, 0.5), share.call(times, 0.95), share.call(times, 0.99), times[-1], share.call(gpu, 0.5), share.call(gpu, 0.95), bare,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), spikes.slice(0, 10)])
	get_tree().quit()
