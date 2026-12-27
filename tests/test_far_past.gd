extends SkelmarCase
## What the bank on Skelmar remembers can be found: the spot is free, and she is offered it.

func test_the_past_of_the_bank() -> void:
	var world := await _open(11.0, true)
	var game := world.game
	await _enter(&"bank")
	await physics_frames(200)
	var stories: SideStories = game.town.part(SideStories)
	var spots: Array = game.town.fixtures.all.filter(func(one: Fixtures.Fixture) -> bool: return one.use.get_object() == stories and one.place == &"bank")
	check(spots.size() == 1, "%d spots in the bank" % spots.size())
	if spots.size() != 1:
		return
	var spot: Fixtures.Fixture = spots[0]
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.31
	capsule.height = 1.78
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.transform.origin = spot.at + Vector3.UP * 0.96
	query.collision_mask = 1 | 2
	query.exclude = [game.player.get_rid()]
	check(world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), "something stands on the spot")
	var away := (spot.toward - spot.at) * Vector3(1, 0, 1)
	game.player.place(Transform3D(Basis.looking_at(away.normalized(), Vector3.UP), spot.at + Vector3.UP * 0.05))
	await physics_frames(3)
	check(game.town.fixtures.found() == spot, "she is offered something else")
	stories._find(&"bank")
	await physics_frames(3)
	check(Pasts.knows(game.town.book, &"bank") and game.town.fixtures.found() != spot, "it can be found twice")
