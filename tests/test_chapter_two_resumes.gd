extends TestCase
## Quitting in the middle of a chapter two job and coming back, on either island.

const SAVE := "user://test_chapter_two_resumes.save"


func _city() -> PortMaren:
	PortMaren.alone = false
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	PortMaren.alone = true
	return world


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


## Starts a job at a step, saves, quits and comes back.
func _quit_and_return(id: StringName, step: int, extra: Callable) -> PortMaren:
	_clean()
	var world := _city()
	world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
	await physics_frames(10)
	var game := world.game
	game.profile.finished.assign(Story.whole.slice(0, Story.whole.find(id)))
	var job := Story.build(id, game.director.places())
	var at: Vector3 = job.steps[step].at
	job.free()
	world.load_around(at)
	game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.2))
	await physics_frames(10)
	game.director.start(id)
	game.director.mission.begin(step)
	game.director._keep_job()
	await physics_frames(260)  # the screen may be dark while an hour is waited for
	extra.call(game)
	check(game.interface.save_game(), "not saved")
	world.queue_free()
	await physics_frames(5)
	var again := _city()
	again.enter(Profile.restore(SAVE))
	await physics_frames(260)
	return again


func test_the_first_job_waits_for_its_island() -> void:
	var world := await _quit_and_return(&"first_crossing", 0, func(_game: Game) -> void: pass)
	var mission := world.game.director.mission
	check(world.game.player.global_position.x < PortMaren.FAR_SIDE, "she is on the wrong island")
	check(mission != null and mission.id == &"first_crossing" and mission.index == 0, "came back to %s" % (mission.current() if mission else {}))
	world.queue_free()
	await physics_frames(30)
	_clean()


func test_the_barge_lies_where_it_was() -> void:
	var world := await _quit_and_return(&"under_way", 3, func(game: Game) -> void: check(game.director.stage.barge.tied, "it is still under way"))
	var director := world.game.director
	check(director.mission != null and director.mission.id == &"under_way" and director.mission.index == 3, "came back to %s" % (director.mission.current() if director.mission else {}))
	check(is_instance_valid(director.stage.barge) and director.stage.barge.tied, "no barge at the quay")
	check(director.guards.size() == 5, "%d men on the quay" % director.guards.size())
	world.queue_free()
	await physics_frames(30)
	_clean()


func test_tomas_still_sits_beside_her() -> void:
	var world := await _quit_and_return(&"under_way", 6, func(game: Game) -> void:
		check(is_instance_valid(game.director.stage._spare), "no car was left for them"))
	var stage := world.game.director.stage
	check(is_instance_valid(stage.companion), "Tomas is gone")
	check(is_instance_valid(stage.companion) and stage.companion.get_parent() is Car, "he stands in the road")
	world.queue_free()
	await physics_frames(30)
	_clean()
