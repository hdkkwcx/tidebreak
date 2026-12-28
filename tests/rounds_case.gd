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


## Puts Ines on the ground at a place, with everything round it there.
func _stand(at: Vector3) -> void:
	_world.load_around(at)
	var ground := _world.atlas.height(at.x, at.z)
	_world.game.player.place(Transform3D(Basis.IDENTITY, Vector3(at.x, maxf(ground, at.y) + 0.6, at.z)))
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


func _crews() -> int:
	return get_tree().get_nodes_in_group("pedestrians").filter(func(who: Node) -> bool: return who is CrewMember and (who as CrewMember).on_duty and not who.is_queued_for_deletion()).size()


## Everybody and everything of a kind out of the streets again.
func _sweep(ids: Array[StringName]) -> void:
	for node in get_tree().get_nodes_in_group("cars"):
		if (node as Car).spec.id in ids:
			_world.game.population.cars.erase(node)
			node.queue_free()
	await physics_frames(3)
