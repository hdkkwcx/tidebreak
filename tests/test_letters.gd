extends TestCase
## The old letter boxes: all can be reached, each opens once, and what they bring is kept.

const SAVE := "user://test_letters.save"


func _city() -> PortMaren:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(SAVE + suffix):
			DirAccess.remove_absolute(SAVE + suffix)
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	world.game.population.max_cars = 0
	world.game.population.max_people = 0
	await physics_frames(20)
	return world


func test_the_letters_are_whole() -> void:
	check(LettersText.ALL.size() == 24 and Letters.GIFTS[-1] == 24, "there are %d letters" % LettersText.ALL.size())
	for i in LettersText.ALL.size():
		var letter := LettersText.ALL[i]
		for key: String in ["at", "hint", "when", "from", "to", "text"]:
			check(letter.has(key), "letter %d has no %s" % [i + 1, key])
		check(letter.text.length() > 120 and letter.text.length() < 620, "letter %d is %d long" % [i + 1, letter.text.length()])
		check(letter.hint.length() < 55, "the hint for %d is too long for the phone" % (i + 1))
		for k in i:
			check(Letters.spot(i).distance_to(Letters.spot(k)) > 40.0, "boxes %d and %d stand together" % [i + 1, k + 1])


## She walks up to each from the side of the road, with nothing helping her.
func test_every_box_can_be_reached_and_opened() -> void:
	var world := await _city()
	var game := world.game
	var player := game.player
	for i in LettersText.ALL.size():
		var box := game.letters._place(i)
		game.prepare_ground.call(box.origin)
		if Letters.is_afloat(i):
			check(Sea.depth(box.origin.x, box.origin.z) > 3.0, "float %d is aground" % (i + 1))
			var boat := Boat.create(&"tern") as Boat
			boat.transform = box * Transform3D(Basis.IDENTITY, Vector3(0, -boat.spec.draft, -5.0))
			game.add_child(boat)
			player.place(boat.global_transform)
			player.enter_car(boat)
			await physics_frames(60)
			check(game.letters.offered() == i, "box %d cannot be opened from a boat" % (i + 1))
			game.letters.open(i)
			player.leave_car()
			boat.queue_free()
		else:
			var from := box * Vector3(0, 0, -5.5)
			from.y = game.map.height(from.x, from.z) + 0.3
			player.place(Transform3D(Basis.looking_at((box.origin - from) * Vector3(1, 0, 1), Vector3.UP), from))
			player.rig.yaw = player.rotation.y
			await physics_frames(30)
			Input.action_press(&"move_forward")
			for k in 40:
				await physics_frames(12)
				if game.letters.offered() == i:
					break
			Input.action_release(&"move_forward")
			check(game.letters.offered() == i, "box %d cannot be reached: she stands %.1f m away at %s" % [i + 1, player.global_position.distance_to(box.origin), player.global_position])
			game.letters.open(i)
		check(game.profile.letters.has(i) and game.letters.offered() == -1, "box %d opens twice" % (i + 1))
		check(game.interface.letter.visible, "letter %d is not shown" % (i + 1))
		game.interface.letter.close()
	check(game.letters.count() == 24, "%d letters" % game.letters.count())


func test_what_the_letters_bring() -> void:
	var world := await _city()
	var game := world.game
	game.profile.money = 0
	game.profile.letters.assign(range(8))
	await physics_frames(60)
	check(game.profile.money == Letters.MONEY, "eight letters paid %d" % game.profile.money)
	game.profile.letters.assign(range(16))
	await physics_frames(60)
	check(game.profile.wardrobe.has(Letters.COAT), "no coat after sixteen")
	for i in BoatShop.ROOM:
		game.profile.boats.append({"type": &"tern", "paint": Color.WHITE, "health": 1.0})
	game.profile.letters.assign(range(24))
	await physics_frames(60)
	check(game.profile.letter_gifts == 2 and game.profile.boats.size() == BoatShop.ROOM, "the July was squeezed in")
	game.profile.boats.pop_back()
	await physics_frames(60)
	check(game.profile.boats.size() == BoatShop.ROOM and game.profile.boats[-1].type == &"gannet", "no July when there is room")
	var saved := Profile.restore(SAVE)
	check(saved.letters.size() == 24 and saved.letter_gifts == 3, "kept %d letters and %d gifts" % [saved.letters.size(), saved.letter_gifts])
	var shop := Wardrobe.new()
	shop.profile = Profile.new()
	check(not shop.items().any(func(row: Dictionary) -> bool: return row.id == Letters.COAT), "the coat is for sale")
