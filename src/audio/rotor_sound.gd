class_name RotorSound
extends Node3D
## What a helicopter sounds like: the beat of its blades and the whine of its turbine, both following how fast it spins.
## On wings the propeller takes the place of the blades, a small engine with pistons that of the turbine, and a horn warns when it gets too slow.
## GameAudio hangs one on every aircraft. The beat carries much further than the whine, so it is heard before it is seen.

const OFF := -60.0
const TOUCHES := 0.5  # seconds for which the tyres cry out as they meet the runway
const PISTONS := &"engine_four_load_2"

var craft: Aircraft
var _beat: AudioStreamPlayer3D
var _whine: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _on_ground := true
var _beat_level := OFF
var _whine_level := OFF


func _ready() -> void:
	craft = get_parent() as Aircraft
	craft.impact.connect(_on_impact)


func _process(delta: float) -> void:
	if craft.spool < 0.02 or craft.wrecked and craft.spool < 0.1:
		_stop()
		return
	if craft is Aeroplane:
		_wings(craft as Aeroplane, delta)
		return
	if not is_instance_valid(_beat):
		_beat = AudioDirector.play_on(&"rotor_heavy" if craft.flight().rotor_radius > 6.5 else &"rotor_light", craft, OFF)
		_whine = AudioDirector.play_on(&"turbine", craft, OFF)
	if not is_instance_valid(_beat) or not is_instance_valid(_whine):
		return
	var spool := craft.spool
	# Hard work makes the blades slap: climbing, braking and tight turns.
	var work := clampf(maxf(craft.rise, 0.0) * 0.6 + absf(craft.steer) * 0.25 + absf(craft.speed) / craft.flight().top_speed * 0.45, 0.0, 1.0)
	_beat_level = lerpf(_beat_level, _loud(&"rotor_light", smoothstep(0.1, 0.9, spool) * lerpf(0.62, 1.0, work)), 1.0 - exp(-5.0 * delta))
	_whine_level = lerpf(_whine_level, _loud(&"turbine", smoothstep(0.0, 0.5, spool) * lerpf(0.75, 1.0, work)), 1.0 - exp(-5.0 * delta))
	_beat.volume_db = _beat_level
	_whine.volume_db = _whine_level
	_beat.pitch_scale = maxf(0.25, spool * lerpf(0.97, 1.05, work))
	_whine.pitch_scale = maxf(0.3, 0.35 + 0.65 * spool + 0.04 * work)


func _wings(plane: Aeroplane, delta: float) -> void:
	var small := plane.flight().rotor_radius < 6.5
	var other := PISTONS if small else &"turbine"
	if not is_instance_valid(_beat):
		_beat = AudioDirector.play_on(&"propellers", craft, OFF)
		_whine = AudioDirector.play_on(other, craft, OFF)
	var down := plane.grounded_wheels > 0
	if down and not _on_ground and plane.speed > 12.0:
		AudioDirector.play_moment(&"tyre_squeal", plane.global_position, TOUCHES, -6.0, 1.3 if small else 0.9)
	_on_ground = down
	if not is_instance_valid(_beat) or not is_instance_valid(_whine):
		return
	var turns := plane.spool * lerpf(0.4, 1.0, plane.power) + 0.06 * absf(plane.speed) / plane.flight().top_speed
	_beat_level = lerpf(_beat_level, _loud(&"propellers", plane.spool * lerpf(0.25, 0.8 if small else 1.0, plane.power)), 1.0 - exp(-5.0 * delta))
	_whine_level = lerpf(_whine_level, _loud(other, plane.spool * lerpf(0.45, 1.0, plane.power)), 1.0 - exp(-5.0 * delta))
	_beat.volume_db = _beat_level
	_whine.volume_db = _whine_level
	_beat.pitch_scale = maxf(0.3, turns * (1.35 if small else 1.0))
	_whine.pitch_scale = maxf(0.3, turns * 1.15 if small else 0.45 + 0.55 * turns)
	var warns := plane.near_stall > 0.5 and plane.driver != null and not plane.wrecked
	if warns and not is_instance_valid(_horn):
		_horn = AudioDirector.play_on(&"horn_small", craft, -12.0)
		if is_instance_valid(_horn):
			_horn.pitch_scale = 1.7
	elif not warns and is_instance_valid(_horn):
		AudioDirector.stop_on(_horn, 0.1)
		_horn = null


func _loud(id: StringName, share: float) -> float:
	return OFF if share < 0.004 else float(AudioDirector.sound_info(id).volume) + linear_to_db(share)


func _stop() -> void:
	for player: AudioStreamPlayer3D in [_beat, _whine, _horn]:
		if is_instance_valid(player):
			AudioDirector.stop_on(player, 0.4)
	_beat = null
	_whine = null
	_horn = null
	_beat_level = OFF
	_whine_level = OFF


func _on_impact(strength: float, at: Vector3) -> void:
	if strength > 8.0:
		AudioDirector.play_at(&"impact_heavy_real", at, 2.0)
	elif strength > 2.0:
		AudioDirector.play_at(&"blade_strike" if craft.spool > 0.3 and strength < 7.5 else &"impact_medium_real", at)
