extends TestCase
## The cover comes first, stays until the game is there, and the game finds itself the running scene, as the title and `--play` need it.

const PLACE := "user://test_opening.tscn"


func test_the_game_starts_with_the_cover() -> void:
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/opening.tscn", "something else is shown first")
	var opening: Opening = load("res://scenes/opening.tscn").instantiate()
	check(opening.leads_to == "res://scenes/port_maren.tscn", "it leads to %s" % opening.leads_to)
	opening.free()


## A shader that is missing here is compiled in play instead, on the first start of a new build.
func test_every_shader_of_the_world_is_made_ready() -> void:
	var found := _spatial("res://shaders") + _spatial("res://src")
	check(found.size() > 20, "only %d shaders found" % found.size())
	for path in found:
		check(path.trim_prefix("res://") in Opening.SHADERS, "%s is not made ready" % path)
	for path in Opening.SHADERS:
		check("res://" + path in found, "%s is not there" % path)
	check(Opening.SHADERS[0].ends_with("skin.gdshader"), "skin is not the first")


func _spatial(folder: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if file.ends_with(".gdshader") and "shader_type spatial" in FileAccess.get_file_as_string(path):
			out.append(path)
	for inner in DirAccess.get_directories_at(folder):
		out.append_array(_spatial(folder.path_join(inner)))
	return out


func test_the_cover_hands_over() -> void:
	var tree := get_tree()
	var runner := tree.current_scene
	var stand_in := Node.new()
	stand_in.set_script(load("res://tests/opening_arrival.gd"))
	var packed := PackedScene.new()
	packed.pack(stand_in)
	stand_in.free()
	ResourceSaver.save(packed, PLACE)
	var opening: Opening = load("res://scenes/opening.tscn").instantiate()
	opening.leads_to = PLACE
	add_child(opening)
	await tree.process_frame
	check(opening.is_inside_tree() and opening._root.modulate.a == 1.0, "no cover")
	for i in 600:
		if tree.current_scene != runner and tree.current_scene != null:
			break
		await tree.process_frame
	var arrived := tree.current_scene
	check(arrived != runner and arrived != null and arrived.get("was_current") == true, "the scene was not the running one as it began")
	check(arrived != null and arrived.get("covered") == true, "the cover left before the scene stood")
	for i in 20:
		await tree.process_frame
	check(is_instance_valid(opening) and opening._root.modulate.a == 1.0, "the cover did not wait for the effects")
	_press_enter()
	check(arrived.get("pressed") == 0, "a key went through the cover")
	arrived.remove_from_group(WarmUp.GROUP)
	for i in 600:
		if not is_instance_valid(opening):
			break
		await tree.process_frame
	check(not is_instance_valid(opening), "the cover never left")
	var before: int = arrived.get("pressed")
	_press_enter()
	check(arrived.get("pressed") == before + 1, "keys do not arrive once the cover is gone")
	if arrived and arrived != runner:
		arrived.queue_free()
	tree.current_scene = runner
	DirAccess.remove_absolute(PLACE)


func _press_enter() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ENTER
		key.pressed = down
		get_viewport().push_input(key)
