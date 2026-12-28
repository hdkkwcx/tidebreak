extends PlaceCase
## Her hangar on Long Acre: buying it, landing on the old runway, three places, which one stands outside, the bench, and old saves.

## As it was written on 27 Dec 2026, with a machine on each pad and no hangar in the game yet.
const OLD := """{
"version": 1, "money": 60000, "weapons": {}, "cars": [], "finished": [&"slack_water"], "outfit": {}, "position": Vector3(0, 0, 0), "hour": 11.0, "day": 9,
"weather": &"clear", "seconds_played": 7200.0, "garage": [], "boats": [],
"hangar": [{"type": &"dipper", "paint": Color(0.17, 0.21, 0.16, 0.05), "health": 0.5, "fittings": {}, "pad": &"yard_pad"},
	{"type": &"bustard", "paint": Color(0.17, 0.21, 0.16, 0.05), "health": 0.0, "fittings": {}, "pad": &"acre_pad"}],
"pads": [&"acre_pad"], "found": [&"sollen"], "field": {}, "races": {}, "letters": [], "letter_gifts": 0, "masts": [], "masts_found": [], "mast_gifts": 0, "wardrobe": [], "armour": 0.0,
"read": [], "job": {}, "town": {}
}"""


func _fresh() -> Game:
	PortMaren.alone = false
	var game := (await _open()).game
	PortMaren.alone = true
	_world._have_skelmar()
	game.profile.finish(Story.ORDER[-1])  # with the bridge shut, the wind blows everybody back
	game.heat.clear()
	if game.player.car:
		game.player.leave_car()
	for node in get_tree().get_nodes_in_group("aircraft"):
		node.free()
	game.profile.hangar.clear()
	game.profile.pads.clear()
	game.profile.money = 60000
	game.population.max_cars = 0
	game.population.max_people = 0
	await _at_post()
	await physics_frames(120)
	return game


## A place on the plot of the airstrip.
func _on_plot(at: Vector3) -> Vector3:
	return _world.game.helipads.hangar.transform * at


func _at_post() -> void:
	var at := _on_plot(AcreHangar.POST + Vector3(0.0, 0.1, 1.2))
	_world.load_around(at)
	_world.game.player.place(Transform3D(Basis.IDENTITY, at))
	await physics_frames(6)


func _craft(kind: StringName, at: Transform3D) -> Aircraft:
	var craft := Car.create(kind) as Aircraft
	craft.transform = at
	_world.game.add_child(craft)
	return craft


## As in the hangar's page: an entry of hers.
func _entry(kind: StringName, outside := false) -> Dictionary:
	var entry := {"type": kind, "paint": CarSpec.named(kind).paints[0], "health": 1.0, "fittings": {}, "pad": Helipads.HANGAR, "outside": outside}
	_world.game.profile.hangar.append(entry)
	return entry


func _seconds(seconds: float) -> void:
	await physics_frames(int(seconds * 120.0))


func test_it_is_bought_and_its_doors_open_for_her() -> void:
	var game := await _fresh()
	var hangar := game.helipads.hangar
	check(hangar != null, "there is no hangar")
	check(hangar.open == 0.0, "the doors of someone else's hangar are open")
	check(game.counters.offered() == &"helipads" and game.counters.prompt(&"helipads")[0] == &"interact", "the box offers %s" % [game.counters.prompt(&"helipads")])
	game.counters.use(&"helipads")
	check(game.profile.pads == [Helipads.HANGAR] and game.profile.money == 60000 - Helipads.PRICES[Helipads.HANGAR], "%s for %d" % [game.profile.pads, 60000 - game.profile.money])
	await _seconds(9.0)
	check(hangar.open == 1.0, "the doors stand open by %.2f" % hangar.open)
	# In through the doors and to the back, on her feet, with nothing in the way.
	var space := game.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	for z in range(30, 8, -1):
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = body
		query.collision_mask = 0b101
		query.transform = Transform3D(Basis.IDENTITY, _on_plot(Vector3(72, 1.2, z)))
		check(space.intersect_shape(query, 1).is_empty(), "something stands in the doorway at %d" % z)
	game.player.place(Transform3D(Basis.IDENTITY, _on_plot(Vector3(-60, 0.2, 45))))
	await _seconds(9.0)
	check(hangar.open == 0.0, "the doors stay open behind her")


