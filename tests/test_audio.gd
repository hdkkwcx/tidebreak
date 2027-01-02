extends TestCase
## Checks the rendered sounds by decoding them through the engine, then the director and the car sound in motion.

const RATE := 44100


## The first `seconds` of a stream as the mixer would hear it.
func _decode(stream: AudioStream, from: float, seconds: float) -> PackedVector2Array:
	var playback := stream.instantiate_playback()
	playback.start(from)
	return playback.mix_audio(RATE / AudioServer.get_mix_rate(), int(seconds * RATE))


func _peak(samples: PackedVector2Array) -> float:
	var top := 0.0
	for s in samples:
		top = maxf(top, maxf(absf(s.x), absf(s.y)))
	return top


## Loudness of the loudest 100 ms, K-weighted, in dB: the measure the sounds were levelled with.
func _burst_level(samples: PackedVector2Array) -> float:
	# Channels add their power, so a mono file, which decodes to two equal channels, counts once.
	var stereo := false
	for i in range(0, samples.size(), 97):
		stereo = stereo or absf(samples[i].x - samples[i].y) > 0.0001
	if stereo:
		var left := samples.duplicate()
		var right := samples.duplicate()
		for i in samples.size():
			left[i].y = left[i].x
			right[i].x = right[i].y
		return 10.0 * log(10.0 ** (_burst_level(left) / 10.0) + 10.0 ** (_burst_level(right) / 10.0)) / log(10.0)
	var stages := [[1.53512485958697, -2.69169618940638, 1.19839281085285, -1.69065929318241, 0.73248077421585],
			[1.0, -2.0, 1.0, -1.98916967362979, 0.98919159781614]]
	var x1 := [0.0, 0.0]
	var x2 := [0.0, 0.0]
	var y1 := [0.0, 0.0]
	var y2 := [0.0, 0.0]
	var sums := PackedFloat32Array()
	var sum := 0.0
	var loudest := 0.0
	var window := RATE / 10
	sums.resize(window)
	for i in samples.size():
		var v := (samples[i].x + samples[i].y) * 0.5
		for k in 2:
			var c: Array = stages[k]
			var y: float = c[0] * v + c[1] * x1[k] + c[2] * x2[k] - c[3] * y1[k] - c[4] * y2[k]
			x2[k] = x1[k]
			x1[k] = v
			y2[k] = y1[k]
			y1[k] = y
			v = y
		sum += v * v - sums[i % window]
		sums[i % window] = v * v
		loudest = maxf(loudest, sum)
	return -0.691 + 10.0 * log(loudest / window + 1e-12) / log(10.0)


