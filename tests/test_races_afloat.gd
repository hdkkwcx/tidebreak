extends RaceCase
## Round the Skerries with a stand-in at the wheel. The inflatable outruns every other boat, so somebody brings one against it, and only then.


func test_a_dunlin_meets_another() -> void:
	await _race(&"dunlin", [&"tern", &"dunlin", &"tern"])


func test_a_gannet_meets_the_old_field() -> void:
	await _race(&"gannet", [&"tern", &"gannet", &"tern"])


func _race(kind: StringName, wanted: Array[StringName]) -> void:
	var world := await _open("user://test_races_afloat_%s.save" % kind, NOON, Races.course(&"skerries").get("at", Vector3.ZERO))
	var field: Array[StringName] = []
	var look := func() -> void:
		if field.is_empty():
			for rival in world.game.races._rivals:
				field.append(rival.spec.id)
	get_tree().physics_frame.connect(look)
	await _drive(&"skerries", kind, 0.94)
	get_tree().physics_frame.disconnect(look)
	check(field == wanted, "against a %s come %s" % [kind, field])
	await _close()
