extends RaceCase
## The last two races of Skelmar, driven to the end: by night through the city, and over the bridge.


func test_the_night_timetable() -> void:
	var world := await _open("user://test_races_skelmar_c.save", NIGHT, Vector3(2865, 14, -39))
	await _drive(&"night_timetable", &"tourer")
	check(not world.trams.held, "the trams are still held")
	await _close()


func test_both_shores() -> void:
	await _open("user://test_races_skelmar_c.save", NOON, Vector3(2540, 17, -132))
	await _drive(&"both_shores", &"sports")
	await _close()