func test_every_sound_loads() -> void:
	var ids := AudioDirector.sound_ids()
	check(ids.size() > 120, "only %d sounds" % ids.size())
	for id: StringName in ids:
		var info := AudioDirector.sound_info(id)
		for file: String in info.files:
			var stream: AudioStream = load(AudioDirector.FOLDER + file)
			check(stream != null, "cannot load " + file)
			if stream == null:
				continue
			check(stream.get_length() > 0.05, "%s is %.2f s long" % [file, stream.get_length()])
			var loops: bool = stream.loop if stream is AudioStreamOggVorbis else (stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
			check(loops == bool(info.loop), file + " has the wrong loop setting")
		check(AudioServer.get_bus_index(info.bus) >= 0, "no bus " + str(info.bus))
		if info.has("far"):
			check(AudioDirector.has_sound(info.far), "%s has no far version" % id)
	for bed_set: Dictionary in AudioDirector.DISTRICT_BEDS.values() + AudioDirector.WEATHER_BEDS.values():
		for bed: StringName in bed_set:
			check(AudioDirector.has_sound(bed), "missing bed " + bed)
	check(AudioDirector.has_sound(&"thunder"), "lightning has no thunder")
	for spots: Array in AudioDirector.DISTRICT_SPOTS.values():
		for spot: Array in spots:
			check(AudioDirector.has_sound(spot[0]), "missing spot " + spot[0])


func test_loops_close_without_a_step() -> void:
	var paths := {}
	for id: StringName in AudioDirector.sound_ids():
		if AudioDirector.sound_info(id).loop:
			paths[id] = AudioDirector.FOLDER + AudioDirector.sound_info(id).files[0]
	for layer in ["calm", "tension", "chase"]:
		paths["score " + layer] = AudioDirector.FOLDER + "music/score/%s.ogg" % layer
	for id in paths:
		var stream: AudioStream = load(paths[id])
		var length := stream.get_length()
		var heard := _decode(stream, length - 0.15, 0.3)
		check(heard.size() == int(0.3 * RATE), "%s stopped at the join" % id)
		# The join sits in the middle. A click is one step that stands out from the few milliseconds around it.
		var join := 0.0
		var around := 0.0
		var middle := int(0.15 * RATE)
		var wav := stream as AudioStreamWAV
		if wav:
			middle -= wav.data.size() / 2 - wav.loop_end
		for i in range(middle - 150, middle + 150):
			var step := (heard[i] - heard[i - 1]).length()
			if absi(i - middle) <= 2:
				join = maxf(join, step)
			else:
				around = maxf(around, step)
		check(join < around * 1.25 + 0.002, "%s jumps %.4f at the join, %.4f around it" % [id, join, around])
		check(_peak(heard) > 0.0005, "%s is silent at the join" % id)


func test_nothing_clips_and_levels_match() -> void:
	var levels := {}
	for id: StringName in AudioDirector.sound_ids():
		var info := AudioDirector.sound_info(id)
		var tops := 0.0
		var heard: Array[float] = []
		for file: String in info.files:
			var stream: AudioStream = load(AudioDirector.FOLDER + file)
			var samples := _decode(stream, 0.0, minf(stream.get_length(), 1.2))
			tops = maxf(tops, _peak(samples))
			if not info.loop:
				heard.append(_burst_level(samples))
		check(tops < 0.95, "%s peaks at %.2f" % [id, tops])
		check(tops > 0.02, "%s is nearly silent" % id)
		if heard.size() > 1 and info.category != "spot":  # spots may open quietly and peak later
			check(heard.max() - heard.min() < 3.0, "%s variations differ by %.1f dB" % [id, heard.max() - heard.min()])
		if not heard.is_empty() and info.category != "spot":
			var off: float = heard.max() - float(info.level)
			check(absf(off) < 3.0, "%s is %.1f dB from its intended level" % [id, off])
			levels.get_or_add(info.category, []).append(off)
	for category: String in levels:
		print("     %s: within %.1f and %.1f dB of the intended level" % [category, levels[category].min(), levels[category].max()])


func test_music_is_complete() -> void:
	check(AudioDirector.stations().size() == 3, "%d stations" % AudioDirector.stations().size())
	for station: Dictionary in AudioDirector.stations():
		check(station.pieces.size() >= 3, "%s has %d pieces" % [station.name, station.pieces.size()])
		for piece: Dictionary in station.pieces:
			var stream: AudioStream = load(AudioDirector.FOLDER + piece.file)
			check(stream != null and stream.get_length() > 120.0 and stream.get_length() < 185.0, piece.title + " has the wrong length")
			check(absf(stream.get_length() - piece.seconds) < 0.05, piece.title + " length differs from the bank")
			for at in [30.0, 90.0]:
				check(_peak(_decode(stream, at, 1.0)) < 0.95, piece.title + " clips")
	var lengths := {}
	for layer in ["calm", "tension", "chase"]:
		lengths[(load(AudioDirector.FOLDER + "music/score/%s.ogg" % layer) as AudioStream).get_length()] = true
	check(lengths.size() == 1, "score layers differ in length")


func test_director_limits_voices_and_distance() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var near := AudioDirector.play_at(&"step_stone", Vector3(1, 0, 0))
	check(near != null and near.playing, "near footstep did not play")
	check(AudioDirector.play_at(&"step_stone", Vector3(300, 0, 0)) == null, "footstep heard at 300 m")
	check(AudioDirector.play_at(&"rifle_real", Vector3(200, 0, 0)) == null, "a far shot should arrive late")
	await get_tree().create_timer(0.8).timeout
	var far := false
	for voice in AudioDirector._playing:
		far = far or voice.id == &"rifle_real_far"
	check(far, "far shot never arrived")
	for i in 30:
		AudioDirector.play_at(&"impact_medium_real", Vector3(i * 0.1, 0, -3))
	var copies := 0
	for voice in AudioDirector._playing:
		copies += int(voice.id == &"impact_medium_real")
	check(copies == int(AudioDirector.sound_info(&"impact_medium_real").voices), "%d copies of one sound" % copies)
	for id: StringName in AudioDirector.sound_ids():
		if not AudioDirector.sound_info(id).loop:
			for i in 3:
				AudioDirector.play_at(id, Vector3(0, 0, -2))
	check(AudioDirector.active_voices() <= AudioDirector.POOL, "%d voices" % AudioDirector.active_voices())
	var picks := {}
	var last: AudioStream
	for i in 200:  # with 40, chance left one out in 1 run of 58
		var pick := AudioDirector.stream(&"step_wood")
		check(pick != last, "same footstep twice running")
		last = pick
		picks[pick] = true
	check(picks.size() == 8, "only %d of 8 footsteps used" % picks.size())
	camera.queue_free()


func test_ambience_follows_district_weather_and_night() -> void:
	Events.time_changed.emit(12.0)
	Events.district_entered.emit(&"harbour")
	Events.weather_changed.emit(&"clear")
	await get_tree().create_timer(0.3).timeout
	check(AudioDirector._beds[&"amb_harbour"].playing, "harbour bed is not playing")
	Events.district_entered.emit(&"northshore")
	Events.weather_changed.emit(&"storm")
	check(AudioDirector.bed_levels().has(&"amb_rain_heavy"), "no rain in a storm")
	await get_tree().create_timer(0.4).timeout
	var old: AudioStreamPlayer = AudioDirector._beds[&"amb_harbour"]
	var new: AudioStreamPlayer = AudioDirector._beds[&"amb_coast"]
	check(old.playing and new.playing, "beds should overlap while they cross")
	Events.weather_changed.emit(&"clear")
	Events.time_changed.emit(23.0)
	check(AudioDirector.bed_levels().has(&"amb_night"), "no night bed")
	Events.time_changed.emit(12.0)
	for district: StringName in [&"harbour", &"terraces", &"exchange", &"ashworks", &"northshore"]:
		Events.district_entered.emit(district)
		check(not AudioDirector.bed_levels().is_empty(), "%s is silent" % district)
	Events.district_entered.emit(&"")


func test_radio_and_score() -> void:
	var seen: Array[StringName] = []
	for i in 4:
		seen.append(AudioDirector.next_station())
	check(seen[3] == &"" and seen.count(&"") == 1, "stations were %s" % [seen])
	AudioDirector.set_radio(seen[0])
	await get_tree().create_timer(0.6).timeout
	var now := AudioDirector.now_playing()
	check(AudioDirector._radio.playing and not now.is_empty(), "radio is not playing")
	check(absf(AudioDirector._radio.get_playback_position() - now.position) < 0.5, "radio is out of step with its broadcast")
	var title: String = now.title
	AudioDirector._radio_clock += AudioDirector._radio.stream.get_length() - now.position - 0.02
	AudioDirector._next_piece()  # as if the piece had just ended
	check(AudioDirector.now_playing().title != title, "the same piece came round again")
	AudioDirector.set_radio(&"")
	AudioDirector.set_score(true)
	Events.heat_changed.emit(0)
	var calm := AudioDirector.score_levels()
	Events.heat_changed.emit(4)
	var chase := AudioDirector.score_levels()
	check(calm[0] > -20.0 and calm[2] <= AudioDirector.SILENT, "calm mix is %s" % [calm])
	check(chase[2] > -6.0 and chase[1] > -6.0, "chase mix is %s" % [chase])
	await get_tree().create_timer(0.5).timeout
	check(AudioDirector._score.playing, "score is not playing")
	Events.heat_changed.emit(0)
	AudioDirector.set_score(false)


class DrivenCar extends Car:
	func _integrate_forces(_state: PhysicsDirectBodyState3D) -> void:
		pass  # the test sets rpm and speed itself


func test_engine_sweeps_idle_to_redline() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 2, 6)
	camera.make_current()
	var driver := Node3D.new()
	add_child(driver)
	check(EngineSound.characters().size() == 11, "%d engine characters" % EngineSound.characters().size())
	for character: StringName in EngineSound.characters():
		var car := DrivenCar.new()
		car.freeze = true
		add_child(car)
		var sound := EngineSound.new()
		sound.character = character
		car.add_child(sound)
		car.driver = driver
		car.throttle = 1.0
		car.grounded_wheels = 4
		await get_tree().create_timer(0.3).timeout
		var last := 0.0
		var spec: Dictionary = EngineSound.characters()[character]
		for i in 90:
			var part := i / 89.0
			car.rpm = lerpf(car.idle_rpm, car.redline_rpm, part)
			car.speed = part * 55.0
			car.skid = part
			await get_tree().process_frame
			check(sound.revs >= last - 0.5, "%s fell back from %.0f to %.0f rpm" % [character, last, sound.revs])
			last = sound.revs
		await get_tree().create_timer(0.25).timeout
		check(absf(sound.revs - float(spec.redline)) < float(spec.redline) * 0.01, "%s stopped at %.0f rpm" % [character, sound.revs])
		check(sound._gain > 0.8, "%s gain is %.2f" % [character, sound._gain])
		for layer: Dictionary in sound._engine:
			check(sound._voices.is_stream_playing(layer.voice), "%s lost a layer" % character)
		var voices := sound._voices
		get_tree().paused = true
		await get_tree().create_timer(0.15).timeout
		get_tree().paused = false
		await get_tree().create_timer(0.15).timeout
		check(sound._voices == voices, "%s restarted after a pause" % character)
		sound.horn(true)
		sound.horn(false)
		car.driver = null
		car.speed = 0.0
		await get_tree().create_timer(1.6).timeout
		check(sound._voices == null, "%s keeps running with nobody in it" % character)
		car.queue_free()
		await get_tree().process_frame
	camera.queue_free()
	driver.queue_free()


