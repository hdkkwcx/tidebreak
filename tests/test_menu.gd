extends TestCase


func test_settings_survive_a_restart_and_reject_nonsense() -> void:
	var path := "user://test_settings.cfg"
	var settings := Settings.new()
	settings.quality = 1
	settings.look_speed = 1.6
	settings.invert_look = true
	settings.music = 0.35
	settings.shake = false
	settings.subtitles = 2
	check(settings.save(path) == OK, "did not save")
	var loaded := Settings.restore(path)
	check(loaded.quality == 1 and is_equal_approx(loaded.look_speed, 1.6) and loaded.invert_look, "values lost")
	check(is_equal_approx(loaded.music, 0.35) and loaded.effects == 1.0 and not loaded.shake and loaded.subtitles == 2, "new values lost")
	settings.quality = 99
	settings.save(path)
	check(Settings.restore(path).quality == 3, "accepted an unknown quality level")
	DirAccess.remove_absolute(path)
	check(Settings.restore(path).quality == Settings.first_quality(OS.get_name()), "a new player starts at another quality")
	check(Settings.first_quality("Windows") == 1 and Settings.first_quality("macOS") == 2, "wrong first quality")


func test_menu_pauses_and_resumes() -> void:
	var menu := Menu.new()
	menu.settings_path = "user://test_settings.cfg"
	add_child(menu)
	menu.open()
	check(get_tree().paused and menu.visible, "did not pause")
	menu.show_settings()
	var rows := menu.column.get_children().filter(func(row: Node) -> bool: return row is SettingRow)
	check(rows.size() == 11, "%d settings" % rows.size())
	menu.close()
	check(not get_tree().paused and not menu.visible, "did not resume")
	menu.queue_free()


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await get_tree().process_frame


func test_every_page_works_from_the_keyboard_alone() -> void:
	var menu := Menu.new()
	menu.settings_path = "user://test_settings.cfg"
	add_child(menu)
	await _press(&"pause")
	check(menu.visible, "Escape did not open the menu")
	menu.show_settings()
	await get_tree().process_frame
	var seen := {}
	for i in 15:
		var focused := get_viewport().gui_get_focus_owner()
		check(focused != null, "nothing has the focus after %d steps" % i)
		if focused is SettingRow:
			seen[focused.title] = true
		await _press(&"ui_down")
	check(seen.size() == 11, "reached only %s" % [seen.keys()])
	menu.show_settings()
	await get_tree().process_frame
	await _press(&"ui_left")
	check(menu.settings.quality == 1, "left did not lower the quality: %d" % menu.settings.quality)
	await _press(&"ui_cancel")
	check(menu.visible and get_viewport().gui_get_focus_owner() is Button, "Back left the menu")
	menu.show_keys()
	await _press(&"ui_cancel")
	await _press(&"ui_cancel")
	await physics_frames(6)
	check(not menu.visible and not get_tree().paused, "Back on the first page did not resume")
	Settings.new().apply(get_viewport())
	menu.queue_free()
	DirAccess.remove_absolute("user://test_settings.cfg")
