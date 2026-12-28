extends PlaceCase
## Paint for her aircraft: every scheme, what it costs, and that it stays through saving, mending, a crash and a new machine.

const SAVE := "user://test_aircraft_paint.save"


func _fresh() -> Game:
	var game := (await _open()).game
	game.heat.clear()
	if game.player.car:
		game.player.leave_car()
	for node in get_tree().get_nodes_in_group("aircraft"):
		node.free()
	game.profile.hangar.clear()
	game.profile.pads.clear()
	game.profile.money = 50000
	game.player.place(Helipads.yard_frame() * Transform3D(Basis.IDENTITY, Helipads.POST + Vector3(-1.2, 0.05, 0)))
	await physics_frames(4)
	return game


func _band(craft: Aircraft) -> Color:
	return craft.model._meshes[0].get_instance_shader_parameter(&"band")


func test_the_schemes_are_whole_and_all_different() -> void:
	var seen := {}
	for id in Livery.SCHEMES:
		var scheme: Array = Livery.SCHEMES[id]
		check(scheme.size() == 5 and scheme[0] != "" and scheme[1] != "", "%s is not complete" % id)
		check(not CarShop.PAINTS.has(id), "the garage has a paint called %s too" % id)
		var look := [scheme[2], scheme[3], scheme[4]]
		check(not seen.has(look), "%s looks like another" % id)
		seen[look] = true
	check(seen.size() >= 6, "only %d schemes" % seen.size())
	check(Livery.of({}) == Livery.PLAIN and Livery.of({&"livery": &"gone"}) == Livery.PLAIN, "something without a scheme, or with one that is gone, is not plain")


func test_painting_costs_and_stays() -> void:
	var game := await _fresh()
	# As older saves have it: no scheme written down, and a colour of its own.
	game.profile.hangar.append({"type": &"dipper", "paint": CarSpec.named(&"dipper").paints[0], "health": 1.0, "fittings": {}, "pad": Helipads.YARD})
	var entry := game.profile.hangar[0]
	var craft := game.helipads.bring(entry)
	await physics_frames(30)
	check(game.counters.prompt(&"helipads")[0] == &"interact", "the box does not offer paint: %s" % [game.counters.prompt(&"helipads")])
	var shop := game.helipads.shop_for(entry)
	check(shop.item(Livery.PLAIN).state == &"using", "what it wears now is for sale")
	check(shop.buy(&"lifeboat"), "it cannot be painted")
	check(game.profile.money == 50000 - Livery.price(craft.spec), "it cost %d" % (50000 - game.profile.money))
	check(craft.paint.is_equal_approx(Livery.paint(&"lifeboat", craft.spec)) and _band(craft).is_equal_approx(Livery.band(&"lifeboat")), "the machine on the pad did not change")
	check(not shop.buy(&"lifeboat"), "the same paint can be bought twice")
	game.profile.money = 10
	check(not shop.buy(&"wasp") and entry.fittings[Livery.SLOT] == &"lifeboat", "painted without paying")
	# Saved and loaded
	check(game.profile.save(SAVE) == OK, "could not save")
	var again := Profile.restore(SAVE)
	check(again.hangar[0].fittings.get(Livery.SLOT) == &"lifeboat" and (again.hangar[0].paint as Color).is_equal_approx(entry.paint), "the save has %s" % [again.hangar])
	# Wrecked and built again
	game.profile.money = 50000
	craft.damage.explode()
	await physics_frames(100)
	craft.free()
	check(entry.health == 0.0, "the wreck is not written down")
	game.counters.use(&"helipads")
	await physics_frames(4)
	craft = game.helipads.craft_of(entry)
	check(craft != null and craft.paint.is_equal_approx(Livery.paint(&"lifeboat", craft.spec)) and _band(craft).is_equal_approx(Livery.band(&"lifeboat")), "the rebuilt one lost its paint")
	# Mended: another body in its place
	craft.health *= 0.5
	game.counters.use(&"helipads")
	await physics_frames(4)
	craft = game.helipads.craft_of(entry)
	check(craft.health > craft.spec.health * 0.98 and _band(craft).is_equal_approx(Livery.band(&"lifeboat")), "the mended one lost its paint")


func test_the_page_opens_from_the_box_and_shows_every_scheme() -> void:
	var game := await _fresh()
	game.profile.hangar.append({"type": &"bustard", "paint": CarSpec.named(&"bustard").paints[0], "health": 1.0, "fittings": {}, "pad": Helipads.YARD})
	game.helipads.bring(game.profile.hangar[0])
	await physics_frames(30)
	game.counters.use(&"helipads")
	var screen := game.interface.shop_screen
	check(screen.visible and screen._rows().size() == Livery.SCHEMES.size(), "the page has %d rows" % screen._rows().size())
	screen._preview(&"regatta")
	var model := screen._show._shown as VehicleModel
	check(model != null and (model._meshes[0].get_instance_shader_parameter(&"band") as Color).is_equal_approx(Livery.band(&"regatta")), "looking at a scheme does not show it")
	check(Livery.of(game.profile.hangar[0].fittings) == Livery.PLAIN, "looking at it painted it")
	screen.close()
	game.heat.raise_to(1, game.player.global_position)
	check(game.counters.prompt(&"helipads")[0] == &"", "they paint it with the constables looking on")
	game.heat.clear()
