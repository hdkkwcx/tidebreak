extends SkelmarCase
## Tractors and trailers in the yards of Landfall: ready to take, coupled by a key, cleared away, sold and saved without their trailer.

const TICKS := 120


func _site(id: StringName) -> Transform3D:
	return _world.game.places[id]


## She stands in a yard, and what belongs there has been put out.
func _visit(id: StringName, at := Vector3(4, 0.3, 8)) -> TrailerYard:
	var front := _site(id)
	_world.load_around(front.origin)
	if _world.game.player.car:
		_world.game.player.leave_car()
	_world.game.player.place(front * Transform3D(Basis(Vector3.UP, PI), at))
	await physics_frames(TICKS * 2)
	return _world.game.yard


func _press() -> void:
	var event := InputEventAction.new()
	event.action = &"interact"
	event.pressed = true
	_world.game.interface._unhandled_input(event)


func _hint() -> String:
	var found := _world.game.hud.prompts.filter(func(one: Array) -> bool: return "railer" in String(one[1]) or "plate" in String(one[1]) or "askew" in String(one[1]))
	return found[0][1] if not found.is_empty() else ""


func test_they_stand_ready_in_both_yards() -> void:
	await _open(11.0)
	_world.lorries.stopped = true
	for id: StringName in [&"container_depot", &"lorry_park"]:
		var yard := await _visit(id)
		var near := yard.stands.filter(func(stand: TrailerYard.Stand) -> bool: return stand.at.origin.distance_to(_site(id).origin) < 90.0)
		check(not near.is_empty(), "no stands at %s" % id)
		for stand: TrailerYard.Stand in near:
			check(stand.here.size() == (2 if stand.what == &"pair" else 1), "%s: nothing at the stand for a %s" % [id, stand.what])
			for one in stand.here:
				check(one.global_basis.y.y > 0.995 and one.linear_velocity.length() < 0.05 and one.health > one.spec.health * 0.99, "%s: a %s stands badly: up %.3f, %.2f m/s, %.0f" % [id, one.spec.id, one.global_basis.y.y, one.linear_velocity.length(), one.health])
				check(one.global_position.distance_to(stand.at.origin) < (13.0 if stand.what == &"pair" else 0.5), "%s: it has moved %.1f m" % [id, one.global_position.distance_to(stand.at.origin)])
				var query := PhysicsShapeQueryParameters3D.new()
				var box := BoxShape3D.new()
				box.size = one.body_size - Vector3(0.0, 1.2, 0.0)
				query.shape = box
				query.transform = one.global_transform.translated_local(Vector3.UP * (one.body_size.y * 0.5 + 0.5))
				query.collision_mask = 0b1101
				query.exclude = [one.get_rid()]
				for hit in one.get_world_3d().direct_space_state.intersect_shape(query, 4):
					if hit.collider != (one as Tractor).trailer if one is Tractor else hit.collider is not Tractor:
						check(false, "%s: the %s stands in %s" % [id, one.spec.id, hit.collider])
	check(_world.game.player.nearest_car() is not Trailer, "she can get into a trailer")


## The whole of it with her keys: back up to a trailer, couple, drive off, stop, and leave it.
func test_the_key_couples_and_parts() -> void:
	await _open(11.0)
	_world.lorries.stopped = true
	var yard := await _visit(&"container_depot")
	var tractor: Tractor = yard.stands.filter(func(stand: TrailerYard.Stand) -> bool: return stand.what == &"tractor")[0].here[0]
	var trailer: Trailer = yard.stands.filter(func(stand: TrailerYard.Stand) -> bool: return stand.what == &"trailer")[1].here[0]
	check(yard.offered() == &"" and yard.words().is_empty(), "something is offered on foot")
	_world.game.player.enter_car(tractor)
	var ahead := trailer.global_transform.orthonormalized()
	tractor.global_transform = ahead.translated_local(trailer.spec.kingpin * Vector3(1, 0, 1) - tractor.spec.fifth_wheel * Vector3(1, 0, 1) + Vector3(0.1, 0.05, -4.0))
	tractor.linear_velocity = Vector3.ZERO
	await physics_frames(TICKS)
	check(_hint().begins_with("The trailer's pin is ") and _hint().contains(" m behind"), "the hint is '%s'" % _hint())
	_press()
	check(tractor.trailer == null, "it couples from afar")
	Input.action_press("brake", 0.5)
	var backed := 0
	while tractor.refusal(trailer) == "far" and backed < TICKS * 20:
		await physics_frames(1)
		backed += 1
	check(yard.offered() == &"", "it is offered while it rolls")
	Input.action_release("brake")
	Input.action_press("handbrake")
	await physics_frames(TICKS)
	Input.action_release("handbrake")
	check(_hint() == "Couple the trailer", "standing under it the hint is '%s', and the refusal '%s'" % [_hint(), tractor.refusal(trailer)])
	_press()
	check(tractor.trailer == trailer, "the key does not couple them")
	await physics_frames(TICKS * 3)
	check(trailer.legs == 0.0 and tractor.plate().distance_to(trailer.pin()) < 0.02, "legs %.1f, %.3f m apart" % [trailer.legs, tractor.plate().distance_to(trailer.pin())])
	check(_hint() == "Uncouple the trailer", "standing with it the hint is '%s'" % _hint())
	var from := trailer.global_position
	Input.action_press("accelerate")
	await physics_frames(TICKS * 3)
	check(_hint() == "" and yard.offered() == &"", "'%s' is offered on the move" % _hint())
	_press()
	check(tractor.trailer == trailer and not tractor.letting_go, "it uncouples on the move")
	Input.action_release("accelerate")
	Input.action_press("handbrake")
	await physics_frames(TICKS * 4)
	Input.action_release("handbrake")
	check(from.distance_to(trailer.global_position) > 3.0, "it has not come along")
	_press()
	await physics_frames(TICKS * 3)
	check(tractor.trailer == null and trailer.legs == 1.0 and trailer.global_basis.y.y > 0.998, "it is not left standing on its legs")
	from = trailer.global_position
	Input.action_press("accelerate")
	await physics_frames(TICKS * 2)
	Input.action_release("accelerate")
	check(trailer.global_position.distance_to(from) < 0.05, "it goes along %.2f m though it is let go" % trailer.global_position.distance_to(from))
	_world.game.player.leave_car()


