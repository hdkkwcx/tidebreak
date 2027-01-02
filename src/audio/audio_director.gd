extends Node
## Plays every sound in the game that is not an engine: pooled 3D effects, interface sounds, ambience, radio and score.
## What exists, and how each sound behaves, is listed in assets/audio/bank.json, written by tools/audio/build.py.

signal station_changed(station: StringName, station_name: String, title: String)

const FOLDER := "res://assets/audio/"
const POOL := 40
const SOUND_SPEED := 343.0
const SILENT := -80.0
const LOW_TOP := 0.0005  # linear gain below which a bed or layer counts as off

const INDOORS := 11.0  # dB that walls take off the sounds of the street
## Beds and their level in dB for each district.
const DISTRICT_BEDS := {
	&"harbour": {&"amb_harbour": 0.0, &"amb_wind": -8.0},
	&"terraces": {&"amb_streets": -7.0, &"amb_wind": -6.0},
	&"exchange": {&"amb_streets": 0.0, &"amb_wind": -14.0},
	&"ashworks": {&"amb_industry": 0.0, &"amb_streets": -14.0, &"amb_wind": -12.0},
	&"northshore": {&"amb_coast": 0.0, &"amb_wind": -5.0},
}
const WEATHER_BEDS := {
	&"clear": {}, &"cloudy": {&"amb_wind": -5.0}, &"overcast": {&"amb_wind": -5.0}, &"fog": {},
	&"wind": {&"amb_wind": 3.0}, &"windy": {&"amb_wind": 3.0},
	&"rain": {&"amb_rain": 1.0, &"amb_wind": -6.0},
	&"storm": {&"amb_rain_heavy": 5.0, &"amb_wind": 3.0},
}
## Single sounds scattered around the listener: id, mean seconds between them, nearest and farthest distance, height, day only.
const DISTRICT_SPOTS := {
	&"harbour": [[&"gull", 11.0, 25.0, 90.0, 18.0, true], [&"ferry_horn", 95.0, 250.0, 600.0, 8.0, false],
			[&"buoy_bell", 40.0, 90.0, 220.0, 0.0, false]],
	&"terraces": [[&"cable_car_bell", 60.0, 40.0, 110.0, 12.0, true], [&"gull", 40.0, 40.0, 130.0, 25.0, true]],
	&"exchange": [[&"gull", 60.0, 60.0, 150.0, 40.0, true]],
	&"ashworks": [[&"steam_burst", 13.0, 20.0, 80.0, 6.0, false], [&"gull", 70.0, 60.0, 150.0, 30.0, true]],
	&"northshore": [[&"gull", 9.0, 25.0, 110.0, 20.0, true], [&"buoy_bell", 55.0, 120.0, 260.0, 0.0, false]],
}
## Level of the calm, tension and chase layers for each heat level.
const SCORE_MIX := [[0.0, SILENT, SILENT], [-3.0, -3.0, SILENT], [-4.0, 0.0, SILENT], [-6.0, 0.0, -3.0], [-9.0, 0.0, 0.0], [-9.0, 0.0, 0.0]]
const CALM_SECONDS := 100.0  # quiet music plays for a while, then leaves the city to itself
const REST_SECONDS := 260.0

var station := &""
## The last station that was on, so a car can resume it: set_radio(last_station).
var last_station := &""
var district := &""
var weather := &"clear"
var hour := 12.0
var heat := 0
## Sounds asked for but not played because they were out of reach or less important than everything already playing.
var dropped := 0

var _sounds := {}
var _streams := {}
var _stations: Array = []  # on offer now
var _all_stations: Array = []
var _records: Array = []  # what is sold on records only
var _masts: Array[int] = []
var _monitor: AudioStreamPlayer3D  # the little horn at the top of a mast
var _random := RandomNumberGenerator.new()
var _world := Node3D.new()
var _pool: Array[AudioStreamPlayer3D] = []
var _playing: Array[Voice] = []
var _interface: Array[AudioStreamPlayer] = []
var _late: Array[Dictionary] = []
var _beds := {}
var _spots: Array = []
var _spot_wait: Array[float] = []
var _radio := AudioStreamPlayer.new()
var _radio_clock := 0.0
var _radio_gain := 0.0
var _radio_wait := 0.0
var _score := AudioStreamPlayer.new()
var _score_stream: AudioStreamSynchronized
var _score_gain: Array[float] = [0.0, 0.0, 0.0]
var _score_enabled := false
var _calm_clock := 0.0


