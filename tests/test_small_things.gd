extends TestCase
## Details that are easy to break without noticing.


func test_steering_wheel_turns_with_the_road_wheels() -> void:
	for id: StringName in [&"coupe", &"hatch", &"patrol", &"pickup", &"saloon", &"sports", &"taxi", &"van"]:
		var car := Car.create(id)
		add_child(car)
		car.freeze = true
		check(car.model.steering != null, "%s has no steering wheel" % id)
		if car.model.steering == null:
			continue
		check(car.model.steering.position.distance_to(car.spec.steering) < 0.03, "%s: wheel at %s, hands at %s" % [id, car.model.steering.position, car.spec.steering])
		car.steer_angle = 0.4
		car._process(0.016)
		check(car.model.steering.basis.get_rotation_quaternion().get_angle() > 0.3, "%s wheel did not turn" % id)
		car.free()


func test_weather_is_saved() -> void:
	var profile := Profile.new()
	profile.weather = &"rain"
	check(profile.save("user://test_weather.save") == OK, "not saved")
	check(Profile.restore("user://test_weather.save").weather == &"rain", "weather was lost")


func test_a_roof_quietens_the_street() -> void:
	AudioDirector.district = &"exchange"
	AudioDirector.sheltered = false
	var outside: float = AudioDirector.bed_levels()[&"amb_streets"]
	AudioDirector.sheltered = true
	check(AudioDirector.bed_levels()[&"amb_streets"] < outside - 6.0, "as loud indoors as out")
	AudioDirector.sheltered = false
	AudioDirector.district = &""


func test_reloading_takes_as_long_as_the_weapon_says() -> void:
	var person := CharacterModel.create(CharacterModel.ines())
	add_child(person)
	await physics_frames(2)
	person.reload(2.8)
	var length := CharacterModel.library().get_animation(&"Pistol_Reload").length
	check(is_equal_approx(length / person.poser._overlay_rate, 2.8), "clip lasts %.2f s" % (length / person.poser._overlay_rate))
	person.queue_free()
