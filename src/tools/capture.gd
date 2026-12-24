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
		player.weapons.back().reserve = 120
		player.held = player.weapons.size() - 1
	if options.yaw != "":
		player.rig.yaw = deg_to_rad(float(options.yaw))
	if options.pitch != "":
		player.rig.pitch = deg_to_rad(float(options.pitch))
	if options.heat != "":
		(player.get_parent() as Game).heat.raise_to(int(options.heat), player.global_position)
	if options.put != "":  # a world position, x,y,z
		var to: PackedStringArray = options.put.split(",")
		var spot := Vector3(float(to[0]), float(to[1]), float(to[2]))
		(player.get_parent() as Game).prepare_ground.call(spot)
		player.place(Transform3D(Basis.IDENTITY, spot))
	if options.drive != "":
		var car := Car.create(StringName(options.drive))
		car.transform = player.global_transform.translated_local(Vector3(0, 0.4, -5)).rotated_local(Vector3.UP, PI / 2.0)
		player.get_parent().add_child(car)
		player.enter_car(car)
	for action: String in options.press.split(",", false):
		Input.action_press(action)
	if options.show != "" and player.get_parent() is Game:
		_open.call_deferred(player.get_parent(), options.show)


## Opens a screen of the interface once the streets have settled: --show=map, phone, pause, settings, shop:garage and so on.
## job:high_line:2 starts a story job at that step.
## car:coupe puts her at the wheel first, and steps are joined with a plus: --show=car:coupe+shop:garage
func _open(game: Game, what: String) -> void:
	for i in 40:
		await get_tree().process_frame
	game.profile.money = maxi(game.profile.money, 6200)  # enough to show prices as they usually look
	for step in what.split("+"):
		if step.begins_with("car:"):
			_drive(game, StringName(step.trim_prefix("car:")))
		elif step.begins_with("job:"):  # job:high_line:2 starts a story job at a step, where she stands
			var job := step.split(":")
			game.director.run(Story.build(StringName(job[1]), game.places), int(job[2]))
		else:
			game.interface.show_screen(step)


## Puts Ines at the wheel on the nearest road, or at the helm out in the bay.
func _drive(game: Game, type: StringName) -> void:
	var car := Car.create(type)
	if car is Boat:
		car.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(30, -0.4, 560))
		game.add_child(car)
		game.player.enter_car(car)
		game.player.rig.yaw = car.rotation.y
		return
	var near := Course.nearest_on_road(game.graph, game.player.global_position)
	car.transform = game.graph.lane_transform(near.road, true, 0, near.along).translated(Vector3.UP * 0.4)
	game.add_child(car)
	game.player.enter_car(car)
	game.player.rig.yaw = car.rotation.y


func _ready() -> void:
	var options := {"scene": "", "out": "captures/capture.png", "frames": "180", "yaw": "", "pitch": "", "weapon": "", "press": "", "show": "", "heat": "", "drive": "", "put": ""}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	var packed: PackedScene = load(options.scene)
	if packed == null:
		push_error("Cannot load scene: " + options.scene)
		get_tree().quit(1)
		return
	var shown := packed.instantiate()
	if shown is PortMaren:  # never the player's own save
		(shown as PortMaren).game.director.save_path = "user://capture.save"
	add_child(shown)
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