class Voice:
	var player: AudioStreamPlayer3D
	var id: StringName
	var weight: float
	var started: int


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	_world.top_level = true
	add_child(_world)
	_random.randomize()
	var bank: Dictionary = (load(FOLDER + "bank.json") as JSON).data
	for id: String in bank.sounds:
		_sounds[StringName(id)] = bank.sounds[id]
	_all_stations = bank.get("stations", [])
	_records = bank.get("records", [])
	_tune_masts()
	for id: StringName in _sounds:  # short sounds stay in memory, so nothing hitches the first time it is heard
		if _sounds[id].category != "ambience":
			_bank(id)
	for i in POOL:
		var player := AudioStreamPlayer3D.new()
		_world.add_child(player)
		_pool.append(player)
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.bus = &"Interface"
		add_child(player)
		_interface.append(player)
	_radio.bus = &"Music"
	_radio.finished.connect(_next_piece)
	add_child(_radio)
	_score.bus = &"Music"
	add_child(_score)
	if bank.has("score"):
		_score_stream = AudioStreamSynchronized.new()
		_score_stream.stream_count = 3
		for i in 3:
			_score_stream.set_sync_stream(i, load(FOLDER + bank.score.layers[i]))
			_score_stream.set_sync_stream_volume(i, SILENT)
		_score.stream = _score_stream
	_radio_clock = _random.randf_range(0.0, 600.0)
	Events.district_entered.connect(func(id: StringName) -> void:
		district = id
		_refresh_spots())
	Events.weather_changed.connect(func(kind: StringName) -> void:
		weather = kind
		_refresh_spots())
	Events.time_changed.connect(func(now: float) -> void: hour = now)
	Events.heat_changed.connect(func(level: int) -> void:
		heat = clampi(level, 0, SCORE_MIX.size() - 1)
		_calm_clock = 0.0)


func _process(delta: float) -> void:
	_radio_clock += delta
	if not get_tree().paused:
		for i in range(_late.size() - 1, -1, -1):
			_late[i].wait -= delta
			if _late[i].wait <= 0.0:
				var shot: Dictionary = _late[i]
				_late.remove_at(i)
				_start(shot.id, shot.at, shot.volume, shot.pitch)
		_scatter(delta)
	_mix_beds(delta)
	_mix_radio(delta)
	_mix_score(delta)
	EngineSound.mix_all()


# ---- effects ----------------------------------------------------------------------------------------------

func has_sound(id: StringName) -> bool:
	return _sounds.has(id)


func sound_ids() -> Array:
	return _sounds.keys()


## Playback settings of a sound: files, bus, unit, reach, voices, pitch, volume, loop.
func sound_info(id: StringName) -> Dictionary:
	return _sounds.get(id, {})


## One of the sound's variations, never the same twice running.
func stream(id: StringName) -> AudioStream:
	var bank := _bank(id)
	if bank.is_empty():
		return null
	if bank.size() == 1:
		return bank[0]
	var pick := _random.randi_range(0, bank.size() - 2)
	var chosen: AudioStream = bank[pick]
	bank[pick] = bank[-1]  # the chosen one moves to the end, which the next draw skips
	bank[-1] = chosen
	return chosen


## Plays a one-shot in the world. Loud weapons switch to their distant recording and arrive late when far away.
## Returns the player, or null when the sound was out of reach, delayed or crowded out.
func play_at(id: StringName, position: Vector3, volume_db := 0.0, pitch := 1.0) -> AudioStreamPlayer3D:
	var sound := sound_info(id)
	if sound.is_empty():
		push_error("Unknown sound: " + id)
		return null
	var distance := _distance(position)
	if sound.has("far") and distance > float(sound.far_from):
		_late.append({wait = distance / SOUND_SPEED, id = StringName(sound.far), at = position, volume = volume_db, pitch = pitch})
		return null
	return _start(id, position, volume_db, pitch)


## A short piece of a loop, for something that happens once: play_at() would leave the loop going for good.
func play_moment(id: StringName, position: Vector3, seconds: float, volume_db := 0.0, pitch := 1.0) -> void:
	var player := play_at(id, position, volume_db, pitch)
	if player == null:
		return
	var voice: Voice = _playing[-1]
	var level := player.volume_db
	var fade := create_tween()
	fade.tween_interval(seconds * 0.6)
	fade.tween_method(func(share: float) -> void:
		if _playing.has(voice):  # else another sound has this player by now
			player.volume_db = level + linear_to_db(maxf(share, 0.001)), 1.0, 0.0, seconds * 0.4)
	fade.tween_callback(func() -> void:
		if _playing.has(voice):
			player.stop())


