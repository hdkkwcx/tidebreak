class_name RotorSound
extends Node3D
## What a helicopter sounds like: the beat of its blades and the whine of its turbine, both following how fast it spins.
## GameAudio hangs one on every aircraft. The beat carries much further than the whine, so it is heard before it is seen.

const OFF := -60.0

var craft: Aircraft
var _beat: AudioStreamPlayer3D
var _whine: AudioStreamPlayer3D
var _beat_level := OFF
var _whine_level := OFF


func _ready() -> void:
	craft = get_parent() as Aircraft
	craft.impact.connect(_on_impact)


func _process(delta: float) -> void:
	if craft.spool < 0.02 or craft.wrecked and craft.spool < 0.1:
		_stop()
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


func _loud(id: StringName, share: float) -> float:
	return OFF if share < 0.004 else float(AudioDirector.sound_info(id).volume) + linear_to_db(share)


func _stop() -> void:
	for player: AudioStreamPlayer3D in [_beat, _whine]:
		if is_instance_valid(player):
			AudioDirector.stop_on(player, 0.4)
	_beat = null
	_whine = null
	_beat_level = OFF
	_whine_level = OFF


func _on_impact(strength: float, at: Vector3) -> void:
	if strength > 8.0:
		AudioDirector.play_at(&"impact_heavy_real", at, 2.0)
	elif strength > 2.0:
		AudioDirector.play_at(&"blade_strike" if craft.spool > 0.3 and strength < 7.5 else &"impact_medium_real", at)
