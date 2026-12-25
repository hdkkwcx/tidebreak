extends TestCase
## Loads for the other island: offered on both sides once the bridge is open, kept when she quits, and paid by what arrives.

const TICKS := 120
const SAVE := "user://test_long_haul.save"

var _world: PortMaren


func _start(at: Vector3) -> Game:
	PortMaren.alone = false
	_world = load("res://scenes/port_maren.tscn").instantiate()
	_world.game.director.save_path = SAVE
	add_child(_world)
	_world.game.population.max_cars = 0
	_world.game.population.max_people = 0
	_world.load_around(Vector3(SkelmarMap.MIDDLE.x, 0, SkelmarMap.MIDDLE.y))
	PortMaren.alone = true
	_world.load_around(at)
	_world.game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.3))
	await physics_frames(20)
	return _world.game


func _offer(game: Game) -> Dictionary:
	game.jobs.refresh()
	var found := game.jobs.offers.filter(func(offer: Dictionary) -> bool: return offer.id == &"haul")
	return found[0] if not found.is_empty() else {}


func test_a_load_goes_over_the_bridge_either_way() -> void:
	var game := await _start(Vector3(2748, 14.0, 246))
	check(_offer(game).is_empty(), "a load for a bridge that is shut")
	game.profile.finished.assign(Story.ORDER)
	for place: StringName in [&"container_depot", &"ferry_terminal"]:
		var at: Vector3 = game.places[place] * Story.STAND
		_world.load_around(at)
		game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.3))
		await physics_frames(5)
		var offer := _offer(game)
		check(not offer.is_empty(), "nothing to haul from %s" % place)
		if offer.is_empty():
			continue
		check(offer.pay > 1200 and offer.pay < 3200, "pays %d" % offer.pay)
		var before := game.profile.money
		(offer.start as Callable).call()
		await physics_frames(TICKS)
		var lorry := game.jobs._target
		check(lorry.spec.id == &"lorry" and not lorry.wrecked and lorry.global_basis.y.y > 0.95, "the lorry does not stand well at %s" % lorry.global_position)
		check(lorry.global_position.distance_to(at) < 60.0, "it waits %.0f m from the yard" % lorry.global_position.distance_to(at))
		if game.player.car:
			game.player.leave_car()
		game.player.enter_car(lorry)
		await physics_frames(10)
		check(game.director.mission.index == 1, "step %d in the lorry" % game.director.mission.index)
		lorry.health *= 0.8
		await physics_frames(3)
		var goal: Vector3 = game.director.mission.current().at
		check(goal.distance_to(at) > 1500.0, "the goal is on the same island")
		_world.load_around(goal)
		lorry.global_transform = Transform3D(Basis.IDENTITY, goal + Vector3.UP * 0.8)
		lorry.linear_velocity = Vector3.ZERO
		await physics_frames(TICKS)
		check(game.director.mission == null, "not delivered")
		var paid := game.profile.money - before
		check(paid > offer.pay * 0.7 and paid < offer.pay * 0.9, "a fifth broken, %d of %d paid" % [paid, offer.pay])
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
