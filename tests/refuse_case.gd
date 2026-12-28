class_name RefuseCase
extends RoundsCase
## A round of the refuse lorry from beginning to end, for the tests on either island.


## A whole round near a place, from the first sight of the lorry to its driving off. Answers with what went wrong.
func _collect(near: Vector3) -> String:
	await _stand(near)
	var game := _world.game
	if not await _send(&"refuse_lorry"):
		return "no lorry came"
	var call := _rounds.call as RefuseRound
	var run := [call]  # an array, because the call is freed on the way and a lambda may not hold it then
	var car := call.car
	if game.population._in_view(car.global_position):
		return "it appeared in her sight"
	var bins: Array[StreetThing] = call.bins.duplicate()
	for stop in call.stops:
		bins.append_array(stop.bins)
	var homes := bins.map(func(bin: StreetThing) -> Vector3: return bin.global_position)
	if bins.any(func(bin: StreetThing) -> bool: return game.population._in_view(bin.global_position)):
		return "she sees a bin appear"
	var wanted := call.stops.size() + 1
	var seen := {"stops": 0, "lift": 0.0, "press": 0.0, "wrong": "", "fast": 0.0}
	var stage := [CallOut.Stage.DRIVING]
	var spent := await _until(func() -> bool:
		if not is_instance_valid(run[0]) or run[0].stage >= CallOut.Stage.LEAVING:
			return true
		if run[0].stage != stage[0]:
			stage[0] = run[0].stage
			if stage[0] == CallOut.Stage.WORKING:
				seen.stops += 1
				seen.wrong = _stands_badly(car, call.way) if seen.wrong == "" else seen.wrong
		seen.lift = maxf(seen.lift, -car.model.extras[&"Lift"].rotation.x)
		seen.press = maxf(seen.press, -car.model.extras[&"Hopper"].rotation.x)
		if run[0].served > 0:
			seen.fast = maxf(seen.fast, car.speed)
		return false, 420.0)
	var kerb := call.kerb if is_instance_valid(run[0]) else -1.0
	var trouble := call.trouble if is_instance_valid(run[0]) else "?"
	var tipped := call.tipped if is_instance_valid(run[0]) else -1
	print("     %v: %d of %d stops, %d of %d bins, %.0f s, kerb %.2f, %.1f m/s between stops %s" % [near.snappedf(1), seen.stops, wanted, tipped, bins.size(), spent, kerb, seen.fast, trouble])
	if seen.stops != wanted or tipped != bins.size() or trouble != "":
		return "%d of %d stops, %d of %d bins: %s" % [seen.stops, wanted, tipped, bins.size(), trouble]
	if seen.wrong != "":
		return seen.wrong
	if seen.lift < 2.0 or seen.press < 0.3 or not is_zero_approx(car.model.extras[&"Lift"].rotation.x):
		return "its tail did not work, or is up still"
	for i in bins.size():
		if not bins[i].is_upright() or bins[i].held or bins[i].global_position.distance_to(homes[i]) > 0.4:
			return "bin %d of %d is not back in its place: %.1f m off at %v, upright %s, held %s, %d given up" % [i + 1, bins.size(), bins[i].global_position.distance_to(homes[i]),
				bins[i].global_position.snappedf(0.1), bins[i].is_upright(), bins[i].held, call.left_full if is_instance_valid(call) else -1]
	if _crews() > 0 or Occupant.of(car) == null or car.get_node_or_null(CallOut.MATE) == null:
		return "somebody was left behind"
	var stood := car.global_position
	var gone := [car]
	var off := await _until(func() -> bool: return (not is_instance_valid(run[0]) or run[0].stage == CallOut.Stage.OVER) and (not is_instance_valid(gone[0]) or gone[0].global_position.distance_to(stood) > 30.0), 40.0)
	if off == INF:
		return "it does not drive off"
	return "" if TrafficDriver.kept_clear.is_empty() else "room is still kept behind it"


func _stands_badly(car: Car, way: Dictionary) -> String:
	var facts := _world.game.map.info[way.road]
	var here := _world.game.graph.nearest_road(car.global_position)
	if here.road != way.road or here.along < facts.trims[0] + 4.0 or here.along > _world.game.graph.roads[here.road].length - facts.trims[1] - 4.0:
		return "it stands in a junction"
	return "it stands on the rails" if _rounds.on_rails(car.global_position) else ""


func _round(places: Array[Vector3]) -> void:
	for near in places:
		var wrong := await _collect(near)
		check(wrong == "", "%v: %s" % [near.snappedf(1), wrong])
		if is_instance_valid(_rounds.call):
			_rounds.call.queue_free()
		_rounds.call = null
		for node in _world.game.rescue.get_children():
			if node is StreetThing:
				node.queue_free()
		await _sweep([&"refuse_lorry"])
