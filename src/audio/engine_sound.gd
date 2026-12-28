class_name EngineSound
extends Node3D
## Everything a car sounds like: engine, tyres, wind, gear changes and collisions. Add it as a child of a Car.
##
## All loops of an engine hold the same number of samples per crank cycle, so they share one pitch and never drift apart.
## Moving through the rev range only changes their levels.

const REACH := 130.0
const FULL_DETAIL := 40.0
const MAX_ACTIVE := 14
const OFF := -80.0
const TURBO: Array[StringName] = [&"diesel", &"truck_real"]

## One of bank.json's engines: four, six, ten, single, twin, diesel, outboard, slow_diesel, electric, four_real or truck_real.
@export var character := &"four"
@export var start_id := &""  ## Left empty, the start named after the engine.
@export var volume_db := 0.0
## Set by whoever knows the ground: tarmac or gravel.
var surface := &"tarmac"

static var _all: Array[EngineSound] = []
static var _characters := {}
static var _ear := Vector3.ZERO
static var _ear_speed := Vector3.ZERO

var car: Car
var running := false
## Smoothed values the mix is made from; tests and debug displays may read them.
var revs := 0.0
var effort := 0.0

var _player := AudioStreamPlayer3D.new()
var _voices: AudioStreamPlaybackPolyphonic
var _engine: Array[Dictionary] = []  # voice, rpm, loaded
var _extra := {}  # tyre and wind loops by id
var _gain := 0.0
var _pitch := 1.0
var _speed := 0.0
var _skid := 0.0
var _gear := 1
var _throttle := 0.0
var _hush := 0.0
var _crash_wait := 0.0
var _was_mine := false
var _detailed := false
var _horn: AudioStreamPlayer3D


static func characters() -> Dictionary:
	if _characters.is_empty():
		var bank: Dictionary = (load(AudioDirector.FOLDER + "bank.json") as JSON).data
		for id: String in bank.engines:
			_characters[StringName(id)] = bank.engines[id]
	return _characters


func _ready() -> void:
	car = get_parent() as Car
	assert(car != null, "EngineSound belongs under a Car")
	if not characters().has(character):
		push_error("Unknown engine character: " + character)
		character = &"four"
	var stream := AudioStreamPolyphonic.new()
	stream.polyphony = 18
	_player.stream = stream
	_player.bus = &"Effects"
	_player.unit_size = 7.0
	_player.max_distance = REACH
	_player.attenuation_filter_cutoff_hz = 3200.0
	_player.attenuation_filter_db = -20.0
	add_child(_player)
	for layer: Dictionary in characters()[character].layers:  # nothing may touch the disk while the mixer is locked
		AudioDirector.stream(StringName(layer.load))
		AudioDirector.stream(StringName(layer.coast))
	car.impact.connect(_on_impact)
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)
	_silence()


func _enter_tree() -> void:
	if is_node_ready() and not _all.has(self):
		_all.append(self)


## Horn ids are horn_small, horn_large and horn_truck.
func horn(on: bool, id := &"horn_small") -> void:
	if on and not is_instance_valid(_horn):
		_horn = AudioDirector.play_on(id, car)
	elif not on and is_instance_valid(_horn):
		AudioDirector.stop_on(_horn, 0.05)
		_horn = null


## Called once per frame by AudioDirector. All pitches change inside one lock, so loops stay in step to the sample.
static func mix_all() -> void:
	if _all.is_empty():
		return
	var tree := Engine.get_main_loop() as SceneTree
	var delta := tree.root.get_process_delta_time()
	if tree.paused or delta <= 0.0:
		for sound in _all:
			sound._player.stream_paused = tree.paused
		return
	var camera := tree.root.get_viewport().get_camera_3d()
	var ear := camera.global_position if camera else Vector3.ZERO
	var moved := (ear - _ear) / delta
	# A cut to another camera is not movement.
	_ear_speed = _ear_speed.lerp(moved if moved.length() < 120.0 else Vector3.ZERO, 0.2)
	_ear = ear
	var near: Array[EngineSound] = []
	for sound in _all:
		sound._player.stream_paused = false
		if sound._wanted(camera != null):
			near.append(sound)
		else:
			sound._silence()
	if near.size() > MAX_ACTIVE:
		near.sort_custom(func(a: EngineSound, b: EngineSound) -> bool:
			return a._range() < b._range())
		for i in range(MAX_ACTIVE, near.size()):
			near[i]._silence()
		near.resize(MAX_ACTIVE)
	AudioServer.lock()
	for sound in near:
		sound._mix(delta, camera != null)
	AudioServer.unlock()


