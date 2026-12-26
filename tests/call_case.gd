class_name CallCase
extends TestCase
## Shared steps for the tests in which an ambulance or a fire engine is called.

const TICKS := 120

var save := ""  # each file has its own, so that they can run side by side
var _world: Node


func _start(cars := 0) -> Game:
	_clean()
	_world = (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	var game: Game = _world.game
	game.director.save_path = save
	add_child(_world)
	game.population.max_cars = cars
	game.population.max_people = 0
	await physics_frames(30)
	return game


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save + suffix):
			DirAccess.remove_absolute(save + suffix)


func _end() -> void:
	_world.queue_free()
	_clean()
	await get_tree().process_frame
	check(TrafficDriver.kept_clear.is_empty(), "room is still kept behind a vehicle that is gone")
	check(RouteDriver.sirens.is_empty(), "a siren is still on the list")


## Until something is so, or so many seconds are over. Answers with the seconds it took, INF if it never happened.
func _until(condition: Callable, seconds: float) -> float:
	for tick in int(seconds * TICKS):
		if condition.call():
			return float(tick) / TICKS
		await physics_frames(1)
	return INF