## The user picked these by ear. A change here needs asking.
func test_guns_sound_as_chosen() -> void:
	var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/bank.json")).sounds
	var chosen := {&"pistol": ["pistol_shot", "pistol_shot_far"], &"smg": ["smg_real", "smg_real_far"], &"rifle": ["rifle_real", "rifle_real_far"], &"shotgun": ["shotgun_shot", "shotgun_real_far"]}
	for weapon: StringName in chosen:
		var near := String(GameAudio.SHOTS[weapon])
		check(near == chosen[weapon][0] and bank[near].far == chosen[weapon][1] and bank.has(bank[near].far), "%s sounds like %s and %s" % [weapon, near, bank[near].far])


## The user picked these by ear too, on 25 Dec 2026, and bikes, boats, cart and bus on 28 Dec. A change here needs asking.
func test_cars_sound_as_chosen() -> void:
	var engines := {&"hatch": &"four_real", &"saloon": &"four_real", &"van": &"diesel", &"pickup": &"diesel", &"taxi": &"diesel", &"lorry": &"truck_real",
		&"farm_truck": &"truck_real", &"coupe": &"six", &"sports": &"six", &"patrol": &"six",
		&"ambulance": &"diesel", &"fire_engine": &"truck_real", &"school_bus": &"truck_real", &"estate": &"four_real",  # not asked about: they have the van's, the lorry's and the saloon's
		&"supercar": &"ten", &"rocket_truck": &"truck_real",
		&"field_car": &"diesel", &"troop_lorry": &"truck_real", &"armoured_car": &"truck_real",
		&"box_van": &"diesel", &"trail_car": &"four_real", &"refuse_lorry": &"truck_real", &"delivery_cart": &"single", &"city_bus": &"truck_real", &"tractor": &"truck_real",
		&"straddle_carrier": &"truck_real", &"forklift": &"diesel"}  # the ten: chosen by ear on 26 Dec 2026; the truck was not asked about
	var starts := {&"hatch": &"engine_four_real_start", &"saloon": &"engine_quiet_real_start", &"van": &"engine_diesel_real_start", &"lorry": &"engine_truck_real_start",
		&"coupe": &"engine_six_start"}
	for id: StringName in CarSpec.IDS:
		var car := Car.create(id)
		car.freeze = true
		add_child(car)
		GameAudio.equip(car)
		var sound: EngineSound = car.find_children("*", "EngineSound", false, false)[0]
		check(sound.character == engines.get(id, &"six"), "%s runs on %s" % [id, sound.character])
		var start := sound.start_id if sound.start_id != &"" else StringName("engine_%s_start" % sound.character)
		check(AudioDirector.has_sound(start) and start == starts.get(id, start), "%s starts with %s" % [id, start])
		car.free()
	var others := {&"scooter": &"single", &"road_bike": &"twin", &"dunlin": &"outboard", &"trawler": &"slow_diesel"}
	for id: StringName in others:
		check(GameAudio.ENGINES[id] == others[id] and not GameAudio.STARTS.has(id), "%s runs on %s" % [id, GameAudio.ENGINES[id]])
		check(AudioDirector.has_sound(StringName("engine_%s_start" % others[id])), "%s has no start" % id)
	for id: StringName in [&"bus_doors", &"refuse_press", &"craft_rocket_away"]:
		check(AudioDirector.has_sound(id), "%s is missing" % id)
	for id: StringName in [&"car_door_open", &"car_door_open_b", &"car_door_close", &"car_door_close_b", &"glass_break", &"glass_hit", &"impact_light", &"impact_medium",
			&"impact_heavy", &"impact_wall", &"impact_prop", &"engine_stop"]:
		check(AudioDirector.has_sound(StringName(id + "_real")) and not AudioDirector.has_sound(id), "%s is not the chosen one" % id)


