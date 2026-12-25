extends TestCase
## Checks the story data, then plays every mission through with a scripted player.

const PLACES: Array[StringName] = [&"boatyard", &"safehouse", &"police_station", &"hospital", &"garage", &"gun_shop",
	&"clothes_shop", &"ferry_terminal", &"cable_car_base", &"cable_car_top", &"power_station", &"lighthouse"]


func _places() -> Dictionary[StringName, Transform3D]:
	var places: Dictionary[StringName, Transform3D] = {}
	for i in PLACES.size():
		places[PLACES[i]] = Transform3D(Basis(Vector3.UP, i * 0.7), Vector3(i * 150 - 800, 5, i * 40))
	return places


func test_every_step_is_complete() -> void:
	var needs := {"reach": ["place", "radius"], "use": ["place", "radius", "seconds"], "wait": ["seconds"], "flag": ["flag", "count"], "escape": ["heat"], "slip": ["place", "radius", "seen_goal"], "board": ["place", "berth", "boat"]}
	check(Story.ORDER.size() == 8 and Story.MISSIONS.size() == 8, "expected 8 missions")
	for id in Story.ORDER:
		check(PLACES.has(Story.MISSIONS[id].start), "%s starts nowhere" % id)
		for step: Dictionary in Story.MISSIONS[id].steps:
			check(needs.has(step.kind) and not step.goal.is_empty(), "%s: bad step %s" % [id, step])
			for key: String in needs.get(step.kind, []):
				check(step.has(key) or key == "place" and step.has("where"), "%s: '%s' lacks %s" % [id, step.goal, key])
			if step.has("place"):
				check(PLACES.has(step.place), "%s: unknown place %s" % [id, step.place])
			if step.has("berth"):
				check(Berths.JETTIES.has(step.berth), "%s: unknown jetty %s" % [id, step.berth])


func test_all_eight_missions_can_be_finished_in_order() -> void:
	var finished: Array[StringName] = []
	var earned := [0]
	while Story.next(finished) in Story.ORDER:
		var id := Story.next(finished)
		var mission := Story.build(id, _places())
		var state := {"position": Vector3(9999, 0, 0), "in_car": false, "heat": 0, "using": false}
		mission.read_state = func() -> Dictionary: return state
		mission.set_physics_process(false)
		add_child(mission)
		mission.succeeded.connect(func(_id: StringName, reward: int) -> void: earned[0] += reward)
		mission.begin()
		var guard := 0
		while mission.running and guard < 2000:
			guard += 1
			var step := mission.current()
			state.position = step.get("at", state.position)
			state.in_car = step.get("by_car", false)
			state.afloat = step.kind == "board"
			state.using = step.kind == "use"
			state.heat = 0
			state.seen = true  # the bonus for staying unseen is no part of the sum
			if step.kind == "flag":
				mission.raise_flag(step.flag)
			mission.advance(0.1)
		check(guard < 2000 and mission.index == mission.steps.size() - 1, "%s stuck at step %d" % [id, mission.index])
		finished.append(id)
		if finished.size() > 8:
			break
	check(finished.size() == 8 and earned[0] == 19600, "finished %d, earned %d" % [finished.size(), earned[0]])


func test_using_a_spot_must_be_held_and_on_foot() -> void:
	var mission := Mission.new()
	mission.steps = [{"goal": "Turn the valve", "kind": "use", "at": Vector3.ZERO, "radius": 3.0, "seconds": 2.0}]
	var state := {"position": Vector3.ZERO, "in_car": false, "heat": 0, "using": true}
	mission.read_state = func() -> Dictionary: return state
	mission.set_physics_process(false)
	add_child(mission)
	mission.begin()
	mission.advance(1.5)
	state.using = false
	mission.advance(0.1)
	state.using = true
	mission.advance(1.5)
	check(mission.running, "progress kept after letting go")
	state.in_car = true
	mission.advance(3.0)
	check(mission.running, "worked from inside a car")
	state.in_car = false
	mission.advance(2.1)
	check(not mission.running, "never finished")


func test_a_call_does_the_same_as_holding_the_button() -> void:
	var mission := Story.build(&"dead_reckoning", _places())
	var state := {"position": Vector3(9999, 0, 0), "in_car": false, "heat": 0, "using": false}
	mission.read_state = func() -> Dictionary: return state
	mission.set_physics_process(false)
	add_child(mission)
	var said: Array[String] = []
	mission.line_spoken.connect(func(who: String, _text: String) -> void: said.append(who))
	mission.begin(3)
	mission.advance(0.1)
	check(said.is_empty(), "%s spoke before the call" % [said])
	check(mission.ring(&"teodor") == "", "the job took a call to Teodor")
	check(mission.ring(&"oduya") == mission.current().away, "a call from the far side of town counted")
	mission.advance(0.1)
	check(mission.running, "finished from the far side of town")
	state.position = mission.current().at + Vector3(12, 0, 0)
	check(not mission.can_use(), "she can hold the button from 12 m away")
	check(mission.ring(&"oduya") == "done", "a call from the safehouse did not count")
	mission.advance(0.1)
	check(not mission.running and said == ["Oduya"], "running %s, spoke %s" % [mission.running, said])


func test_lines_that_answer_an_action_come_after_it() -> void:
	var mission := Mission.new()
	mission.steps = [{"goal": "Open it", "kind": "use", "at": Vector3.ZERO, "radius": 3.0, "seconds": 1.0, "lines": [["A", "before"]], "after": [["A", "done"]]},
		{"goal": "Go", "kind": "wait", "seconds": 1.0, "lines": [["A", "next"]]}]
	mission.read_state = func() -> Dictionary: return {"position": Vector3.ZERO, "in_car": false, "heat": 0, "using": true}
	mission.set_physics_process(false)
	add_child(mission)
	var said: Array[String] = []
	mission.line_spoken.connect(func(_who: String, text: String) -> void: said.append(text))
	mission.begin()
	mission.advance(0.5)
	check(said == ["before"], "%s" % [said])
	mission.advance(0.6)
	check(said == ["before", "done", "next"], "%s" % [said])