func _range() -> float:
	return global_position.distance_squared_to(_ear)


func _mine() -> bool:
	return car.driver != null and car.driver.is_in_group("player")


func _wanted(heard: bool) -> bool:
	if not _has_driver() and _gain < 0.001 and absf(car.speed) < 0.5:
		return false
	return not heard or global_position.distance_to(_ear) < REACH


func _silence() -> void:
	if _voices == null:
		return
	_player.stop()
	_voices = null
	_engine.clear()
	_extra.clear()


func _begin(detailed: bool) -> void:
	_silence()
	_detailed = detailed
	_player.play()
	_voices = _player.get_stream_playback()
	var spec: Dictionary = characters()[character]
	var layers: Array = spec.layers
	_pitch = _pitch_for(spec)
	for k in range(0, layers.size(), 1 if detailed else 2):
		for kind: String in ["load", "coast"]:
			var id := StringName(layers[k][kind])
			_engine.append({voice = _voices.play_stream(AudioDirector.stream(id), 0.0, OFF, _pitch),
					rpm = float(spec.rpms[k]), loaded = kind == "load"})
	var loops: Array[StringName] = [&"tyre_roll", &"tyre_squeal"]
	if detailed:
		loops.append_array([&"tyre_scrub", &"tyre_gravel", &"car_wind"])
	for id in loops:
		_extra[id] = _voices.play_stream(AudioDirector.stream(id), randf() * 2.0, OFF, 1.0)


## Places the car's own rev range on the range this engine was built for.
func _engine_rpm(spec: Dictionary) -> float:
	if character == &"electric":  # no gears and no idle: the motor follows the wheels
		return clampf(absf(_speed) / 55.0, 0.0, 1.0) * float(spec.redline)
	var part := clampf(inverse_lerp(car.idle_rpm, car.redline_rpm, car.rpm), 0.0, 1.0)
	return lerpf(spec.idle, spec.redline, part)


func _pitch_for(spec: Dictionary) -> float:
	return maxf(revs, 60.0) / float(spec.base)


## A player sits in the driver slot; traffic drivers only switch the engine on.
func _has_driver() -> bool:
	return car.driver != null or car.engine_on


func _mix(delta: float, heard: bool) -> void:
	var spec: Dictionary = characters()[character]
	var mine := _mine()
	running = _has_driver()
	if mine and not _was_mine:
		AudioDirector.play_at(start_id if start_id != &"" else StringName("engine_%s_start" % character), global_position)
		_hush = 0.0 if character == &"electric" else 0.75
	elif _was_mine and not mine and car.driver == null and character != &"electric":
		AudioDirector.play_at(&"engine_stop_real", global_position)
	_was_mine = mine
	_hush = maxf(_hush - delta, 0.0)

	var ease := func(seconds: float) -> float: return 1.0 - exp(-delta / seconds)
	_speed = lerpf(_speed, car.speed, ease.call(0.06))
	_skid = lerpf(_skid, car.skid, ease.call(0.04 if car.skid > _skid else 0.11))
	var asked := clampf(maxf(car.throttle, car.brake if car.speed < 0.6 else 0.0), 0.0, 1.0)
	effort = lerpf(effort, asked, ease.call(0.05 if asked > effort else 0.09))
	revs = lerpf(revs, _engine_rpm(spec), ease.call(0.03)) if _voices else _engine_rpm(spec)
	var aim := 1.0 if running and _hush <= 0.0 else 0.0
	_gain = lerpf(_gain, aim, ease.call(0.16 if aim > _gain else 0.22))

	var distance := global_position.distance_to(_ear) if heard else 0.0
	var detailed := mine or distance < (FULL_DETAIL * 1.25 if _detailed else FULL_DETAIL)
	if _voices == null or detailed != _detailed or not _player.playing:
		_begin(detailed)
	_shift_sounds(spec, mine or distance < 25.0)
	_pitch = _pitch_for(spec) * _doppler(mine, heard)
	_mix_engine(spec)
	_mix_tyres(mine)


