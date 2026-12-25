extends TestCase
## Skelmar joins the running game in steps. Whoever needs it earlier gets all of it at once.

const THERE := Vector3(4259.0, 27.2, -262.0)
const SAVE := "user://test_arrival.save"


func _start() -> PortMaren:
	PortMaren.alone = false
	var world := PortMaren.new()
	world.game.director.save_path = SAVE
	add_child(world)
	PortMaren.alone = true
	return world


func _end(world: PortMaren) -> void:
	world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)


## Runs until some of the steps are done and others are not.
func _halfway(world: PortMaren) -> bool:
	for i in 6000:
		await get_tree().process_frame
		if world._arriving.size() in [2, 3]:
			return true
	return false


func test_it_comes_by_itself() -> void:
	var world := _start()
	check(world.skelmar == null, "it is there at once, so the start has waited for it")
	var most := 0
	for i in 6000:
		await get_tree().process_frame
		most = maxi(most, world._arriving.size())
		if world.skelmar and world._arriving.is_empty():
			break
	check(world.skelmar != null and world.skelmar.is_inside_tree() and world.trams != null, "it never came")
	check(most >= 3, "it came in %d steps" % (most + 1))
	check(world.atlas.regions.size() == 2 and world.game.counters.others.has(&"lift"), "the map or the lift is missing")
	check(world.get_children().filter(func(node: Node) -> bool: return node is Causeways).size() == 1, "the causeways have no signs")
	await _end(world)


func test_all_of_it_when_she_needs_it() -> void:
	var world := _start()
	check(await _halfway(world), "no step to interrupt")
	world.load_around(THERE)
	check(world.skelmar != null and world.trams != null and world._arriving.is_empty(), "she is set down on an island that is half there")
	check(world.is_loaded(THERE) and world.atlas.regions.size() == 2, "no ground under her")
	await physics_frames(20)
	await _end(world)


func test_quitting_halfway() -> void:
	var world := _start()
	check(await _halfway(world), "no step to interrupt")
	await _end(world)
	check(SchoolRule.site == null, "the island left something behind")
