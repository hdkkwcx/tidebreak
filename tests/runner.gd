extends Node
## Runs tests/test_*.gd and exits non-zero if any check fails or no test ran.
## `-- --only=test_hud,test_menu` runs just those files.
## Each run keeps its saves in a new folder of its own. So it never finds what a stopped run has left, two runs at once do not meet,
## and the player's own games, which lie in the usual folder, are out of reach.

var _folder := ""  # only ever one that this run has made


func _ready() -> void:
	if not _move_out():
		print("FAIL runner.gd: no folder for the saves of the tests")
		get_tree().quit(1)
		return
	PortMaren.alone = true
	PortMaren.without_base = true
	var ran := 0
	var failed := 0
	var only := PackedStringArray()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=").split(",")
	for file in DirAccess.get_files_at("res://tests"):
		if not only.is_empty() and not only.has(file.get_basename()):
			continue
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			print("FAIL %s: does not compile" % file)
			failed += 1
			continue
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			add_child(test)
			await test.call(method.name)
			ran += 1
			if test.failures.is_empty():
				print("ok   %s.%s" % [file, method.name])
			else:
				failed += 1
				print("FAIL %s.%s: %s" % [file, method.name, "; ".join(test.failures)])
			test.queue_free()
			await get_tree().process_frame
	print("%d tests run, %d failed" % [ran, failed])
	_clear(_folder)
	get_tree().quit(1 if failed > 0 or ran == 0 else 0)


## From here on user:// is a new, empty folder.
func _move_out() -> bool:
	var usual := OS.get_user_data_dir()
	var name := "Tidebreak tests/run_%d_%d" % [OS.get_process_id(), int(Time.get_unix_time_from_system() * 1000.0)]
	ProjectSettings.set_setting("application/config/use_custom_user_dir", true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name", name)
	var folder := OS.get_user_data_dir()
	if folder == usual or not folder.ends_with(name) or DirAccess.dir_exists_absolute(folder) or DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	_folder = folder
	return true


## Takes away the folder this run has made, and nothing outside it: a link is removed, not followed.
func _clear(folder: String) -> void:
	if _folder == "" or not folder.begins_with(_folder):
		return
	var here := DirAccess.open(folder)
	if here == null:
		return
	here.include_hidden = true
	for file in here.get_files():
		here.remove(file)
	for inner in here.get_directories():
		if here.is_link(inner):
			here.remove(inner)
		else:
			_clear(folder.path_join(inner))
	DirAccess.remove_absolute(folder)
