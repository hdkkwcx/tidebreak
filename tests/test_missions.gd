extends TestCase

var _state := {"position": Vector3.ZERO, "in_car": false, "heat": 0}


func _mission() -> Mission:
	var mission := Mission.new()
	mission.id = &"trial"
	mission.reward = 300
	mission.steps = [
		{"goal": "Get to the van", "kind": "reach", "at": Vector3(50, 0, 0), "radius": 4.0},
		{"goal": "Drive to the slip", "kind": "reach", "at": Vector3(0, 0, 90), "radius": 6.0, "by_car": true, "checkpoint": true, "limit": 30.0},
		{"goal": "Load the crates", "kind": "flag", "flag": &"crate", "count": 2},
		{"goal": "Lose the patrol", "kind": "escape"},
	]
	mission.read_state = func() -> Dictionary: return _state
	mission.set_physics_process(false)
	add_child(mission)
	return mission


func test_steps_finish_in_order_and_pay_once() -> void:
	var mission := _mission()
	var paid := [0]
	mission.succeeded.connect(func(_id: StringName, reward: int) -> void: paid[0] += reward)
	mission.begin()
	mission.raise_flag(&"crate")
	_state.position = Vector3(50, 0, 0)
	mission.advance(0.1)
	_state.position = Vector3(0, 0, 90)
	mission.advance(0.1)
	check(mission.index == 1, "drive step finished on foot")
	_state.in_car = true
	mission.advance(0.1)
	mission.raise_flag(&"crate")
	mission.advance(0.1)
	check(mission.index == 2, "an early flag counted toward a later step")
	mission.raise_flag(&"crate")
	_state.heat = 2
	mission.advance(0.1)
	mission.advance(0.1)
	check(mission.running and paid[0] == 0, "finished while still wanted")
	_state.heat = 0
	mission.advance(0.1)
	mission.advance(0.1)
	check(not mission.running and paid[0] == 300, "paid %d" % paid[0])


func test_time_limit_fails_and_retry_uses_checkpoint() -> void:
	var mission := _mission()
	var reasons := []
	mission.failed.connect(func(reason: String) -> void: reasons.append(reason))
	mission.begin()
	_state.position = Vector3(50, 0, 0)
	mission.advance(0.1)
	mission.advance(31.0)
	check(reasons == ["Out of time"] and not mission.running, "reasons: %s" % [reasons])
	mission.retry()
	check(mission.running and mission.index == 1, "restarted at step %d" % mission.index)
	check(mission.time_left() > 29.0, "time limit not reset")
