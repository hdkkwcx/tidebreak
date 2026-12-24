extends TestCase


func test_chart_turns_with_the_view() -> void:
	# Facing north, something to the north is up the chart. Facing west (yaw +90), west is up.
	check(Hud._to_chart(Vector3(0, 0, -10), Vector3.ZERO, 0.0, 1.0).is_equal_approx(Vector2(0, -10)), "north is not up")
	check(Hud._to_chart(Vector3(-10, 0, 0), Vector3.ZERO, PI / 2, 1.0).is_equal_approx(Vector2(0, -10)), "west is not up when facing west")


func test_roads_are_clipped_to_the_chart() -> void:
	var across := Hud._clip(Vector2(-50, 0), Vector2(50, 0), 10.0)
	check(across.size() == 2 and across[0].is_equal_approx(Vector2(-10, 0)) and across[1].is_equal_approx(Vector2(10, 0)), "%s" % across)
	check(Hud._clip(Vector2(-50, 20), Vector2(50, 20), 10.0).is_empty(), "drew a road outside the chart")
	check(Hud._grouped(1234567) == "1 234 567" and Hud._grouped(250) == "250", "money format")
