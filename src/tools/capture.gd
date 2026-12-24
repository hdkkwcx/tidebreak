extends Node
## Saves a screenshot and frame timing for a scene, then quits.
## godot --path . res://scenes/capture.tscn -- --scene=res://x.tscn --out=captures/x.png --frames=180


func _ready() -> void:
	var options := {"scene": "", "out": "captures/capture.png", "frames": "180"}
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
