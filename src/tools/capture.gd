extends Node
## Saves a screenshot and frame timing for a scene, then quits.
## godot --path . res://scenes/capture.tscn -- --scene=res://x.tscn --out=captures/x.png --frames=180


## Points the camera, arms the player and holds down actions, for repeatable pictures.
func _pose(options: Dictionary) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	if options.weapon != "":
		player.weapons.append(Weapon.make(StringName(options.weapon)))
		player.held = player.weapons.size() - 1
	if options.yaw != "":
		player.rig.yaw = deg_to_rad(float(options.yaw))
	if options.pitch != "":
		player.rig.pitch = deg_to_rad(float(options.pitch))
	if options.heat != "":
		(player.get_parent() as Game).heat.raise_to(int(options.heat), player.global_position)
	if options.move != "":  # dx,dy,dz from where she starts
		var by := options.move.split_floats(",") as PackedFloat64Array
		player.place(Transform3D(Basis.IDENTITY, player.global_position + Vector3(by[0], by[1], by[2])))
	if options.drive != "":
		var car := Car.create(StringName(options.drive))
		car.transform = player.global_transform.translated_local(Vector3(0, 0.4, -5)).rotated_local(Vector3.UP, PI / 2.0)
		player.get_parent().add_child(car)
		player.enter_car(car)
	for action: String in options.press.split(",", false):
		Input.action_press(action)


func _ready() -> void:
	var options := {"scene": "", "out": "captures/capture.png", "frames": "180", "yaw": "", "pitch": "", "weapon": "", "press": "", "heat": "", "drive": "", "move": ""}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	var packed: PackedScene = load(options.scene)
	if packed == null:
		push_error("Cannot load scene: " + options.scene)
		get_tree().quit(1)
		return
	add_child(packed.instantiate())
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE  # a moving mouse must not turn the camera
	_pose(options)
	var frames := maxi(int(options.frames), 30)
	for i in frames / 2:
		await get_tree().process_frame
	var times: Array[float] = []
	for i in frames - frames / 2:
		var start := Time.get_ticks_usec()
		await get_tree().process_frame
		times.append((Time.get_ticks_usec() - start) / 1000.0)
	await RenderingServer.frame_post_draw
	var out := ProjectSettings.globalize_path("res://" + options.out)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var error := get_viewport().get_texture().get_image().save_png(out)
	times.sort()
	print("frame ms median %.2f p95 %.2f, saved %s" % [times[times.size() / 2], times[int(times.size() * 0.95)], out])
	get_tree().quit(0 if error == OK else 1)
