extends Node
## Takes pictures of the whole world from given places in one run, once both islands are there.
## godot --path . res://scenes/look.tscn -- --out=captures/look --hour=10 "--eyes=x,y,z,yaw,pitch;..."
## y counts from the ground, or from the sea if a sixth value 1 follows; yaw 0 looks north and grows to the left; frames between pictures with --wait=240; --weather=rain.

func _ready() -> void:
	var options := {"out": "captures/look", "eyes": "", "wait": "240", "weather": ""}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	var began := Time.get_ticks_msec()
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://look.save"
	world.game.profile.finished.append(Story.ORDER[-1])  # so that the bridge is open
	add_child(world)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var worst := 0.0
	var arrived := 0
	while world.skelmar == null or not world.skelmar._opening.is_empty():
		var before := Time.get_ticks_usec()
		await get_tree().process_frame
		if world.skelmar:
			arrived += 1
			worst = maxf(worst, (Time.get_ticks_usec() - before) / 1000.0)
	print("LOOK Skelmar was there after %d ms, over %d frames, longest %.1f ms" % [Time.get_ticks_msec() - began, arrived, worst])
	world.game.interface._hud_wanted = false
	world.game.player.set_physics_process(false)
	if options.weather:
		world.day.weather.set_now(StringName(options.weather))
	var camera := Camera3D.new()
	camera.fov = 65.0
	camera.far = 6000.0
	add_child(camera)
	var holder := Node3D.new()
	add_child(holder)
	var number := 0
	var sheet: Image  # all pictures, two to a row
	for eye: String in options.eyes.split(";", false):
		var n := eye.split_floats(",")
		var at := Vector3(n[0], (maxf(world.atlas.height(n[0], n[2]), 0.0) if n.size() < 6 else 0.0) + n[1], n[2])
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(n[4]), deg_to_rad(n[3]), 0)), at)
		holder.global_position = at
		world.game.player.global_position = at
		world.game.player.visible = false
		world.load_around(at)
		for i in int(options.wait):
			world.city.focus = holder
			camera.make_current()
			camera.rotation.y = deg_to_rad(n[3] + (180.0 if i < int(options.wait) * 0.7 else 0.0))  # people and cars gather where nobody looks
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		number += 1
		var picture := get_viewport().get_texture().get_image()
		picture.save_png("res://%s%d.png" % [options.out, number])
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(1000, 1000 * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
		if sheet == null:
			sheet = Image.create_empty(2000, picture.get_height() * ((options.eyes.split(";", false).size() + 1) / 2), false, Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i((number - 1) % 2 * 1000, (number - 1) / 2 * picture.get_height()))
	if sheet:
		sheet.save_jpg("res://%ssheet.jpg" % options.out, 0.9)
	print("LOOK video memory %.0f MB, static memory %.0f MB, nodes %d" % [Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	get_tree().quit()
