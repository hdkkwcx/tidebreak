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
	var needs := {"reach": ["place", "radius"], "use": ["place", "radius", "seconds"], "wait": ["seconds"], "flag": ["flag", "count"], "escape": ["heat"]}
	check(Story.ORDER.size() == 8 and Story.MISSIONS.size() == 8, "expected 8 missions")
	for id in Story.ORDER:
		check(PLACES.has(Story.MISSIONS[id].start), "%s starts nowhere" % id)
		for step: Dictionary in Story.MISSIONS[id].steps:
			check(needs.has(step.kind) and not step.goal.is_empty(), "%s: bad step %s" % [id, step])
			for key: String in needs.get(step.kind, []):
				check(step.has(key), "%s: '%s' lacks %s" % [id, step.goal, key])
			if step.has("place"):
				check(PLACES.has(step.place), "%s: unknown place %s" % [id, step.place])


func test_all_eight_missions_can_be_finished_in_order() -> void:
	var finished: Array[StringName] = []
	var earned := [0]
	while Story.next(finished) != &"":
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
			state.using = step.kind == "use"
			state.heat = 0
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