## A footstep on `surface`: tarmac, stone, metal, wood, sand, grass or water. `effort` is 0 for a creep, 1 for a sprint.
func play_step(surface: StringName, position: Vector3, effort := 0.5, running := false, wet := false) -> AudioStreamPlayer3D:
	return play_at(step_id(surface, running, wet), position, lerpf(-12.0, 5.0, effort), lerpf(0.94, 1.08, effort))


## Tarmac and stone have their own sounds for running and for rain; the other surfaces have one each.
func step_id(surface: StringName, running := false, wet := false) -> StringName:
	var id := "step_%s" % surface if _sounds.has(StringName("step_%s" % surface)) else "step_tarmac"
	for ending: String in (["_run"] if running else []) + (["_wet"] if wet else []):
		if _sounds.has(StringName(id + ending)):
			id += ending
	return StringName(id)


## A sound that stays on a moving node: sirens, horns, machines. Loops play until stop_on() is called.
func play_on(id: StringName, parent: Node3D, volume_db := 0.0) -> AudioStreamPlayer3D:
	var sound := sound_info(id)
	if sound.is_empty():
		push_error("Unknown sound: " + id)
		return null
	var player := AudioStreamPlayer3D.new()
	_dress(player, id, sound)
	player.volume_db = float(sound.volume) + volume_db
	player.pitch_scale = _vary(sound)
	if not sound.loop:
		player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.play()
	return player


