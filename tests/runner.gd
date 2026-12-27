extends Node
## Runs tests/test_*.gd and exits non-zero if any check fails or no test ran.
## `-- --only=test_hud,test_menu` runs just those files.


func _ready() -> void:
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
	get_tree().quit(1 if failed > 0 or ran == 0 else 0)
