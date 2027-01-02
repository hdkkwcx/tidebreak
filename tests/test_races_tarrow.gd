extends RaceCase
## The race round the container yard of Tarrowmouth, driven to the end.


func test_graveyard_shift() -> void:
	var at := SkelmarMap.at(Vector2(-1700, 1165))
	await _open("user://test_races_tarrow.save", NIGHT, Vector3(at.x, Tarrow.LEVEL + 0.5, at.y))
	await _drive(&"graveyard_shift", &"sports")
	await _close()
