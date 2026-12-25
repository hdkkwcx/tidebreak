extends TestCase
## Where the masts of Skelmar stand, the station they carry, what is saved of it, and what it brings.

const SAVE := "user://test_long_wave.save"


func test_the_places() -> void:
	var map := SkelmarMap.plan(7)
	check(map.masts.size() == 12 and MastSites.TABLE.size() == 12 and MastsText.HINTS.size() == 12, "%d masts" % map.masts.size())
	var districts := {}
	for mast in map.masts:
		var name := Masts.title(mast.index)
		var middle := mast.front * Vector3(0, 0, MastSites.PAD)
		districts[map.district_at(middle)] = true
		var row := MastSites.TABLE[mast.index]
		var climb := 0.0
		for ladder in mast.ladders:
			climb += ladder.high
			check(ladder.high <= 12.5, "%s has %.0f m of ladder without a rest" % [name, ladder.high])
		check(climb >= 9.0 and row.tip <= 45.0, "%s: %.0f m to climb, %.0f m high" % [name, climb, row.tip])
		check(not SchoolRule.is_off_limits(middle), name + " stands at the school")
		if row.design == MastSites.MERIDIAN:
			continue
		check(row.tip >= 15.0, name + " is too low")
		check(map.road_clearance(middle.x, middle.z) > 6.0, "%s stands in the road" % name)
		check(map.height(middle.x, middle.z) > 0.0, name + " stands in the water")
		var start := mast.way[0]
		check(map.road_clearance(start.x, start.z) < 2.0, "%s: the way starts %.0f m from the road" % [name, map.road_clearance(start.x, start.z)])
		for lot in map.lots:
			var turn := lot.transform.affine_inverse()
			for at: Vector3 in mast.way + [middle] as Array[Vector3]:
				var p := turn * at
				check(absf(p.x) > lot.width * 0.5 + 0.3 or p.z < -0.3 or p.z > lot.depth + 0.3, "%s: a house stands in the way" % name)
			var c := turn * middle
			check(maxf(absf(c.x) - lot.width * 0.5, maxf(-c.z, c.z - lot.depth)) > 4.5, "%s stands in a house" % name)
		for i in range(1, map.pylons.size()):
			var line := Geometry2D.get_closest_point_to_segment(Vector2(middle.x, middle.z), Vector2(map.pylons[i - 1].origin.x, map.pylons[i - 1].origin.z), Vector2(map.pylons[i].origin.x, map.pylons[i].origin.z))
			check(line.distance_to(Vector2(middle.x, middle.z)) > 30.0, "%s stands under the power line" % name)
		for number: int in map.trams.lines:
			for p in map.trams.lines[number].track.points:
				check(Vector2(p.x - middle.x, p.z - middle.z).length() > 9.0, "%s stands on the tram line" % name)
				if Vector2(p.x - middle.x, p.z - middle.z).length() < 9.0:
					break
	check(districts.size() == 9, "only in %s" % [districts.keys()])


func test_the_station_grows_by_one() -> void:
	AudioDirector.set_masts([])
	check(AudioDirector.stations().size() == 3, "a silent station is on offer")
	check(AudioDirector.programmes(Masts.STATION).size() == 13, "%d programmes" % AudioDirector.programmes(Masts.STATION).size())
	var on: Array[int] = []
	for i: int in [6, 0, 11, 3, 1, 2, 4, 5, 7, 8, 9, 10]:
		on.append(i)
		AudioDirector.set_masts(on)
		var station: Dictionary = AudioDirector.stations()[3]
		check(station.pieces.size() == on.size() + (1 if on.size() == 12 else 0), "%d pieces with %d masts" % [station.pieces.size(), on.size()])
		check(station.pieces.any(func(piece: Dictionary) -> bool: return int(piece.get("mast", 0)) == i + 1), "mast %d brought nothing" % (i + 1))
	for piece: Dictionary in AudioDirector.programmes(Masts.STATION):
		check(piece.title != "" and piece.by != "" and piece.lines.size() >= 2, "%s says too little" % piece.title)
		var stream: AudioStream = load(AudioDirector.FOLDER + piece.file)
		check(stream and absf(stream.get_length() - piece.seconds) < 0.2 and stream.get_length() > 50.0, "%s has the wrong length" % piece.title)
	AudioDirector.set_masts([4, 9])
	AudioDirector.cue_programme(9)
	AudioDirector.set_radio(Masts.STATION)
	var now := AudioDirector.now_playing()
	check(now.title == AudioDirector.programme_of(9).title and now.position < 1.0, "on the air is %s" % now)
	var clock: float = AudioDirector._radio_clock
	for i in 400:  # whatever the hour, rounding included
		AudioDirector._radio_clock = i * 7.31 + i * i * 0.0137
		AudioDirector.cue_programme(9)
		var then := AudioDirector.now_playing()
		check(then.title == AudioDirector.programme_of(9).title and then.position < 1.0, "at %.4f on the air is %s" % [AudioDirector._radio_clock, then])
	AudioDirector._radio_clock = clock
	AudioDirector.cue_programme(9)
	check(AudioDirector.next_station() == &"" and AudioDirector.next_station() != Masts.STATION, "the dial skips")
	AudioDirector.set_radio(Masts.STATION)
	AudioDirector.set_masts([])
	check(AudioDirector.station == &"" and AudioDirector.last_station == &"", "a car could still tune in to it")


