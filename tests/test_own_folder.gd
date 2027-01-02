extends TestCase
## The saves of a test run lie in a folder of its own, away from the player's games and from other runs.


func test_saves_lie_apart() -> void:
	var folder := OS.get_user_data_dir()
	var run := folder.get_file()
	check(folder.get_base_dir().get_file() == "Tidebreak tests" and run.begins_with("run_%d_" % OS.get_process_id()), "the saves go to %s" % folder)
	check(ProjectSettings.globalize_path("user://tidebreak.save").begins_with(folder), "the game saves elsewhere than the tests")
	var path := "user://test_own_folder.save"
	var profile := Profile.new()
	profile.masts.append(0)
	check(profile.save(path) == OK and FileAccess.file_exists(folder.path_join("test_own_folder.save")), "not saved in the folder of the run")
	check(Profile.restore(path).masts == [0], "not read from it")
	DirAccess.remove_absolute(path)
