extends TestCase
## The title, map, phone and camera, opened, used and closed the way a player would, plus the course along the roads.

const SAVE := "user://test_interface.save"

var _world: Node
var _game: Game


func _start() -> Game:
	_clean()
	_world = (load("res://scenes/sandbox.tscn") as PackedScene).instantiate()
	_game = _world.game
	_game.director.save_path = SAVE
	add_child(_world)
	_game.population.max_cars = 0
	_game.population.max_people = 0
	await physics_frames(20)
	return _game


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _press(action: StringName) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		await _send(event)


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_course_follows_the_roads() -> void:
	# A square with one long way round: 0 - 1 along the bottom, 0 - 3 - 2 - 1 the other way.
	var graph := RoadGraph.new()
	for at: Vector3 in [Vector3(0, 0, 0), Vector3(100, 0, 0), Vector3(100, 0, -100), Vector3(0, 0, -100)]:
		graph.add_junction(at)
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 0)]:
		var road := RoadGraph.Road.new()
		road.a = pair.x
		road.b = pair.y
		road.points = PackedVector3Array([graph.junctions[pair.x], graph.junctions[pair.y]])
		graph.add_road(road)
	var course := Course.new()
	course.graph = graph
	course.set_target(Vector3(104, 0, -60), Vector3(20, 0, 6))
	check(absf(course.length - (6.0 + 80.0 + 60.0 + 4.0)) < 1.0, "length %.0f by %s" % [course.length, course.points])
	course.advance(0.1, Vector3(60, 0, 1))
	check(absf(course.left() - 104.0) < 2.0, "%.0f m left" % course.left())
	var before := course.plotted
	course.advance(3.0, Vector3(50, 0, -98))
	check(course.plotted > before and absf(course.left() - (2.0 + 50.0 + 40.0 + 4.0)) < 2.0, "did not plot again after leaving it: %.0f" % course.left())
	var there := [false]
	course.arrived.connect(func() -> void: there[0] = true)
	course.advance(0.1, Vector3(100, 0, -58))
	check(there[0] and not course.is_set(), "did not arrive")
	course.set_target(Vector3(80, 0, 0), Vector3(20, 0, 0))
	check(absf(course.length - 60.0) < 0.5, "on one road it is %.0f m" % course.length)


func test_map_sets_and_clears_a_waypoint() -> void:
	var game := await _start()
	var map := game.interface.map_screen
	await _press(&"map")
	check(map.visible and get_tree().paused and not game.hud.visible, "the map did not open")
	await _press(&"map_next")
	var held := map._held()
	check(not held.is_empty(), "stepping to a place does not land on it")
	await _press(&"ui_accept")
	check(game.interface.waypoint.is_finite() and game.interface.waypoint.is_equal_approx(held[1]), "waypoint %s" % game.interface.waypoint)
	check(game.interface.course.is_set() and game.interface.course.points.size() > 2, "no course along the roads")
	await _press(&"ui_accept")
	check(not game.interface.waypoint.is_finite() and not game.interface.course.is_set(), "not cleared")
	var before := map._aim
	Input.action_press("ui_right")
	for i in 10:
		await get_tree().process_frame
	Input.action_release("ui_right")
	check(map._aim.x > before.x, "does not pan")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = map.root.size * Vector2(0.6, 0.6)
	click.global_position = click.position
	for down: bool in [true, false]:
		click = click.duplicate()
		click.pressed = down
		get_viewport().push_input(click, true)
		await get_tree().process_frame
	check(game.interface.waypoint.is_finite(), "a click sets nothing")
	if not game.interface.waypoint.is_finite():
		return
	await _press(&"map")
	await physics_frames(6)
	check(not map.visible and not get_tree().paused, "the map did not close")
	check(game.hud.waypoint.is_finite(), "the HUD does not know the waypoint")
	game.player.place(Transform3D(Basis.IDENTITY, game.interface.waypoint + Vector3.UP * 0.2))
	await physics_frames(20)
	check(not game.interface.waypoint.is_finite(), "arriving did not clear it")
	_world.queue_free()
	_clean()


