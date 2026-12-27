extends PlaceCase
## The pad on Long Acre, which has to be paid for. On its own because it needs the second island.


func _craft(kind: StringName, at: Transform3D) -> Aircraft:
	var craft := Car.create(kind) as Aircraft
	craft.transform = at
	_world.game.add_child(craft)
	return craft


## Port Maren with nothing of hers on any pad.
func _fresh() -> Game:
	PortMaren.alone = false
	var game := (await _open()).game
	PortMaren.alone = true
	game.heat.clear()
	if game.player.car:
		game.player.leave_car()
	for node in get_tree().get_nodes_in_group("aircraft"):
		node.free()
	game.profile.hangar.clear()
	game.profile.pads.clear()
	game.profile.money = 20000
	return game


func _above(pad: StringName, high: float) -> Transform3D:
	return _world.game.helipads._frames[pad] * Transform3D(Basis.IDENTITY, Vector3(0, high, 0))


## Stands at the box in a pad's corner.
func _at_post(pad: StringName) -> void:
	_world.game.player.place(_world.game.helipads._frames[pad] * Transform3D(Basis.IDENTITY, Helipads.POST + Vector3(-1.2, 0.05, 0)))
	await physics_frames(4)


func test_the_second_pad_has_to_be_paid_for() -> void:
	var game := await _fresh()
	var world := _world
	world._have_skelmar()
	game.profile.finish(Story.ORDER[-1])  # with the bridge shut, the wind blows everybody back
	await physics_frames(120)
	check(not Sea.waters.is_empty(), "the way to Skelmar is still shut")
	world.load_around(game.helipads._frames[Helipads.ACRE].origin)
	var craft := _craft(&"dipper", _above(Helipads.ACRE, 0.1))
	game.player.enter_car(craft)
	await physics_frames(420)
	check(craft.grounded_wheels == 4 and absf(craft.global_position.y - game.helipads._frames[Helipads.ACRE].origin.y) < 0.3, "it stands on %d at %s" % [craft.grounded_wheels, craft.global_position])
	check(game.profile.hangar.is_empty(), "kept on a pad that is not hers")
	game.player.leave_car()
	await _at_post(Helipads.ACRE)
	game.counters.use(game.counters.offered())
	check(game.profile.pads == [Helipads.ACRE] and game.profile.money == 5000, "%s for %d" % [game.profile.pads, 20000 - game.profile.money])
	await physics_frames(300)
	check(game.profile.hangar.size() == 1, "not kept after the pad was bought")
	world.load_around(Helipads.yard_frame().origin)