func _mix_engine(spec: Dictionary) -> void:
	var part := clampf(revs / float(spec.redline), 0.0, 1.0)
	var power := lerpf(-9.0, 0.0, part ** 0.7) + lerpf(-7.0, 0.0, effort) + volume_db
	if character == &"electric":
		power += lerpf(-30.0, -4.0, clampf(part * 6.0, 0.0, 1.0))
	var level := db_to_linear(power) * _gain
	# Neighbouring speeds share the sound between them; everything else is silent but keeps turning.
	var low := -1
	for i in range(0, _engine.size(), 2):
		if _engine[i].rpm <= revs:
			low = i
	var high := mini(low + 2, _engine.size() - 2)
	low = maxi(low, 0)
	var blend := 0.0
	if high != low:
		blend = clampf(log(revs / _engine[low].rpm) / log(_engine[high].rpm / _engine[low].rpm), 0.0, 1.0)
	for i in range(0, _engine.size(), 2):
		var share := 0.0
		if i == low:
			share = 1.0 - blend
		elif i == high:
			share = blend
		# The firing notes of both loops add up in phase and their noise does not, so the curve sits between the two laws.
		share = share ** 0.7 * level
		_tune(_engine[i].voice, share * effort ** 0.7, _pitch)
		_tune(_engine[i + 1].voice, share * (1.0 - effort) ** 0.7, _pitch)


func _mix_tyres(mine: bool) -> void:
	var pace := absf(_speed)
	var contact := car.grounded_wheels / 4.0
	var roll := clampf(pace / 32.0, 0.0, 1.0) ** 1.3 * contact
	var loose := surface == &"gravel"
	_tune(_extra[&"tyre_roll"], roll * (0.12 if loose else 0.34), 0.55 + pace / 42.0)
	var slide := smoothstep(0.3, 0.85, _skid) * contact
	_tune(_extra[&"tyre_squeal"], 0.0 if loose else slide * 0.85, 0.86 + 0.12 * _skid + pace / 260.0)
	if _extra.has(&"tyre_scrub"):
		var scrub := smoothstep(0.02, 0.3, _skid) * (1.0 - 0.5 * slide) * contact
		_tune(_extra[&"tyre_scrub"], scrub * (0.0 if loose else 0.36), 0.8 + pace / 90.0)
		_tune(_extra[&"tyre_gravel"], maxf(roll, scrub) * 0.6 if loose else 0.0, 0.7 + pace / 50.0)
		_tune(_extra[&"car_wind"], clampf(pace / 58.0, 0.0, 1.0) ** 2 * (0.7 if mine else 0.2), 0.75 + pace / 110.0)


func _tune(voice: int, gain: float, pitch: float) -> void:
	_voices.set_stream_volume(voice, linear_to_db(maxf(gain, 0.0001)))
	_voices.set_stream_pitch_scale(voice, pitch)


func _doppler(mine: bool, heard: bool) -> float:
	if mine or not heard:
		return 1.0
	var toward := _ear - global_position
	if toward.length() < 1.0:
		return 1.0
	toward = toward.normalized()
	return clampf((343.0 - _ear_speed.dot(toward)) / (343.0 - car.linear_velocity.dot(toward)), 0.75, 1.35)


func _shift_sounds(spec: Dictionary, close: bool) -> void:
	var lifted := _throttle > 0.7 and car.throttle < 0.25
	if close and running and character != &"electric":
		if car.gear != _gear and absf(car.speed) > 2.0:
			AudioDirector.play_at(&"gear_shift", global_position)
			if car.gear > _gear and TURBO.has(character):
				AudioDirector.play_at(&"turbo_release", global_position)
		if lifted:
			var part := revs / float(spec.redline)
			if character in [&"six", &"ten", &"twin"] and part > 0.6:
				AudioDirector.play_at(&"exhaust_pop", car.global_transform * Vector3(0, 0.3, car.body_size.z * 0.5))
			elif TURBO.has(character) and part > 0.4:
				AudioDirector.play_at(&"turbo_release", global_position)
	_gear = car.gear
	_throttle = car.throttle if lifted or car.throttle > _throttle else lerpf(_throttle, car.throttle, 0.15)


func _process(delta: float) -> void:
	_crash_wait = maxf(_crash_wait - delta, 0.0)


func _on_impact(strength: float, at: Vector3) -> void:
	if _crash_wait > 0.0 or strength < 1.2:
		return
	_crash_wait = 0.14
	if strength > 8.0:
		AudioDirector.play_at(&"impact_heavy_real", at, clampf((strength - 8.0) * 0.4, 0.0, 4.0))
		AudioDirector.play_at(&"glass_break_real", at, -4.0)
	elif strength > 3.5:
		AudioDirector.play_at(&"impact_wall_real" if car.struck_wall and not car is Boat else &"impact_medium_real", at, remap(strength, 3.5, 8.0, -4.0, 2.0))
	else:
		AudioDirector.play_at(&"impact_light_real", at, remap(strength, 1.2, 3.5, -8.0, 1.0))