func test_phone_reads_messages_and_starts_jobs() -> void:
	var game := await _start()
	var phone := game.interface.phone
	var started := [0]
	phone.jobs.append({"id": &"trial", "title": "Trial run", "summary": "Take a thing to a place.", "pay": 120, "start": func() -> void: started[0] += 1})
	await _press(&"phone")
	check(phone.visible and get_tree().paused, "the phone did not open")
	await _press(&"ui_accept")  # messages
	await _press(&"ui_accept")  # the first conversation
	check(game.profile.read.size() == 1, "%d read" % game.profile.read.size())
	await _press(&"ui_cancel")
	await _press(&"ui_cancel")
	check(phone.visible and _focus() is ShopRow, "Back left the phone")
	phone.show_jobs()
	await get_tree().process_frame
	for row: Node in phone.column.get_children():
		if row is ShopRow and row.entry.title == "Trial run":
			row.grab_focus()
	await _press(&"ui_accept")
	check(_focus() is Button and (_focus() as Button).text == "Take the job", "the job has no start button")
	await _press(&"ui_accept")
	await physics_frames(8)
	check(started[0] == 1 and not phone.visible and not get_tree().paused, "started %d times" % started[0])
	game.director.start(&"slack_water")
	phone.open()
	phone.show_give_up()
	await get_tree().process_frame
	await _press(&"ui_accept")
	check(game.director.mission != null, "the first answer gave the job up")
	phone.show_give_up()
	await get_tree().process_frame
	await _press(&"ui_down")
	await _press(&"ui_accept")
	await physics_frames(6)
	check(game.director.mission == null and not phone.visible, "could not give the job up")
	game.director.start(&"slack_water")
	for page: String in ["home", "messages", "contacts", "notes", "jobs"]:
		phone.open()
		phone.call("show_" + page)
		await get_tree().process_frame
		check(_focus() != null and phone.is_ancestor_of(_focus()), "nothing to press on " + page)
	await _press(&"ui_cancel")
	await _press(&"ui_cancel")
	await physics_frames(6)
	check(not phone.visible, "the phone did not close")
	game.director.abandon()
	_world.queue_free()
	_clean()


## Takes the car recovery from the phone in the real city, and checks the garage leaves that car alone.
func test_phone_starts_a_side_job() -> void:
	_clean()
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	var game := world.game
	game.population.max_cars = 0
	game.population.max_people = 0
	await physics_frames(20)
	var phone := game.interface.phone
	check(game.jobs.offers.size() == SideJobs.KINDS.size(), "%d offers" % game.jobs.offers.size())
	phone.open()
	phone.show_jobs()
	await get_tree().process_frame
	var titles: Array = phone.column.get_children().filter(func(row: Node) -> bool: return row is ShopRow).map(func(row: ShopRow) -> String: return row.entry.title)
	for offer in game.jobs.offers:
		check(titles.has(offer.title), "%s is not on the phone" % offer.title)
	phone.show_job(game.jobs.offers.filter(func(offer: Dictionary) -> bool: return offer.id == &"recovery")[0])
	await get_tree().process_frame
	await _press(&"ui_accept")
	await physics_frames(8)
	check(game.director.mission != null and game.director.mission.id == &"job_recovery", "the job did not start")
	check(game.jobs.offers.size() == SideJobs.KINDS.size() - 1, "it is still on offer")
	check(game.interface.course.is_set(), "no course to the job")
	var car: Car = game.jobs._target
	game.player.enter_car(car)
	car.global_position = game.places[&"garage"] * Story.STAND + Vector3.UP * 0.5
	car.reset_physics_interpolation()
	game.player.global_position = car.global_position
	check(game.interface.shop_here() == &"", "the garage would take the car she is bringing back")
	game.director.abandon()
	await physics_frames(3)
	check(game.director.mission == null, "still running")
	world.queue_free()
	await physics_frames(3)
	_clean()


func test_everything_can_be_reached_with_a_gamepad() -> void:
	var game := await _start()
	var button := func(which: JoyButton) -> void:
		for down: bool in [true, false]:
			var event := InputEventJoypadButton.new()
			event.button_index = which
			event.pressed = down
			event.pressure = float(down)
			await _send(event)
	await button.call(JOY_BUTTON_START)
	check(game.menu.visible and UiStyle.pad, "Start does not pause")
	check(UiStyle.cap_text(&"jump") == "Lower", "hints still show %s" % UiStyle.cap_text(&"jump"))
	await button.call(JOY_BUTTON_DPAD_DOWN)
	check((_focus() as Button).text == "Map", "down leads to %s" % _focus())
	await button.call(JOY_BUTTON_A)
	check(game.interface.map_screen.visible and not game.menu.visible, "the menu does not lead to the map")
	await button.call(JOY_BUTTON_X)
	await button.call(JOY_BUTTON_A)
	check(game.interface.waypoint.is_finite(), "no waypoint from the gamepad")
	await button.call(JOY_BUTTON_B)
	await physics_frames(6)
	check(not get_tree().paused and not game.player.crouching, "the map did not close, or the button also made her crouch")
	await button.call(JOY_BUTTON_DPAD_UP)
	check(game.interface.phone.visible, "the phone did not open")
	await button.call(JOY_BUTTON_DPAD_UP)
	check(game.interface.phone.visible, "up put the phone away")
	await button.call(JOY_BUTTON_B)
	await physics_frames(6)
	check(not game.interface.phone.visible and not get_tree().paused, "the phone did not close")
	_world.queue_free()
	_clean()


