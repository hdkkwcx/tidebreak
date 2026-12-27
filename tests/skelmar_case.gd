class_name SkelmarCase
extends TestCase
## Both islands with empty streets, for tests of the rooms on Skelmar.

var _world: PortMaren


func _path() -> String:
	return "user://%s.save" % get_script().resource_path.get_file()


## saved: the game was saved in the capital of Skelmar, so that the island is there before the town. base: with the third island.
func _open(hour := 11.0, saved := false, base := false) -> PortMaren:
	if _world == null:
		for ending: String in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_path() + ending))
		if saved:
			var profile := Profile.new()
			profile.position = Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y)
			profile.finished.assign(Story.ORDER)
			profile.hour = hour
			profile.save(_path())
		PortMaren.alone = false
		PortMaren.without_base = not base
		_world = load("res://scenes/port_maren.tscn").instantiate()
		_world.game.director.save_path = _path()
		_world.game.profile.finished.assign(Story.ORDER)
		add_child(_world)
		_world.game.population.max_cars = 0
		_world.game.population.max_people = 0
		_world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
		if base:
			_world._have_sollen()
		PortMaren.alone = true
		PortMaren.without_base = true
	_at(hour)
	await physics_frames(10)
	return _world


func _at(hour: float, day := -1) -> void:
	_world.day.hour = hour
	_world.game.profile.hour = hour
	_world.day.hours_per_second = 0.0
	if day >= 0:
		_world.game.profile.day = day


func _close() -> void:
	_world.queue_free()
	_world = null
	await physics_frames(3)


## Loads what is round a room and stands her well away from its counter, so that whoever serves there can come in.
func _enter(place: StringName) -> Transform3D:
	var door: Transform3D = _world.atlas.interiors[place].door
	_world.load_around(door.origin)
	_world.game.prepare_ground.call(door.origin)
	_world.game.player.place(door * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -14)))
	await physics_frames(60)
	return door


func _stand(fixture: Fixtures.Fixture) -> void:
	var away := fixture.toward - fixture.at
	away.y = 0.0
	_world.game.player.place(Transform3D(Basis.looking_at(away.normalized(), Vector3.UP), fixture.at + Vector3.UP * 0.05))
	await physics_frames(3)


## The one whose words begin like this now, or null.
func _find(place: StringName, words: String) -> Fixtures.Fixture:
	for one in _fixtures(place):
		var said: Array = one.words.call()
		if said.size() > 1 and (said[1] as String).begins_with(words):
			return one
	return null


func _fixtures(place: StringName) -> Array[Fixtures.Fixture]:
	var out: Array[Fixtures.Fixture] = []
	for one in _world.game.town.fixtures.all:
		if one.place == place:
			out.append(one)
	return out


## Stands at it, checks that this very thing has the button, and uses it.
func _use(place: StringName, words: String) -> bool:
	var one := _find(place, words)
	check(one != null, "%s: nowhere to '%s'" % [place, words])
	if one == null:
		return false
	await _stand(one)
	var found := _world.game.town.fixtures.found()
	check(found == one, "%s: '%s' does not get the button, but %s" % [place, words, found.words.call() if found else "nothing"])
	check(_world.game.counters.offered() == &"town", "%s: another counter has the button at '%s'" % [place, words])
	_world.game.counters.use(&"town")
	return true


## The spot is free for somebody as wide as she is.
func _is_free(at: Vector3) -> String:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = at + Vector3.UP * 0.98
	query.collision_mask = 1 | 2
	query.exclude = [_world.game.player.get_rid()]
	for hit in _world.get_world_3d().direct_space_state.intersect_shape(query, 3):
		return "%s" % hit.collider.name
	return ""