func test_a_wall_sounds_like_a_wall() -> void:
	var heard := {}
	for against: String in ["wall", "car"]:
		var other: PhysicsBody3D = StaticBody3D.new() if against == "wall" else RigidBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(4, 3, 1)
		shape.shape = box
		other.add_child(shape)
		other.collision_layer = 0b1 if against == "wall" else 0b100
		if other is RigidBody3D:
			(other as RigidBody3D).mass = 1400.0
			(other as RigidBody3D).gravity_scale = 0.0
		add_child(other)
		other.position = Vector3(0, 21, -5)
		var car := Car.create(&"saloon")
		car.position = Vector3(0, 20, 0)
		add_child(car)
		car.gravity_scale = 0.0
		GameAudio.equip(car)
		var walls: Array[bool] = []
		car.impact.connect(func(_strength: float, _at: Vector3) -> void: walls.append(car.struck_wall))
		await physics_frames(2)
		car.linear_velocity = Vector3(0, 0, -6)
		await physics_frames(120)
		heard[against] = walls
		car.queue_free()
		other.queue_free()
		await physics_frames(2)
	check(heard.wall.size() > 0 and heard.wall[0], "the wall was not a wall: %s" % [heard.wall])
	check(heard.car.size() > 0 and not heard.car.has(true), "a car sounded like a wall: %s" % [heard.car])
