extends TestCase
## Long Acre and the suburb: fields that agree with their ground, gardens, the power line and the works.

const SAVE := "user://country_test.save"


func test_the_plan_of_the_country() -> void:
	var map := SkelmarMap.plan(7)
	var sites := {}
	for site in map.sites:
		sites[site.id] = site
	for name: StringName in [&"airstrip", &"substation", &"water_tower", &"water_works", &"acre_fuel", &"wind_pump_1", &"wind_pump_5"]:
		check(sites.has(name), "%s has no plot" % name)
	var strip: WorldMap.Site = sites[&"airstrip"]
	for i in 11:  # a runway has to be flat
		var at := strip.front * Vector3(-145.0 + i * 29.0, 0, 43.0)
		check(absf(map.height(at.x, at.z) - at.y) < 0.35, "the runway bends by %.2f m at %d" % [map.height(at.x, at.z) - at.y, i])
	check(map.gardens.size() > 150, "only %d gardens" % map.gardens.size())
	check(map.pylons.size() > 25, "only %d pylons" % map.pylons.size())
	for pylon in map.pylons:
		check(map.road_clearance(pylon.origin.x, pylon.origin.z) > 6.0, "a pylon stands in the road at %s" % pylon.origin)
	for i in range(1, map.pylons.size()):  # and the wire keeps clear of the ground
		var a := map.pylons[i - 1].origin
		var b := map.pylons[i].origin
		var middle := (a + b) * 0.5
		check(middle.y + PowerLine.ARMS[0].x - 4.7 - map.height(middle.x, middle.z) > 5.0, "the wire hangs %.1f m over the ground after pylon %d" % [middle.y + PowerLine.ARMS[0].x - 4.7 - map.height(middle.x, middle.z), i])
	var kinds := {}
	for x in range(780, 1480, 20):
		for z in range(-560, 720, 20):
			var here := Fields.at(Vector2(x, z))
			kinds[int(here.x)] = kinds.get(int(here.x), 0) + 1
	check(kinds.size() == 7, "crops grown: %s" % kinds)
	check(Fields.at(Vector2(0, 300)).y == 0.0, "a field in the middle of the city")


func test_cars_and_people_in_the_suburb() -> void:
	PortMaren.alone = false
	var world := PortMaren.new()
	world.game.director.save_path = SAVE
	world.game.profile.finished.append(Story.ORDER[-1])
	add_child(world)
	PortMaren.alone = true
	var at := Vector3(4870, 0, 330)
	world.load_around(at)
	world.day.hour = 17.5
	world.day.hours_per_second = 0.0
	world.day.weather.set_now(&"clear", false)
	world.game.player.place(Transform3D(Basis.IDENTITY, Vector3(at.x, world.atlas.height(at.x, at.z) + 0.6, at.z)))
	await physics_frames(120 * 12)
	var home := 0
	for spot in world.skelmar.map.parking:
		if spot.origin.distance_to(at) < 140.0 and world.atlas.road_clearance(spot.origin.x, spot.origin.z) > 2.0:
			home += 1
	check(home > 3, "%d drives with room for a car near by" % home)
	check(world.game.population.people.size() > 5, "%d people about on a fine afternoon" % world.game.population.people.size())
	for person in world.game.population.people:
		var under: float = world.atlas.height(person.global_position.x, person.global_position.z)
		check(person.global_position.y > under - 0.5, "someone sank into the ground at %s" % person.global_position)
	world.queue_free()
	await physics_frames(3)
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
