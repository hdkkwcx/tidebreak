extends RaceCase
## The race on the runway of Sollen Field, driven to the end by a stand-in.


func test_open_day() -> void:
	PortMaren.without_base = false
	await _open("user://test_open_day.save", NOON, SollenWay.gate())
	PortMaren.without_base = true
	_world.day.hours_per_second = 0.0
	_world.game.profile.finished.assign(Story.whole)
	await physics_frames(120)
	check(_world.game.races.known().has(&"open_day"), "nobody has laid the course")
	await _drive(&"open_day", &"sports")
	check(_world.game.field.garrison.state == Garrison.State.CALM, "they sound the alarm at a race")
	await _close()
