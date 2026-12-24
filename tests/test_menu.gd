extends TestCase


func test_settings_survive_a_restart_and_reject_nonsense() -> void:
	var path := "user://test_settings.cfg"
	var settings := Settings.new()
	settings.quality = 1
	settings.look_speed = 1.6
	settings.invert_look = true
	check(settings.save(path) == OK, "did not save")
	var loaded := Settings.restore(path)
	check(loaded.quality == 1 and is_equal_approx(loaded.look_speed, 1.6) and loaded.invert_look, "values lost")
	settings.quality = 99
	settings.save(path)
	check(Settings.restore(path).quality == 3, "accepted an unknown quality level")
	DirAccess.remove_absolute(path)


func test_menu_pauses_and_resumes() -> void:
	var menu := Menu.new()
	menu.settings_path = "user://test_settings.cfg"
	add_child(menu)
	menu.open()
	check(get_tree().paused and menu.visible, "did not pause")
	menu.show_settings()
	check(menu._column.get_child_count() == 8, "%d rows in settings" % menu._column.get_child_count())
	menu.close()
	check(not get_tree().paused and not menu.visible, "did not resume")