func test_messages_keep_up_with_the_story() -> void:
	var finished: Array[StringName] = []
	var seen := 0
	for id in Story.ORDER + ([&""] as Array[StringName]):
		var now := Messages.received(finished).size()
		check(now >= seen, "messages went missing")
		seen = now
		for contact in Messages.contacts(finished):
			check(Messages.call_line(contact, finished).contains(": "), "%s says nothing" % contact)
		if id != &"":
			finished.append(id)
	check(seen == Messages.LIST.size(), "%d of %d messages ever arrive" % [seen, Messages.LIST.size()])
	for entry in Messages.LIST:
		check(entry.after == &"" or Story.MISSIONS.has(entry.after), "%s waits for an unknown job" % entry.id)


func test_camera_flies_and_comes_back() -> void:
	var game := await _start()
	var photo := game.interface.photo
	var view := get_viewport().get_camera_3d()
	photo.open()
	check(get_viewport().get_camera_3d() == photo._camera and get_tree().paused, "no free view")
	for i in 60:
		photo.move(Vector3(0, 2, 0))
	check(photo._camera.global_position.distance_to(game.player.global_position) <= PhotoMode.REACH + 0.1, "flew away")
	await photo.take()
	await _press(&"ui_cancel")
	await physics_frames(6)
	check(get_viewport().get_camera_3d() == view and not get_tree().paused, "the view did not come back")
	_world.queue_free()
	_clean()


func test_title_starts_continues_and_warns() -> void:
	_clean()
	var saved := Profile.new()
	saved.money = 4321
	saved.finished.assign([&"slack_water"])
	saved.weapons[&"pistol"] = {"loaded": 5, "reserve": 10}
	saved.outfit = {"id": &"lamp"}
	saved.wardrobe.append(&"lamp")
	saved.save(SAVE)
	for fresh: bool in [false, true]:
		var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
		world.game.director.save_path = SAVE
		add_child(world)
		check(not world.get_children().any(func(node: Node) -> bool: return node is TitleScreen), "the title got in the way of a test")
		var title := TitleScreen.over(world)
		world.add_child(title)
		await physics_frames(10)
		check(not world.game.hud.visible and title.is_front(), "the title is not in front")
		check((_focus() as Button).text == "Continue", "the focus is on %s" % _focus())
		await _press(&"pause")
		check(not world.game.menu.visible, "the pause menu opened over the title")
		title._show_settings()
		await _press(&"ui_cancel")
		check(title.visible and title.is_front() and _focus() != null, "settings did not lead back to the title")
		if fresh:
			title._new_game()
			check(Profile.restore(SAVE).money == 4321, "replaced the save without asking")
			check((_focus() as Button).text.begins_with("Keep"), "the safe answer is not the first")
			await get_tree().process_frame
			await _press(&"ui_down")
			await _press(&"ui_accept")
		else:
			title.show_title()
			await _press(&"ui_accept")
		await get_tree().create_timer(3.2).timeout
		var game := world.game
		check(not is_instance_valid(title), "the title is still there")
		check(game.hud.visible and not get_tree().paused and game.player.can_process(), "the game did not start")
		check(get_viewport().get_camera_3d() == game.player.rig.camera, "the view is not hers")
		check(game.profile.money == (250 if fresh else 4321) and Profile.restore(SAVE).money == game.profile.money, "money %d" % game.profile.money)
		check(game.player.weapons.size() == (1 if fresh else 2), "%d weapons" % game.player.weapons.size())
		check(game.player._model.look.outfit.has("ines_jacket" if fresh else "tee"), "wrong clothes")
		check(game.player.is_on_floor(), "she is not on the ground")
		world.queue_free()
		await physics_frames(3)
	_clean()
