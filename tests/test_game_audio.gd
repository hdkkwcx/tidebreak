extends TestCase

const TICKS := 120


func test_play_makes_the_right_sounds() -> void:
	var sandbox: Node = load("res://scenes/sandbox.tscn").instantiate()
	add_child(sandbox)
	await physics_frames(TICKS)
	var game: Game = sandbox.game
	var silent := 0
	for car: Car in get_tree().get_nodes_in_group("cars"):
		silent += int(car.find_children("*", "EngineSound", false, false).size() != 1)
	check(silent == 0, "%d cars without one engine sound" % silent)
	var moving := game.population.cars.filter(func(c: Car) -> bool: return c.is_running())
	check(not moving.is_empty() and moving.size() == game.population.cars.size(), "traffic engines are off")
	for id: StringName in GameAudio.SHOTS.values():
		check(AudioDirector.has_sound(id), "no sound called %s" % id)
	var car := game.player.nearest_car()
	game.player.enter_car(car)
	await physics_frames(20)
	check(not AudioDirector.now_playing().is_empty(), "the radio is silent in the car")
	game.player.leave_car()
	await physics_frames(20)
	check(not car.is_running(), "the engine runs on with nobody inside")
	check(AudioDirector.now_playing().is_empty(), "the radio plays on foot")


## Nothing stops an interface sound, so one that loops would go on for ever, as the phone's ring once did.
func test_interface_sounds_end_by_themselves() -> void:
	var tried := 0
	for id: StringName in AudioDirector.sound_ids():
		if AudioDirector.sound_info(id).category == "interface":
			tried += 1
			check(not AudioDirector.sound_info(id).loop and not AudioDirector.stream(id).get(&"loop"), "%s never ends" % id)
	check(tried > 10, "only %d interface sounds" % tried)


func test_steps_sound_when_feet_land() -> void:
	var sandbox: Node = load("res://scenes/sandbox.tscn").instantiate()
	sandbox.game.director.save_path = "user://test_audio.save"
	add_child(sandbox)
	await physics_frames(TICKS)
	var game: Game = sandbox.game
	var heard: Array[int] = []
	game.audio.surface_at = func(_at: Vector3) -> StringName:
		heard.append(Engine.get_physics_frames())
		return &"stone"
	Input.action_press("move_forward")
	await physics_frames(TICKS / 2)  # up to speed
	heard.clear()
	await physics_frames(TICKS * 4)
	Input.action_release("move_forward")
	var model := game.player._model
	var wanted := 4.0 * 2.0 * Player.JOG / (model.clip_speed(&"Jog_Fwd") * model._animation.get_animation(&"Jog_Fwd").length)
	check(absf(heard.size() - wanted) <= 1.0, "%d steps heard while the feet landed %.1f times" % [heard.size(), wanted])
	var shortest := 9999
	for i in range(1, heard.size()):
		shortest = mini(shortest, heard[i] - heard[i - 1])
	check(shortest > TICKS / 2, "two steps only %d ticks apart" % shortest)
	await physics_frames(TICKS)
	heard.clear()
	await physics_frames(TICKS)
	check(heard.is_empty(), "%d steps while standing still" % heard.size())


func test_running_and_rain_have_their_own_steps() -> void:
	check(AudioDirector.step_id(&"tarmac") == &"step_tarmac", "walking on a road")
	check(AudioDirector.step_id(&"stone", true) == &"step_stone_run", "running on a pavement")
	check(AudioDirector.step_id(&"stone", true, true) == &"step_stone_run_wet", "running on a wet pavement")
	check(AudioDirector.step_id(&"tarmac", false, true) == &"step_tarmac_wet", "walking on a wet road")
	check(AudioDirector.step_id(&"grass", true, true) == &"step_grass", "grass has one sound")
	for surface: StringName in [&"tarmac", &"stone", &"wood", &"metal", &"sand", &"grass", &"water"]:
		check(AudioDirector.step_id(surface) == StringName("step_" + surface), "no steps on %s" % surface)
