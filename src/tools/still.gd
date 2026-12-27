extends Node
## Frame times and draw calls from fixed places in Port Maren, to compare two versions of the game fairly: a ride takes another
## way each time. Nobody is about, unless --crowd=1. --home=2 furnishes Ines's homes, as for look.tscn.
## godot --path . res://scenes/still.tscn -- "--eyes=x,y,z,yaw,pitch;..." --hour=11

func _ready() -> void:
	var options := {"eyes": "-126,6,352,0,0;-126,6,352,90,0;-126,6,352,180,0;-126,6,352,270,0;-353,19,356,270,0;-353,19,356,90,0;-496,12,731,270,0;-496,12,731,0,0", "hour": "11", "crowd": "0", "home": ""}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://bench.save"
	add_child(world)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var game := world.game
	if options.crowd == "0":
		game.population.max_people = 0
		game.population.max_cars = 0
	if options.home:
		for home in Interiors.HOMES:
			game.interface.show_screen("home:%s:%s" % [home, options.home])
	var camera := Camera3D.new()
	camera.far = game.player.rig.camera.far
	camera.fov = game.player.rig.camera.fov
	add_child(camera)
	await get_tree().create_timer(9.0).timeout  # the second island has joined
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for eye: String in options.eyes.split(";"):
		var n := eye.split_floats(",")
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(n[4]), deg_to_rad(n[3]), 0)), Vector3(n[0], n[1], n[2]))
		# She stands ahead of the camera, as in play: skin in view costs a pass over the whole picture, and there always is some.
		game.player.place(Transform3D(Basis(Vector3.UP, deg_to_rad(n[3])), Vector3(n[0], n[1] - 1.7, n[2]) + Basis(Vector3.UP, deg_to_rad(n[3])) * Vector3(-0.5, 0, -3.6)))
		game.player.set_physics_process(false)
		camera.make_current()
		await get_tree().create_timer(2.2).timeout
		var gpu: Array[float] = []
		for i in 90:
			await get_tree().process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		gpu.sort()
		print("STILL %s people %d cars %d gpu %.2f ms, draws %d, objects %d, triangles %d k" % [eye, game.population.people.size(), game.population.cars.size(), gpu[45], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()
