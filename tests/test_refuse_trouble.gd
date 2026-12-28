extends RoundsCase
## What can come between the refuse lorry and its bins: Ines, and a race. For the traffic see test_refuse_traffic.


func _init() -> void:
	save = "user://refuse_trouble_test.save"


## Ines gets in while a bin hangs on the comb: driver and loader run, the bin falls into the street, and the tail comes down.
func test_the_lorry_can_be_taken() -> void:
	await _open(Vector3(250, 8, 230))
	for ride: bool in [false, true]:  # with the loader in the street, and on his step
		check(_rounds.send(&"refuse_lorry"), "no lorry came")
		var call := _rounds.call as RefuseRound
		var car := call.car
		await _until(func() -> bool: return call._lift > 0.9 if not ride else call.served == 1 and car.speed > 2.0, 150.0)
		check(call._lift > 0.9 or ride and call.stage == CallOut.Stage.DRIVING, "it never got that far")
		var before := _runners()
		var bins := call.put_out.duplicate()
		car.linear_velocity = Vector3.ZERO
		_world.game.player.enter_car(car)
		await physics_frames(120)
		check(car.driver == _world.game.player and not is_instance_valid(call), "taking it went wrong")
		check(is_zero_approx(car.model.extras[&"Lift"].rotation.x) and not car.beacons, "its tail is up still, or its lamps flash")
		check(_runners() - before == 2, "%d of two run away" % (_runners() - before))
		check(car.get_node_or_null(CallOut.MATE) == null and _crews() == 0 and TrafficDriver.kept_clear.is_empty(), "something is left of the round")
		check(bins.all(func(bin: Variant) -> bool: return not is_instance_valid(bin) or not bin.held and bin.collision_layer != 0 and bin.get_parent() == _world.game.rescue), "a bin hangs in the air")
		check(car.find_children("*", "TrafficDriver", false, false).is_empty(), "somebody else is still at its wheel")
		_world.game.player.leave_car()
		await _sweep([&"refuse_lorry"])
		_rounds.call = null
		_rounds._emptied.clear()
		await _stand(Vector3(250, 8, 230))
	await _close()


func _runners() -> int:
	return get_tree().get_nodes_in_group("pedestrians").filter(func(who: Node) -> bool: return (who as Pedestrian).mood == Pedestrian.Mood.FLEE and not who.is_queued_for_deletion()).size()


## A race is called in the middle of a round: the lorry gets out of the way, with its loader.
func test_it_makes_way_for_a_race() -> void:
	await _open(Vector3(250, 8, 230))
	check(_rounds.send(&"refuse_lorry"), "no lorry came")
	var call := _rounds.call as RefuseRound
	await _until(func() -> bool: return call.crew.size() == 1 and call._taken != null, 100.0)
	_world.game.races.running = &"test"
	var gone := await _until(func() -> bool: return not is_instance_valid(_rounds.call) or _rounds.call.stage == CallOut.Stage.OVER, 60.0)
	check(gone < 60.0 and _crews() == 0 and TrafficDriver.kept_clear.is_empty(), "it is still in the way of the race")
	_world.game.races.running = &""
	await _close()
