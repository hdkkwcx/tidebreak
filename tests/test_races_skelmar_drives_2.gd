extends RaceCase
## More of the races of Skelmar, driven to the end.


func test_seven_bridges_in_a_borrowed_boat() -> void:
	var world := await _open("user://test_races_skelmar_b.save", NOON, Vector3(3364, 4, 636))
	await _drive(&"seven_bridges", &"")
	check(world.game.player.car is Boat and world.game.player.car.spec.id == &"tern", "she is not in the boat she was lent")
	await _close()


func test_the_cold_side() -> void:
	var world := await _open("user://test_races_skelmar_b.save", NOON, Vector3(4738, 73, -1025))
	for id: StringName in [&"old_runway", &"low_water", &"both_shores"]:
		world.game.profile.races[id] = {"best": 100.0, "place": 1, "runs": 1}
	await _drive(&"cold_side", &"tourer")
	await _close()
