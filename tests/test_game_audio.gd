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