func test_what_is_saved() -> void:
	var profile := Profile.new()
	profile.masts.assign([2, 7])
	profile.masts_found.assign([2, 7, 9])
	profile.mast_gifts = 1
	profile.save(SAVE)
	var again := Profile.restore(SAVE)
	check(again.masts == [2, 7] and again.masts_found == [2, 7, 9] and again.mast_gifts == 1, "came back as %s" % [again.masts])
	var text := FileAccess.get_file_as_string(SAVE)
	for field: String in ["masts", "masts_found", "mast_gifts"]:  # a save from before there were any
		text = text.replace("\"%s\":" % field, "\"no_%s\":" % field)
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var old := Profile.restore(SAVE)
	check(old != null and old.masts.is_empty() and old.masts_found.is_empty() and old.mast_gifts == 0, "an old save does not load")
	DirAccess.remove_absolute(SAVE)
	var shop := Wardrobe.new()
	shop.profile = profile
	check(not shop.items().any(func(row: Dictionary) -> bool: return row.id == Masts.CLOTHES), "the rigger's things are for sale")
	profile.wardrobe.append(Masts.CLOTHES)
	check(shop.items().any(func(row: Dictionary) -> bool: return row.id == Masts.CLOTHES), "the rigger's things are not there")
	check(CarShop.paints(profile).has(CarShop.MAST_RED) and not CarShop.paints(Profile.new()).has(CarShop.MAST_RED), "mast red is there for anyone, or no one")


func test_gifts_and_loading() -> void:
	PortMaren.alone = false
	var world: PortMaren = load("res://scenes/port_maren.tscn").instantiate()
	world.game.director.save_path = SAVE
	add_child(world)
	var masts := world.game.masts
	check(masts.all.is_empty() and masts.near(false).is_empty() and masts.found().is_empty(), "masts before there is an island")
	for i in 6000:
		if world.skelmar and world.skelmar._opening.is_empty():
			break
		await get_tree().process_frame
	check(masts.all.size() == 12 and AudioDirector.stations().size() == 3, "%d masts" % masts.all.size())
	var profile := world.game.profile
	var money := profile.money
	for i in 12:
		masts.switch_on(i)
		masts.switch_on(i)
		world.game.hud._card_left = 0.0
		masts._give()
		check(profile.mast_gifts == (i + 1) / 4, "after %d masts %d gifts" % [i + 1, profile.mast_gifts])
		check(masts.lamps[i].lit, "lamp %d is dark" % i)
	check(profile.money == money + 12 * Masts.PAY + 4500, "%d marks" % (profile.money - money))
	check(profile.wardrobe.has(Masts.CLOTHES), "no clothes")
	check(masts.next() == -1 and masts.found().size() == 12, "something is left to do")
	var saved := Profile.restore(SAVE)
	check(saved.masts.size() == 12, "%d saved" % saved.masts.size())
	saved.masts.assign([3])
	world.enter(saved)
	check(masts.count() == 1 and masts.lamps[3].lit and not masts.lamps[2].lit and AudioDirector.stations()[3].pieces.size() == 1, "loading left the lamps as they were")
	await physics_frames(120)  # what the enter() began
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	PortMaren.alone = true
	check(AudioDirector.stations().size() == 3 and Ladder.all.is_empty(), "something stays behind")
	for file: String in [SAVE, SAVE + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