func test_what_is_left_behind_goes_unseen() -> void:
	await _open(11.0)
	_world.lorries.stopped = true
	var yard := await _visit(&"container_depot")
	var tractor := Car.create(&"tractor") as Tractor
	var road := _world.atlas.road_between("S.S2", "S.S4")
	var pair := _world.lorries.put(Vector2i(road, 1), 60.0, true)
	tractor.free()
	tractor = pair.tractor
	var trailer := pair.trailer
	await physics_frames(TICKS)
	_world.game.player.enter_car(tractor)
	await physics_frames(TICKS)
	check(_world.lorries.pairs.is_empty() and not trailer.has_meta(&"in_traffic"), "it still counts as traffic with her at the wheel")
	check(not is_instance_valid(pair.driver), "its driver still steers")
	check(tractor.trailer == trailer, "the trailer is lost when she takes it")
	tractor.handbrake = true
	await physics_frames(TICKS * 3)
	_world.game.player.leave_car()
	await physics_frames(TICKS)
	check(is_instance_valid(tractor) and is_instance_valid(trailer), "they vanish beside her")
	# Tipped, and she goes away.
	tractor.part()
	trailer.global_transform = trailer.global_transform.rotated_local(Vector3.BACK, PI * 0.5).translated(Vector3.UP * 1.5)
	await physics_frames(TICKS)
	_world.game.player.place(Transform3D(Basis.IDENTITY, trailer.global_position + Vector3(-12, 0.5, -60)))
	await physics_frames(TICKS)
	check(is_instance_valid(trailer) and trailer.is_tipped(), "it is gone too soon")
	var home := _site(&"court_gardens").origin
	_world.load_around(home)
	_world.game.player.place(Transform3D(Basis.IDENTITY, home + Vector3.UP * 0.5))
	await physics_frames(TICKS * 3)
	check(not is_instance_valid(trailer), "the trailer lies there for ever")
	check(not is_instance_valid(tractor), "the tractor stands there for ever")
	check(get_tree().get_nodes_in_group("trailers").is_empty(), "%d trailers are left where nobody is" % get_tree().get_nodes_in_group("trailers").size())


## In the garage, sold, or out of a save a tractor is alone, and an older save knows nothing of all this.
func test_it_is_kept_without_its_trailer() -> void:
	await _open(11.0)
	_world.lorries.stopped = true
	await _visit(&"lorry_park", Vector3(20, 0.3, 30))
	var yard := _world.game.yard
	var stand: TrailerYard.Stand = yard.stands.filter(func(one: TrailerYard.Stand) -> bool: return one.what == &"pair")[0]
	var tractor: Tractor = stand.here[0]
	var trailer: Trailer = stand.here[1]
	_world.game.player.enter_car(tractor)
	await physics_frames(TICKS)
	var kept := CarShop.describe(tractor)
	check(kept.type == &"tractor" and not str(kept).contains("trailer"), "the garage writes down %s" % kept)
	tractor.handbrake = true
	_world.game.player.leave_car()
	tractor.queue_free()
	await physics_frames(TICKS * 2)
	check(is_instance_valid(trailer) and trailer.legs == 1.0 and trailer.global_basis.y.y > 0.998 and trailer.linear_velocity.length() < 0.02, "the trailer does not stay on its legs when the tractor goes into the garage")
	var again := CarShop.bring_out(kept, _site(&"lorry_park") * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 20)), _world.game) as Tractor
	await physics_frames(TICKS)
	check(again != null and again.trailer == null and again.global_basis.y.y > 0.99, "it comes out wrong")
	again.queue_free()
	await _close()