func test_what_lands_on_the_runway_is_hers() -> void:
	var game := await _fresh()
	var craft := _craft(&"dipper", Transform3D(Basis.IDENTITY, _on_plot(Vector3(-40, 5.0, 43))))
	craft.spool = 1.0
	game.player.enter_car(craft)
	Input.action_press("fly_sink")
	await physics_frames(700)
	check(game.profile.hangar.is_empty(), "kept without a hangar")
	game.profile.pads.append(Helipads.HANGAR)
	await physics_frames(300)
	Input.action_release("fly_sink")
	check(game.profile.hangar.size() == 1 and game.profile.hangar[0].pad == Helipads.HANGAR and game.profile.hangar[0].outside, "the book says %s" % [game.profile.hangar])
	check(game.helipads.claim(craft), "it would still be theft")
	game.player.leave_car()
	# One that has only stood there is not hers.
	var other := _craft(&"dipper", Transform3D(Basis.IDENTITY, _on_plot(Vector3(-20, 0.1, 43))))
	game.player.place(other.global_transform.translated(Vector3(0, 0.1, 5)))
	await physics_frames(400)
	check(not game.helipads.claim(other) and game.profile.hangar.size() == 1, "somebody else's became hers by standing there")


func test_three_is_all_it_takes_and_one_stands_outside() -> void:
	var game := await _fresh()
	game.profile.pads.append(Helipads.HANGAR)
	var first := _entry(&"dipper", true)
	var second := _entry(&"dipper")
	var third := _entry(&"bustard")
	Livery.note(second, &"wasp")
	var pads := game.helipads
	check(pads.refusal(_craft(&"dipper", Transform3D(Basis.IDENTITY, _on_plot(Vector3(-60, 0.1, 43)))), Helipads.HANGAR) != "", "a fourth is let in")
	pads.bring(first)
	await physics_frames(120)
	check(pads.hangar._inside.size() == 2, "%d stand inside" % pads.hangar._inside.size())
	var craft := pads.craft_of(first)
	check(craft.grounded_wheels == 4 and craft.global_position.distance_to(_on_plot(AcreHangar.STAND)) < 1.0, "it stands on %d at %s" % [craft.grounded_wheels, craft.global_position])
	var shop := pads.shop_for(first, Helipads.HANGAR)
	check(shop.item(&"out_0").state == &"using" and shop.item(&"out_1").state == &"owned", "the page does not say which is outside")
	check(shop.buy(&"out_1"), "the second cannot be put out")
	await physics_frames(120)
	check(is_same(pads.hangar.outside(), second) and not first.outside, "the book did not change")
	check(pads.craft_of(first) == null and pads.craft_of(second) != null, "the wrong one stands outside")
	check(pads.craft_of(second).paint.is_equal_approx(Livery.paint(&"wasp", CarSpec.named(&"dipper"))), "in the wrong paint")
	check(shop.buy(&"out_2") and pads.craft_of(third) != null, "the transport cannot be put out")
	await physics_frames(120)
	check(pads.hangar._inside.size() == 2, "the two light ones are not both inside")
	check(pads.craft_of(third).grounded_wheels == 4 and pads.craft_of(third).health == pads.craft_of(third).spec.health, "the transport stands in something")
	check(shop.buy(&"scrap") and game.profile.hangar.size() == 2 and pads.craft_of(third) == null, "the transport cannot be given up")