## Fades out and frees a player made by play_on().
func stop_on(player: AudioStreamPlayer3D, seconds := 0.12) -> void:
	if not is_instance_valid(player):
		return
	var tween := player.create_tween()
	tween.tween_property(player, "volume_db", SILENT, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(player.queue_free)


func play_ui(id: StringName) -> void:
	var sound := sound_info(id)
	if sound.is_empty():
		push_error("Unknown sound: " + id)
		return
	var chosen := _interface[0]
	for player in _interface:
		if not player.playing:
			chosen = player
			break
	_interface.erase(chosen)
	_interface.append(chosen)  # oldest first, so a full pool gives up its oldest sound
	chosen.stream = stream(id)
	chosen.volume_db = sound.volume
	chosen.play()


func stop_ui() -> void:
	for player in _interface:
		player.stop()


func active_voices() -> int:
	_sweep()
	return _playing.size()


## `level` runs from 0 to 1 and follows perceived loudness; for the settings menu.
func set_bus_level(bus: StringName, level: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		push_error("Unknown audio bus: " + bus)
		return
	AudioServer.set_bus_mute(index, level <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(level, 0.0001, 1.0) ** 2) + (-4.0 if bus == &"Music" else 0.0))


func _start(id: StringName, position: Vector3, volume_db: float, pitch: float) -> AudioStreamPlayer3D:
	var sound := sound_info(id)
	var distance := _distance(position)
	if distance > float(sound.reach):
		dropped += 1
		return null
	var level := float(sound.volume) + volume_db
	# Roughly how much the listener would miss it: loudness at the ear, with a bonus for what matters in play.
	var weight := level - 20.0 * log(maxf(distance / float(sound.unit), 0.5)) / log(10.0) + float(sound.priority) * 6.0
	var player := _claim(id, weight, int(sound.voices))
	if player == null:
		dropped += 1
		return null
	_dress(player, id, sound)
	player.global_position = position
	player.pitch_scale = _vary(sound) * pitch
	player.volume_db = level
	if int(sound.priority) >= 3 and distance > 5.0 and _blocked(position, distance):
		player.volume_db -= 5.0
		player.attenuation_filter_cutoff_hz = 1300.0
		player.attenuation_filter_db = -30.0
	player.play()
	var voice := Voice.new()
	voice.player = player
	voice.id = id
	voice.weight = weight
	voice.started = Time.get_ticks_msec()
	_playing.append(voice)
	return player


func _dress(player: AudioStreamPlayer3D, id: StringName, sound: Dictionary) -> void:
	player.stream = stream(id)
	player.bus = sound.bus
	player.unit_size = sound.unit
	player.max_distance = sound.reach
	player.max_db = 3.0
	player.panning_strength = 1.0
	# Air takes the top off with distance: the engine applies more of this shelf the quieter a sound gets.
	player.attenuation_filter_cutoff_hz = 3800.0
	player.attenuation_filter_db = -22.0


## A free player, or one taken from the same sound's oldest copy or from the least important voice.
func _claim(id: StringName, weight: float, copies: int) -> AudioStreamPlayer3D:
	_sweep()
	var same: Voice
	var number := 0
	var least: Voice
	for voice in _playing:
		if voice.id == id:
			number += 1
			if same == null:
				same = voice
		if least == null or voice.weight < least.weight:
			least = voice
	if number >= copies:
		return _take(same)
	if not _pool.is_empty():
		return _pool.pop_back()
	return _take(least) if least.weight < weight else null


func _take(voice: Voice) -> AudioStreamPlayer3D:
	voice.player.stop()
	_playing.erase(voice)
	return voice.player


func _sweep() -> void:
	for i in range(_playing.size() - 1, -1, -1):
		if not _playing[i].player.playing and not _playing[i].player.stream_paused:
			_pool.append(_playing[i].player)
			_playing.remove_at(i)


func _vary(sound: Dictionary) -> float:
	var amount := float(sound.pitch)
	return 1.0 + _random.randf_range(-amount, amount)


func _bank(id: StringName) -> Array:
	if not _streams.has(id):
		var loaded := []
		for file: String in sound_info(id).get("files", []):
			loaded.append(load(FOLDER + file))
		_streams[id] = loaded
	return _streams[id]


func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


func _distance(position: Vector3) -> float:
	var camera := _camera()
	return camera.global_position.distance_to(position) if camera else 0.0


func _blocked(position: Vector3, distance: float) -> bool:
	var camera := _camera()
	if camera == null:
		return false
	var ear := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(ear, ear.lerp(position, 1.0 - 1.0 / distance), 1)
	return not camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


# ---- ambience ---------------------------------------------------------------------------------------------

## True while the listener is under a roof.
var sheltered := false


func is_night() -> bool:
	return hour < 5.5 or hour > 20.5


## Every bed that should sound now, with its level in dB.
func bed_levels() -> Dictionary:
	var levels: Dictionary = DISTRICT_BEDS.get(district, {}).duplicate()
	var sky: Dictionary = WEATHER_BEDS.get(weather, {})
	for bed: StringName in sky:
		levels[bed] = maxf(levels.get(bed, SILENT), sky[bed])
	if is_night() and district != &"":
		if levels.has(&"amb_streets"):
			levels[&"amb_streets"] -= 5.0
		if district != &"ashworks" and not (levels.has(&"amb_rain") or levels.has(&"amb_rain_heavy")):
			levels[&"amb_night"] = -5.0
	if sheltered:
		for bed: StringName in levels:
			levels[bed] -= INDOORS
	return levels


func _mix_beds(delta: float) -> void:
	var levels := bed_levels()
	for id: StringName in levels:
		if not _beds.has(id):
			var player := AudioStreamPlayer.new()
			player.bus = &"Ambience"
			player.stream = stream(id)
			player.volume_db = SILENT
			player.set_meta(&"gain", 0.0)
			add_child(player)
			_beds[id] = player
	for id: StringName in _beds:
		var player: AudioStreamPlayer = _beds[id]
		var target := db_to_linear(levels[id] + float(sound_info(id).volume)) if levels.has(id) else 0.0
		var gain := lerpf(player.get_meta(&"gain"), target, 1.0 - exp(-delta / 1.4))
		player.set_meta(&"gain", gain)
		player.volume_db = linear_to_db(maxf(gain, 0.0001))
		if player.playing and gain < LOW_TOP and target == 0.0:
			player.stop()
		elif not player.playing and target > 0.0:
			player.play(_random.randf() * player.stream.get_length())


func _refresh_spots() -> void:
	_spots = DISTRICT_SPOTS.get(district, []).duplicate()
	_spot_wait.clear()
	for spot: Array in _spots:
		_spot_wait.append(_random.randf_range(0.2, 1.0) * spot[1])


func _scatter(delta: float) -> void:
	var camera := _camera()
	if camera == null:
		return
	for i in _spots.size():
		_spot_wait[i] -= delta
		if _spot_wait[i] > 0.0:
			continue
		var spot: Array = _spots[i]
		_spot_wait[i] = spot[1] * _random.randf_range(0.5, 1.6)
		if spot[5] and is_night():
			continue
		var away := Vector3.FORWARD.rotated(Vector3.UP, _random.randf() * TAU) * _random.randf_range(spot[2], spot[3])
		play_at(spot[0], camera.global_position + away + Vector3.UP * spot[4])


# ---- radio ------------------------------------------------------------------------------------------------

## Stations on offer as dictionaries with id, name, about and pieces (title, file, seconds). Pieces of a station that hangs on
## the radio masts of Skelmar also have by, lines, and mast (counted from 1) or needs, how many masts must work.
func stations() -> Array:
	return _stations


## Which radio masts work, counted from 0. A station without a single piece on the air is not on offer.
func set_masts(working: Array) -> void:
	_masts.assign(working)
	_tune_masts()
	if last_station != &"" and _find_station(last_station).is_empty():  # another game was loaded
		last_station = &""
	if station != &"" and _find_station(station).is_empty():
		set_radio(&"")


func _tune_masts() -> void:
	_stations = []
	for one: Dictionary in _all_stations:
		var on_air: Array = one.pieces.filter(is_on_air)
		if on_air.size() == one.pieces.size():
			_stations.append(one)
		elif not on_air.is_empty():
			var some := one.duplicate()
			some.pieces = on_air
			_stations.append(some)


func is_on_air(piece: Dictionary) -> bool:
	return int(piece.get("needs", 0)) <= _masts.size() and (not piece.has("mast") or int(piece.mast) - 1 in _masts)


## Every piece of a station, on the air or not.
func programmes(id: StringName) -> Array:
	for one: Dictionary in _all_stations:
		if StringName(one.id) == id:
			return one.pieces
	return []


## The piece that hangs on a mast.
func programme_of(mast: int) -> Dictionary:
	for one: Dictionary in _all_stations:
		for piece: Dictionary in one.pieces:
			if int(piece.get("mast", 0)) == mast + 1:
				return piece
	return {}


## Has the station begin the programme of a mast at this moment, and the next car tune in to it.
func cue_programme(mast: int) -> void:
	for on_air: Dictionary in _stations:
		var before := 0.0
		for piece: Dictionary in on_air.pieces:
			if int(piece.get("mast", 0)) == mast + 1:
				on_air.offset = before - _radio_clock + 0.001  # rounding must not land in the piece before
				for one: Dictionary in _all_stations:
					if one.id == on_air.id:
						one.offset = on_air.offset
				last_station = StringName(on_air.id)
				return
			before += piece.seconds


## Lets a small loudspeaker at the box of a mast play that mast's programme once through.
func play_programme(mast: int, parent: Node3D, reach := 34.0) -> AudioStreamPlayer3D:
	var piece := programme_of(mast)
	if piece.is_empty():
		return null
	if is_instance_valid(_monitor):
		_monitor.queue_free()
	_monitor = AudioStreamPlayer3D.new()
	_monitor.stream = load(FOLDER + piece.file)
	_monitor.bus = &"Music"
	_monitor.unit_size = 4.0
	_monitor.max_distance = reach
	_monitor.volume_db = -3.0
	_monitor.attenuation_filter_cutoff_hz = 7000.0
	_monitor.finished.connect(_monitor.queue_free)
	parent.add_child(_monitor)
	_monitor.play()
	return _monitor


## Tunes to a station, or switches the radio off with &"". Stations keep broadcasting while nobody listens.
func set_radio(id: StringName) -> void:
	if id == station:
		return
	if id != &"" and _find_station(id).is_empty():
		push_error("Unknown radio station: " + id)
		return
	var was_on := station != &""
	station = id
	if id == &"":
		station_changed.emit(id, "", "")
		return
	last_station = id
	play_ui(&"radio_tune")
	_radio_wait = 0.4 if was_on else 0.25


## Steps through the stations, then off, then round again. Returns the new station, &"" for off.
func next_station() -> StringName:
	var index := -1
	for i in _stations.size():
		if StringName(_stations[i].id) == station:
			index = i
	set_radio(StringName(_stations[index + 1].id) if index + 1 < _stations.size() else &"")
	return station


## A set playing a station somewhere in the world, for as long as its parent stands. The radio's own switch leaves it alone.
func play_station(id: StringName, parent: Node3D, reach := 24.0) -> void:
	var pieces: Array = _find_station(id).pieces
	var set_player := AudioStreamPlayer3D.new()
	set_player.bus = &"Music"
	set_player.unit_size = 3.0
	set_player.max_distance = reach
	set_player.volume_db = -7.0
	set_player.attenuation_filter_cutoff_hz = 9000.0
	parent.add_child(set_player)
	var index := [randi() % pieces.size()]
	var next := func() -> void:
		set_player.stream = load(FOLDER + pieces[index[0] % pieces.size()].file)
		index[0] += 1
		set_player.play()
	set_player.finished.connect(next)
	next.call()


## Plays a record once through, by the name of its piece, from a player somewhere in the world. Null if there is no such record.
func play_record(id: StringName, parent: Node, reach := 20.0) -> AudioStreamPlayer3D:
	var file := ""
	for one: Dictionary in _records:
		if StringName(one.id) == id:
			file = one.file
	for one: Dictionary in _all_stations:
		for piece: Dictionary in one.pieces:
			if String(piece.file).get_file().get_basename() == String(id):
				file = piece.file
	if file == "":
		push_error("Unknown record: " + id)
		return null
	var set_player := AudioStreamPlayer3D.new()
	set_player.stream = load(FOLDER + file)
	set_player.bus = &"Music"
	set_player.unit_size = 4.0
	set_player.max_distance = reach
	set_player.volume_db = -4.0
	set_player.attenuation_filter_cutoff_hz = 11000.0
	parent.add_child(set_player)
	set_player.play()
	return set_player


## What is on air: name, title and position, or an empty dictionary.
func now_playing() -> Dictionary:
	if station == &"":
		return {}
	var on_air := _find_station(station)
	var length := 0.0
	for piece: Dictionary in on_air.pieces:
		length += piece.seconds
	var at := fposmod(_radio_clock + float(on_air.offset), length)
	for piece: Dictionary in on_air.pieces:
		if at < piece.seconds:
			return {name = on_air.name, title = piece.title, file = piece.file, position = at}
		at -= piece.seconds
	return {}


func _find_station(id: StringName) -> Dictionary:
	for candidate: Dictionary in _stations:
		if StringName(candidate.id) == id:
			return candidate
	return {}


func _tune_in() -> void:
	var now := now_playing()
	if now.is_empty():
		return
	_radio.stream = load(FOLDER + now.file)
	_radio.play(now.position)
	station_changed.emit(station, now.name, now.title)


func _next_piece() -> void:
	# The broadcast clock may be a few milliseconds behind the audio; never replay the last moment of a piece.
	var now := now_playing()
	if not now.is_empty() and _radio.stream.get_length() - now.position < 1.0:
		_radio_clock += _radio.stream.get_length() - now.position + 0.001
	_tune_in()


func _mix_radio(delta: float) -> void:
	if _radio_wait > 0.0:
		_radio_wait -= delta
		if _radio_wait <= 0.0:
			_tune_in()
	var target := 1.0 if station != &"" and _radio_wait <= 0.0 else 0.0
	_radio_gain = move_toward(_radio_gain, target, delta * (3.0 if target > 0.0 else 6.0))
	_radio.volume_db = linear_to_db(maxf(_radio_gain ** 2, 0.0001))
	if _radio.playing and _radio_gain <= 0.0 and station == &"":
		_radio.stop()


# ---- score ------------------------------------------------------------------------------------------------

## The game turns the score on when play begins. It gives way to the radio and follows Events.heat_changed.
func set_score(enabled: bool) -> void:
	_score_enabled = enabled
	_calm_clock = 0.0


## Target level of each layer now: calm, tension, chase.
func score_levels() -> Array:
	var horn := is_instance_valid(_monitor) and _monitor.playing and _distance(_monitor.global_position) < 40.0
	if not _score_enabled or station != &"" or horn:
		return [SILENT, SILENT, SILENT]
	if heat == 0 and fposmod(_calm_clock, CALM_SECONDS + REST_SECONDS) > CALM_SECONDS:
		return [SILENT, SILENT, SILENT]
	return SCORE_MIX[heat]


func _mix_score(delta: float) -> void:
	if _score_stream == null:
		return
	_calm_clock += delta
	var levels := score_levels()
	var loudest := 0.0
	for i in 3:
		var target := db_to_linear(levels[i]) if levels[i] > SILENT else 0.0
		# In quickly when things get worse, out slowly when they calm down.
		_score_gain[i] = lerpf(_score_gain[i], target, 1.0 - exp(-delta / (0.7 if target > _score_gain[i] else 2.4)))
		if target == 0.0 and _score_gain[i] < LOW_TOP:
			_score_gain[i] = 0.0
		loudest = maxf(loudest, maxf(_score_gain[i], target))
		_score_stream.set_sync_stream_volume(i, linear_to_db(maxf(_score_gain[i], 0.0001)))
	if loudest > 0.0 and not _score.playing:
		_score.play()
	elif loudest == 0.0 and _score.playing:
		_score.stop()
