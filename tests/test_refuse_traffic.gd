extends RoundsCase
## The refuse lorry in a narrow street that others want to use as well.


func _init() -> void:
	save = "user://refuse_traffic_test.save"


## A narrow street with traffic: whoever comes up behind waits or goes past, nobody hits the loader, and no junction is blocked.
func test_in_traffic() -> void:
	await _open(Vector3(-60, 25, 150))
	var population := _world.game.population
	population.max_cars = 26
	await physics_frames(TICKS * 8)
	check(_rounds.send(&"refuse_lorry"), "no lorry came")
	var run := [_rounds.call]
	var car: Car = run[0].car
	var stuck := {}
	var worst := [0.0]
	var waited := {}
	var passed := {}
	var last := {"trouble": "", "tipped": 0, "left": 9, "crew": "", "at": Vector3.ZERO}
	var spent := await _until(func() -> bool:
		if is_instance_valid(run[0]):
			last.trouble = run[0].trouble
			last.tipped = run[0].tipped
			last.left = run[0].stops.size()
			last.crew = "" if run[0].crew.is_empty() else "%s, %s" % [run[0].crew[0].mood, run[0].crew[0].doing]
		if not is_instance_valid(run[0]) or run[0].stage >= CallOut.Stage.LEAVING:
			return true
		for other in population.cars:
			if not is_instance_valid(other) or other.wrecked or not other.engine_on:
				continue
			var still := absf(other.speed) < 0.3
			var local := car.global_transform.affine_inverse() * other.global_position
			var in_way: bool = Array(population.graph.junctions).any(func(at: Vector3) -> bool: return at.distance_to(other.global_position) < 5.0) if still and local.length() < 90.0 else false
			stuck[other] = stuck.get(other, 0.0) + 0.05 if in_way else 0.0
			if stuck[other] > worst[0]:
				worst[0] = stuck[other]
				last.at = local
			if run[0].stage == CallOut.Stage.WORKING and absf(local.x) < 3.0 and local.z > 0.0 and local.z < 40.0 and still:
				waited[other] = true
			if run[0].stage == CallOut.Stage.WORKING and absf(local.x) < 7.0 and absf(local.z) < 3.0:
				passed[other] = true
		return false, 420.0)
	print("     %.0f s, %d cars waited behind it, %d went past, at most %.0f s in a junction (%v from it), %d bins, %d stops left, crew %s %s" % [spent, waited.size(), passed.size(), worst[0], last.at.snappedf(1), last.tipped, last.left, last.crew, last.trouble])
	check(spent < 420.0 and last.trouble == "" and last.left == 0 and is_instance_valid(run[0]), "the round came to grief: %s, crew %s" % [last.trouble, last.crew])
	check(worst[0] < 20.0, "a car stood in a junction for %.0f s" % worst[0])
	check(car.health > car.spec.health * 0.97, "somebody ran into it")
	await _close()