func test_the_bench_mends_rebuilds_and_paints() -> void:
	var game := await _fresh()
	game.profile.pads.append(Helipads.HANGAR)
	var entry := _entry(&"dipper", true)
	var craft := game.helipads.bring(entry)
	await physics_frames(20)
	craft.health = craft.spec.health * 0.5
	var shop := game.helipads.shop_for(entry, Helipads.HANGAR)
	var price: int = shop.item(&"repair").price
	check(price == 2400 and shop.buy(&"repair") and game.profile.money == 60000 - price, "mending costs %d" % price)
	craft = game.helipads.craft_of(entry)
	check(craft.health > craft.spec.health * 0.98, "it is not mended")
	craft.damage.explode()
	await physics_frames(100)
	craft.free()
	check(entry.health == 0.0 and shop.item(&"repair").title == "Rebuild" and shop.item(&"wasp").is_empty(), "a wreck is offered %s" % [shop.items()])
	check(shop.buy(&"repair") and game.helipads.craft_of(entry) != null, "it is not rebuilt")
	check(shop.buy(&"ferry") and Livery.of(entry.fittings) == &"ferry", "it is not painted")
	# The page itself, all of it.
	var screen := game.interface.shop_screen
	screen.show_shop(shop)
	for group: StringName in AircraftShop.PAGES:
		screen._to_group(group)
		check(group == &"" or not screen._rows().is_empty(), "the page %s is empty" % group)
	screen.close()


func test_an_old_save_with_aircraft_on_pads() -> void:
	var path := "user://test_hangar_old.save"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(OLD)
	file.close()
	var old := Profile.restore(path)
	check(old != null and old.hangar.size() == 2, "it does not load")
	var game := await _fresh()
	game.profile.hangar = old.hangar
	game.profile.pads = old.pads
	check(not game.helipads.is_hers(Helipads.HANGAR) and game.helipads.is_hers(Helipads.ACRE), "the pads she paid for changed")
	check(game.helipads.entry_on(Helipads.YARD).type == &"dipper" and game.helipads.entry_on(Helipads.ACRE).type == &"bustard", "they are not on their pads")
	check(game.helipads.price_of_repair(old.hangar[1]) == 12000, "the wreck costs %d" % game.helipads.price_of_repair(old.hangar[1]))
	await physics_frames(120)
	check(game.helipads.hangar._inside.is_empty(), "one of them turned up in the hangar")
	# Flown over and taken in there
	game.profile.pads.append(Helipads.HANGAR)
	var craft := game.helipads.bring(old.hangar[0])
	craft.global_transform = Transform3D(Basis.IDENTITY, _on_plot(Vector3(40, 0.1, 43)))
	craft.reset_physics_interpolation()
	await physics_frames(30)
	var shop := game.helipads.shop_for({}, Helipads.HANGAR)
	check(shop.buy(&"move") and old.hangar[0].pad == Helipads.HANGAR and old.hangar[0].outside and absf(old.hangar[0].health - 0.5) < 0.02, "it is still at the yard: %s" % [old.hangar[0]])
	check(game.profile.save(path) == OK, "it cannot be saved again")
	var again := Profile.restore(path)
	check(again.hangar.size() == 2 and again.hangar[0].pad == Helipads.HANGAR and again.hangar[0].outside and again.pads.size() == 2, "something is lost on the way back")


## The race of the old runway comes along here and turns off at the end: neither the wreck nor what waits for her may stand on its way.
func test_the_race_has_its_way() -> void:
	var game := await _fresh()
	_entry(&"bustard", true)
	await _seconds(2.0)
	var plot := game.helipads.hangar.transform.affine_inverse()
	var line := game.races.line_of(&"old_runway")
	var room := SphereShape3D.new()
	room.radius = 1.4
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.collision_mask = 0b1111
	var looked := 0
	for i in line.points.size():
		var here := plot * line.points[i]
		if absf(here.x) > 148.0 or here.z < 4.0 or here.z > 56.0:
			continue
		var aside := (line.points[mini(i + 1, line.points.size() - 1)] - line.points[maxi(i - 1, 0)]).normalized().cross(Vector3.UP)
		for off: float in [-5.0, -2.5, 0.0, 2.5, 5.0]:
			var ground := game.helipads.hangar.transform.origin.y
			var at := line.points[i] + aside * off
			query.transform.origin = Vector3(at.x, ground + 2.2, at.z)
			looked += 1
			for found in game.get_world_3d().direct_space_state.intersect_shape(query, 4):
				check(false, "%s stands on the way at %s" % [found.collider, (plot * at).round()])
	check(looked > 100, "only %d places looked at" % looked)
