extends TestCase


func test_chart_turns_with_the_view() -> void:
	# Facing north, something to the north is up the chart. Facing west (yaw +90), west is up.
	var chart := ChartView.new()
	chart.size = Vector2(200, 200)
	chart.zoom = 1.0
	check(chart.to_view(Vector3(0, 0, -10)).is_equal_approx(Vector2(100, 90)), "north is not up")
	chart.turn = PI / 2
	check(chart.to_view(Vector3(-10, 0, 0)).is_equal_approx(Vector2(100, 90)), "west is not up when facing west")
	check(chart.to_world(chart.to_view(Vector3(31, 0, -8))).is_equal_approx(Vector2(31, -8)), "pointing at the chart is off")
	chart.free()


func test_lines_are_clipped_to_the_chart() -> void:
	var across := Hud.clip(Vector2(-50, 0), Vector2(50, 0), 10.0)
	check(across.size() == 2 and across[0].is_equal_approx(Vector2(-10, 0)) and across[1].is_equal_approx(Vector2(10, 0)), "%s" % across)
	check(Hud.clip(Vector2(-50, 20), Vector2(50, 20), 10.0).is_empty(), "drew a line outside the chart")
	check(UiStyle.grouped(1234567) == "1 234 567" and UiStyle.grouped(250) == "250", "money format")


func test_objectives_and_speech_are_taken_apart() -> void:
	var timed := Hud.split_goal("Drive to the garage   3:07")
	check(timed.text == "Drive to the garage" and timed.extra == "3:07" and timed.prompts.is_empty(), "%s" % timed)
	var retry := Hud.split_goal("Interact to retry from the checkpoint, or open the phone to give up")
	check(retry.text == "" and retry.prompts == [[&"interact", "Retry from the checkpoint"], [&"phone", "Give up"]], "%s" % [retry.prompts])
	check(Hud.split_line("Oduya: Ines, there's smoke") == PackedStringArray(["Oduya", "Ines, there's smoke"]), "speaker not found")
	check(Hud.split_line("Booked, fined and back on the street.")[0] == "", "invented a speaker")


func test_tide_turns_and_repeats() -> void:
	check(is_equal_approx(Tide.height(3.0), Tide.height(15.0)), "the table does not repeat")
	check(is_equal_approx(Tide.height(Tide.next(true, 9.0)), Tide.MEAN + Tide.RANGE), "high water is not the highest")
	check(Tide.rising(Tide.next(true, 9.0) - 1.0) and not Tide.rising(Tide.next(true, 9.0) + 1.0), "wrong way round")
	check(Tide.next(false, 11.0) > 11.0 and Tide.next(false, 11.0) < 23.1, "low water at %.1f" % Tide.next(false, 11.0))


func test_chart_refresh_tracks_view_and_canvas_changes() -> void:
	var chart := ChartView.new()
	add_child(chart)
	chart.size = Vector2(200, 200)
	chart.refresh()
	chart.refresh()
	check(chart._roads.material.get_shader_parameter("scale") == chart.zoom, "missing initial scale")
	chart.position = Vector2(12, 24)
	chart.refresh()
	check(chart._roads.material.get_shader_parameter("middle") == Vector2(112, 124), "stale canvas centre")
	chart.radius = 88.0
	chart.refresh()
	check(chart._course_edge.material.get_shader_parameter("radius") == 88.0, "stale course clip")
	chart.size = Vector2(320, 240)
	chart.middle_at = Vector2(30, -20)
	chart.zoom = 1.5
	chart.turn = 0.5
	chart.refresh()
	var point := Vector3(12, 0, 18)
	var drawn := chart._roads.transform * Vector2(point.x, point.z)
	check(drawn.is_equal_approx(chart.to_view(point)), "roads and markers disagree")
	check(chart._ground.material.get_shader_parameter("extent") == chart.size, "stale ground size")
	check(chart._ground.material.get_shader_parameter("centre") == chart.middle_at, "stale ground centre")
	chart.free()
