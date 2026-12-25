extends Node
## Pictures of moments in chapter two: starts each named step in the city and looks at it.
## godot --path . res://scenes/scenes_two.tscn -- --out=captures/two "--shots=job:step:x,y,z,yaw,pitch[:hour];..." with x,y,z from the player.

func _ready() -> void:
	var options := {"out": "captures/two", "shots": ""}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = "user://look.save"
	world.game.profile.finished.assign(Story.ORDER)
	add_child(world)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
	while not world.skelmar._opening.is_empty():
		await get_tree().process_frame
	var game := world.game
	var camera := Camera3D.new()
	camera.fov = 60.0
	camera.far = 6000.0
	add_child(camera)
	var number := 0
	for shot: String in options.shots.split(";", false):
		var part := shot.split(":")
		var eye := part[2].split_floats(",")
		var step := Story.build(StringName(part[0]), game.director.places())
		var at: Vector3 = step.steps[int(part[1])].get("at", game.player.global_position)
		step.free()
		world.load_around(at)
		game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.2))
		if part.size() > 3:
			game.counters.set_hour.call(float(part[3]))
		for i in 30:
			await get_tree().physics_frame
		game.director.start(StringName(part[0]))
		game.director.mission.begin(int(part[1]))
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(eye[4]), deg_to_rad(eye[3]), 0)), at + Vector3(eye[0], eye[1], eye[2]))
		camera.make_current()
		for i in 200:
			game.player.health.heal(100.0)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		number += 1
		var picture := get_viewport().get_texture().get_image()
		picture.resize(1100, 1100 * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
		picture.save_jpg("res://%s%d.jpg" % [options.out, number], 0.9)
		game.director.abandon()
		if game.player.car:
			game.player.leave_car()
	get_tree().quit()
