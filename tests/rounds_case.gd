class_name RoundsCase
extends TestCase
## Both islands with streets kept empty, for tests of the van and the refuse lorry. Nothing sets out by itself: see `Rounds.is_busy`.

const TICKS := 120

var save := ""  # each file has its own
var _world: PortMaren
var _rounds: Rounds


func _open(at: Vector3, hour := 8.0, day := 1) -> void:
	if _world == null:
		_clean()
		PortMaren.alone = false
		_world = PortMaren.new()
		_world.game.director.save_path = save
		_world.game.profile.finished.append(Story.ORDER[-1])
		_world.game.population.max_cars = 0
		_world.game.population.max_people = 0
		add_child(_world)
		PortMaren.alone = true
		_world.day.hours_per_second = 0.0
		_world.day.weather.set_now(&"clear", false)
		if at.x > PortMaren.FAR_SIDE:
			_world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
		_rounds = _world.rounds
	_world.game.profile.day = day
	_world.game.profile.hour = hour
	_world.day.hour = hour
	await _stand(at)


## Sends one out. It looks at a few streets at a time, and the game too asks again and again.
func _send(what: StringName) -> bool:
	for i in 20:
		if _rounds.send(what):
			return true
		await physics_frames(1)
	return false


## Puts Ines on the ground at a place, with everything round it there. Tests run faster than the streets load, and nothing is
## sent over ground that is still missing. If the place is in a road she stands beside it: whoever comes along there waits for her.
func _stand(at: Vector3) -> void:
	_world.load_around(at)
	_world.city_at(at).load_around(at, City.LOAD_DISTANCE)
	var ground := maxf(_world.atlas.height(at.x, at.z), at.y)
	var game := _world.game
	for near in WayIn.stops(game.graph, at, 16.0):
		var facts := game.map.info[near.road]
		var lane := game.graph.lane_transform(near.road, near.from_a, 0, near.along)
		var off := (lane.affine_inverse() * at).x + game.graph.roads[near.road].lane_width * 0.5  # from the middle of the road
		if off >= 0.0 and off < facts.half_width + 0.5 and absf(lane.origin.y - at.y) < 8.0:
			at = lane.origin + lane.basis.x * (facts.half_width + maxf(facts.pavement * 0.6, 1.0) - game.graph.roads[near.road].lane_width * 0.5)
			ground = at.y
			break
	game.player.place(Transform3D(Basis.IDENTITY, Vector3(at.x, ground + 0.6, at.z)))
	await physics_frames(20)


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save + suffix):
			DirAccess.remove_absolute(save + suffix)


func _exit_tree() -> void:
	_clean()


func _close() -> void:
	_world.queue_free()
	_world = null
	await physics_frames(3)
	check(TrafficDriver.kept_clear.is_empty(), "room is still kept behind a vehicle that is gone")


func _until(condition: Callable, seconds: float) -> float:
	for tick in int(seconds * TICKS / 6.0):
		if condition.call():
			return tick * 6.0 / TICKS
		await physics_frames(6)
	return INF


## The same for something that a round comes to. False, and a failure, if the round ended by itself before that.
func _until_round(call: StreetRound, condition: Callable, seconds: float) -> bool:
	var run := [call]  # an array, because a lambda may not hold a call that has been freed
	await _until(func() -> bool: return not is_instance_valid(run[0]) or condition.call(), seconds)
	check(is_instance_valid(run[0]), "the round ended by itself")
	return is_instance_valid(run[0])


func _crews() -> int:
	return get_tree().get_nodes_in_group("pedestrians").filter(func(who: Node) -> bool: return who is CrewMember and (who as CrewMember).on_duty and not who.is_queued_for_deletion()).size()


## Everybody and everything of a kind out of the streets again.
func _sweep(ids: Array[StringName]) -> void:
	for node in get_tree().get_nodes_in_group("cars"):
		if (node as Car).spec.id in ids:
			_world.game.population.cars.erase(node)
			node.queue_free()
	await physics_frames(3)
