extends RaceCase
## Every race of Skelmar driven to the end: three here, the others in the next two files.


func test_the_old_runway() -> void:
	await _open("user://test_races_skelmar_a.save", NOON, Vector3(5358, 12, -215))
	await _drive(&"old_runway", &"tourer")
	await _close()


func test_low_water() -> void:
	await _open("user://test_races_skelmar_a.save", 10.4, Vector3(3920, 3, 1004))
	await _drive(&"low_water", &"saloon")
	await _close()
