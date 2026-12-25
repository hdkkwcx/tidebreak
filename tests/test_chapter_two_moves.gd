extends TestCase
## What moves by itself in chapter two, watched the whole way: the car she follows, the barge, and the tide on the causeway.

const TICKS := 120
const SAVE := "user://test_chapter_two_moves.save"

var _world: PortMaren


func _start(at: Vector3) -> Game:
	PortMaren.alone = false
	_world = load("res://scenes/port_maren.tscn").instantiate()
	_world.game.director.save_path = SAVE
	add_child(_world)
	_world.game.population.max_cars = 0
	_world.game.population.max_people = 0
	_world.game.profile.finished.assign(Story.ORDER)
	_world.load_around(at)
	PortMaren.alone = true
	_world.game.player.place(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.3))
	await physics_frames(20)
	return _world.game


func _clean() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


func test_the_courts_man_gets_where_he_is_going() -> void:
	var game := await _start(Vector3(4125, 28.2, -283))
	var director := game.director
	director.start(&"missing_page")
	var index := 0
	while not director.mission.steps[index].has("shadow"):
		index += 1
	director.mission.begin(index)
	await physics_frames(5)
	var shadow := director.quarry as Shadow
	game.player.enter_car(shadow.loan)
	shadow.loan.set_physics_process(false)
	var trail: Array[Vector3] = []
	var most := 0.0
	var seconds := 0
	while is_instance_valid(shadow) and not shadow.errand.has_stopped() and director.mission.running and seconds < 420:
		seconds += 1
		trail.append(shadow.car.global_position)
		var behind := maxi(trail.size() - 1, 0)
		while behind > 0 and trail[behind].distance_to(trail[-1]) < 45.0:
			behind -= 1
		if trail.size() > 1 and trail[behind].distance_to(trail[-1]) >= 45.0:  # she keeps her distance, along his own way
			shadow.loan.global_position = trail[behind] + Vector3.UP * 0.4
			shadow.loan.linear_velocity = Vector3.ZERO
		most = maxf(most, shadow.suspicion)
		await physics_frames(TICKS)
	await physics_frames(10)
	print("the court's man drove for %d s, suspicion at most %.2f" % [seconds, most])
	check(director.mission != null and director.mission.index == index + 1, "he never arrived: %s after %d s, at %s" % [director.mission.current() if director.mission else {}, seconds, trail[-1]])
	check(most < 0.9, "he noticed her from 45 m: %.2f" % most)
	_clean()


func test_the_barge_goes_down_the_canal_and_ties_up() -> void:
	var from := CanalQuay.edge(StoryTwo.QUAY_AT, 1.0, 2.0).origin
	var game := await _start(from)
	var barge := Barge.create(StoryTwo.BARGE_FROM, StoryTwo.QUAY_END, game.player, game.director.stage.material)
	game.add_child(barge)
	var seconds := 0
	while not barge.tied and seconds < 200:
		seconds += 1
		var z := barge._z - 30.0
		game.player.place(Transform3D(Basis.IDENTITY, CanalQuay.edge(z, 1.0, 2.0).origin + Vector3.UP * 0.3))
		var way := barge.global_position
		var p := SkelmarMap.local(way.x, way.z)
		check(absf(p.x - SkelmarMap.canal_x(p.y)) < 9.0, "the barge left the canal at %s" % p)
		if seconds % 4 == 0:  # nothing solid in its way
			_world.load_around(way)
			await physics_frames(2)
			var query := PhysicsShapeQueryParameters3D.new()
			var room := BoxShape3D.new()
			room.size = Vector3(3.6, 2.2, 18.0)
			query.shape = room
			query.transform = barge.global_transform.translated_local(Vector3.UP * 1.9)
			query.collision_mask = 1
			query.exclude = [barge.get_rid()]
			check(_world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), "the barge runs into something at %s" % p)
		await physics_frames(TICKS)
	print("the barge took %d s" % seconds)
	check(barge.tied and seconds < 130, "it took %d s" % seconds)
	_clean()


func test_there_is_time_to_get_off_the_marsh() -> void:
	var game := await _start(Vector3(4306, 3.0, 1018))
	var places := game.director.places()
	var graph := game.graph
	var from := graph.nearest_road(places[&"stilts_shore"].origin)
	var to := graph.nearest_road(places[&"marsh_gate"].origin)
	var way := graph.route(graph.roads[from.road].a, graph.roads[to.road].a, true)
	var length := graph.route_length(way) + 60.0
	print("from Mette to the shore road: %.0f m" % length)
	check(not way.is_empty() and length / 13.0 < 100.0, "%.0f m in 130 s" % length)
	check(length > 350.0, "%.0f m is no race with the sea" % length)
	_clean()
