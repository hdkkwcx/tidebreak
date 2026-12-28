extends Node
## Takes pictures of the whole world from given places in one run, once both islands are there.
## godot --path . res://scenes/look.tscn -- --out=captures/look --hour=10 "--eyes=x,y,z,yaw,pitch;..."
## y counts from the ground, or from the sea if a sixth value 1 follows; yaw 0 looks north and grows to the left; frames between pictures with --wait=240; --weather=rain.
## --first=hangar:dipper:wasp does something as --show of the capture scene does, before the first picture.
## --alone=1 leaves the other islands out, which is much sooner there.
## Rooms of Port Maren, without the second island and so much sooner: "--rooms=noodles,x,y,z,yaw,pitch;..." in the room's
## own space, yaw 0 looking in from the door. Whoever works or sits there has arrived by then. --skelmar=1 for rooms over there. --home=0 furnishes her homes
## with the first piece of every kind, --home=bare gives them to her empty. "--shows=evening:wenna;..." does something first in
## each picture, as --show of the capture scene does, a few things joined by +, and leaves Ines in it.

func _ready() -> void:
	var options := {"out": "captures/look", "eyes": "", "wait": "240", "alone": "0", "weather": "", "rooms": "", "screens": "", "home": "", "shows": "", "skelmar": "0"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	if options.screens:
		await _look_at_screens(options)
		return
	if options.rooms:
		await _look_into_rooms(options)
		return
	var began := Time.get_ticks_msec()
	PortMaren.alone = options.alone == "1"
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://look.save"
	world.game.profile.finished.append(Story.ORDER[-1])  # so that the bridge is open
	add_child(world)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var worst := 0.0
	var arrived := 0
	while not PortMaren.alone and (world.skelmar == null or not world.skelmar._opening.is_empty()):
		var before := Time.get_ticks_usec()
		await get_tree().process_frame
		if world.skelmar:
			arrived += 1
			worst = maxf(worst, (Time.get_ticks_usec() - before) / 1000.0)
	while not PortMaren.alone and (world.sollen == null and not PortMaren.without_base or world.sollen and not world.sollen._opening.is_empty()):
		await get_tree().process_frame
	print("LOOK Skelmar was there after %d ms, over %d frames, longest %.1f ms" % [Time.get_ticks_msec() - began, arrived, worst])
	world.game.interface._hud_wanted = false
	world.game.player.set_physics_process(false)
	if options.weather:
		world.day.weather.set_now(StringName(options.weather))
	if options.get("first", "") != "":
		for what: String in options.first.split("+"):
			world.game.interface.show_screen(what)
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


func _look_into_rooms(options: Dictionary) -> void:
	PortMaren.alone = options.skelmar == "0"
	PortMaren.without_base = true
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://look.save"
	add_child(world)
	if not PortMaren.alone:
		world._have_skelmar()
		while not world.skelmar._opening.is_empty():
			await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world.game.interface._hud_wanted = false
	world.game.player.visible = false
	world.game.player.set_physics_process(false)
	world.day.hours_per_second = 0.0
	if options.home:
		for home in Interiors.HOMES:
			world.game.interface.show_screen("home:%s" % home if options.home == "bare" else "home:%s:%s" % [home, options.home])
	if options.weather:
		world.day.weather.set_now(StringName(options.weather))
	var camera := Camera3D.new()
	camera.fov = 68.0
	camera.far = 3000.0
	add_child(camera)
	var last := ""
	var number := 0
	for eye: String in options.rooms.split(";", false):
		var place := eye.get_slice(",", 0)
		var n := eye.trim_prefix(place + ",").split_floats(",")
		var door: Transform3D = world.game.map.interiors[StringName(place)].door
		if place != last:  # nobody appears before her eyes, so she comes from down the street
			world.load_around(door.origin)
			world.game.player.global_position = door * Vector3(0, 0.3, -16.0)
			for i in 100:
				await get_tree().physics_frame
			world.game.player.global_position = door * Vector3(0, 0.1, 1.2)
			last = place
		var shows: PackedStringArray = options.shows.split(";")
		if number < shows.size() and shows[number] != "":
			world.game.player.visible = true
			world.game.player.set_physics_process(true)
			for show in shows[number].split("+"):
				world.game.interface.show_screen(show)
				for i in 50:
					await get_tree().physics_frame
		camera.global_transform = door * Transform3D(Basis.from_euler(Vector3(deg_to_rad(n[4]), PI + deg_to_rad(n[3]), 0)), Vector3(n[0], n[1], n[2]))
		camera.make_current()
		for i in 45:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		number += 1
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(1280, 1280 * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
		picture.save_jpg("res://%s%d.jpg" % [options.out, number], 0.9)
	get_tree().quit()


## Screens and rooms with Ines in them, one after another in one run: "--screens=room:barber+barber;phone:people", each
## as for --show of the capture scene. A game for show, never the player's own.
func _look_at_screens(options: Dictionary) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PortMaren.alone = options.skelmar == "0"
	PortMaren.without_base = true
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.game.director.save_path = "user://look.save"
	add_child(world)
	var game := world.game
	if not PortMaren.alone:
		world._have_skelmar()
		while not world.skelmar._opening.is_empty():
			await get_tree().process_frame
	game.profile.money = 6200
	for i in 60:
		await get_tree().physics_frame
	var number := 0
	for shown: String in options.screens.split(";", false):
		while not Screen.showing.is_empty():
			Screen.showing.back().close()
		get_tree().paused = false
		if game.player.is_seated():
			game.player.leave_seat()
		for step in shown.split("+"):
			game.interface.show_screen(step)
			for i in (70 if step.begins_with("room") or step.begins_with("shift") or step.begins_with("cabinet") or step.begins_with("jail") or step.begins_with("hour") or step.begins_with("evening:") else 12):
				await get_tree().physics_frame
		for i in 50:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		number += 1
		var picture := get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(1280, 1280 * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
		picture.save_jpg("res://%s%d.jpg" % [options.out, number], 0.9)
	get_tree().quit()
